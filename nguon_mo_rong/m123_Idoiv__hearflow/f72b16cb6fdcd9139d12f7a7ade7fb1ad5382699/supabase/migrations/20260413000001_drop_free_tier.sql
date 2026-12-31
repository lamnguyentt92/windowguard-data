-- ============================================================================
-- Migration: Drop 'free' subscription tier
-- ============================================================================
-- Removes the 'free' tier across the data model:
--   1. Asserts no company rows are on the 'free' tier (abort if any exist)
--   2. Drops & re-adds the CHECK constraint on companies.subscription_tier
--   3. Changes column DEFAULT from 'free' to 'starter'
--   4. Drops & re-adds the CHECK on companies.pending_subscription_tier
--   5. Replaces DB functions that encode the 'free' tier
--
-- After this migration, subscription_tier ∈ {'starter','pro','enterprise'}.
-- Paywall gating is done via subscription_status ∈ {'inactive','cancelled'}
-- in the application layer (see core/billing/isBlocked.ts).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Safety pre-check — abort if any companies are still on the 'free' tier
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_free_count BIGINT;
BEGIN
  SELECT count(*) INTO v_free_count
  FROM public.companies
  WHERE subscription_tier = 'free';

  IF v_free_count > 0 THEN
    RAISE EXCEPTION
      'Cannot drop free tier: % company rows still have subscription_tier = ''free''. Migrate them first.',
      v_free_count
      USING ERRCODE = 'check_violation';
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 2. Rebuild CHECK constraint on companies.subscription_tier
-- ----------------------------------------------------------------------------
-- The constraint created in 20260309000002_stripe_billing.sql is named
-- explicitly there; earlier migrations used inline CHECKs which generate
-- auto-named constraints. Drop any matching constraint defensively.
DO $$
DECLARE
  v_constraint_name TEXT;
BEGIN
  FOR v_constraint_name IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.companies'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%subscription_tier%'
      AND pg_get_constraintdef(oid) NOT ILIKE '%pending_subscription_tier%'
  LOOP
    EXECUTE format('ALTER TABLE public.companies DROP CONSTRAINT %I', v_constraint_name);
  END LOOP;
END $$;

ALTER TABLE public.companies
  ADD CONSTRAINT companies_subscription_tier_check
  CHECK (subscription_tier IN ('starter', 'pro', 'enterprise'));

-- ----------------------------------------------------------------------------
-- 3. Change column DEFAULT from 'free' to 'starter'
-- ----------------------------------------------------------------------------
ALTER TABLE public.companies
  ALTER COLUMN subscription_tier SET DEFAULT 'starter';

-- ----------------------------------------------------------------------------
-- 4. Rebuild CHECK on companies.pending_subscription_tier
-- ----------------------------------------------------------------------------
-- Added in 20260325000004_pending_downgrade_columns.sql as
-- `pending_subscription_tier IN ('free', 'starter', 'pro', 'enterprise')`.
DO $$
DECLARE
  v_constraint_name TEXT;
BEGIN
  FOR v_constraint_name IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.companies'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%pending_subscription_tier%'
  LOOP
    EXECUTE format('ALTER TABLE public.companies DROP CONSTRAINT %I', v_constraint_name);
  END LOOP;
END $$;

ALTER TABLE public.companies
  ADD CONSTRAINT companies_pending_subscription_tier_check
  CHECK (pending_subscription_tier IS NULL
         OR pending_subscription_tier IN ('starter', 'pro', 'enterprise'));

-- ----------------------------------------------------------------------------
-- 5a. get_team_seat_limit: drop 'free' row from the CASE
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_team_seat_limit(p_tier TEXT)
RETURNS INT AS $$
BEGIN
  RETURN CASE p_tier
    WHEN 'starter'    THEN 3
    WHEN 'pro'        THEN 10
    WHEN 'enterprise' THEN NULL  -- unlimited
    ELSE NULL
  END;
END;
$$ LANGUAGE plpgsql IMMUTABLE SET search_path = '';

