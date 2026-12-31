-- Fix: column reference "company_id" is ambiguous in accept_invitation.
--
-- The RETURNS TABLE defines OUT parameters (user_id, company_id, role, etc.)
-- that are visible as local variables inside the function body. Unqualified
-- references to "company_id" in SQL statements are ambiguous between the
-- users.company_id column and the OUT parameter. Fix: qualify with table alias.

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
  -- 1. Look up and lock the invitation row
  SELECT i.*, c.name AS c_name, c.slug AS c_slug, c.subscription_tier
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

  v_has_existing_user := FOUND;

  IF v_has_existing_user AND v_existing_user.company_id IS NOT NULL THEN
    RAISE EXCEPTION 'User already belongs to a company'
      USING ERRCODE = 'P0006';
  END IF;

  -- 6. CHECK SEAT LIMIT (closes TOCTOU race between invite creation and acceptance)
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
    v_invitation.role;
END;
$$;
