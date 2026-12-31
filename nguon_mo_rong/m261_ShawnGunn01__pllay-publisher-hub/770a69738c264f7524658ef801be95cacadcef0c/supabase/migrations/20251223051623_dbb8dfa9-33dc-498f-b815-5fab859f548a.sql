-- Seed notifications for demo purposes
INSERT INTO public.notifications (type, title, body, severity, recipient_id, publisher_id, is_read, created_at) VALUES
('COMPLIANCE_EVENT', 'High-risk player flagged', 'Player usr_8kj2m has been flagged for unusual betting patterns in the last 24 hours.', 'ERROR', NULL, NULL, false, now() - interval '2 hours'),
('SYSTEM', 'New publisher onboarded', 'Quantum Games has completed integration and is now live.', 'INFO', NULL, NULL, false, now() - interval '5 hours'),
('WEBHOOK_FAILURE', 'Webhook delivery failures', '3 webhook deliveries to https://api.example.com/webhooks have failed in the last hour.', 'WARN', NULL, NULL, false, now() - interval '8 hours'),
('KYC_EVENT', 'KYC review required', '5 players are pending manual KYC review for document verification.', 'WARN', NULL, NULL, true, now() - interval '1 day'),
('SYSTEM', 'Daily report generated', 'Your daily revenue report for December 22, 2025 is ready.', 'INFO', NULL, NULL, true, now() - interval '1 day'),
('API_HEALTH', 'API rate limit approaching', 'Publisher Arcade Kings is at 85% of their hourly API rate limit.', 'WARN', NULL, NULL, false, now() - interval '30 minutes'),
('COMPLIANCE_EVENT', 'Match dispute resolved', 'Match #MTH_92kx8 was resolved in favor of player_a. Wallets updated.', 'INFO', NULL, NULL, true, now() - interval '3 hours'),
('COMPLIANCE_EVENT', 'Suspicious withdrawal detected', 'Large withdrawal request ($5,000) from player usr_3mn9p requires review.', 'ERROR', NULL, NULL, false, now() - interval '1 hour');

-- Seed webhook_events for demo purposes
INSERT INTO public.webhook_events (publisher_id, event_type, webhook_url, status, attempts, response_code, response_time_ms, error_message, payload, created_at, last_attempt_at) 
SELECT 
  p.id,
  event_type,
  'https://api.example.com/webhooks/' || p.slug,
  status,
  attempts,
  response_code,
  response_time_ms,
  error_message,
  payload,
  created_at,
  created_at
FROM (
  SELECT 
    'MATCH_COMPLETED' as event_type,
    'DELIVERED' as status,
    1 as attempts,
    200 as response_code,
    145 as response_time_ms,
    NULL as error_message,
    '{"matchId": "MTH_abc123", "winnerId": "player_1"}'::jsonb as payload,
    now() - interval '10 minutes' as created_at
  UNION ALL
  SELECT 'PAYOUT_SENT', 'DELIVERED', 1, 200, 89, NULL, '{"playerId": "usr_xyz", "amount": 5000}'::jsonb, now() - interval '25 minutes'
  UNION ALL
  SELECT 'MATCH_COMPLETED', 'DELIVERED', 1, 200, 112, NULL, '{"matchId": "MTH_def456", "winnerId": "player_2"}'::jsonb, now() - interval '45 minutes'
  UNION ALL
  SELECT 'PLAYER_SIGNUP', 'DELIVERED', 1, 201, 203, NULL, '{"playerId": "usr_new123"}'::jsonb, now() - interval '1 hour'
  UNION ALL
  SELECT 'KYC_APPROVED', 'FAILED', 3, 500, NULL, 'Connection timeout after 30s', '{"userId": "usr_kyc789"}'::jsonb, now() - interval '2 hours'
  UNION ALL
  SELECT 'WITHDRAWAL_REQUESTED', 'DELIVERED', 1, 200, 156, NULL, '{"playerId": "usr_wd456", "amount": 2500}'::jsonb, now() - interval '3 hours'
  UNION ALL
  SELECT 'MATCH_CANCELLED', 'FAILED', 2, 503, NULL, 'Service unavailable', '{"matchId": "MTH_cancel789"}'::jsonb, now() - interval '4 hours'
  UNION ALL
  SELECT 'DEPOSIT_COMPLETED', 'DELIVERED', 1, 200, 98, NULL, '{"playerId": "usr_dep321", "amount": 10000}'::jsonb, now() - interval '5 hours'
) events
CROSS JOIN (SELECT id, slug FROM publishers LIMIT 3) p;

