-- ============================================================================
-- Migration: Grants, signup availability check, and OAuth hardening
-- ============================================================================
-- Combined migration covering three related fixes:
--   1. Grant api_keys table privileges to authenticated role
--   2. Add check_signup_availability RPC for pre-validation
--   3. Force RLS on OAuth tables + revoke unsafe RPC grant
-- ============================================================================

-- ============================================================
-- 1. Grant api_keys table privileges to authenticated role
-- ============================================================
-- The RLS policies were created but the base GRANT was missing, causing
-- all queries from authenticated users to fail with a permission error.
-- Sentry: [API Keys] Failed to list API keys (GET /api/v1/api-keys)

GRANT SELECT, INSERT, UPDATE ON public.api_keys TO authenticated;

-- ============================================================
-- 2. check_signup_availability RPC
-- ============================================================
-- Lightweight pre-validation function for the signup flow.
-- Called BEFORE auth.signUp() to prevent creating an auth user (and sending
-- a verification email) when company/email validation will fail in the
-- subsequent signup_create_company_and_profile RPC.
--
-- Without this check, auth.signUp() sends a verification email atomically,
-- and then the RPC rejects the company creation — leaving the user with a
-- contradictory UX: error on screen + verification email in inbox.
--
-- SECURITY: SECURITY DEFINER so the anon role can query companies/users
-- tables (which are not directly accessible to anon via RLS).

CREATE OR REPLACE FUNCTION public.check_signup_availability(
  p_slug TEXT,
  p_company_name TEXT,
  p_email TEXT
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result JSON;
BEGIN
  -- Validate inputs
  IF p_slug IS NULL OR length(p_slug) < 3 THEN
    RETURN json_build_object(
      'available', false,
      'reason', 'invalid_slug',
      'message', 'Company name must contain at least 3 alphanumeric characters.'
    );
  END IF;

  IF p_company_name IS NULL OR length(trim(p_company_name)) = 0 THEN
    RETURN json_build_object(
      'available', false,
      'reason', 'invalid_company_name',
      'message', 'Company name is required.'
    );
  END IF;

  IF p_email IS NULL OR length(trim(p_email)) = 0 THEN
    RETURN json_build_object(
      'available', false,
      'reason', 'invalid_email',
      'message', 'Email is required.'
    );
  END IF;

  -- Check slug uniqueness
  IF EXISTS (SELECT 1 FROM companies WHERE slug = p_slug) THEN
    RETURN json_build_object(
      'available', false,
      'reason', 'slug_taken',
      'message', 'Company name already taken. Please choose a different name.'
    );
  END IF;

  -- Check company name uniqueness (case-insensitive)
  IF EXISTS (SELECT 1 FROM companies WHERE lower(name) = lower(p_company_name)) THEN
    RETURN json_build_object(
      'available', false,
      'reason', 'company_name_taken',
      'message', 'Company name already taken. Please choose a different name.'
    );
  END IF;

  -- Check email uniqueness in public.users
  IF EXISTS (SELECT 1 FROM users WHERE email = lower(p_email)) THEN
    RETURN json_build_object(
      'available', false,
      'reason', 'email_taken',
      'message', 'Email already registered. Please use a different email or log in.'
    );
  END IF;

  -- All checks passed
  RETURN json_build_object(
    'available', true,
    'reason', null,
    'message', null
  );
END;
$$;

-- Grant to anon (signup happens before authentication)
GRANT EXECUTE ON FUNCTION public.check_signup_availability(TEXT, TEXT, TEXT) TO anon;
GRANT EXECUTE ON FUNCTION public.check_signup_availability(TEXT, TEXT, TEXT) TO authenticated;

COMMENT ON FUNCTION public.check_signup_availability IS
  'SECURITY DEFINER: Lightweight pre-validation for signup flow. '
  'Checks slug, company name, and email availability BEFORE auth.signUp() '
  'to prevent sending verification emails when company creation will fail. '
  'Returns JSON with available (bool), reason (string|null), message (string|null). '
  'NOTE: This is a best-effort check — the authoritative uniqueness validation '
  'remains in signup_create_company_and_profile RPC (race condition window is tiny).';

-- ============================================================
-- 3. OAuth FORCE RLS + insert_api_key_if_under_limit hardening
-- ============================================================
-- a) Add FORCE ROW LEVEL SECURITY to OAuth tables (defense-in-depth:
--    prevents table owners from silently bypassing RLS).
-- b) Revoke `authenticated` grant from insert_api_key_if_under_limit
--    (the function accepts caller-supplied company_id/user_id without
--    validating auth.uid(), so direct RPC calls could create keys for
--    other tenants). Only service_role should call this function.

ALTER TABLE api_keys FORCE ROW LEVEL SECURITY;
ALTER TABLE oauth_clients FORCE ROW LEVEL SECURITY;
ALTER TABLE oauth_authorization_codes FORCE ROW LEVEL SECURITY;
ALTER TABLE oauth_tokens FORCE ROW LEVEL SECURITY;

-- Also harden ai_kill_switches (added in 20260312100000 without FORCE)
ALTER TABLE ai_kill_switches FORCE ROW LEVEL SECURITY;

REVOKE EXECUTE ON FUNCTION public.insert_api_key_if_under_limit(UUID, UUID, TEXT, TEXT, TEXT, TEXT[], TIMESTAMPTZ, INT) FROM authenticated;
