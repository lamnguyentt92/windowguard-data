-- ============================================================================
-- Fix: Signup hook 500 unexpected_failure for email/password signups
-- ============================================================================
-- PROBLEM: The `before_user_created` auth hook (hook_restrict_signup_by_email_domain)
-- crashes with a 500 `unexpected_failure` from GoTrue when processing email/password
-- signups (e.g., invited members using the signup form).
--
-- ROOT CAUSE:
--   1. `signup_email_domains` has FORCE ROW LEVEL SECURITY but no RLS policies.
--      In hosted Supabase, if the SECURITY DEFINER function owner doesn't have
--      BYPASSRLS, the SELECT query fails silently (returns 0 rows) or throws.
--   2. `supabase_auth_admin` (the role GoTrue uses to call hooks) has no SELECT
--      grant on `signup_email_domains`, so the SECURITY DEFINER function cannot
--      fall back to the caller's permissions.
--   3. The function has no exception handler, so any unexpected error crashes
--      the hook and GoTrue returns a 500 — blocking ALL email/password signups.
--
-- FIX:
--   1. Remove FORCE ROW LEVEL SECURITY from signup_email_domains (overkill;
--      the table is already locked down by GRANT restrictions).
--   2. Grant SELECT to supabase_auth_admin so the hook can always read rules.
--   3. Add EXCEPTION handler to the hook function so it fails open (allows
--      signup) on unexpected errors rather than crashing with 500.
--
-- IMPACT: Invited members can now sign up via email/password form.
-- Google OAuth signups were unaffected (different GoTrue code path).
--
-- REFERENCES: Production error Apr 1 2026 — AuthApiError 500 unexpected_failure
-- ============================================================================

-- ============================================================================
-- 1. Remove FORCE ROW LEVEL SECURITY from signup_email_domains
-- ============================================================================
-- FORCE RLS applies even to the table owner and superusers (unless BYPASSRLS).
-- This table is already protected by GRANTs (only service_role has access).
-- Regular RLS (without FORCE) is sufficient — the function owner (postgres /
-- supabase_admin) can read the table normally.
ALTER TABLE public.signup_email_domains NO FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 2. Grant SELECT to supabase_auth_admin
-- ============================================================================
-- GoTrue uses supabase_auth_admin to call auth hooks. The SECURITY DEFINER
-- function should bypass this, but granting SELECT provides defense-in-depth
-- in case the function owner loses BYPASSRLS in future Supabase updates.
GRANT SELECT ON public.signup_email_domains TO supabase_auth_admin;

-- ============================================================================
-- 3. Harden hook_restrict_signup_by_email_domain with exception handler
-- ============================================================================
-- Auth hooks must NEVER crash — a 500 blocks ALL signups of that type.
-- Strategy: fail open (allow signup) on unexpected errors, log the issue.
-- The domain restriction is defense-in-depth, not a critical security gate.
CREATE OR REPLACE FUNCTION public.hook_restrict_signup_by_email_domain(event jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  user_email TEXT;
  email_domain TEXT;
  domain_rule signup_email_domain_type;
  error_message TEXT;
  -- Allowlisted emails that bypass domain checks (e.g., Google OAuth verification)
  allowlisted_emails TEXT[] := ARRAY[
    'petyrmanderly.705732@gmail.com'
  ];
BEGIN
  -- Extract email and domain (lowercase for consistency)
  user_email := lower(event->'user'->>'email');
  email_domain := split_part(user_email, '@', 2);

  -- Check email-level allowlist first (bypasses domain restrictions)
  IF user_email = ANY(allowlisted_emails) THEN
    RETURN jsonb_build_object();
  END IF;

  -- Check if domain has a rule
  SELECT type INTO domain_rule
  FROM public.signup_email_domains
  WHERE domain = email_domain;

  -- Determine error message based on domain type
  CASE domain_rule
    WHEN 'personal' THEN
      error_message := 'Please sign in with your work email. Personal email domains aren''t supported.';
    WHEN 'competitor' THEN
      error_message := 'This email domain isn''t eligible for access.';
    WHEN 'disposable' THEN
      error_message := 'This email domain isn''t eligible for access.';
    ELSE
      error_message := NULL;
  END CASE;

  -- If domain is blocked, reject signup
  IF error_message IS NOT NULL THEN
    RETURN jsonb_build_object(
      'error', jsonb_build_object(
        'http_code', 403,
        'message', error_message
      )
    );
  END IF;

  -- Allow signup (no rule or explicitly allowed)
  RETURN jsonb_build_object();

EXCEPTION WHEN OTHERS THEN
  -- CRITICAL: Never crash the auth hook — that returns 500 and blocks ALL signups.
  -- Fail open: allow the signup and let downstream validation handle it.
  -- The domain check is defense-in-depth; signup availability checks and
  -- manual review can catch invalid domains.
  RAISE WARNING 'hook_restrict_signup_by_email_domain failed: % (SQLSTATE: %)', SQLERRM, SQLSTATE;
  RETURN jsonb_build_object();
END;
$$;
