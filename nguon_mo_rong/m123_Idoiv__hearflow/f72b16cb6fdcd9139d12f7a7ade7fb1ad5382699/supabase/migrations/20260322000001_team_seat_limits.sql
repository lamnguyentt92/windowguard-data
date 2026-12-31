-- ============================================================================
-- Migration: Team Seat Limits
-- ============================================================================
-- Enforces per-subscription-tier team member limits as defense-in-depth.
-- 1. BEFORE INSERT trigger on users table to enforce seat cap
-- 2. Seat check inside accept_invitation RPC (closes TOCTOU race)
--
-- Limits must stay in sync with packages/shared/constants/team.ts:
--   free: 1, starter: 3, pro: 10, enterprise: unlimited
-- ============================================================================

-- ============================================================================
-- 1. Helper: get_team_seat_limit(subscription_tier)
-- ============================================================================
-- Returns the max team member count for a tier, or NULL for unlimited.

CREATE OR REPLACE FUNCTION public.get_team_seat_limit(p_tier TEXT)
RETURNS INT AS $$
BEGIN
  RETURN CASE p_tier
    WHEN 'free'       THEN 1
    WHEN 'starter'    THEN 3
    WHEN 'pro'        THEN 10
    WHEN 'enterprise' THEN NULL  -- unlimited
    -- DECISION: Unknown tiers fail OPEN (NULL = unlimited) for forward compatibility.
    -- Rationale: When a new tier is added in Stripe/config before this function is
    -- updated, existing companies on the new tier should not be blocked from adding
    -- members. The DB trigger is defense-in-depth behind the API-level check in
    -- packages/shared/constants/team.ts which is the primary enforcement point.
    -- If you prefer fail-closed, change NULL to 1 (most restrictive default).
    ELSE NULL
  END;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION public.get_team_seat_limit(TEXT) IS
  'Returns the max team members for a subscription tier. NULL = unlimited. '
  'Must stay in sync with packages/shared/constants/team.ts TEAM_MEMBER_LIMITS.';

-- ============================================================================
-- 2. BEFORE INSERT trigger on users to enforce seat limit
-- ============================================================================

CREATE OR REPLACE FUNCTION public.check_team_seat_limit()
RETURNS TRIGGER AS $$
DECLARE
  v_tier TEXT;
  v_limit INT;
  v_current_count INT;
BEGIN
  -- Look up the company's subscription tier
  SELECT subscription_tier INTO v_tier
  FROM companies
  WHERE id = NEW.company_id;

  IF NOT FOUND THEN
    -- Company doesn't exist; let the FK constraint handle it
    RETURN NEW;
  END IF;

  v_limit := get_team_seat_limit(v_tier);

  -- NULL limit = unlimited
  IF v_limit IS NULL THEN
    RETURN NEW;
  END IF;

  -- Count existing members in the company
  SELECT count(*) INTO v_current_count
  FROM users
  WHERE company_id = NEW.company_id;

  IF v_current_count >= v_limit THEN
    RAISE EXCEPTION 'Team seat limit reached: % plan allows up to % members',
      v_tier, v_limit
      USING ERRCODE = 'P0007';
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER enforce_team_seat_limit
  BEFORE INSERT ON users
  FOR EACH ROW
  EXECUTE FUNCTION check_team_seat_limit();

COMMENT ON FUNCTION public.check_team_seat_limit() IS
  'BEFORE INSERT trigger on users that enforces subscription-tier seat limits. '
  'Raises P0007 if the company has reached its member cap.';

-- ============================================================================
-- 3. Update accept_invitation RPC with seat check
-- ============================================================================
-- We recreate the function to add a seat-limit check before the INSERT.
-- The signature and grants remain the same.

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
  v_new_user_id UUID;
  v_seat_limit INT;
  v_member_count INT;
BEGIN
  -- 1. Look up and lock the invitation row
  SELECT i.*, c.name AS company_name, c.slug AS company_slug, c.subscription_tier
  INTO v_invitation
  FROM invitations i
  JOIN companies c ON c.id = i.company_id
  WHERE i.token_hash = p_token_hash
  FOR UPDATE OF i;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invalid invitation token'
      USING ERRCODE = 'P0002'; -- no_data_found
  END IF;

  -- 2. Check invitation status
  IF v_invitation.status != 'pending' THEN
    RAISE EXCEPTION 'Invitation has already been %', v_invitation.status
      USING ERRCODE = 'P0003';
  END IF;

  -- 3. Check expiration
  IF v_invitation.expires_at < NOW() THEN
    RAISE EXCEPTION 'Invitation has expired'
      USING ERRCODE = 'P0004';
  END IF;

  -- 4. Verify email matches
  IF lower(v_invitation.email) != lower(p_email) THEN
    RAISE EXCEPTION 'Email does not match invitation'
      USING ERRCODE = 'P0005';
  END IF;

  -- 5. Check if user already belongs to a company
  SELECT u.id, u.company_id INTO v_existing_user
  FROM users u WHERE u.auth_id = p_auth_id
  FOR UPDATE;

  IF FOUND AND v_existing_user.company_id IS NOT NULL THEN
    RAISE EXCEPTION 'User already belongs to a company'
      USING ERRCODE = 'P0006';
  END IF;

  -- 6. CHECK SEAT LIMIT (new — closes TOCTOU race between invite creation and acceptance)
  v_seat_limit := get_team_seat_limit(v_invitation.subscription_tier);
  IF v_seat_limit IS NOT NULL THEN
    SELECT count(*) INTO v_member_count
    FROM users
    WHERE company_id = v_invitation.company_id;

    IF v_member_count >= v_seat_limit THEN
      RAISE EXCEPTION 'Team seat limit reached: % plan allows up to % members',
        v_invitation.subscription_tier, v_seat_limit
        USING ERRCODE = 'P0007';
    END IF;
  END IF;

  -- 7. Create user row in the invited company (or update if orphaned row exists)
  IF FOUND THEN
    UPDATE users
    SET company_id = v_invitation.company_id,
        role = v_invitation.role,
        full_name = COALESCE(p_full_name, full_name),
        email = lower(p_email)
    WHERE id = v_existing_user.id
      AND company_id IS NULL
    RETURNING id INTO v_new_user_id;

    IF v_new_user_id IS NULL THEN
      RAISE EXCEPTION 'User was concurrently assigned to a company'
        USING ERRCODE = 'P0006';
    END IF;
  ELSE
    INSERT INTO users (auth_id, email, full_name, company_id, role)
    VALUES (p_auth_id, lower(p_email), p_full_name, v_invitation.company_id, v_invitation.role)
    RETURNING id INTO v_new_user_id;
  END IF;

  -- 8. Mark invitation as accepted
  UPDATE invitations
  SET status = 'accepted', accepted_at = NOW()
  WHERE id = v_invitation.id;

  -- 9. Return result
  RETURN QUERY
  SELECT
    v_new_user_id AS user_id,
    v_invitation.company_id,
    v_invitation.company_name,
    v_invitation.company_slug,
    v_invitation.role;
END;
$$;

-- Grants unchanged (service_role only, already set by 20260320000005)
