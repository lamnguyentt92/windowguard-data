-- ============================================================================
-- Migration: Add billing_period and trial_warning_sent_at to companies
-- ============================================================================
-- U3/U4 fix: Persist the billing period (monthly/annual) so the subscription
-- page can display the correct price. Populated from Stripe subscription
-- interval during checkout/webhook and backfilled for existing subscribers.
--
-- E2 fix: trial_warning_sent_at ensures the 3-day trial warning email is
-- sent exactly once per company (idempotency guard).
-- ============================================================================

-- 1. Add billing_period column
ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS billing_period TEXT DEFAULT NULL;

-- Constraint: billing_period must be a valid value when set
DO $$ BEGIN
  ALTER TABLE public.companies
    ADD CONSTRAINT chk_billing_period
    CHECK (billing_period IS NULL OR billing_period IN ('monthly', 'annual'));
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

COMMENT ON COLUMN public.companies.billing_period IS
  'Billing interval for the current Stripe subscription: monthly or annual. NULL for free tier, app-managed trials without a Stripe subscription, and legacy rows pending backfill.';

-- 2. Add trial_warning_sent_at column
ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS trial_warning_sent_at TIMESTAMPTZ DEFAULT NULL;

COMMENT ON COLUMN public.companies.trial_warning_sent_at IS
  'Timestamp when the 3-day trial expiry warning email was sent. NULL = not yet sent. Used as an idempotency guard to avoid duplicate emails.';

-- 3. Update get_authenticated_user_profile to include billing_period
-- This is consumed by the subscription settings page via getPageAuthContext.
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
  trial_ends_at TIMESTAMPTZ,
  billing_period TEXT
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
    c.trial_ends_at,
    c.billing_period
  FROM public.users u
  LEFT JOIN public.companies c ON c.id = u.company_id
  WHERE u.auth_id = p_auth_id;
END;
$$;

COMMENT ON FUNCTION public.get_authenticated_user_profile(uuid) IS
  'Securely fetches user profile after authentication. SECURITY: Validates p_auth_id matches auth.uid() for authenticated users; service_role bypasses this check for workers/tests. SECURITY DEFINER bypasses RLS timing issues during login.';

-- Revoke from PUBLIC first (implicit inclusion of all roles)
REVOKE EXECUTE ON FUNCTION public.get_authenticated_user_profile(uuid) FROM public;
-- Explicit revoke from anon
REVOKE EXECUTE ON FUNCTION public.get_authenticated_user_profile(uuid) FROM anon;

-- Grant to authenticated and service_role (same as original)
GRANT EXECUTE ON FUNCTION public.get_authenticated_user_profile(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_authenticated_user_profile(uuid) TO service_role;
