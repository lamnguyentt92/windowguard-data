-- ============================================================================
-- Migration: OAuth & Signup Pro Trial Default
-- ============================================================================
-- Fixes two issues:
--   1. onboarding_setup_company_and_user (OAuth path) did not set trial fields
--      — new users got subscription_tier='free', no trial_ends_at
--   2. Both signup RPCs now default to 'pro' tier (was 'starter')
--
-- After this migration, ALL new signups (OAuth and email/password) get:
--   subscription_tier = 'pro'
--   subscription_status = 'trial'
--   trial_ends_at = now() + 14 days
-- Unless the user explicitly selects 'free' tier.
-- ============================================================================

-- ============================================================================
-- 1. Update onboarding_setup_company_and_user (OAuth path)
-- ============================================================================
-- Previously: INSERT INTO companies (name, slug) — no trial fields
-- Now: Accepts p_subscription_tier, sets subscription_status + trial_ends_at
-- Signature changes from 6 params to 7 params.

-- Drop old overloads to ensure clean replacement
DROP FUNCTION IF EXISTS public.onboarding_setup_company_and_user(UUID, TEXT, TEXT, TEXT, TEXT, UUID);

CREATE OR REPLACE FUNCTION onboarding_setup_company_and_user(
  p_auth_id UUID,
  p_email TEXT,
  p_full_name TEXT,
  p_company_name TEXT,
  p_slug TEXT,
  p_existing_user_id UUID DEFAULT NULL,
  p_subscription_tier TEXT DEFAULT 'pro'
)
RETURNS TABLE (
  company_id UUID,
  company_name TEXT,
  company_slug TEXT,
  user_id UUID
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_id UUID;
  v_user_id UUID;
  v_existing_slug_count INT;
  v_recent_company_count INT;
  v_tier TEXT;
BEGIN
  -- Validate inputs
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'Auth ID must not be null';
  END IF;

  -- SECURITY: Verify the auth user actually exists in auth.users.
  -- Prevents arbitrary UUID injection — matches signup_create_company_and_profile.
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = p_auth_id) THEN
    RAISE EXCEPTION 'Invalid auth_id: user does not exist' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_email IS NULL OR p_email = '' THEN
    RAISE EXCEPTION 'Email must not be null or empty';
  END IF;
  IF p_company_name IS NULL OR p_company_name = '' THEN
    RAISE EXCEPTION 'Company name must not be null or empty';
  END IF;
  IF p_slug IS NULL OR p_slug = '' THEN
    RAISE EXCEPTION 'Slug must not be null or empty';
  END IF;

  -- Validate and coerce subscription tier
  v_tier := coalesce(p_subscription_tier, 'pro');
  IF v_tier NOT IN ('free', 'starter', 'pro') THEN
    RAISE EXCEPTION 'Invalid subscription tier: %', v_tier USING ERRCODE = 'invalid_parameter_value';
  END IF;

  -- M9: DB-level rate limit — prevent rapid company creation spam
  -- Check if this auth_id created a company in the last 60 seconds
  SELECT COUNT(*) INTO v_recent_company_count
  FROM users u
  JOIN companies c ON c.id = u.company_id
  WHERE u.auth_id = p_auth_id
    AND c.created_at > (now() - interval '60 seconds');

  IF v_recent_company_count > 0 THEN
    RAISE EXCEPTION 'Rate limit: please wait before creating another company';
  END IF;

  -- Check slug uniqueness
  SELECT COUNT(*) INTO v_existing_slug_count
  FROM companies
  WHERE slug = p_slug;

  IF v_existing_slug_count > 0 THEN
    RAISE EXCEPTION 'Company slug already taken: %', p_slug;
  END IF;

  -- Create the company with trial fields (matches signup_create_company_and_profile)
  -- Free tier: no trial. Paid tiers: 14-day trial.
  INSERT INTO companies (name, slug, subscription_status, subscription_tier, trial_ends_at)
  VALUES (
    p_company_name,
    p_slug,
    CASE WHEN v_tier = 'free' THEN 'active' ELSE 'trial' END,
    v_tier,
    CASE WHEN v_tier = 'free' THEN NULL ELSE now() + interval '14 days' END
  )
  RETURNING id INTO v_company_id;

  -- Create or update the user record
  IF p_existing_user_id IS NOT NULL THEN
    -- Update existing user to link to new company
    UPDATE users
    SET company_id = v_company_id,
        full_name = COALESCE(p_full_name, full_name),
        auth_id = p_auth_id,
        updated_at = now()
    WHERE id = p_existing_user_id
    RETURNING id INTO v_user_id;

    IF v_user_id IS NULL THEN
      RAISE EXCEPTION 'Existing user not found: %', p_existing_user_id;
    END IF;
  ELSE
    -- Create new user
    INSERT INTO users (auth_id, company_id, email, full_name, role)
    VALUES (p_auth_id, v_company_id, lower(p_email), p_full_name, 'owner')
    RETURNING id INTO v_user_id;
  END IF;

  RETURN QUERY SELECT v_company_id, p_company_name, p_slug, v_user_id;
