
-- Add 35 realistic players for Thndr publisher
INSERT INTO public.players (player_id, publisher_id, email, country_code, state_code, kyc_status, allowed_to_wager, total_wagers, total_deposits, total_withdrawals, lifetime_value, first_wager_at, last_active_at, created_at)
VALUES
  ('PLR-00001', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'marcus.chen@gmail.com', 'US', 'CA', 'approved', true, 847, 250000, 180000, 70000, NOW() - INTERVAL '8 months', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '9 months'),
  ('PLR-00002', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'sarah.williams@yahoo.com', 'US', 'TX', 'approved', true, 623, 180000, 145000, 35000, NOW() - INTERVAL '7 months', NOW() - INTERVAL '1 day', NOW() - INTERVAL '8 months'),
  ('PLR-00003', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'david.kumar@outlook.com', 'US', 'NY', 'approved', true, 512, 150000, 120000, 30000, NOW() - INTERVAL '6 months', NOW() - INTERVAL '5 hours', NOW() - INTERVAL '7 months'),
  ('PLR-00004', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'jennifer.rodriguez@gmail.com', 'US', 'FL', 'approved', true, 489, 120000, 95000, 25000, NOW() - INTERVAL '8 months', NOW() - INTERVAL '3 hours', NOW() - INTERVAL '9 months'),
  ('PLR-00005', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'michael.thompson@icloud.com', 'US', 'WA', 'approved', true, 401, 100000, 78000, 22000, NOW() - INTERVAL '5 months', NOW() - INTERVAL '12 hours', NOW() - INTERVAL '6 months'),
  ('PLR-00006', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'emily.davis@gmail.com', 'US', 'IL', 'approved', true, 234, 45000, 38000, 7000, NOW() - INTERVAL '6 months', NOW() - INTERVAL '1 day', NOW() - INTERVAL '7 months'),
  ('PLR-00007', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'james.wilson@yahoo.com', 'US', 'PA', 'approved', true, 198, 38000, 32000, 6000, NOW() - INTERVAL '5 months', NOW() - INTERVAL '2 days', NOW() - INTERVAL '6 months'),
  ('PLR-00008', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'amanda.garcia@gmail.com', 'US', 'AZ', 'approved', true, 187, 35000, 29000, 6000, NOW() - INTERVAL '4 months', NOW() - INTERVAL '6 hours', NOW() - INTERVAL '5 months'),
  ('PLR-00009', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'christopher.lee@outlook.com', 'US', 'CO', 'approved', true, 156, 28000, 24000, 4000, NOW() - INTERVAL '7 months', NOW() - INTERVAL '3 days', NOW() - INTERVAL '8 months'),
  ('PLR-00010', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'jessica.martinez@gmail.com', 'US', 'GA', 'approved', true, 143, 25000, 21000, 4000, NOW() - INTERVAL '3 months', NOW() - INTERVAL '8 hours', NOW() - INTERVAL '4 months'),
  ('PLR-00011', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'ryan.anderson@gmail.com', 'US', 'NC', 'approved', true, 98, 18000, 15000, 3000, NOW() - INTERVAL '5 months', NOW() - INTERVAL '2 days', NOW() - INTERVAL '6 months'),
  ('PLR-00012', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'ashley.taylor@yahoo.com', 'US', 'MI', 'approved', true, 87, 15000, 13000, 2000, NOW() - INTERVAL '4 months', NOW() - INTERVAL '1 day', NOW() - INTERVAL '5 months'),
  ('PLR-00013', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'matthew.brown@icloud.com', 'US', 'OH', 'approved', true, 76, 12000, 10500, 1500, NOW() - INTERVAL '6 months', NOW() - INTERVAL '4 days', NOW() - INTERVAL '7 months'),
  ('PLR-00014', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'brittany.jackson@gmail.com', 'US', 'VA', 'approved', true, 65, 10000, 8800, 1200, NOW() - INTERVAL '3 months', NOW() - INTERVAL '5 hours', NOW() - INTERVAL '4 months'),
  ('PLR-00015', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'daniel.white@outlook.com', 'US', 'NJ', 'approved', true, 54, 8500, 7500, 1000, NOW() - INTERVAL '2 months', NOW() - INTERVAL '18 hours', NOW() - INTERVAL '3 months'),
  ('PLR-00016', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'nicole.harris@gmail.com', 'US', 'TN', 'approved', true, 34, 5000, 4500, 500, NOW() - INTERVAL '4 months', NOW() - INTERVAL '3 days', NOW() - INTERVAL '5 months'),
  ('PLR-00017', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'kevin.clark@yahoo.com', 'US', 'MO', 'approved', true, 28, 4200, 3800, 400, NOW() - INTERVAL '2 months', NOW() - INTERVAL '1 week', NOW() - INTERVAL '3 months'),
  ('PLR-00018', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'stephanie.lewis@gmail.com', 'US', 'MD', 'approved', true, 23, 3500, 3200, 300, NOW() - INTERVAL '1 month', NOW() - INTERVAL '2 days', NOW() - INTERVAL '2 months'),
  ('PLR-00019', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'brandon.robinson@icloud.com', 'US', 'WI', 'approved', true, 18, 2800, 2600, 200, NOW() - INTERVAL '3 months', NOW() - INTERVAL '5 days', NOW() - INTERVAL '4 months'),
  ('PLR-00020', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'megan.walker@outlook.com', 'US', 'MN', 'approved', true, 15, 2200, 2000, 200, NOW() - INTERVAL '2 months', NOW() - INTERVAL '4 days', NOW() - INTERVAL '3 months'),
  ('PLR-00021', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'tyler.hall@gmail.com', 'US', 'SC', 'approved', true, 8, 1500, 1200, 300, NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '1 day', NOW() - INTERVAL '3 weeks'),
  ('PLR-00022', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'rachel.allen@yahoo.com', 'US', 'KY', 'approved', true, 5, 1000, 900, 100, NOW() - INTERVAL '1 week', NOW() - INTERVAL '12 hours', NOW() - INTERVAL '2 weeks'),
  ('PLR-00023', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'justin.young@gmail.com', 'US', 'OR', 'approved', true, 3, 500, 500, 0, NOW() - INTERVAL '3 days', NOW() - INTERVAL '6 hours', NOW() - INTERVAL '1 week'),
  ('PLR-00024', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'kayla.king@icloud.com', 'US', 'NV', 'pending', true, 2, 300, 300, 0, NOW() - INTERVAL '2 days', NOW() - INTERVAL '4 hours', NOW() - INTERVAL '5 days'),
  ('PLR-00025', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'andrew.wright@outlook.com', 'US', 'UT', 'pending', true, 1, 200, 200, 0, NOW() - INTERVAL '1 day', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '3 days'),
  ('PLR-00026', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'samantha.lopez@gmail.com', 'US', 'NM', 'rejected', false, 45, 8000, 7200, 800, NOW() - INTERVAL '4 months', NOW() - INTERVAL '1 month', NOW() - INTERVAL '5 months'),
  ('PLR-00027', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'joshua.hill@yahoo.com', 'US', 'OK', 'under_review', true, 67, 12000, 10000, 2000, NOW() - INTERVAL '3 months', NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '4 months'),
  ('PLR-00028', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'lauren.scott@gmail.com', 'US', 'CT', 'pending', true, 38, 6500, 5800, 700, NOW() - INTERVAL '2 months', NOW() - INTERVAL '1 week', NOW() - INTERVAL '3 months'),
  ('PLR-00029', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'pierre.dubois@orange.fr', 'FR', NULL, 'approved', false, 0, 0, 0, 0, NULL, NOW() - INTERVAL '1 month', NOW() - INTERVAL '2 months'),
  ('PLR-00030', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'hans.mueller@web.de', 'DE', NULL, 'approved', false, 0, 0, 0, 0, NULL, NOW() - INTERVAL '3 weeks', NOW() - INTERVAL '1 month'),
  ('PLR-00031', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'anthony.green@gmail.com', 'US', 'IN', 'approved', true, 112, 20000, 17000, 3000, NOW() - INTERVAL '5 months', NOW() - INTERVAL '1 day', NOW() - INTERVAL '6 months'),
  ('PLR-00032', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'victoria.adams@yahoo.com', 'US', 'MA', 'approved', true, 89, 16000, 14000, 2000, NOW() - INTERVAL '4 months', NOW() - INTERVAL '3 days', NOW() - INTERVAL '5 months'),
  ('PLR-00033', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'steven.nelson@outlook.com', 'US', 'LA', 'approved', true, 76, 13500, 12000, 1500, NOW() - INTERVAL '6 months', NOW() - INTERVAL '2 days', NOW() - INTERVAL '7 months'),
  ('PLR-00034', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'elizabeth.carter@gmail.com', 'US', 'AL', 'approved', true, 64, 11000, 9800, 1200, NOW() - INTERVAL '3 months', NOW() - INTERVAL '5 hours', NOW() - INTERVAL '4 months'),
  ('PLR-00035', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'jason.mitchell@icloud.com', 'US', 'IA', 'approved', true, 52, 9000, 8000, 1000, NOW() - INTERVAL '4 months', NOW() - INTERVAL '1 day', NOW() - INTERVAL '5 months')
