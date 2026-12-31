-- ============================================================================
-- Restore FORCE ROW LEVEL SECURITY on signup_email_domains
-- ============================================================================
-- Migration 20260401100000 removed FORCE RLS to fix the auth hook 500 error.
-- However, our security policy requires ALL public tables to have FORCE RLS
-- (verified by 11_force_rls_and_split_policies.test.sql).
--
-- The original issue was that FORCE RLS with no policies blocked reads even
-- for the SECURITY DEFINER function owner on hosted Supabase. The fix is to
-- keep FORCE RLS but add a permissive SELECT policy. This is safe because:
--   - Only service_role and supabase_auth_admin have SELECT grants
--   - The policy allows reads for any role that already has the GRANT
--   - The auth hook function (SECURITY DEFINER) will satisfy the policy
-- ============================================================================

-- Re-enable FORCE RLS
ALTER TABLE public.signup_email_domains FORCE ROW LEVEL SECURITY;

-- Add a permissive SELECT policy so roles with SELECT grants can read.
-- Access is still restricted by GRANTs (only service_role and supabase_auth_admin).
CREATE POLICY "signup_email_domains_select"
  ON public.signup_email_domains
  FOR SELECT
  USING (true);
