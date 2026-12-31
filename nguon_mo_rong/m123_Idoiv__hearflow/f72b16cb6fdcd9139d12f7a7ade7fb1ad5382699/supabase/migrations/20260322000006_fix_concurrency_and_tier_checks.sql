-- ============================================================================
-- Migration: Fix concurrency races and effective-tier enforcement
-- ============================================================================
-- 1. check_team_seat_limit: lock company row before counting (TOCTOU fix)
-- 2. prevent_last_owner_removal: monitor company_id changes + row-level lock
-- 3. insert_invitation_within_seat_limit: expire ALL company-wide stale invites
-- 4. accept_invitation: compute effective tier (downgraded companies → 'free')
-- ============================================================================

-- ============================================================================
-- 1. Fix check_team_seat_limit: lock company row to serialize concurrent INSERTs
-- ============================================================================

CREATE OR REPLACE FUNCTION public.check_team_seat_limit()
RETURNS TRIGGER AS $$
DECLARE
  v_tier TEXT;
  v_limit INT;
  v_current_count INT;
BEGIN
  -- Lock the company row to serialize concurrent user inserts
  SELECT subscription_tier INTO v_tier
  FROM companies
  WHERE id = NEW.company_id
  FOR UPDATE;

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

-- ============================================================================
-- 2. Fix prevent_last_owner_removal: monitor company_id + row-level lock
-- ============================================================================

CREATE OR REPLACE FUNCTION public.prevent_last_owner_removal()
RETURNS TRIGGER AS $$
DECLARE
  v_owner_count INT;
BEGIN
  -- Only check when deleting/demoting an owner
  IF TG_OP = 'DELETE' AND OLD.role != 'owner' THEN
    RETURN OLD;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    -- Only run guard when OLD.role = 'owner' AND either role is changing
    -- or company_id is changing (prevents moving the sole owner to another company)
    IF OLD.role != 'owner' THEN
      RETURN NEW;
    END IF;
    IF NEW.role = 'owner' AND OLD.company_id = NEW.company_id THEN
      RETURN NEW;
    END IF;
  END IF;

  -- Lock the parent company row to serialize concurrent owner changes
  PERFORM 1 FROM companies WHERE id = OLD.company_id FOR UPDATE;

  -- Count remaining owners in the company (excluding the current row)
  SELECT count(*) INTO v_owner_count
  FROM users
  WHERE company_id = OLD.company_id
    AND role = 'owner'
    AND id != OLD.id;

  IF v_owner_count = 0 THEN
    RAISE EXCEPTION 'Cannot remove or demote the last owner of a company'
      USING ERRCODE = 'P0008';
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Re-create the UPDATE trigger to also monitor company_id
DROP TRIGGER IF EXISTS guard_last_owner_update ON users;
CREATE TRIGGER guard_last_owner_update
  BEFORE UPDATE OF role, company_id ON users
  FOR EACH ROW
  EXECUTE FUNCTION prevent_last_owner_removal();

-- ============================================================================
-- 3. Fix insert_invitation_within_seat_limit: expire ALL company-wide stale
--    pending invitations (not just for the given email)
-- ============================================================================

