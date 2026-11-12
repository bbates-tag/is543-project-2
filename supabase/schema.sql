-- Dish Reviews: database schema for Supabase (Postgres).
-- Run once in the Supabase SQL editor on a new project.
-- Contents: 1 tables, 2 triggers, 3 privileges, 4 row-level security,
--           5 account deletion, 6 photo storage.

-- ============================================================
-- 1. TABLES
-- ============================================================

-- One row per signed-in user. auth.users is Supabase's own table;
-- profiles holds the public part (the display name).
create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  display_name text not null check (char_length(display_name) between 2 and 30),
  created_at   timestamptz not null default now()
);
-- Display names are unique ignoring upper/lower case.
create unique index profiles_display_name_key on public.profiles (lower(display_name));

-- A MapKit place that has at least one dish. Inserted by the app when
-- the first dish is added. Never updated or deleted by users.
create table public.restaurants (
  id             uuid primary key default gen_random_uuid(),
  apple_place_id text not null unique,          -- MKMapItem.identifier
  name           text not null,
  address        text,
  latitude       double precision not null,
  longitude      double precision not null,
  created_at     timestamptz not null default now()
);

create table public.dishes (
  id            uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete restrict,
  -- NULL means the dish creator deleted their account ("deleted user").
  created_by    uuid default auth.uid() references public.profiles (id) on delete set null,
  name          text not null check (char_length(name) between 1 and 80),
  description   text check (char_length(description) <= 300),
  price         numeric(8, 2) check (price >= 0),
  -- Maintained by the trigger on reviews. The app cannot write these.
  rating_sum    integer not null default 0,
  rating_count  integer not null default 0,
  -- Computed by Postgres from the two columns above. NULL = no reviews yet.
  rating_avg    numeric(3, 2) generated always as (
                  case when rating_count = 0 then null
                       else round(rating_sum::numeric / rating_count, 2) end
                ) stored,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
-- No two dishes with the same name (ignoring case) at one restaurant.
create unique index dishes_restaurant_name_key on public.dishes (restaurant_id, lower(name));

create table public.reviews (
  id         uuid primary key default gen_random_uuid(),
  dish_id    uuid not null references public.dishes (id) on delete cascade,
  user_id    uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  rating     smallint not null check (rating between 1 and 5),
  comment    text check (char_length(comment) <= 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (dish_id, user_id)                     -- one review per user per dish
);
create index reviews_user_id_idx on public.reviews (user_id);

-- At most one photo per dish: dish_id is the primary key.
-- The uploader may be a different user from the dish creator.
create table public.dish_photos (
  dish_id      uuid primary key references public.dishes (id) on delete cascade,
  uploaded_by  uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  storage_path text not null,                   -- path inside the dish-photos bucket
  created_at   timestamptz not null default now()
);

-- ============================================================
-- 2. TRIGGERS
-- ============================================================

-- Rating trigger: keeps dishes.rating_sum / rating_count in step with reviews.
-- SECURITY DEFINER lets it update columns that users themselves cannot write.
create function public.apply_review_to_dish_rating()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    update public.dishes
       set rating_sum = rating_sum + new.rating, rating_count = rating_count + 1
     where id = new.dish_id;
  elsif tg_op = 'UPDATE' then
    update public.dishes
       set rating_sum = rating_sum + new.rating - old.rating
     where id = new.dish_id;
  elsif tg_op = 'DELETE' then
    update public.dishes
       set rating_sum = rating_sum - old.rating, rating_count = rating_count - 1
     where id = old.dish_id;
  end if;
  return null;  -- return value is ignored for AFTER triggers
end;
$$;

create trigger reviews_apply_rating
after insert or delete or update of rating on public.reviews
for each row execute function public.apply_review_to_dish_rating();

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

-- Only fires for user-editable columns, so rating changes don't touch updated_at.
create trigger dishes_set_updated_at
before update of name, description, price on public.dishes
for each row execute function public.set_updated_at();

create trigger reviews_set_updated_at
before update on public.reviews
for each row execute function public.set_updated_at();

-- Creates the profile when someone signs up. The app sends the display
-- name as sign-up metadata: signUp(email:password:data: ["display_name": ...]).
create function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, new.raw_user_meta_data ->> 'display_name');
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.create_profile_for_new_user();

-- ============================================================
-- 3. PRIVILEGES (which columns the app may write)
-- ============================================================
-- "authenticated" is the Postgres role Supabase uses for signed-in users.
-- "anon" (signed-out) gets nothing: sign-in is required.

revoke all on public.profiles, public.restaurants, public.dishes,
              public.reviews, public.dish_photos
  from anon, authenticated;

grant select on public.profiles, public.restaurants, public.dishes,
                public.reviews, public.dish_photos
  to authenticated;

grant update (display_name) on public.profiles to authenticated;

grant insert (apple_place_id, name, address, latitude, longitude)
  on public.restaurants to authenticated;

-- rating_sum / rating_count / created_by are deliberately not listed.
grant insert (restaurant_id, name, description, price) on public.dishes to authenticated;
grant update (name, description, price)                on public.dishes to authenticated;
grant delete                                           on public.dishes to authenticated;

grant insert (dish_id, rating, comment) on public.reviews to authenticated;
grant update (rating, comment)          on public.reviews to authenticated;
grant delete                            on public.reviews to authenticated;

grant insert (dish_id, storage_path) on public.dish_photos to authenticated;
grant update (storage_path)          on public.dish_photos to authenticated;
grant delete                         on public.dish_photos to authenticated;

-- ============================================================
-- 4. ROW-LEVEL SECURITY (which rows the app may touch)
-- ============================================================
-- auth.uid() is the id of the signed-in user making the request.
-- USING filters existing rows; WITH CHECK validates new or changed rows.

alter table public.profiles    enable row level security;
alter table public.restaurants enable row level security;
alter table public.dishes      enable row level security;
alter table public.reviews     enable row level security;
alter table public.dish_photos enable row level security;

-- profiles: everyone reads, you update only your own.
-- (Insert is done by the sign-up trigger; delete by delete_my_account().)
create policy "profiles: signed-in users can read"
  on public.profiles for select to authenticated using (true);
create policy "profiles: update own"
  on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- restaurants: read and insert only. No update or delete policy exists,
-- so those are denied.
create policy "restaurants: signed-in users can read"
  on public.restaurants for select to authenticated using (true);
create policy "restaurants: signed-in users can add"
  on public.restaurants for insert to authenticated with check (true);

-- dishes: everyone reads; only the dish creator edits; the creator may
-- delete only while no OTHER user has reviewed the dish.
create policy "dishes: signed-in users can read"
  on public.dishes for select to authenticated using (true);
create policy "dishes: insert as self"
  on public.dishes for insert to authenticated
  with check (created_by = (select auth.uid()));
create policy "dishes: creator can update"
  on public.dishes for update to authenticated
  using (created_by = (select auth.uid()))
  with check (created_by = (select auth.uid()));
create policy "dishes: creator can delete if no one else reviewed"
  on public.dishes for delete to authenticated
  using (
    created_by = (select auth.uid())
    and not exists (
      select 1 from public.reviews r
       where r.dish_id = dishes.id and r.user_id <> (select auth.uid())
    )
  );

-- reviews: everyone reads; you write only your own.
create policy "reviews: signed-in users can read"
  on public.reviews for select to authenticated using (true);
create policy "reviews: insert as self"
  on public.reviews for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "reviews: update own"
  on public.reviews for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "reviews: delete own"
  on public.reviews for delete to authenticated
  using (user_id = (select auth.uid()));

-- dish_photos: everyone reads; anyone may add the first photo (the primary
-- key rejects a second); only the uploader replaces or removes it.
create policy "dish_photos: signed-in users can read"
  on public.dish_photos for select to authenticated using (true);
create policy "dish_photos: insert as self"
  on public.dish_photos for insert to authenticated
  with check (uploaded_by = (select auth.uid()));
create policy "dish_photos: uploader can update"
  on public.dish_photos for update to authenticated
  using (uploaded_by = (select auth.uid()))
  with check (uploaded_by = (select auth.uid()));
create policy "dish_photos: uploader can delete"
  on public.dish_photos for delete to authenticated
  using (uploaded_by = (select auth.uid()));

-- ============================================================
-- 5. ACCOUNT DELETION
-- ============================================================
-- Called from the app as an RPC: supabase.rpc("delete_my_account").
-- Deletes the caller's dishes that nobody else reviewed, then the auth
-- user. The foreign keys do the rest: profile, reviews, and photos are
-- removed (cascade); remaining dishes keep a NULL creator (set null).
-- Each deleted review fires the rating trigger, so averages stay correct.
create function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'Not signed in';
  end if;

  delete from public.dishes d
   where d.created_by = me
     and not exists (
       select 1 from public.reviews r
        where r.dish_id = d.id and r.user_id <> me
     );

  delete from auth.users where id = me;
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant  execute on function public.delete_my_account() to authenticated;

-- ============================================================
-- 6. PHOTO STORAGE
-- ============================================================
-- Image files live in a Storage bucket; dish_photos.storage_path points at
-- them. Files are uploaded to "<user id>/<dish id>.jpg", so the first
-- folder name identifies the owner.
insert into storage.buckets (id, name, public)
values ('dish-photos', 'dish-photos', false)
on conflict (id) do nothing;

create policy "dish photos: signed-in users can view"
  on storage.objects for select to authenticated
  using (bucket_id = 'dish-photos');
create policy "dish photos: upload into own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'dish-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "dish photos: replace own files"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'dish-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "dish photos: delete own files"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'dish-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