ON CONFLICT (player_id) DO UPDATE SET
  email = EXCLUDED.email,
  total_wagers = EXCLUDED.total_wagers,
  total_deposits = EXCLUDED.total_deposits,
  lifetime_value = EXCLUDED.lifetime_value;

-- Fix game_stats_daily to use correct game_id 'tetro-tiles'
UPDATE public.game_stats_daily SET game_id = 'tetro-tiles' WHERE game_id = 'tetro-tiles-001';

-- Add 9 months of game_stats_daily with correct game_id
INSERT INTO public.game_stats_daily (game_id, publisher_id, stat_date, match_type, total_wagers, unique_players, total_revenue, avg_wager_size)
SELECT 
  'tetro-tiles',
  'a1b2c3d4-e5f6-7890-abcd-ef1234567890'::uuid,
  (CURRENT_DATE - (n || ' days')::interval)::date,
  CASE WHEN n % 3 = 0 THEN '1v1' WHEN n % 3 = 1 THEN 'tournament' ELSE 'free' END,
  CASE WHEN EXTRACT(DOW FROM CURRENT_DATE - (n || ' days')::interval) IN (0, 6) THEN FLOOR(random() * 3000 + 2500)::int ELSE FLOOR(random() * 2000 + 1500)::int END,
  CASE WHEN EXTRACT(DOW FROM CURRENT_DATE - (n || ' days')::interval) IN (0, 6) THEN FLOOR(random() * 15000 + 8000)::int ELSE FLOOR(random() * 10000 + 5000)::int END,
  FLOOR(random() * 40000 + 15000)::int,
  FLOOR(random() * 800 + 200)::int
