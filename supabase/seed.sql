insert into listings (barcode, title, venue_name, category, start_price, min_price, drop_step, drop_every_minutes, quantity, created_at, pickup_until, latitude, longitude) values
  (null, 'Croissant box ×6', 'Paul Bakery', 'bakery', 3000, 900, 300, 30, 3, now() - interval '2 hours', now() + interval '3 hours', 43.2389, 76.9457),
  (null, 'Sourdough loaf', 'Navat Bakery', 'bakery', 1800, 600, 200, 30, 5, now() - interval '1 hour', now() + interval '4 hours', 43.2412, 76.9390),
  (null, 'Chicken plov', 'Navat', 'meals', 2400, 750, 250, 30, 5, now() - interval '90 minutes', now() + interval '2 hours', 43.2365, 76.9512),
  (null, 'Greek salad trio', 'Salatbar', 'meals', 2600, 1000, 300, 30, 2, now() - interval '30 minutes', now() + interval '5 hours', 43.2450, 76.9301),
  (null, 'Lagman with beef', 'Kaganat', 'meals', 2200, 800, 200, 30, 4, now() - interval '3 hours', now() + interval '1 hour', 43.2333, 76.9567),
  ('3017620422003', 'Nutella 400 g', 'Magnum', 'grocery', 2900, 1500, 200, 60, 6, now() - interval '4 hours', now() + interval '6 hours', 43.2298, 76.9421),
  ('5449000000996', 'Coca-Cola 330 ml ×4', 'Small', 'grocery', 1600, 700, 100, 30, 8, now() - interval '2 hours', now() + interval '6 hours', 43.2480, 76.9480),
  ('3274080005003', 'Evian water 1.5 L ×2', 'Magnum', 'grocery', 900, 400, 100, 60, 10, now() - interval '5 hours', now() + interval '8 hours', 43.2301, 76.9418);
