
-- Add comprehensive transaction history for Tetro Tiles players
-- Deposits for players
INSERT INTO public.transactions (player_id, transaction_type, amount_tokens, status, description, reference_id, created_at, completed_at)
VALUES
  -- High-value player deposits (PLR-00001)
  ('PLR-00001', 'deposit', 50000, 'completed', 'Initial deposit via card', 'DEP-001-001', NOW() - INTERVAL '9 months', NOW() - INTERVAL '9 months'),
  ('PLR-00001', 'deposit', 75000, 'completed', 'Deposit via PayPal', 'DEP-001-002', NOW() - INTERVAL '6 months', NOW() - INTERVAL '6 months'),
  ('PLR-00001', 'deposit', 50000, 'completed', 'Deposit via bank transfer', 'DEP-001-003', NOW() - INTERVAL '3 months', NOW() - INTERVAL '3 months'),
  ('PLR-00001', 'deposit', 75000, 'completed', 'Deposit via card', 'DEP-001-004', NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month'),
  
  -- PLR-00002 deposits
  ('PLR-00002', 'deposit', 40000, 'completed', 'Initial deposit', 'DEP-002-001', NOW() - INTERVAL '8 months', NOW() - INTERVAL '8 months'),
  ('PLR-00002', 'deposit', 60000, 'completed', 'Deposit via card', 'DEP-002-002', NOW() - INTERVAL '5 months', NOW() - INTERVAL '5 months'),
  ('PLR-00002', 'deposit', 80000, 'completed', 'Deposit via PayPal', 'DEP-002-003', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months'),
  
  -- PLR-00003 deposits
  ('PLR-00003', 'deposit', 30000, 'completed', 'Initial deposit', 'DEP-003-001', NOW() - INTERVAL '7 months', NOW() - INTERVAL '7 months'),
  ('PLR-00003', 'deposit', 50000, 'completed', 'Deposit via card', 'DEP-003-002', NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 months'),
  ('PLR-00003', 'deposit', 70000, 'completed', 'Deposit via bank transfer', 'DEP-003-003', NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month'),
  
  -- More player deposits
  ('PLR-00004', 'deposit', 25000, 'completed', 'Initial deposit', 'DEP-004-001', NOW() - INTERVAL '9 months', NOW() - INTERVAL '9 months'),
  ('PLR-00004', 'deposit', 45000, 'completed', 'Deposit via card', 'DEP-004-002', NOW() - INTERVAL '5 months', NOW() - INTERVAL '5 months'),
  ('PLR-00004', 'deposit', 50000, 'completed', 'Deposit via PayPal', 'DEP-004-003', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months'),
  
  ('PLR-00005', 'deposit', 20000, 'completed', 'Initial deposit', 'DEP-005-001', NOW() - INTERVAL '6 months', NOW() - INTERVAL '6 months'),
  ('PLR-00005', 'deposit', 40000, 'completed', 'Deposit via card', 'DEP-005-002', NOW() - INTERVAL '3 months', NOW() - INTERVAL '3 months'),
  ('PLR-00005', 'deposit', 40000, 'completed', 'Deposit via PayPal', 'DEP-005-003', NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month'),
  
  ('PLR-00006', 'deposit', 15000, 'completed', 'Initial deposit', 'DEP-006-001', NOW() - INTERVAL '7 months', NOW() - INTERVAL '7 months'),
  ('PLR-00006', 'deposit', 30000, 'completed', 'Deposit via card', 'DEP-006-002', NOW() - INTERVAL '3 months', NOW() - INTERVAL '3 months'),
  
  ('PLR-00007', 'deposit', 18000, 'completed', 'Initial deposit', 'DEP-007-001', NOW() - INTERVAL '6 months', NOW() - INTERVAL '6 months'),
  ('PLR-00007', 'deposit', 20000, 'completed', 'Deposit via PayPal', 'DEP-007-002', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months'),
  
  ('PLR-00008', 'deposit', 15000, 'completed', 'Initial deposit', 'DEP-008-001', NOW() - INTERVAL '5 months', NOW() - INTERVAL '5 months'),
  ('PLR-00008', 'deposit', 20000, 'completed', 'Deposit via card', 'DEP-008-002', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months'),
  
  -- Smaller player deposits
  ('PLR-00009', 'deposit', 14000, 'completed', 'Initial deposit', 'DEP-009-001', NOW() - INTERVAL '8 months', NOW() - INTERVAL '8 months'),
  ('PLR-00009', 'deposit', 14000, 'completed', 'Deposit via card', 'DEP-009-002', NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 months'),
  
  ('PLR-00010', 'deposit', 12500, 'completed', 'Initial deposit', 'DEP-010-001', NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 months'),
  ('PLR-00010', 'deposit', 12500, 'completed', 'Deposit via PayPal', 'DEP-010-002', NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month'),
  
  -- New player deposits
  ('PLR-00021', 'deposit', 1500, 'completed', 'Initial deposit', 'DEP-021-001', NOW() - INTERVAL '3 weeks', NOW() - INTERVAL '3 weeks'),
  ('PLR-00022', 'deposit', 1000, 'completed', 'Initial deposit', 'DEP-022-001', NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '2 weeks'),
  ('PLR-00023', 'deposit', 500, 'completed', 'Initial deposit', 'DEP-023-001', NOW() - INTERVAL '1 week', NOW() - INTERVAL '1 week'),
  ('PLR-00024', 'deposit', 300, 'completed', 'Initial deposit', 'DEP-024-001', NOW() - INTERVAL '5 days', NOW() - INTERVAL '5 days'),
  ('PLR-00025', 'deposit', 200, 'completed', 'Initial deposit', 'DEP-025-001', NOW() - INTERVAL '3 days', NOW() - INTERVAL '3 days'),
  
  -- Pending/failed deposits
  ('PLR-00015', 'deposit', 5000, 'pending', 'Deposit via bank transfer', 'DEP-015-002', NOW() - INTERVAL '2 hours', NULL),
  ('PLR-00018', 'deposit', 2000, 'failed', 'Deposit via card - declined', 'DEP-018-002', NOW() - INTERVAL '1 day', NULL);

-- Withdrawals for players
INSERT INTO public.transactions (player_id, transaction_type, amount_tokens, status, description, reference_id, created_at, completed_at)
VALUES
  ('PLR-00001', 'withdrawal', 40000, 'completed', 'Withdrawal to PayPal', 'WTH-001-001', NOW() - INTERVAL '7 months', NOW() - INTERVAL '7 months' + INTERVAL '2 days'),
  ('PLR-00001', 'withdrawal', 50000, 'completed', 'Withdrawal to bank', 'WTH-001-002', NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 months' + INTERVAL '3 days'),
  ('PLR-00001', 'withdrawal', 45000, 'completed', 'Withdrawal to PayPal', 'WTH-001-003', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months' + INTERVAL '1 day'),
  ('PLR-00001', 'withdrawal', 45000, 'completed', 'Withdrawal to bank', 'WTH-001-004', NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '2 weeks' + INTERVAL '2 days'),
  
  ('PLR-00002', 'withdrawal', 35000, 'completed', 'Withdrawal to PayPal', 'WTH-002-001', NOW() - INTERVAL '6 months', NOW() - INTERVAL '6 months' + INTERVAL '2 days'),
  ('PLR-00002', 'withdrawal', 50000, 'completed', 'Withdrawal to bank', 'WTH-002-002', NOW() - INTERVAL '3 months', NOW() - INTERVAL '3 months' + INTERVAL '3 days'),
  ('PLR-00002', 'withdrawal', 60000, 'completed', 'Withdrawal to PayPal', 'WTH-002-003', NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month' + INTERVAL '1 day'),
  
  ('PLR-00003', 'withdrawal', 30000, 'completed', 'Withdrawal to bank', 'WTH-003-001', NOW() - INTERVAL '5 months', NOW() - INTERVAL '5 months' + INTERVAL '3 days'),
  ('PLR-00003', 'withdrawal', 45000, 'completed', 'Withdrawal to PayPal', 'WTH-003-002', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months' + INTERVAL '2 days'),
  ('PLR-00003', 'withdrawal', 45000, 'completed', 'Withdrawal to bank', 'WTH-003-003', NOW() - INTERVAL '3 weeks', NOW() - INTERVAL '3 weeks' + INTERVAL '2 days'),
  
  ('PLR-00004', 'withdrawal', 25000, 'completed', 'Withdrawal to PayPal', 'WTH-004-001', NOW() - INTERVAL '6 months', NOW() - INTERVAL '6 months' + INTERVAL '1 day'),
  ('PLR-00004', 'withdrawal', 35000, 'completed', 'Withdrawal to bank', 'WTH-004-002', NOW() - INTERVAL '3 months', NOW() - INTERVAL '3 months' + INTERVAL '2 days'),
  ('PLR-00004', 'withdrawal', 35000, 'completed', 'Withdrawal to PayPal', 'WTH-004-003', NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month' + INTERVAL '1 day'),
  
  ('PLR-00005', 'withdrawal', 20000, 'completed', 'Withdrawal to bank', 'WTH-005-001', NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 months' + INTERVAL '3 days'),
  ('PLR-00005', 'withdrawal', 29000, 'completed', 'Withdrawal to PayPal', 'WTH-005-002', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months' + INTERVAL '2 days'),
  ('PLR-00005', 'withdrawal', 29000, 'completed', 'Withdrawal to bank', 'WTH-005-003', NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '2 weeks' + INTERVAL '2 days'),
  
  -- Pending withdrawals
  ('PLR-00006', 'withdrawal', 8000, 'pending', 'Withdrawal to PayPal', 'WTH-006-002', NOW() - INTERVAL '1 day', NULL),
  ('PLR-00011', 'withdrawal', 3500, 'pending', 'Withdrawal to bank', 'WTH-011-001', NOW() - INTERVAL '6 hours', NULL);

-- Wager entries and payouts (linked to matches)
INSERT INTO public.transactions (player_id, transaction_type, amount_tokens, status, description, reference_id, created_at, completed_at)
SELECT
  'PLR-' || LPAD(((n % 35) + 1)::text, 5, '0'),
  'wager_entry',
  (ARRAY[100, 200, 300, 500, 750, 1000, 1200, 1500])[1 + (n % 8)],
  'completed',
  'Entry fee for match',
  'MATCH-' || LPAD(n::text, 6, '0'),
  NOW() - ((n * 0.66)::int || ' days')::interval - ((n * 37 % 1440) || ' minutes')::interval,
  NOW() - ((n * 0.66)::int || ' days')::interval - ((n * 37 % 1440) || ' minutes')::interval
FROM generate_series(11, 200) AS n;

-- Wager payouts for winners
INSERT INTO public.transactions (player_id, transaction_type, amount_tokens, status, description, reference_id, created_at, completed_at)
SELECT
  'PLR-' || LPAD(((n % 35) + 1)::text, 5, '0'),
  'wager_payout',
  (ARRAY[100, 200, 300, 500, 750, 1000, 1200, 1500])[1 + (n % 8)] * 2 - (ARRAY[100, 200, 300, 500, 750, 1000, 1200, 1500])[1 + (n % 8)] * 15 / 100,
  'completed',
  'Payout for winning match',
  'MATCH-' || LPAD(n::text, 6, '0'),
  NOW() - ((n * 0.66)::int || ' days')::interval - ((n * 37 % 1440 - 15) || ' minutes')::interval,
  NOW() - ((n * 0.66)::int || ' days')::interval - ((n * 37 % 1440 - 15) || ' minutes')::interval
FROM generate_series(11, 200) AS n
WHERE n % 3 != 0; -- Only ~2/3 of players win

-- Bonus transactions
INSERT INTO public.transactions (player_id, transaction_type, amount_tokens, status, description, reference_id, created_at, completed_at)
VALUES
  ('PLR-00001', 'bonus', 5000, 'completed', 'Welcome bonus', 'BONUS-001', NOW() - INTERVAL '9 months', NOW() - INTERVAL '9 months'),
  ('PLR-00002', 'bonus', 5000, 'completed', 'Welcome bonus', 'BONUS-002', NOW() - INTERVAL '8 months', NOW() - INTERVAL '8 months'),
  ('PLR-00003', 'bonus', 5000, 'completed', 'Welcome bonus', 'BONUS-003', NOW() - INTERVAL '7 months', NOW() - INTERVAL '7 months'),
  ('PLR-00001', 'bonus', 10000, 'completed', 'VIP loyalty bonus', 'BONUS-VIP-001', NOW() - INTERVAL '3 months', NOW() - INTERVAL '3 months'),
  ('PLR-00002', 'bonus', 7500, 'completed', 'VIP loyalty bonus', 'BONUS-VIP-002', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months'),
  ('PLR-00021', 'bonus', 500, 'completed', 'Welcome bonus', 'BONUS-021', NOW() - INTERVAL '3 weeks', NOW() - INTERVAL '3 weeks'),
  ('PLR-00022', 'bonus', 500, 'completed', 'Welcome bonus', 'BONUS-022', NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '2 weeks');

-- Refund transactions
INSERT INTO public.transactions (player_id, transaction_type, amount_tokens, status, description, reference_id, created_at, completed_at)
VALUES
  ('PLR-00007', 'refund', 500, 'completed', 'Refund for cancelled match', 'MATCH-000080', NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 months'),
  ('PLR-00009', 'refund', 750, 'completed', 'Refund for disputed match resolution', 'MATCH-DISPUTE-002', NOW() - INTERVAL '8 hours', NOW() - INTERVAL '7 hours'),
  ('PLR-00010', 'refund', 750, 'completed', 'Refund for disputed match resolution', 'MATCH-DISPUTE-002', NOW() - INTERVAL '8 hours', NOW() - INTERVAL '7 hours');

-- Adjustment transactions
INSERT INTO public.transactions (player_id, transaction_type, amount_tokens, status, description, reference_id, created_at, completed_at)
VALUES
  ('PLR-00001', 'adjustment', 2500, 'completed', 'Manual adjustment - customer service credit', 'ADJ-001', NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months'),
  ('PLR-00026', 'adjustment', -8000, 'completed', 'Account balance correction - fraud investigation', 'ADJ-026', NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month');