FROM generate_series(8, 270) AS n
ON CONFLICT DO NOTHING;

-- Add 500 matches across 9 months with correct game_id 'tetro-tiles'
INSERT INTO public.matches (match_id, game_id, publisher_id, match_type, status, entry_tokens, pot_tokens, winner_player_id, loser_player_id, created_at, settled_at, auto_resolution_failed, manual_resolution_reason)
SELECT
  'MATCH-' || LPAD(n::text, 6, '0'),
  'tetro-tiles',
  'a1b2c3d4-e5f6-7890-abcd-ef1234567890'::uuid,
  CASE WHEN n % 5 = 0 THEN 'tournament' WHEN n % 5 = 1 THEN 'free' ELSE '1v1' END,
  CASE 
    WHEN n % 50 = 0 THEN 'disputed'::match_status
    WHEN n % 80 = 0 THEN 'cancelled'::match_status
    WHEN n % 100 = 0 THEN 'manually_resolved'::match_status
    WHEN n <= 480 THEN 'completed'::match_status
    ELSE 'pending'::match_status
  END,
  (ARRAY[100, 200, 300, 500, 750, 1000, 1200, 1500])[1 + (n % 8)],
  (ARRAY[100, 200, 300, 500, 750, 1000, 1200, 1500])[1 + (n % 8)] * 2 - (ARRAY[100, 200, 300, 500, 750, 1000, 1200, 1500])[1 + (n % 8)] * 15 / 100,
  'PLR-' || LPAD(((n % 35) + 1)::text, 5, '0'),
  'PLR-' || LPAD((((n + 17) % 35) + 1)::text, 5, '0'),
  NOW() - ((n * 0.66)::int || ' days')::interval - ((n * 37 % 1440) || ' minutes')::interval,
  CASE WHEN n % 50 = 0 OR n % 80 = 0 OR n > 480 THEN NULL ELSE NOW() - ((n * 0.66)::int || ' days')::interval END,
  CASE WHEN n % 50 = 0 THEN true ELSE false END,
  CASE WHEN n % 100 = 0 THEN 'Score discrepancy resolved by admin review' ELSE NULL END
FROM generate_series(11, 510) AS n
ON CONFLICT (match_id) DO NOTHING;

-- Add high-stakes and disputed matches
INSERT INTO public.matches (match_id, game_id, publisher_id, match_type, status, entry_tokens, pot_tokens, winner_player_id, loser_player_id, created_at, settled_at)
VALUES
  ('MATCH-HIGH-001', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', '1v1', 'completed', 1500, 2550, 'PLR-00001', 'PLR-00002', NOW() - INTERVAL '1 day', NOW() - INTERVAL '23 hours'),
  ('MATCH-HIGH-002', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', '1v1', 'completed', 1500, 2550, 'PLR-00003', 'PLR-00001', NOW() - INTERVAL '2 days', NOW() - INTERVAL '47 hours'),
  ('MATCH-HIGH-003', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', '1v1', 'completed', 1200, 2040, 'PLR-00002', 'PLR-00004', NOW() - INTERVAL '3 days', NOW() - INTERVAL '71 hours'),
  ('MATCH-HIGH-004', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'tournament', 'completed', 1000, 8500, 'PLR-00001', 'PLR-00005', NOW() - INTERVAL '5 days', NOW() - INTERVAL '119 hours'),
  ('MATCH-HIGH-005', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', '1v1', 'in_progress', 1500, 2550, 'PLR-00003', 'PLR-00006', NOW() - INTERVAL '30 minutes', NULL),
  ('MATCH-DISPUTE-001', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', '1v1', 'disputed', 1000, 1700, 'PLR-00007', 'PLR-00008', NOW() - INTERVAL '4 hours', NULL),
  ('MATCH-DISPUTE-002', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', '1v1', 'disputed', 750, 1275, 'PLR-00009', 'PLR-00010', NOW() - INTERVAL '8 hours', NULL)
ON CONFLICT (match_id) DO NOTHING;