-- ----------------------------------------------------------------------------
-- 5b. accept_invitation: paywalled companies return NULL effective tier so
--     invitations are blocked by the callers (no silent downgrade to 'free')
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.accept_invitation(
  p_token_hash TEXT,
  p_auth_id UUID,
  p_email TEXT,
  p_full_name TEXT DEFAULT NULL
)
RETURNS TABLE (
  user_id UUID,
  company_id UUID,
  company_name TEXT,
  company_slug TEXT,
  role TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_invitation RECORD;
  v_existing_user RECORD;
  v_has_existing_user BOOLEAN := FALSE;
  v_new_user_id UUID;
  v_seat_limit INT;
  v_member_count INT;
BEGIN
  SELECT i.*, c.name AS c_name, c.slug AS c_slug,
         c.subscription_tier, c.subscription_status
  INTO v_invitation
  FROM invitations i
  JOIN companies c ON c.id = i.company_id
  WHERE i.token_hash = p_token_hash
  FOR UPDATE OF i;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invalid invitation token' USING ERRCODE = 'P0002';
  END IF;

  IF v_invitation.status != 'pending' THEN
    RAISE EXCEPTION 'Invitation has already been %', v_invitation.status
      USING ERRCODE = 'P0003';
  END IF;

  IF v_invitation.expires_at < NOW() THEN
    RAISE EXCEPTION 'Invitation has expired' USING ERRCODE = 'P0004';
  END IF;

  IF lower(v_invitation.email) != lower(p_email) THEN
    RAISE EXCEPTION 'Email does not match invitation' USING ERRCODE = 'P0005';
  END IF;

  SELECT u.id, u.company_id INTO v_existing_user
  FROM users u WHERE u.auth_id = p_auth_id
  FOR UPDATE;

  v_has_existing_user := FOUND;

  IF v_has_existing_user AND v_existing_user.company_id IS NOT NULL THEN
    RAISE EXCEPTION 'User already belongs to a company' USING ERRCODE = 'P0006';
  END IF;

  -- Paywall gate: a cancelled/inactive company cannot accept invitations.
  IF v_invitation.subscription_status IN ('cancelled', 'inactive') THEN
    RAISE EXCEPTION 'Company subscription is not active'
      USING ERRCODE = 'P0008';
  END IF;

  v_seat_limit := get_team_seat_limit(v_invitation.subscription_tier);
  IF v_seat_limit IS NOT NULL THEN
    SELECT count(*) INTO v_member_count
    FROM users u
    WHERE u.company_id = v_invitation.company_id;

    IF v_member_count >= v_seat_limit THEN
      RAISE EXCEPTION 'Team seat limit reached: % plan allows up to % members',
        v_invitation.subscription_tier, v_seat_limit
        USING ERRCODE = 'P0007';
    END IF;
  END IF;

  IF v_has_existing_user THEN
    UPDATE users u2
    SET company_id = v_invitation.company_id,
        role = v_invitation.role,
        full_name = COALESCE(p_full_name, u2.full_name),
        email = lower(p_email)
    WHERE u2.id = v_existing_user.id
      AND u2.company_id IS NULL
    RETURNING u2.id INTO v_new_user_id;
  ELSE
    INSERT INTO users (auth_id, company_id, email, full_name, role)
    VALUES (p_auth_id, v_invitation.company_id, lower(p_email), p_full_name, v_invitation.role)
    RETURNING id INTO v_new_user_id;
  END IF;

  UPDATE invitations
  SET status = 'accepted', accepted_at = NOW()
  WHERE token_hash = p_token_hash;

  RETURN QUERY
    SELECT v_new_user_id, v_invitation.company_id, v_invitation.c_name, v_invitation.c_slug, v_invitation.role;
END;
$$;

-- ----------------------------------------------------------------------------
-- 5c. signup_create_company_and_profile: always 14-day trial (no free branch)
-- ----------------------------------------------------------------------------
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

  v_tier := coalesce(p_subscription_tier, 'pro');
  IF v_tier NOT IN ('starter', 'pro') THEN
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

  -- All new signups get a 14-day trial on the selected paid tier.
  INSERT INTO companies (name, slug, subscription_status, subscription_tier, trial_ends_at)
  VALUES (p_company_name, p_slug, 'trial', v_tier, now() + interval '14 days')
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
  'All new signups receive a 14-day trial on the selected tier (starter or pro; default pro). '
  'Validates p_auth_id exists in auth.users to prevent arbitrary UUID injection.';

-- ----------------------------------------------------------------------------
-- 5d. onboarding_setup_company_and_user (OAuth path): same treatment
-- ----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.onboarding_setup_company_and_user(UUID, TEXT, TEXT, TEXT, TEXT, UUID, TEXT);

CREATE OR REPLACE FUNCTION public.onboarding_setup_company_and_user(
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
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'Auth ID must not be null';
  END IF;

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

  v_tier := coalesce(p_subscription_tier, 'pro');
  IF v_tier NOT IN ('starter', 'pro') THEN
    RAISE EXCEPTION 'Invalid subscription tier: %', v_tier USING ERRCODE = 'invalid_parameter_value';
  END IF;

  SELECT COUNT(*) INTO v_recent_company_count
  FROM users u
  JOIN companies c ON c.id = u.company_id
  WHERE u.auth_id = p_auth_id
    AND c.created_at > (now() - interval '60 seconds');

  IF v_recent_company_count > 0 THEN
    RAISE EXCEPTION 'Rate limit: please wait before creating another company';
  END IF;

  SELECT COUNT(*) INTO v_existing_slug_count
  FROM companies
  WHERE slug = p_slug;

  IF v_existing_slug_count > 0 THEN
    RAISE EXCEPTION 'Company slug already taken: %', p_slug;
  END IF;

  -- All new signups get a 14-day trial on the selected paid tier.
  INSERT INTO companies (name, slug, subscription_status, subscription_tier, trial_ends_at)
  VALUES (p_company_name, p_slug, 'trial', v_tier, now() + interval '14 days')
  RETURNING id INTO v_company_id;

  IF p_existing_user_id IS NOT NULL THEN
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
    INSERT INTO users (auth_id, company_id, email, full_name, role)
    VALUES (p_auth_id, v_company_id, lower(p_email), p_full_name, 'owner')
    RETURNING id INTO v_user_id;
  END IF;

  RETURN QUERY SELECT v_company_id, p_company_name, p_slug, v_user_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.onboarding_setup_company_and_user(UUID, TEXT, TEXT, TEXT, TEXT, UUID, TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.onboarding_setup_company_and_user(UUID, TEXT, TEXT, TEXT, TEXT, UUID, TEXT) TO authenticated;

COMMENT ON FUNCTION public.onboarding_setup_company_and_user IS
  'SECURITY DEFINER: Creates company + user profile during OAuth onboarding. '
  'All new signups receive a 14-day trial on the selected tier (starter or pro; default pro). '
  'Free tier removed; paywall gate is via subscription_status.';
