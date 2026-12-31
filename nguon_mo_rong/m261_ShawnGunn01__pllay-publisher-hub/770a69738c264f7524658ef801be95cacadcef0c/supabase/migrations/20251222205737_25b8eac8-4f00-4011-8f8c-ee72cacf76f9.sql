-- Add players for Stack Attack game (using valid kyc_status values)
INSERT INTO public.players (player_id, publisher_id, email, country_code, state_code, kyc_status, allowed_to_wager, total_wagers, total_deposits, total_withdrawals, lifetime_value, first_wager_at, last_active_at, created_at)
VALUES
  ('PLR-SA-001', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'mike.chen@email.com', 'US', 'TX', 'approved', true, 892, 45000, 32000, 13000, NOW() - INTERVAL '6 months', NOW() - INTERVAL '1 hour', NOW() - INTERVAL '7 months'),
  ('PLR-SA-002', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'sarah.kim@email.com', 'US', 'CA', 'approved', true, 654, 38000, 28000, 10000, NOW() - INTERVAL '5 months', NOW() - INTERVAL '3 hours', NOW() - INTERVAL '6 months'),
  ('PLR-SA-003', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'james.wilson@email.com', 'US', 'NY', 'approved', true, 523, 32000, 24000, 8000, NOW() - INTERVAL '4 months', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '5 months'),
  ('PLR-SA-004', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'emma.davis@email.com', 'US', 'FL', 'pending', true, 312, 18000, 12000, 6000, NOW() - INTERVAL '3 months', NOW() - INTERVAL '5 hours', NOW() - INTERVAL '4 months'),
  ('PLR-SA-005', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'alex.martinez@email.com', 'US', 'WA', 'approved', true, 445, 25000, 18000, 7000, NOW() - INTERVAL '5 months', NOW() - INTERVAL '30 minutes', NOW() - INTERVAL '6 months'),
  ('PLR-SA-006', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'lisa.johnson@email.com', 'US', 'CO', 'approved', true, 278, 15000, 10000, 5000, NOW() - INTERVAL '2 months', NOW() - INTERVAL '1 day', NOW() - INTERVAL '3 months'),
  ('PLR-SA-007', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'ryan.brown@email.com', 'US', 'AZ', 'not_started', true, 156, 8000, 5000, 3000, NOW() - INTERVAL '1 month', NOW() - INTERVAL '2 days', NOW() - INTERVAL '2 months'),
  ('PLR-SA-008', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'nicole.taylor@email.com', 'US', 'GA', 'approved', true, 389, 22000, 16000, 6000, NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 hours', NOW() - INTERVAL '5 months'),
  ('PLR-SA-009', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'david.lee@email.com', 'US', 'NV', 'approved', true, 567, 35000, 26000, 9000, NOW() - INTERVAL '5 months', NOW() - INTERVAL '45 minutes', NOW() - INTERVAL '6 months'),
  ('PLR-SA-010', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'jennifer.white@email.com', 'US', 'OR', 'rejected', false, 45, 3000, 2800, 200, NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '1 week', NOW() - INTERVAL '1 month')
ON CONFLICT (player_id) DO NOTHING;

-- Add matches for Stack Attack game
INSERT INTO public.matches (match_id, game_id, publisher_id, match_type, status, entry_tokens, pot_tokens, winner_player_id, loser_player_id, created_at, settled_at)
VALUES
  ('SA-M-001', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'completed', 500, 950, 'PLR-SA-001', 'PLR-SA-002', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '1 hour 45 minutes'),
  ('SA-M-002', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'completed', 1000, 1900, 'PLR-SA-003', 'PLR-SA-004', NOW() - INTERVAL '3 hours', NOW() - INTERVAL '2 hours 30 minutes'),
  ('SA-M-003', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'tournament', 'completed', 250, 2250, 'PLR-SA-005', 'PLR-SA-006', NOW() - INTERVAL '5 hours', NOW() - INTERVAL '4 hours'),
  ('SA-M-004', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'completed', 2000, 3800, 'PLR-SA-009', 'PLR-SA-008', NOW() - INTERVAL '6 hours', NOW() - INTERVAL '5 hours 40 minutes'),
  ('SA-M-005', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'completed', 750, 1425, 'PLR-SA-001', 'PLR-SA-005', NOW() - INTERVAL '1 day', NOW() - INTERVAL '23 hours'),
  ('SA-M-006', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'tournament', 'completed', 500, 4500, 'PLR-SA-002', 'PLR-SA-003', NOW() - INTERVAL '1 day 2 hours', NOW() - INTERVAL '1 day'),
  ('SA-M-007', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'completed', 1500, 2850, 'PLR-SA-008', 'PLR-SA-001', NOW() - INTERVAL '2 days', NOW() - INTERVAL '1 day 23 hours'),
  ('SA-M-008', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'in_progress', 1000, 2000, NULL, NULL, NOW() - INTERVAL '15 minutes', NULL),
  ('SA-M-009', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'tournament', 'in_progress', 300, 2700, NULL, NULL, NOW() - INTERVAL '30 minutes', NULL),
  ('SA-M-010', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'pending', 500, 1000, NULL, NULL, NOW() - INTERVAL '5 minutes', NULL),
  ('SA-M-011', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'disputed', 2500, 4750, NULL, NULL, NOW() - INTERVAL '4 hours', NULL),
  ('SA-M-012', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'completed', 800, 1520, 'PLR-SA-006', 'PLR-SA-007', NOW() - INTERVAL '3 days', NOW() - INTERVAL '2 days 23 hours'),
  ('SA-M-013', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'completed', 1200, 2280, 'PLR-SA-009', 'PLR-SA-002', NOW() - INTERVAL '4 days', NOW() - INTERVAL '3 days 22 hours'),
  ('SA-M-014', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'tournament', 'completed', 400, 3600, 'PLR-SA-001', 'PLR-SA-009', NOW() - INTERVAL '5 days', NOW() - INTERVAL '4 days 20 hours'),
  ('SA-M-015', 'stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', 'head_to_head', 'completed', 600, 1140, 'PLR-SA-005', 'PLR-SA-008', NOW() - INTERVAL '1 week', NOW() - INTERVAL '6 days 22 hours')
ON CONFLICT (match_id) DO NOTHING;

-- Add player wallets for Stack Attack players
INSERT INTO public.player_wallets (player_id, balance_tokens, pending_withdrawal_tokens, lifetime_deposits, lifetime_withdrawals, lifetime_wagered, lifetime_winnings)
VALUES
  ('PLR-SA-001', 8500, 5000, 45000, 32000, 42000, 32500),
  ('PLR-SA-002', 6200, 3000, 38000, 28000, 35000, 28200),
  ('PLR-SA-003', 4800, 0, 32000, 24000, 28000, 22800),
  ('PLR-SA-004', 3100, 2000, 18000, 12000, 15000, 10100),
  ('PLR-SA-005', 5500, 0, 25000, 18000, 22000, 18500),
  ('PLR-SA-006', 3200, 1500, 15000, 10000, 12000, 9700),
  ('PLR-SA-007', 1800, 0, 8000, 5000, 6500, 4300),
  ('PLR-SA-008', 4100, 0, 22000, 16000, 19000, 15100),
  ('PLR-SA-009', 7200, 4000, 35000, 26000, 32000, 26200),
  ('PLR-SA-010', 200, 0, 3000, 2800, 2500, 500)
ON CONFLICT (player_id) DO NOTHING;

-- Add transactions for Stack Attack players
INSERT INTO public.transactions (player_id, transaction_type, amount_tokens, status, description, created_at, completed_at)
VALUES
  ('PLR-SA-001', 'deposit', 5000, 'completed', 'Initial deposit', NOW() - INTERVAL '6 months', NOW() - INTERVAL '6 months'),
  ('PLR-SA-001', 'wager_entry', -500, 'completed', 'Match SA-M-001 entry', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '2 hours'),
  ('PLR-SA-001', 'wager_payout', 950, 'completed', 'Match SA-M-001 winnings', NOW() - INTERVAL '1 hour 45 minutes', NOW() - INTERVAL '1 hour 45 minutes'),
  ('PLR-SA-002', 'deposit', 8000, 'completed', 'Deposit via card', NOW() - INTERVAL '5 months', NOW() - INTERVAL '5 months'),
  ('PLR-SA-002', 'wager_entry', -500, 'completed', 'Match SA-M-001 entry', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '2 hours'),
  ('PLR-SA-003', 'deposit', 10000, 'completed', 'Bank transfer deposit', NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 months'),
  ('PLR-SA-003', 'wager_payout', 1900, 'completed', 'Match SA-M-002 winnings', NOW() - INTERVAL '2 hours 30 minutes', NOW() - INTERVAL '2 hours 30 minutes'),
  ('PLR-SA-005', 'withdrawal', -3000, 'completed', 'Withdrawal to PayPal', NOW() - INTERVAL '1 month', NOW() - INTERVAL '3 weeks'),
  ('PLR-SA-009', 'deposit', 15000, 'completed', 'Large deposit', NOW() - INTERVAL '3 months', NOW() - INTERVAL '3 months'),
  ('PLR-SA-009', 'wager_payout', 3800, 'completed', 'Match SA-M-004 winnings', NOW() - INTERVAL '5 hours 40 minutes', NOW() - INTERVAL '5 hours 40 minutes');

-- Add daily stats for Stack Attack
INSERT INTO public.game_stats_daily (game_id, publisher_id, stat_date, match_type, total_wagers, unique_players, total_revenue, avg_wager_size)
VALUES
  ('stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE, 'head_to_head', 156, 89, 78000, 500),
  ('stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE, 'tournament', 45, 32, 35000, 778),
  ('stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 1, 'head_to_head', 178, 95, 89000, 500),
  ('stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 1, 'tournament', 52, 38, 42000, 808),
  ('stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 2, 'head_to_head', 145, 82, 72500, 500),
  ('stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 2, 'tournament', 38, 28, 28500, 750),
  ('stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 3, 'head_to_head', 162, 88, 81000, 500),
  ('stack-attack', 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', CURRENT_DATE - 3, 'tournament', 48, 35, 38400, 800);