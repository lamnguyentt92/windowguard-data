-- ============================================================================
-- Migration: Stripe Billing Support
-- ============================================================================
-- 1. Add Stripe columns to companies table
-- 2. Create stripe_events idempotency table
-- 3. Fix signup RPC to set trial_ends_at
-- 4. Add subscription_tier to get_authenticated_user_profile
-- ============================================================================

-- ============================================================================
-- 1. Add Stripe columns to companies
-- ============================================================================

ALTER TABLE companies
  ADD COLUMN IF NOT EXISTS stripe_customer_id TEXT UNIQUE,
  ADD COLUMN IF NOT EXISTS stripe_subscription_id TEXT UNIQUE;

-- Enforce valid subscription tier and status values at the DB level
-- Use DO blocks for idempotent constraint creation (PostgreSQL has no IF NOT EXISTS for constraints)
DO $$ BEGIN
  ALTER TABLE companies ADD CONSTRAINT chk_subscription_tier
    CHECK (subscription_tier IN ('free', 'starter', 'pro', 'enterprise'));
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE companies ADD CONSTRAINT chk_subscription_status
    CHECK (subscription_status IN ('trial', 'active', 'inactive', 'cancelled'));
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- ============================================================================
-- 2. Webhook idempotency table
-- ============================================================================

CREATE TABLE IF NOT EXISTS stripe_events (
  event_id TEXT PRIMARY KEY,
  event_type TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'processing',
  processed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Index for retrying failed events
CREATE INDEX IF NOT EXISTS idx_stripe_events_status ON stripe_events (status) WHERE status = 'failed';

-- Index on processed_at for efficient TTL cleanup (7-day retention).
-- Stripe retries webhooks for max 72 hours, so events older than 7 days are safe to purge.
CREATE INDEX IF NOT EXISTS idx_stripe_events_processed_at ON stripe_events (processed_at);

ALTER TABLE stripe_events ENABLE ROW LEVEL SECURITY;
-- No policies = deny all user access. Only service role writes.

COMMENT ON TABLE stripe_events IS
  'Idempotency table for Stripe webhook events. Prevents double-processing. Service role access only.';

-- ============================================================================
-- 3. Fix signup RPC to set trial_ends_at
-- ============================================================================

-- Drop old 5-parameter overload so callers use the new 6-parameter signature
DROP FUNCTION IF EXISTS public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.signup_create_company_and_profile(
  p_auth_id UUID,
  p_email TEXT,
  p_full_name TEXT,
  p_company_name TEXT,
  p_slug TEXT,
  p_subscription_tier TEXT DEFAULT 'starter'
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
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'auth_id is required' USING ERRCODE = 'invalid_parameter_value';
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
  v_tier := coalesce(p_subscription_tier, 'starter');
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

-- ============================================================================
-- 4. Add subscription_tier to get_authenticated_user_profile
-- ============================================================================
-- CREATE OR REPLACE cannot change RETURNS TABLE signature, so we must DROP first.

DROP FUNCTION IF EXISTS public.get_authenticated_user_profile(UUID);

CREATE FUNCTION public.get_authenticated_user_profile(p_auth_id UUID)
RETURNS TABLE (
  id UUID,
  email TEXT,
  full_name TEXT,
  role TEXT,
  company_id UUID,
  company_name TEXT,
  company_slug TEXT,
  subscription_tier TEXT,
  subscription_status TEXT,
  trial_ends_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- SECURITY: Ensure caller can only access their own profile
  -- auth.uid() returns NULL for service_role, so service_role bypasses this check
  IF auth.uid() IS NOT NULL THEN
    IF p_auth_id IS NULL OR p_auth_id != auth.uid() THEN
      RAISE EXCEPTION 'Access denied: cannot access another user''s profile';
    END IF;
  END IF;

  RETURN QUERY
  SELECT
    u.id,
    u.email,
    u.full_name,
    u.role,
    u.company_id,
    c.name AS company_name,
    c.slug AS company_slug,
    c.subscription_tier,
    c.subscription_status,
    c.trial_ends_at
  FROM public.users u
  LEFT JOIN public.companies c ON c.id = u.company_id
  WHERE u.auth_id = p_auth_id;
END;
$$;

COMMENT ON FUNCTION public.get_authenticated_user_profile IS
  'Securely fetches user profile after authentication. SECURITY: Validates p_auth_id matches auth.uid() for authenticated users; service_role bypasses this check for workers/tests. SECURITY DEFINER bypasses RLS timing issues during login.';

-- Revoke from PUBLIC first (implicit inclusion of all roles)
REVOKE EXECUTE ON FUNCTION public.get_authenticated_user_profile FROM public;
-- Explicit revoke from anon
REVOKE EXECUTE ON FUNCTION public.get_authenticated_user_profile FROM anon;
-- Grant to authenticated and service_role
GRANT EXECUTE ON FUNCTION public.get_authenticated_user_profile TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_authenticated_user_profile TO service_role;