-- Seed kyc_requests for demo purposes
INSERT INTO public.kyc_requests (player_id, user_id, status, document_type, document_url, review_notes, created_at, updated_at) VALUES
('player_kyc_001', NULL, 'pending', 'PASSPORT', 'https://storage.example.com/docs/passport_001.jpg', NULL, now() - interval '2 hours', now() - interval '2 hours'),
('player_kyc_002', NULL, 'under_review', 'DRIVERS_LICENSE', 'https://storage.example.com/docs/license_002.jpg', 'Document quality needs verification', now() - interval '1 day', now() - interval '5 hours'),
('player_kyc_003', NULL, 'approved', 'PASSPORT', 'https://storage.example.com/docs/passport_003.jpg', 'All documents verified successfully', now() - interval '3 days', now() - interval '2 days'),
('player_kyc_004', NULL, 'rejected', 'ID_CARD', 'https://storage.example.com/docs/idcard_004.jpg', 'Document expired - please submit current ID', now() - interval '5 days', now() - interval '4 days'),
('player_kyc_005', NULL, 'pending', 'UTILITY_BILL', 'https://storage.example.com/docs/bill_005.jpg', NULL, now() - interval '6 hours', now() - interval '6 hours'),
('player_kyc_006', NULL, 'requires_info', 'PASSPORT', 'https://storage.example.com/docs/passport_006.jpg', 'Photo is blurry - please resubmit', now() - interval '2 days', now() - interval '1 day'),
('player_kyc_007', NULL, 'under_review', 'DRIVERS_LICENSE', 'https://storage.example.com/docs/license_007.jpg', NULL, now() - interval '12 hours', now() - interval '12 hours'),
('player_kyc_008', NULL, 'approved', 'PASSPORT', 'https://storage.example.com/docs/passport_008.jpg', 'Verified via automated system', now() - interval '1 week', now() - interval '6 days');

-- Seed kyc_users for demo purposes (scores 0.00-9.99 for NUMERIC(3,2))
INSERT INTO public.kyc_users (user_id, status, tier, risk_tier, jurisdiction_allowed, risk_score, identity_score, location_country, location_state, last_updated_at, cached_at)
SELECT 
  'usr_' || generate_series,
  (ARRAY['APPROVED', 'PENDING', 'REVIEW', 'REJECTED', 'NOT_STARTED'])[floor(random() * 5 + 1)],
  (ARRAY['BASIC', 'ENHANCED', 'DOCUMENT'])[floor(random() * 3 + 1)],
  (ARRAY['LOW', 'MEDIUM', 'HIGH'])[floor(random() * 3 + 1)],
  random() > 0.2,
  round((random() * 9.99)::numeric, 2),
  round((random() * 9.99)::numeric, 2),
  (ARRAY['US', 'CA', 'GB', 'AU', 'DE', 'FR', 'JP', 'BR'])[floor(random() * 8 + 1)],
  CASE 
    WHEN random() > 0.5 THEN (ARRAY['CA', 'NY', 'TX', 'FL', 'WA', 'ON', 'BC'])[floor(random() * 7 + 1)]
    ELSE NULL
  END,
  now() - (random() * interval '30 days'),
  now()
FROM generate_series(1, 50)
ON CONFLICT (user_id) DO NOTHING;