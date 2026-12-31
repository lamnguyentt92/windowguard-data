-- Insert game_stats_daily for recent days
INSERT INTO public.game_stats_daily (game_id, publisher_id, stat_date, total_wagers, unique_players, total_revenue, avg_wager_size, match_type)
VALUES 
  ('tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE, 52340, 8234, 157020, 300, 'head_to_head'),
  ('tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 1, 48920, 7892, 146760, 295, 'head_to_head'),
  ('tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 2, 55120, 8456, 165360, 310, 'head_to_head'),
  ('tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 3, 47800, 7654, 143400, 288, 'head_to_head'),
  ('tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 4, 61230, 8912, 183690, 320, 'head_to_head'),
  ('tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 5, 58450, 8567, 175350, 305, 'head_to_head'),
  ('tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 6, 54320, 8123, 162960, 298, 'head_to_head');

-- Insert sample matches
INSERT INTO public.matches (match_id, game_id, publisher_id, match_type, entry_tokens, pot_tokens, status, winner_player_id, loser_player_id, created_at, settled_at)
VALUES 
  ('MATCH-TT-000001', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 500, 950, 'completed', 'PLR-00012', 'PLR-00045', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '1 hour'),
  ('MATCH-TT-000002', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 1000, 1900, 'completed', 'PLR-00023', 'PLR-00078', NOW() - INTERVAL '5 hours', NOW() - INTERVAL '4 hours'),
  ('MATCH-TT-000003', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'tournament', 500, 4750, 'completed', 'PLR-00089', 'PLR-00034', NOW() - INTERVAL '8 hours', NOW() - INTERVAL '6 hours'),
  ('MATCH-TT-000004', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 2000, 3800, 'in_progress', NULL, NULL, NOW() - INTERVAL '30 minutes', NULL),
  ('MATCH-TT-000005', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 500, 950, 'pending', NULL, NULL, NOW() - INTERVAL '10 minutes', NULL),
  ('MATCH-TT-000006', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 1000, 1900, 'disputed', 'PLR-00056', 'PLR-00091', NOW() - INTERVAL '1 day', NOW() - INTERVAL '23 hours'),
  ('MATCH-TT-000007', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 500, 950, 'completed', 'PLR-00067', 'PLR-00103', NOW() - INTERVAL '1 day', NOW() - INTERVAL '22 hours'),
  ('MATCH-TT-000008', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'tournament', 1000, 9500, 'completed', 'PLR-00021', 'PLR-00088', NOW() - INTERVAL '2 days', NOW() - INTERVAL '1 day'),
  ('MATCH-TT-000009', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 500, 950, 'completed', 'PLR-00045', 'PLR-00012', NOW() - INTERVAL '2 days', NOW() - INTERVAL '2 days'),
  ('MATCH-TT-000010', 'tetro-tiles', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 2000, 3800, 'completed', 'PLR-00078', 'PLR-00023', NOW() - INTERVAL '3 days', NOW() - INTERVAL '3 days');

-- Insert sample players for Thndr
INSERT INTO public.players (player_id, publisher_id, email, country_code, state_code, kyc_status, total_wagers, total_deposits, total_withdrawals, lifetime_value, first_wager_at, last_active_at)
VALUES 
  ('PLR-00012', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player12@example.com', 'US', 'TX', 'approved', 45, 5000, 2500, 2500, NOW() - INTERVAL '60 days', NOW() - INTERVAL '1 hour'),
  ('PLR-00023', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player23@example.com', 'US', 'CA', 'approved', 89, 12000, 8500, 3500, NOW() - INTERVAL '90 days', NOW() - INTERVAL '5 hours'),
  ('PLR-00034', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player34@example.com', 'US', 'NY', 'approved', 23, 3000, 1500, 1500, NOW() - INTERVAL '30 days', NOW() - INTERVAL '8 hours'),
  ('PLR-00045', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player45@example.com', 'US', 'FL', 'pending', 12, 1500, 500, 1000, NOW() - INTERVAL '14 days', NOW() - INTERVAL '2 hours'),
  ('PLR-00056', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player56@example.com', 'CA', 'ON', 'approved', 156, 25000, 18000, 7000, NOW() - INTERVAL '180 days', NOW() - INTERVAL '1 day'),
  ('PLR-00067', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player67@example.com', 'US', 'WA', 'approved', 67, 8500, 5500, 3000, NOW() - INTERVAL '45 days', NOW() - INTERVAL '1 day'),
  ('PLR-00078', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player78@example.com', 'US', 'AZ', 'approved', 234, 35000, 28000, 7000, NOW() - INTERVAL '365 days', NOW() - INTERVAL '5 hours'),
  ('PLR-00089', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player89@example.com', 'US', 'CO', 'approved', 78, 9500, 6000, 3500, NOW() - INTERVAL '75 days', NOW() - INTERVAL '8 hours'),
  ('PLR-00091', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player91@example.com', 'US', 'NV', 'rejected', 5, 500, 0, 500, NOW() - INTERVAL '7 days', NOW() - INTERVAL '1 day'),
  ('PLR-00103', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player103@example.com', 'US', 'TX', 'approved', 34, 4200, 2800, 1400, NOW() - INTERVAL '25 days', NOW() - INTERVAL '1 day'),
  ('PLR-00021', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player21@example.com', 'US', 'GA', 'approved', 189, 22000, 15000, 7000, NOW() - INTERVAL '200 days', NOW() - INTERVAL '2 days'),
  ('PLR-00088', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'player88@example.com', 'US', 'IL', 'approved', 56, 7000, 4500, 2500, NOW() - INTERVAL '50 days', NOW() - INTERVAL '2 days');