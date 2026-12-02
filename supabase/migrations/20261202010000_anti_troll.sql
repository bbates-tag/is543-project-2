-- What's Good?: protections against trolls and fake content.
--
-- 1. Rate limits          at most 10 new dishes and 30 new reviews per user per day
-- 2. Reports              users report a dish or review; 3+ reports hide it
--                         from everyone except its author
-- 3. Unconfirmed dishes   a dish is "confirmed" once someone other than its
--                         creator reviews it
-- 4. Duplicate check      similar_dishes() finds near-duplicate names (pg_trgm)
-- 5. Weighted rating      a Bayesian average so one review can't top a list

create extension if not exists pg_trgm with schema extensions;

-- ============================================================
-- 1. RATE LIMITS
-- ============================================================
-- Runs before every insert. SECURITY DEFINER so it can count all of the
-- caller's rows regardless of row level security.
create function public.enforce_daily_limit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  me     uuid := auth.uid();
  recent integer;
  max_n  integer;
  noun   text;
begin
  if me is null then
    return new; -- service role / SQL editor: no limit
  end if;

  -- Serialize this user's inserts so parallel requests can't each pass
  -- the count before any of them is written.
  perform pg_advisory_xact_lock(hashtext(tg_table_name || me::text));

  if tg_table_name = 'dishes' then
    select count(*) into recent from public.dishes
     where created_by = me and created_at > now() - interval '24 hours';
    max_n := 10; noun := 'dishes';
  else
    select count(*) into recent from public.reviews
     where user_id = me and created_at > now() - interval '24 hours';
    max_n := 30; noun := 'reviews';
  end if;

  if recent >= max_n then
    -- The app shows the text after "rate_limit: " to the user.
    raise exception 'rate_limit: You can add up to % % per day. Try again tomorrow.', max_n, noun
      using errcode = 'P0001';
  end if;
  return new;
end;
$$;

revoke execute on function public.enforce_daily_limit() from public, anon, authenticated;

create trigger dishes_daily_limit
before insert on public.dishes
for each row execute function public.enforce_daily_limit();

create trigger reviews_daily_limit
before insert on public.reviews
for each row execute function public.enforce_daily_limit();

-- ============================================================
-- 2. REPORTS
-- ============================================================
create table public.reports (
  id          uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  dish_id     uuid references public.dishes (id) on delete cascade,
  review_id   uuid references public.reviews (id) on delete cascade,
  reason      text not null check (reason in ('spam', 'offensive', 'fake', 'other')),
  created_at  timestamptz not null default now(),
  -- A report is about exactly one dish or one review.
  check (num_nonnulls(dish_id, review_id) = 1)
);
-- One report per user per item.
create unique index reports_one_per_dish   on public.reports (reporter_id, dish_id)   where dish_id is not null;
create unique index reports_one_per_review on public.reports (reporter_id, review_id) where review_id is not null;
create index reports_dish_id_idx   on public.reports (dish_id);
create index reports_review_id_idx on public.reports (review_id);

revoke all on public.reports from anon, authenticated;
grant select on public.reports to authenticated;
grant insert (dish_id, review_id, reason) on public.reports to authenticated;

alter table public.reports enable row level security;

-- You can see only your own reports (so the app knows what you reported).
create policy "reports: read own"
  on public.reports for select to authenticated
  using (reporter_id = (select auth.uid()));

-- You report as yourself, and never your own content.
create policy "reports: insert as self, not own content"
  on public.reports for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and not exists (select 1 from public.dishes d
                     where d.id = dish_id and d.created_by = (select auth.uid()))
    and not exists (select 1 from public.reviews r
                     where r.id = review_id and r.user_id = (select auth.uid()))
  );

-- Report counts, readable by policies. SECURITY DEFINER because a user
-- can only see their own report rows.
create function public.is_hidden_dish(p_dish_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select count(*) >= 3 from public.reports where dish_id = p_dish_id;
$$;

create function public.is_hidden_review(p_review_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select count(*) >= 3 from public.reports where review_id = p_review_id;
$$;

revoke execute on function public.is_hidden_dish(uuid), public.is_hidden_review(uuid) from public, anon;
grant  execute on function public.is_hidden_dish(uuid), public.is_hidden_review(uuid) to authenticated;

-- Hidden content disappears for everyone except its author.
drop policy "dishes: signed-in users can read" on public.dishes;
create policy "dishes: read unless hidden by reports"
  on public.dishes for select to authenticated
  using (created_by = (select auth.uid()) or not public.is_hidden_dish(id));

drop policy "reviews: signed-in users can read" on public.reviews;
create policy "reviews: read unless hidden by reports"
  on public.reviews for select to authenticated
  using (
    user_id = (select auth.uid())
    or (not public.is_hidden_review(id) and not public.is_hidden_dish(dish_id))
  );

-- ============================================================
-- 3 + 5. RATING VIEW: confirmed flag and weighted rating
-- ============================================================
-- New columns are appended, so existing app code keeps working.
--
-- weighted_rating is a Bayesian average: it blends the dish's own
-- ratings with 3 "virtual" reviews at the overall average rating. With
-- few reviews it stays near the overall average; with many it approaches
-- the dish's real average. One fake 5-star review can't top the list.
--
-- confirmed is true once someone other than the creator has reviewed the
-- dish (for sample dishes with no creator, any review confirms it).
create or replace view public.dish_ratings
with (security_invoker = true)
as
with prior as (
  select coalesce(avg(rating), 3.5)::double precision as mean from public.reviews
)
select d.id,
       d.restaurant_id,
       d.created_by,
       d.name,
       d.description,
       d.price,
       d.created_at,
       d.updated_at,
       round(avg(r.rating)::numeric, 2)::double precision as avg_rating,
       count(r.id)::integer                               as review_count,
       round(((3 * prior.mean + coalesce(sum(r.rating), 0)) / (3 + count(r.id)))::numeric, 3)::double precision
                                                          as weighted_rating,
       coalesce(bool_or(r.id is not null and r.user_id is distinct from d.created_by), false)
                                                          as confirmed
  from public.dishes d
  cross join prior
  left join public.reviews r on r.dish_id = d.id
 group by d.id, prior.mean;

-- ============================================================
-- 4. DUPLICATE CHECK
-- ============================================================
-- Dishes at the same restaurant whose names look like p_name
-- ("Birria Taco" vs "birria tacos"). Runs with the caller's permissions.
create function public.similar_dishes(p_restaurant_id uuid, p_name text)
returns table (id uuid, name text, similarity real)
language sql
stable
set search_path = ''
as $$
  select d.id, d.name, extensions.similarity(lower(d.name), lower(btrim(p_name))) as similarity
    from public.dishes d
   where d.restaurant_id = p_restaurant_id
     and extensions.similarity(lower(d.name), lower(btrim(p_name))) >= 0.4
   order by 3 desc
   limit 3;
$$;

revoke execute on function public.similar_dishes(uuid, text) from public, anon;
grant  execute on function public.similar_dishes(uuid, text) to authenticated;
