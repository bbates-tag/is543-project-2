-- What's Good?: initial schema (Project 2).
--
-- Tables:   profiles, restaurants, dishes, reviews
-- View:     dish_ratings (every dish + its average rating and review count)
-- Triggers: create a profile on sign-up, keep updated_at current
-- Security: row level security on every table
--
-- Ownership rules
--   restaurants  read-only to the app (rows come from seed.sql)
--   dishes       any signed-in user adds; only the creator edits or deletes
--   reviews      one per user per dish; only the author edits or deletes
--   profiles     created by trigger; the user updates their own;
--                deleting the account is done by the delete-account
--                Edge Function (auth.users delete cascades to the profile)

-- ============================================================
-- 1. TABLES
-- ============================================================

-- One row per auth user. auth.users is Supabase's own (private) table;
-- profiles is the public part that other users can see.
create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  created_at   timestamptz not null default now()
);

create table public.restaurants (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  address     text not null,
  cuisine     text not null,
  price_level smallint not null default 2 check (price_level between 1 and 4),
  latitude    double precision not null check (latitude between -90 and 90),
  longitude   double precision not null check (longitude between -180 and 180),
  created_at  timestamptz not null default now()
);

create table public.dishes (
  id            uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  -- Filled in automatically with the caller's id. NULL means the creator
  -- deleted their account (the dish and its reviews stay for everyone else).
  created_by    uuid default auth.uid() references public.profiles (id) on delete set null,
  name          text not null check (char_length(btrim(name)) between 1 and 80),
  description   text not null default '' check (char_length(description) <= 300),
  price         numeric(8, 2) check (price >= 0),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
-- No two dishes with the same name (ignoring case) at one restaurant.
create unique index dishes_restaurant_name_key on public.dishes (restaurant_id, lower(btrim(name)));
create index dishes_created_by_idx on public.dishes (created_by);

create table public.reviews (
  id         uuid primary key default gen_random_uuid(),
  dish_id    uuid not null references public.dishes (id) on delete cascade,
  user_id    uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  rating     smallint not null check (rating between 1 and 5),
  comment    text not null default '' check (char_length(comment) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (dish_id, user_id)            -- one review per user per dish
);
create index reviews_user_id_idx on public.reviews (user_id);

-- ============================================================
-- 2. RATING VIEW
-- ============================================================
-- Every dish with its average rating and review count. avg_rating is NULL
-- when a dish has no reviews yet. security_invoker = true makes the view
-- run with the caller's permissions, so the RLS policies below still apply.
create view public.dish_ratings
with (security_invoker = true)
as
select d.id,
       d.restaurant_id,
       d.created_by,
       d.name,
       d.description,
       d.price,
       d.created_at,
       d.updated_at,
       round(avg(r.rating)::numeric, 2)::double precision as avg_rating,
       count(r.id)::integer                               as review_count
  from public.dishes d
  left join public.reviews r on r.dish_id = d.id
 group by d.id;

-- ============================================================
-- 3. TRIGGERS
-- ============================================================

-- Creates the profile when someone signs up. The app sends the display
-- name as sign-up metadata: signUp(email:password:data: ["display_name": ...]).
-- If it is missing, the part of the email before "@" is used instead, so
-- sign-up can never fail because of the profile.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    left(coalesce(nullif(btrim(new.raw_user_meta_data ->> 'display_name'), ''),
                  split_part(new.email, '@', 1),
                  'Diner'), 40)
  );
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- Keeps updated_at current on dishes and reviews.
create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger dishes_set_updated_at
before update on public.dishes
for each row execute function public.set_updated_at();

create trigger reviews_set_updated_at
before update on public.reviews
for each row execute function public.set_updated_at();

-- ============================================================
-- 4. PRIVILEGES
-- ============================================================
-- "authenticated" is the Postgres role for signed-in users and "anon" for
-- signed-out requests. The app requires sign-in, so anon gets nothing.
-- Column lists stop the app from writing ids, owners or timestamps.

revoke all on public.profiles, public.restaurants, public.dishes,
              public.reviews, public.dish_ratings
  from anon, authenticated;

grant select on public.profiles, public.restaurants, public.dishes,
                public.reviews, public.dish_ratings
  to authenticated;

grant update (display_name) on public.profiles to authenticated;

grant insert (restaurant_id, name, description, price) on public.dishes to authenticated;
grant update (name, description, price)                on public.dishes to authenticated;
grant delete                                           on public.dishes to authenticated;

grant insert (dish_id, rating, comment) on public.reviews to authenticated;
grant update (rating, comment)          on public.reviews to authenticated;
grant delete                            on public.reviews to authenticated;

-- ============================================================
-- 5. ROW LEVEL SECURITY
-- ============================================================
-- auth.uid() is the id of the signed-in user making the request.
-- USING filters which existing rows a statement can see or change;
-- WITH CHECK validates new or changed rows.

alter table public.profiles    enable row level security;
alter table public.restaurants enable row level security;
alter table public.dishes      enable row level security;
alter table public.reviews     enable row level security;

-- profiles: everyone signed in can read display names; you update only yours.
create policy "profiles: signed-in users can read"
  on public.profiles for select to authenticated using (true);
create policy "profiles: update own"
  on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- restaurants: read only. With no insert/update/delete policy those are denied.
create policy "restaurants: signed-in users can read"
  on public.restaurants for select to authenticated using (true);

-- dishes: everyone reads; anyone adds (as themselves); only the creator
-- edits or deletes.
create policy "dishes: signed-in users can read"
  on public.dishes for select to authenticated using (true);
create policy "dishes: insert as self"
  on public.dishes for insert to authenticated
  with check (created_by = (select auth.uid()));
create policy "dishes: creator can update"
  on public.dishes for update to authenticated
  using (created_by = (select auth.uid()))
  with check (created_by = (select auth.uid()));
create policy "dishes: creator can delete"
  on public.dishes for delete to authenticated
  using (created_by = (select auth.uid()));

-- reviews: everyone reads; you write only your own.
create policy "reviews: signed-in users can read"
  on public.reviews for select to authenticated using (true);
create policy "reviews: insert as self"
  on public.reviews for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "reviews: author can update"
  on public.reviews for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "reviews: author can delete"
  on public.reviews for delete to authenticated
  using (user_id = (select auth.uid()));
