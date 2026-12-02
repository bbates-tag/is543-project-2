-- What's Good?: restaurants come from Apple Maps (MapKit).
--
-- The app searches Apple Maps for real restaurants near the user. A
-- restaurant row is saved here only when someone adds its first dish, keyed
-- by the Apple Maps place identifier (MKMapItem.identifier), so every dish
-- and review stays attached to the same real place.
--
-- This replaces the made-up sample restaurants from the first migration's
-- seed data. Deleting them also deletes their sample dishes and any reviews
-- on those dishes (on delete cascade).

delete from public.restaurants
 where id::text like '00000000-0000-4000-a000-%';

-- Apple Maps place identifier. Unique: one row per real place.
alter table public.restaurants add column apple_place_id text;
update public.restaurants
   set apple_place_id = 'legacy:' || id::text
 where apple_place_id is null;               -- safety net; none expected
alter table public.restaurants alter column apple_place_id set not null;
alter table public.restaurants
  add constraint restaurants_apple_place_id_key unique (apple_place_id);

-- Apple Maps has no cuisine or price level, so these become optional.
alter table public.restaurants alter column cuisine set default '';
alter table public.restaurants alter column address set default '';
alter table public.restaurants alter column price_level drop not null;
alter table public.restaurants alter column price_level drop default;

-- Signed-in users may save a place (only these columns). There is still no
-- update or delete policy, so saved restaurants can't be changed or removed.
grant insert (apple_place_id, name, address, cuisine, latitude, longitude)
  on public.restaurants to authenticated;

create policy "restaurants: signed-in users can add"
  on public.restaurants for insert to authenticated
  with check (char_length(btrim(name)) between 1 and 200);
