-- Fix: Grant service_role access to stripe_events table
-- 
-- The stripe_events table was created with RLS enabled and no policies
-- (intentionally denying anon/authenticated access). However, the migration
-- was missing explicit GRANT statements for service_role, causing
-- "permission denied for table stripe_events" (42501) on all webhook inserts.
--
-- The billing webhook handler uses createServiceClient("billing/webhook")
-- which authenticates as service_role. service_role bypasses RLS but still
-- needs table-level GRANT permissions.

GRANT SELECT, INSERT, UPDATE ON TABLE stripe_events TO service_role;
