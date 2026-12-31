
-- Add sample withdrawal requests with various statuses
INSERT INTO public.withdrawal_requests (player_id, amount_tokens, amount_usd, status, payment_method, payment_details, notes, review_notes, rejection_reason, created_at, updated_at, reviewed_at, completed_at)
VALUES
  -- Pending requests (awaiting review)
  ('PLR-00001', 15000, 150.00, 'pending', 'paypal', '{"email": "marcus.chen@gmail.com"}', 'Regular withdrawal', NULL, NULL, NOW() - INTERVAL '2 hours', NOW() - INTERVAL '2 hours', NULL, NULL),
  ('PLR-00006', 8000, 80.00, 'pending', 'bank_transfer', '{"bank_name": "Chase", "account_last4": "4521", "routing": "***2847"}', NULL, NULL, NULL, NOW() - INTERVAL '4 hours', NOW() - INTERVAL '4 hours', NULL, NULL),
  ('PLR-00011', 3500, 35.00, 'pending', 'paypal', '{"email": "ryan.anderson@gmail.com"}', 'First withdrawal', NULL, NULL, NOW() - INTERVAL '6 hours', NOW() - INTERVAL '6 hours', NULL, NULL),
  ('PLR-00018', 2200, 22.00, 'pending', 'crypto', '{"wallet": "0x7a2...f3b9", "network": "ETH"}', NULL, NULL, NULL, NOW() - INTERVAL '8 hours', NOW() - INTERVAL '8 hours', NULL, NULL),
  
  -- Under review requests
  ('PLR-00002', 25000, 250.00, 'under_review', 'bank_transfer', '{"bank_name": "Bank of America", "account_last4": "7832", "routing": "***1956"}', 'Large withdrawal - please expedite', 'Verifying account ownership', NULL, NOW() - INTERVAL '1 day', NOW() - INTERVAL '3 hours', NOW() - INTERVAL '3 hours', NULL),
  ('PLR-00003', 18000, 180.00, 'under_review', 'paypal', '{"email": "david.kumar@outlook.com"}', NULL, 'Checking recent wager activity', NULL, NOW() - INTERVAL '18 hours', NOW() - INTERVAL '2 hours', NOW() - INTERVAL '2 hours', NULL),
  ('PLR-00027', 5000, 50.00, 'under_review', 'bank_transfer', '{"bank_name": "Wells Fargo", "account_last4": "9123", "routing": "***4567"}', NULL, 'KYC under review - holding withdrawal', NULL, NOW() - INTERVAL '2 days', NOW() - INTERVAL '1 day', NOW() - INTERVAL '1 day', NULL),
  
  -- Approved requests (ready for processing)
  ('PLR-00004', 12000, 120.00, 'approved', 'paypal', '{"email": "jennifer.rodriguez@gmail.com"}', NULL, 'Verified - good to process', NULL, NOW() - INTERVAL '1 day', NOW() - INTERVAL '5 hours', NOW() - INTERVAL '5 hours', NULL),
  ('PLR-00007', 6500, 65.00, 'approved', 'bank_transfer', '{"bank_name": "US Bank", "account_last4": "3456", "routing": "***8901"}', NULL, 'Approved', NULL, NOW() - INTERVAL '14 hours', NOW() - INTERVAL '4 hours', NOW() - INTERVAL '4 hours', NULL),
  
  -- Processing requests (payment in progress)
  ('PLR-00005', 10000, 100.00, 'processing', 'paypal', '{"email": "michael.thompson@icloud.com", "transaction_id": "PP-TXN-847392"}', NULL, 'Payment initiated', NULL, NOW() - INTERVAL '2 days', NOW() - INTERVAL '8 hours', NOW() - INTERVAL '1 day', NULL),
  ('PLR-00008', 7500, 75.00, 'processing', 'bank_transfer', '{"bank_name": "Citibank", "account_last4": "6789", "routing": "***2345", "ach_trace": "ACH-928374"}', NULL, 'ACH transfer initiated', NULL, NOW() - INTERVAL '3 days', NOW() - INTERVAL '12 hours', NOW() - INTERVAL '2 days', NULL),
  
  -- Completed requests
  ('PLR-00001', 45000, 450.00, 'completed', 'bank_transfer', '{"bank_name": "Chase", "account_last4": "1234", "routing": "***5678"}', NULL, 'Processed successfully', NULL, NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '2 weeks' + INTERVAL '2 days', NOW() - INTERVAL '2 weeks' + INTERVAL '4 hours', NOW() - INTERVAL '2 weeks' + INTERVAL '2 days'),
  ('PLR-00001', 50000, 500.00, 'completed', 'paypal', '{"email": "marcus.chen@gmail.com", "transaction_id": "PP-TXN-123456"}', NULL, 'Completed', NULL, NOW() - INTERVAL '4 months', NOW() - INTERVAL '4 months' + INTERVAL '3 days', NOW() - INTERVAL '4 months' + INTERVAL '6 hours', NOW() - INTERVAL '4 months' + INTERVAL '3 days'),
  ('PLR-00002', 35000, 350.00, 'completed', 'paypal', '{"email": "sarah.williams@yahoo.com", "transaction_id": "PP-TXN-234567"}', NULL, 'Completed', NULL, NOW() - INTERVAL '6 months', NOW() - INTERVAL '6 months' + INTERVAL '2 days', NOW() - INTERVAL '6 months' + INTERVAL '4 hours', NOW() - INTERVAL '6 months' + INTERVAL '2 days'),
  ('PLR-00002', 60000, 600.00, 'completed', 'bank_transfer', '{"bank_name": "Bank of America", "account_last4": "7832", "routing": "***1956"}', NULL, 'Completed via ACH', NULL, NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month' + INTERVAL '3 days', NOW() - INTERVAL '1 month' + INTERVAL '8 hours', NOW() - INTERVAL '1 month' + INTERVAL '3 days'),
  ('PLR-00003', 45000, 450.00, 'completed', 'paypal', '{"email": "david.kumar@outlook.com", "transaction_id": "PP-TXN-345678"}', NULL, 'Completed', NULL, NOW() - INTERVAL '2 months', NOW() - INTERVAL '2 months' + INTERVAL '2 days', NOW() - INTERVAL '2 months' + INTERVAL '5 hours', NOW() - INTERVAL '2 months' + INTERVAL '2 days'),
  ('PLR-00004', 35000, 350.00, 'completed', 'bank_transfer', '{"bank_name": "TD Bank", "account_last4": "4567", "routing": "***9012"}', NULL, 'Completed', NULL, NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month' + INTERVAL '2 days', NOW() - INTERVAL '1 month' + INTERVAL '4 hours', NOW() - INTERVAL '1 month' + INTERVAL '2 days'),
  ('PLR-00005', 29000, 290.00, 'completed', 'paypal', '{"email": "michael.thompson@icloud.com", "transaction_id": "PP-TXN-456789"}', NULL, 'Completed', NULL, NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '2 weeks' + INTERVAL '2 days', NOW() - INTERVAL '2 weeks' + INTERVAL '6 hours', NOW() - INTERVAL '2 weeks' + INTERVAL '2 days'),
  ('PLR-00009', 8000, 80.00, 'completed', 'crypto', '{"wallet": "0x3f1...a7c2", "network": "ETH", "tx_hash": "0xabc...def"}', NULL, 'Crypto transfer completed', NULL, NOW() - INTERVAL '3 weeks', NOW() - INTERVAL '3 weeks' + INTERVAL '1 day', NOW() - INTERVAL '3 weeks' + INTERVAL '2 hours', NOW() - INTERVAL '3 weeks' + INTERVAL '1 day'),
  ('PLR-00010', 5500, 55.00, 'completed', 'paypal', '{"email": "jessica.martinez@gmail.com", "transaction_id": "PP-TXN-567890"}', NULL, 'Completed', NULL, NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month' + INTERVAL '1 day', NOW() - INTERVAL '1 month' + INTERVAL '3 hours', NOW() - INTERVAL '1 month' + INTERVAL '1 day'),
  
  -- Rejected requests
  ('PLR-00026', 8000, 80.00, 'rejected', 'bank_transfer', '{"bank_name": "Unknown Bank", "account_last4": "0000"}', 'Urgent withdrawal needed', 'Account flagged for suspicious activity', 'KYC verification failed - account suspended', NOW() - INTERVAL '1 month', NOW() - INTERVAL '1 month' + INTERVAL '1 day', NOW() - INTERVAL '1 month' + INTERVAL '1 day', NULL),
  ('PLR-00015', 4000, 40.00, 'rejected', 'paypal', '{"email": "invalid@fake.com"}', NULL, 'PayPal email does not match registered email', 'Payment method verification failed', NOW() - INTERVAL '3 weeks', NOW() - INTERVAL '3 weeks' + INTERVAL '12 hours', NOW() - INTERVAL '3 weeks' + INTERVAL '12 hours', NULL),
  ('PLR-00019', 1500, 15.00, 'rejected', 'crypto', '{"wallet": "invalid_address", "network": "BTC"}', NULL, 'Invalid wallet address format', 'Invalid withdrawal destination', NOW() - INTERVAL '2 weeks', NOW() - INTERVAL '2 weeks' + INTERVAL '6 hours', NOW() - INTERVAL '2 weeks' + INTERVAL '6 hours', NULL),
  
  -- Cancelled requests
  ('PLR-00012', 4000, 40.00, 'cancelled', 'paypal', '{"email": "ashley.taylor@yahoo.com"}', 'Changed my mind', NULL, NULL, NOW() - INTERVAL '5 days', NOW() - INTERVAL '4 days', NULL, NULL),
  ('PLR-00014', 2500, 25.00, 'cancelled', 'bank_transfer', '{"bank_name": "Capital One", "account_last4": "8901"}', 'Cancelling - will withdraw later', NULL, NULL, NOW() - INTERVAL '1 week', NOW() - INTERVAL '6 days', NULL, NULL);