END;
$$;

-- Grant to service_role and authenticated (not anon — setup.ts uses service client)
GRANT EXECUTE ON FUNCTION public.onboarding_setup_company_and_user(UUID, TEXT, TEXT, TEXT, TEXT, UUID, TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.onboarding_setup_company_and_user(UUID, TEXT, TEXT, TEXT, TEXT, UUID, TEXT) TO authenticated;

COMMENT ON FUNCTION public.onboarding_setup_company_and_user IS
  'SECURITY DEFINER: Creates company + user profile during OAuth onboarding. '
  'Now sets subscription_tier, subscription_status, and trial_ends_at consistently '
  'with signup_create_company_and_profile. Default tier is pro (14-day trial). '
  'Includes M9 DB-level rate limiting from production readiness audit.';

-- ============================================================================
-- 2. Update signup_create_company_and_profile default tier to 'pro'
-- ============================================================================
-- Previously: DEFAULT 'starter'
-- Now: DEFAULT 'pro'

-- Drop all overloads to ensure clean replacement
DROP FUNCTION IF EXISTS public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT);
DROP FUNCTION IF EXISTS public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.signup_create_company_and_profile(
  p_auth_id UUID,
  p_email TEXT,
  p_full_name TEXT,
  p_company_name TEXT,
  p_slug TEXT,
  p_subscription_tier TEXT DEFAULT 'pro'
)
RETURNS TABLE (
  company_id UUID,
  company_name TEXT,
  company_slug TEXT,
  user_id UUID
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_id UUID;
  v_user_id UUID;
  v_tier TEXT;
BEGIN
  -- SECURITY: Verify the auth user actually exists in auth.users.
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'auth_id is required' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = p_auth_id) THEN
    RAISE EXCEPTION 'Invalid auth_id: user does not exist' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_email IS NULL OR length(trim(p_email)) = 0 THEN
    RAISE EXCEPTION 'email is required' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_company_name IS NULL OR length(trim(p_company_name)) = 0 THEN
    RAISE EXCEPTION 'company_name is required' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_slug IS NULL OR length(p_slug) < 3 THEN
    RAISE EXCEPTION 'slug must be at least 3 characters' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF NOT (p_slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$') THEN
    RAISE EXCEPTION 'Invalid slug format' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  -- Validate and coerce subscription tier
  v_tier := coalesce(p_subscription_tier, 'pro');
  IF v_tier NOT IN ('free', 'starter', 'pro') THEN
    RAISE EXCEPTION 'Invalid subscription tier: %', v_tier USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF EXISTS (SELECT 1 FROM users WHERE auth_id = p_auth_id) THEN
    RAISE EXCEPTION 'User profile already exists' USING ERRCODE = 'unique_violation';
  END IF;

  IF EXISTS (SELECT 1 FROM users WHERE email = lower(p_email)) THEN
    RAISE EXCEPTION 'Email already registered' USING ERRCODE = 'unique_violation';
  END IF;

  IF EXISTS (SELECT 1 FROM companies WHERE slug = p_slug) THEN
    RAISE EXCEPTION 'Company slug already taken' USING ERRCODE = 'unique_violation';
  END IF;

  IF EXISTS (SELECT 1 FROM companies WHERE lower(name) = lower(p_company_name)) THEN
    RAISE EXCEPTION 'Company name already taken' USING ERRCODE = 'unique_violation';
  END IF;

  -- Free tier: no trial. Paid tiers: 14-day trial.
  INSERT INTO companies (name, slug, subscription_status, subscription_tier, trial_ends_at)
  VALUES (
    p_company_name,
    p_slug,
    CASE WHEN v_tier = 'free' THEN 'active' ELSE 'trial' END,
    v_tier,
    CASE WHEN v_tier = 'free' THEN NULL ELSE now() + interval '14 days' END
  )
  RETURNING id INTO v_company_id;

  INSERT INTO users (auth_id, company_id, email, full_name, role)
  VALUES (p_auth_id, v_company_id, lower(p_email), p_full_name, 'owner')
  RETURNING id INTO v_user_id;

  RETURN QUERY SELECT v_company_id, p_company_name, p_slug, v_user_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT, TEXT) TO anon;
GRANT EXECUTE ON FUNCTION public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT, TEXT) TO authenticated;

COMMENT ON FUNCTION public.signup_create_company_and_profile IS
  'SECURITY DEFINER: Creates company + user profile during email/password signup. '
  'SECURITY: Validates p_auth_id exists in auth.users to prevent arbitrary UUID injection. '
  'Default tier changed from starter to pro (14-day trial). '
  'Granted to anon because signup flow calls this before the user has an authenticated session.';
