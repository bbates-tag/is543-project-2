-- What's Good? seed data.
--
-- Intentionally empty. Restaurants come live from Apple Maps (MapKit) in the
-- app, and a restaurant row is created the first time someone adds a dish to
-- it (see migrations/20261202000000_mapkit_restaurants.sql). Dishes and
-- reviews are created by users.
--
-- Earlier versions seeded 20 made-up sample restaurants around Provo; that
-- migration removes them.
select 1;
