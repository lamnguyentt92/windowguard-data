-- Atomic invitation creation with seat limit enforcement.
-- Serializes concurrent invitation creates per company using SELECT FOR UPDATE
-- to prevent TOCTOU races between counting seats and inserting.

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
SECURITY INVOKER  -- Runs with caller's privileges; RLS applies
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

  -- Expire stale pending invitations for this email
  UPDATE invitations SET status = 'expired'
  WHERE company_id = p_company_id
    AND lower(email) = lower(p_email)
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

COMMENT ON FUNCTION insert_invitation_within_seat_limit IS
  'Atomically check seat limit and create invitation. Prevents TOCTOU race between count and insert.';
