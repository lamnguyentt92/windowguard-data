
-- Add player wallets reflecting transaction history
INSERT INTO public.player_wallets (player_id, balance_tokens, pending_withdrawal_tokens, lifetime_deposits, lifetime_withdrawals, lifetime_wagered, lifetime_winnings, created_at, updated_at)
VALUES
  -- High-value players (whales)
  ('PLR-00001', 32500, 15000, 250000, 180000, 127350, 89500, NOW() - INTERVAL '9 months', NOW() - INTERVAL '2 hours'),
  ('PLR-00002', 18700, 25000, 180000, 145000, 93450, 67200, NOW() - INTERVAL '8 months', NOW() - INTERVAL '1 day'),
  ('PLR-00003', 24300, 18000, 150000, 120000, 76800, 53100, NOW() - INTERVAL '7 months', NOW() - INTERVAL '5 hours'),
  ('PLR-00004', 13200, 12000, 120000, 95000, 73350, 48400, NOW() - INTERVAL '9 months', NOW() - INTERVAL '3 hours'),
  ('PLR-00005', 14800, 10000, 100000, 78000, 60150, 42800, NOW() - INTERVAL '6 months', NOW() - INTERVAL '12 hours'),
  
  -- Regular active players
  ('PLR-00006', 5200, 8000, 45000, 38000, 35100, 25300, NOW() - INTERVAL '7 months', NOW() - INTERVAL '1 day'),
  ('PLR-00007', 4850, 6500, 38000, 32000, 29700, 22500, NOW() - INTERVAL '6 months', NOW() - INTERVAL '2 days'),
  ('PLR-00008', 4300, 7500, 35000, 29000, 28050, 19200, NOW() - INTERVAL '5 months', NOW() - INTERVAL '6 hours'),
  ('PLR-00009', 3100, 0, 28000, 24000, 23400, 15500, NOW() - INTERVAL '8 months', NOW() - INTERVAL '3 days'),
  ('PLR-00010', 2900, 0, 25000, 21000, 21450, 14300, NOW() - INTERVAL '4 months', NOW() - INTERVAL '8 hours'),
  
  -- Medium engagement players
  ('PLR-00011', 2150, 3500, 18000, 15000, 14700, 10850, NOW() - INTERVAL '6 months', NOW() - INTERVAL '2 days'),
  ('PLR-00012', 1650, 0, 15000, 13000, 13050, 9700, NOW() - INTERVAL '5 months', NOW() - INTERVAL '1 day'),
  ('PLR-00013', 1200, 0, 12000, 10500, 11400, 8100, NOW() - INTERVAL '7 months', NOW() - INTERVAL '4 days'),
  ('PLR-00014', 950, 0, 10000, 8800, 9750, 6500, NOW() - INTERVAL '4 months', NOW() - INTERVAL '5 hours'),
  ('PLR-00015', 780, 0, 8500, 7500, 8100, 5880, NOW() - INTERVAL '3 months', NOW() - INTERVAL '18 hours'),
  
  -- Casual players
  ('PLR-00016', 420, 0, 5000, 4500, 5100, 3020, NOW() - INTERVAL '5 months', NOW() - INTERVAL '3 days'),
  ('PLR-00017', 350, 0, 4200, 3800, 4200, 2950, NOW() - INTERVAL '3 months', NOW() - INTERVAL '1 week'),
  ('PLR-00018', 280, 2200, 3500, 3200, 3450, 2430, NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 days'),
  ('PLR-00019', 180, 0, 2800, 2600, 2700, 1880, NOW() - INTERVAL '4 months', NOW() - INTERVAL '5 days'),
  ('PLR-00020', 150, 0, 2200, 2000, 2250, 1600, NOW() - INTERVAL '3 months', NOW() - INTERVAL '4 days'),
  
  -- New players
  ('PLR-00021', 420, 0, 1500, 1200, 1200, 820, NOW() - INTERVAL '3 weeks', NOW() - INTERVAL '1 day'),
  ('PLR-00022', 280, 0, 1000, 900, 750, 430, NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '12 hours'),
  ('PLR-00023', 185, 0, 500, 500, 450, 135, NOW() - INTERVAL '1 week', NOW() - INTERVAL '6 hours'),
  ('PLR-00024', 95, 0, 300, 300, 300, 95, NOW() - INTERVAL '5 days', NOW() - INTERVAL '4 hours'),
  ('PLR-00025', 50, 0, 200, 200, 150, 0, NOW() - INTERVAL '3 days', NOW() - INTERVAL '2 hours'),
  
  -- Players with issues
  ('PLR-00026', 0, 0, 8000, 7200, 6750, 5950, NOW() - INTERVAL '5 months', NOW() - INTERVAL '1 month'),
  ('PLR-00027', 3200, 5000, 12000, 10000, 10050, 6250, NOW() - INTERVAL '4 months', NOW() - INTERVAL '2 weeks'),
  ('PLR-00028', 1100, 0, 6500, 5800, 5700, 4100, NOW() - INTERVAL '3 months', NOW() - INTERVAL '1 week'),
  
  -- International players (blocked - zero activity)
  ('PLR-00029', 0, 0, 0, 0, 0, 0, NOW() - INTERVAL '2 months', NOW() - INTERVAL '1 month'),
  ('PLR-00030', 0, 0, 0, 0, 0, 0, NOW() - INTERVAL '1 month', NOW() - INTERVAL '3 weeks'),
  
  -- More active US players
  ('PLR-00031', 2450, 0, 20000, 17000, 16800, 13250, NOW() - INTERVAL '6 months', NOW() - INTERVAL '1 day'),
  ('PLR-00032', 1780, 0, 16000, 14000, 13350, 10130, NOW() - INTERVAL '5 months', NOW() - INTERVAL '3 days'),
  ('PLR-00033', 1350, 0, 13500, 12000, 11400, 8250, NOW() - INTERVAL '7 months', NOW() - INTERVAL '2 days'),
  ('PLR-00034', 1050, 0, 11000, 9800, 9600, 6450, NOW() - INTERVAL '4 months', NOW() - INTERVAL '5 hours'),
  ('PLR-00035', 820, 0, 9000, 8000, 7800, 5620, NOW() - INTERVAL '5 months', NOW() - INTERVAL '1 day')
ON CONFLICT (player_id) DO UPDATE SET
  balance_tokens = EXCLUDED.balance_tokens,
  pending_withdrawal_tokens = EXCLUDED.pending_withdrawal_tokens,
  lifetime_deposits = EXCLUDED.lifetime_deposits,
  lifetime_withdrawals = EXCLUDED.lifetime_withdrawals,
  lifetime_wagered = EXCLUDED.lifetime_wagered,
  lifetime_winnings = EXCLUDED.lifetime_winnings,
  updated_at = EXCLUDED.updated_at;
