-- Seed 12 months of matches data
INSERT INTO matches (match_id, game_id, publisher_id, match_type, entry_tokens, pot_tokens, status, winner_player_id, loser_player_id, created_at, settled_at)
SELECT 
  'match_' || gen_random_uuid()::text as match_id,
  g.game_id,
  g.publisher_id,
  CASE WHEN random() > 0.3 THEN '1v1' ELSE 'tournament' END as match_type,
  (ARRAY[100, 250, 500, 1000, 2500])[floor(random() * 5 + 1)] as entry_tokens,
  (ARRAY[180, 450, 900, 1800, 4500])[floor(random() * 5 + 1)] as pot_tokens,
  CASE 
    WHEN n < 5 AND random() > 0.8 THEN 'pending'::match_status
    WHEN n < 10 AND random() > 0.9 THEN 'disputed'::match_status
    ELSE 'completed'::match_status 
  END as status,
  'player_' || floor(random() * 500 + 1)::text as winner_player_id,
  'player_' || floor(random() * 500 + 1)::text as loser_player_id,
  NOW() - (n || ' days')::interval - (floor(random() * 24) || ' hours')::interval as created_at,
  CASE WHEN random() > 0.1 THEN NOW() - (n || ' days')::interval - (floor(random() * 12) || ' hours')::interval ELSE NULL END as settled_at
FROM games g
CROSS JOIN generate_series(0, 364, 2) as n
ON CONFLICT DO NOTHING;

-- Seed 12 months of transactions data
INSERT INTO transactions (player_id, transaction_type, amount_tokens, status, created_at, completed_at, description)
SELECT 
  'player_' || floor(random() * 500 + 1)::text as player_id,
  (ARRAY['deposit', 'withdrawal', 'wager_entry', 'wager_payout', 'bonus'])[floor(random() * 5 + 1)]::transaction_type as transaction_type,
  (ARRAY[100, 250, 500, 1000, 2500, 5000])[floor(random() * 6 + 1)] as amount_tokens,
  CASE WHEN random() > 0.05 THEN 'completed'::transaction_status ELSE 'pending'::transaction_status END as status,
  NOW() - (n || ' days')::interval - (floor(random() * 24) || ' hours')::interval as created_at,
  CASE WHEN random() > 0.05 THEN NOW() - (n || ' days')::interval - (floor(random() * 12) || ' hours')::interval ELSE NULL END as completed_at,
  CASE 
    WHEN random() > 0.8 THEN 'Match winnings'
    WHEN random() > 0.6 THEN 'Tournament entry'
    WHEN random() > 0.4 THEN 'Deposit via card'
    ELSE 'Withdrawal request'
  END as description
FROM generate_series(0, 364, 3) as n
CROSS JOIN generate_series(1, 5) as m
ON CONFLICT DO NOTHING;

-- Seed more webhook_events for 12 months
INSERT INTO webhook_events (publisher_id, webhook_url, event_type, status, payload, response_code, response_time_ms, attempts, created_at)
SELECT 
  p.id as publisher_id,
  'https://api.' || p.slug || '.com/webhooks' as webhook_url,
  (ARRAY['match.completed', 'match.started', 'player.registered', 'wager.placed', 'payout.sent'])[floor(random() * 5 + 1)] as event_type,
  CASE WHEN random() > 0.1 THEN 'delivered' ELSE 'failed' END as status,
  jsonb_build_object('event_id', gen_random_uuid(), 'timestamp', NOW() - (n || ' days')::interval) as payload,
  CASE WHEN random() > 0.1 THEN 200 ELSE (ARRAY[500, 502, 503, 504])[floor(random() * 4 + 1)] END as response_code,
  (50 + floor(random() * 200))::int as response_time_ms,
  CASE WHEN random() > 0.9 THEN floor(random() * 3 + 2)::int ELSE 1 END as attempts,
  NOW() - (n || ' days')::interval - (floor(random() * 24) || ' hours')::interval as created_at
FROM publishers p
CROSS JOIN generate_series(0, 364, 5) as n
ON CONFLICT DO NOTHING;

-- Seed api_requests for 12 months
INSERT INTO api_requests (publisher_id, endpoint, method, status_code, response_time_ms, request_id, game_id, created_at, error_code, environment)
SELECT 
  p.id as publisher_id,
  (ARRAY['/api/v1/matches', '/api/v1/players', '/api/v1/wagers', '/api/v1/webhooks'])[floor(random() * 4 + 1)] as endpoint,
  (ARRAY['GET', 'POST', 'PUT'])[floor(random() * 3 + 1)] as method,
  CASE 
    WHEN random() > 0.95 THEN 500
    WHEN random() > 0.90 THEN 400
    ELSE 200 
  END as status_code,
  (20 + floor(random() * 180))::int as response_time_ms,
  gen_random_uuid()::text as request_id,
  g.game_id,
  NOW() - (n || ' days')::interval - (floor(random() * 24) || ' hours')::interval as created_at,
  CASE WHEN random() > 0.90 THEN 'RATE_LIMIT' WHEN random() > 0.85 THEN 'INVALID_TOKEN' ELSE NULL END as error_code,
  'production' as environment
FROM publishers p
CROSS JOIN games g
CROSS JOIN generate_series(0, 364, 7) as n
WHERE g.publisher_id = p.id
ON CONFLICT DO NOTHING;

-- Seed withdrawal_requests for 12 months
INSERT INTO withdrawal_requests (player_id, amount_tokens, amount_usd, status, payment_method, created_at, updated_at)
SELECT 
  'player_' || floor(random() * 500 + 1)::text as player_id,
  (ARRAY[1000, 2500, 5000, 10000, 25000])[floor(random() * 5 + 1)] as amount_tokens,
  (ARRAY[10.00, 25.00, 50.00, 100.00, 250.00])[floor(random() * 5 + 1)]::numeric as amount_usd,
  (ARRAY['pending', 'under_review', 'approved', 'completed', 'rejected'])[floor(random() * 5 + 1)]::withdrawal_status as status,
  (ARRAY['bank_transfer', 'paypal', 'crypto', 'card'])[floor(random() * 4 + 1)]::payment_method as payment_method,
  NOW() - (n || ' days')::interval as created_at,
  NOW() - (n || ' days')::interval + (floor(random() * 48) || ' hours')::interval as updated_at
FROM generate_series(0, 364, 5) as n
ON CONFLICT DO NOTHING;