CREATE OR REPLACE FUNCTION insert_invitation_within_seat_limit(
  p_company_id uuid,
  p_email text,
  p_role text,
  p_token_hash text,
  p_invited_by uuid,
  p_expires_at timestamptz,
  p_max_seats int
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
  existing_member_id uuid;
  existing_invite_id uuid;
  total_occupied int;
  result_row record;
BEGIN
  -- Lock company row to serialize concurrent invitation creates
  PERFORM 1 FROM companies WHERE id = p_company_id FOR UPDATE;

  -- Check if email is already a member of this company
  SELECT id INTO existing_member_id FROM users
  WHERE company_id = p_company_id AND lower(email) = lower(p_email)
  LIMIT 1;

  IF existing_member_id IS NOT NULL THEN
    RETURN jsonb_build_object('action', 'already_member', 'id', existing_member_id);
  END IF;

  -- Expire ALL stale pending invitations company-wide (not just this email)
  -- so the total_occupied count below is accurate
  UPDATE invitations SET status = 'expired'
  WHERE company_id = p_company_id
    AND status = 'pending'
    AND expires_at < now();

  -- Check for existing pending invitation for this email
  SELECT id INTO existing_invite_id FROM invitations
  WHERE company_id = p_company_id
    AND lower(email) = lower(p_email)
    AND status = 'pending'
  LIMIT 1;

  IF existing_invite_id IS NOT NULL THEN
    RETURN jsonb_build_object('action', 'duplicate_invite', 'id', existing_invite_id);
  END IF;

  -- Count active members + pending invitations under the lock
  IF p_max_seats IS NOT NULL THEN
    SELECT (
      (SELECT count(*) FROM users WHERE company_id = p_company_id) +
      (SELECT count(*) FROM invitations WHERE company_id = p_company_id AND status = 'pending')
    ) INTO total_occupied;

    IF total_occupied >= p_max_seats THEN
      RETURN jsonb_build_object(
        'action', 'seat_limit_exceeded',
        'current', total_occupied,
        'limit', p_max_seats
      );
    END IF;
  END IF;

  -- Insert new invitation
  INSERT INTO invitations (company_id, email, role, token_hash, invited_by, expires_at)
  VALUES (p_company_id, p_email, p_role, p_token_hash, p_invited_by, p_expires_at)
  RETURNING id, email, role, status, expires_at, created_at
  INTO result_row;

  RETURN jsonb_build_object('action', 'created') || to_jsonb(result_row);
END;
$$;

-- ============================================================================
-- 4. Fix accept_invitation: compute effective tier for downgraded companies
-- ============================================================================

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
  v_effective_tier TEXT;
BEGIN
  -- 1. Look up and lock the invitation row
  SELECT i.*, c.name AS c_name, c.slug AS c_slug,
         c.subscription_tier, c.subscription_status
  INTO v_invitation
  FROM invitations i
  JOIN companies c ON c.id = i.company_id
  WHERE i.token_hash = p_token_hash
  FOR UPDATE OF i;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invalid invitation token'
      USING ERRCODE = 'P0002';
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

  v_has_existing_user := FOUND;

  IF v_has_existing_user AND v_existing_user.company_id IS NOT NULL THEN
    RAISE EXCEPTION 'User already belongs to a company'
      USING ERRCODE = 'P0006';
  END IF;

  -- 6. CHECK SEAT LIMIT with effective tier (cancelled/inactive → 'free')
  v_effective_tier := CASE
    WHEN v_invitation.subscription_status IN ('cancelled', 'inactive')
      THEN 'free'
    ELSE v_invitation.subscription_tier
  END;

  v_seat_limit := get_team_seat_limit(v_effective_tier);
  IF v_seat_limit IS NOT NULL THEN
    SELECT count(*) INTO v_member_count
    FROM users u
    WHERE u.company_id = v_invitation.company_id;

    IF v_member_count >= v_seat_limit THEN
      RAISE EXCEPTION 'Team seat limit reached: % plan allows up to % members',
        v_effective_tier, v_seat_limit
        USING ERRCODE = 'P0007';
    END IF;
  END IF;

  -- 7. Create user row in the invited company (or update if orphaned row exists)
  IF v_has_existing_user THEN
    UPDATE users u2
    SET company_id = v_invitation.company_id,
        role = v_invitation.role,
        full_name = COALESCE(p_full_name, u2.full_name),
        email = lower(p_email)
    WHERE u2.id = v_existing_user.id
      AND u2.company_id IS NULL
    RETURNING u2.id INTO v_new_user_id;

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

  -- 9. Return result (use aliases to avoid OUT-parameter ambiguity)
  RETURN QUERY
  SELECT
    v_new_user_id,
    v_invitation.company_id,
    v_invitation.c_name,
    v_invitation.c_slug,
    v_invitation.role::TEXT;
END;
$$;
