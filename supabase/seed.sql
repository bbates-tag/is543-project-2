-- What's Good? seed data.
--
-- *** SAMPLE DATA ***
-- These 20 restaurants are made up for the class demo. The names are
-- fictional; the coordinates are spread around Provo / Orem, UT (near BYU)
-- so that "sorted by distance" has something real to sort. They are not
-- real businesses and the menus below are invented.
--
-- Fixed UUIDs make the file safe to re-run (on conflict do nothing).
-- Sample dishes have created_by = NULL: nobody owns them, so nobody can
-- edit or delete them, but anyone can review them.

insert into public.restaurants (id, name, address, cuisine, price_level, latitude, longitude) values
  ('00000000-0000-4000-a000-000000000001', 'Cougar Corner Tacos',   '1230 N University Ave, Provo, UT',   'Mexican',       1, 40.2475, -111.6580),
  ('00000000-0000-4000-a000-000000000002', 'Y Mountain Ramen',      '445 E 800 N, Provo, UT',             'Ramen',         2, 40.2445, -111.6490),
  ('00000000-0000-4000-a000-000000000003', 'Timp Stone Pizza',      '880 E 300 S, Provo, UT',             'Pizza',         2, 40.2290, -111.6440),
  ('00000000-0000-4000-a000-000000000004', 'Saffron Canyon',        '2210 N Canyon Rd, Provo, UT',        'Indian',        2, 40.2650, -111.6460),
  ('00000000-0000-4000-a000-000000000005', 'Center Street Grind',   '17 W Center St, Provo, UT',          'Café & Brunch', 1, 40.2338, -111.6590),
  ('00000000-0000-4000-a000-000000000006', 'Utah Lake Fish House',  '4400 W Center St, Provo, UT',        'Seafood',       3, 40.2340, -111.7330),
  ('00000000-0000-4000-a000-000000000007', 'Riverside Pho',         '1450 N 200 W, Provo, UT',            'Vietnamese',    1, 40.2530, -111.6640),
  ('00000000-0000-4000-a000-000000000008', 'Brick Oven Burger Co.', '150 E 800 N, Provo, UT',             'Burgers',       2, 40.2440, -111.6550),
  ('00000000-0000-4000-a000-000000000009', 'Seoul Bowl',            '540 N 900 E, Provo, UT',             'Korean',        2, 40.2410, -111.6430),
  ('00000000-0000-4000-a000-000000000010', 'Wasatch Smokehouse',    '1200 S University Ave, Provo, UT',   'BBQ',           2, 40.2160, -111.6580),
  ('00000000-0000-4000-a000-000000000011', 'Little Napoli',         '290 N 100 W, Provo, UT',             'Italian',       3, 40.2380, -111.6620),
  ('00000000-0000-4000-a000-000000000012', 'Bangkok Garden',        '60 N 400 W, Provo, UT',              'Thai',          2, 40.2350, -111.6680),
  ('00000000-0000-4000-a000-000000000013', 'Sakura Sushi Bar',      '1600 N Freedom Blvd, Provo, UT',     'Sushi',         3, 40.2560, -111.6600),
  ('00000000-0000-4000-a000-000000000014', 'Golden Wok',            '820 N State St, Orem, UT',           'Chinese',       1, 40.3080, -111.6960),
  ('00000000-0000-4000-a000-000000000015', 'Mediterranean Breeze',  '355 E University Pkwy, Orem, UT',    'Mediterranean', 2, 40.2770, -111.6870),
  ('00000000-0000-4000-a000-000000000016', 'Scoop & Crumb',         '1280 S State St, Orem, UT',          'Dessert',       1, 40.2760, -111.6950),
  ('00000000-0000-4000-a000-000000000017', 'Rocky Mountain Diner',  '2250 N University Pkwy, Provo, UT',  'American',      2, 40.2690, -111.6620),
  ('00000000-0000-4000-a000-000000000018', 'Andes Grill',           '700 E 400 N, Orem, UT',              'Peruvian',      2, 40.3050, -111.6830),
  ('00000000-0000-4000-a000-000000000019', 'Spice Route Kitchen',   '1500 N Canyon Rd, Provo, UT',        'Middle Eastern',2, 40.2580, -111.6480),
  ('00000000-0000-4000-a000-000000000020', 'Provo Canyon Waffles',  '4500 N Edgewood Dr, Provo, UT',      'Breakfast',     1, 40.2990, -111.6580)
on conflict (id) do nothing;

-- A few sample dishes so the lists aren't empty on first launch.
insert into public.dishes (id, restaurant_id, created_by, name, description, price) values
  ('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-000000000001', null, 'Birria Tacos',       'Three slow-braised beef tacos with consommé for dipping.', 11.50),
  ('00000000-0000-4000-b000-000000000002', '00000000-0000-4000-a000-000000000001', null, 'Elote',              'Grilled street corn, cotija, chile-lime crema.',           4.50),
  ('00000000-0000-4000-b000-000000000003', '00000000-0000-4000-a000-000000000002', null, 'Tonkotsu Ramen',     '18-hour pork broth, chashu, soft egg.',                     14.00),
  ('00000000-0000-4000-b000-000000000004', '00000000-0000-4000-a000-000000000002', null, 'Pork Gyoza',         'Six pan-fried dumplings.',                                  7.00),
  ('00000000-0000-4000-b000-000000000005', '00000000-0000-4000-a000-000000000003', null, 'Margherita',         'San Marzano tomato, fresh mozzarella, basil.',              13.00),
  ('00000000-0000-4000-b000-000000000006', '00000000-0000-4000-a000-000000000003', null, 'Hot Honey Pepperoni','Cup pepperoni with a chili honey drizzle.',                  16.00),
  ('00000000-0000-4000-b000-000000000007', '00000000-0000-4000-a000-000000000004', null, 'Butter Chicken',     'Tandoori chicken in tomato-cream sauce.',                   15.00),
  ('00000000-0000-4000-b000-000000000008', '00000000-0000-4000-a000-000000000005', null, 'Lemon Ricotta Pancakes', 'Blueberry compote, maple butter.',                     11.00),
  ('00000000-0000-4000-b000-000000000009', '00000000-0000-4000-a000-000000000008', null, 'Smash Burger',       'Two thin patties, American cheese, house sauce.',           10.50),
  ('00000000-0000-4000-b000-000000000010', '00000000-0000-4000-a000-000000000009', null, 'Bibimbap',           'Rice, vegetables, gochujang, fried egg.',                   12.00)
on conflict (id) do nothing;
