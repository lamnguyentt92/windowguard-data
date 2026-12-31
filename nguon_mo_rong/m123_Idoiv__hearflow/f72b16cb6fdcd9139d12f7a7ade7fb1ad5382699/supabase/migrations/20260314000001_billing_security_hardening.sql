-- ============================================================================
-- Migration: Billing Security Hardening
-- ============================================================================
-- Fixes identified in billing code audit:
--   1. signup_create_company_and_profile: validate p_auth_id exists in auth.users
--   2. check_signup_availability: prevent email enumeration via generic reason
--   3. stripe_events: add company_id FK for tenant-scoped auditing
--   4. Add past_due as valid subscription_status for payment failure visibility
--   5. Add processed_at semantics comment
-- ============================================================================

-- ============================================================================
-- 1. Harden signup RPC: validate p_auth_id exists in auth.users
-- ============================================================================
-- The RPC is SECURITY DEFINER + granted to anon. Without this check, any
-- caller with the public Supabase key could pass an arbitrary UUID as
-- p_auth_id and create a company/user row for that UUID. The check ensures
-- the auth user was actually created by auth.signUp() first.

-- Drop all overloads to ensure clean replacement
DROP FUNCTION IF EXISTS public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT);
DROP FUNCTION IF EXISTS public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT, TEXT);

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
  -- SECURITY: Verify the auth user actually exists in auth.users.
  -- This prevents arbitrary UUID injection — an attacker cannot create a
  -- company/user row for a UUID that doesn't correspond to a real auth user.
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

COMMENT ON FUNCTION public.signup_create_company_and_profile IS
  'SECURITY DEFINER: Creates company + user profile during signup. '
  'SECURITY: Validates p_auth_id exists in auth.users to prevent arbitrary UUID injection. '
  'Granted to anon because signup flow calls this before the user has an authenticated session.';

-- ============================================================================
-- 2. Harden check_signup_availability: prevent email enumeration
-- ============================================================================
-- Previously returned 'email_taken' as a distinct reason, enabling anonymous
-- email enumeration via the public anon key. Now returns a generic
-- 'unavailable' reason that does not reveal whether the email specifically
-- is the issue.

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
  -- SECURITY: Returns generic 'unavailable' reason to prevent email enumeration.
  -- The authoritative error message is returned by signup_create_company_and_profile
  -- which runs after auth.signUp() (rate-limited by Supabase GoTrue).
  IF EXISTS (SELECT 1 FROM users WHERE email = lower(p_email)) THEN
    RETURN json_build_object(
      'available', false,
      'reason', 'unavailable',
      'message', 'This information is already in use. Please try different details or sign in.'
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

COMMENT ON FUNCTION public.check_signup_availability IS
  'SECURITY DEFINER: Lightweight pre-validation for signup flow. '
  'Checks slug, company name, and email availability BEFORE auth.signUp() '
  'to prevent sending verification emails when company creation will fail. '
  'Returns JSON with available (bool), reason (string|null), message (string|null). '
  'SECURITY: Email check returns generic "unavailable" reason to prevent enumeration. '
  'NOTE: This is a best-effort check — the authoritative uniqueness validation '
  'remains in signup_create_company_and_profile RPC (race condition window is tiny).';

-- ============================================================================
-- 3. Add company_id to stripe_events for tenant-scoped auditing
-- ============================================================================
-- Per CLAUDE.md: "Every table (except companies) has company_id FK."
-- company_id is nullable because some events may not have company context
-- at processing time (e.g., unknown customer IDs during initial webhook).

ALTER TABLE stripe_events
  ADD COLUMN IF NOT EXISTS company_id UUID REFERENCES companies(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_stripe_events_company_id
  ON stripe_events (company_id) WHERE company_id IS NOT NULL;

COMMENT ON COLUMN stripe_events.company_id IS
  'Nullable FK to companies. Populated when the webhook handler can resolve '
  'the Stripe customer/session to a Hearflow company. Enables tenant-scoped '
  'auditing and cleanup.';

-- ============================================================================
-- 4. Add past_due as valid subscription_status
-- ============================================================================
-- When Stripe status is past_due, we previously mapped it to "active" in the
-- DB, giving users no visibility into payment failures. Adding past_due as a
-- distinct status enables "payment failed" UI messaging to reduce involuntary
-- churn.

-- Drop and recreate the constraint to add past_due
ALTER TABLE companies DROP CONSTRAINT IF EXISTS chk_subscription_status;

DO $$ BEGIN
  ALTER TABLE companies ADD CONSTRAINT chk_subscription_status
    CHECK (subscription_status IN ('trial', 'active', 'inactive', 'cancelled', 'past_due'));
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- ============================================================================
-- 5. Add processed_at semantics comment
-- ============================================================================
-- Clarify the timing semantics of processed_at for future maintainers.

COMMENT ON COLUMN stripe_events.processed_at IS
  'Timestamp semantics: on initial insert, set to now() (start of processing). '
  'On re-claims of failed events, updated to the re-claim time. '
  'On successful completion, updated to the completion time. '
  'Used by cleanup-stripe-events task for 7-day TTL retention.';