-- ============================================================================
-- Migration: Ownership Transfer RPC
-- ============================================================================
-- Atomically transfers ownership from the current owner to a target member.
-- The current owner is demoted to 'member'. Service-role only.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.transfer_ownership(
  p_company_id UUID,
  p_current_owner_auth_id UUID,
  p_target_user_id UUID
)
RETURNS TABLE (
  current_owner_user_id UUID,
  new_owner_user_id UUID,
  company_id UUID
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_current_owner RECORD;
  v_target_user RECORD;
BEGIN
  -- 1. Verify and lock the current owner
  SELECT u.id, u.auth_id, u.role, u.company_id
  INTO v_current_owner
  FROM users u
  WHERE u.auth_id = p_current_owner_auth_id
    AND u.company_id = p_company_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Current owner not found in this company'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_current_owner.role != 'owner' THEN
    RAISE EXCEPTION 'Only owners can transfer ownership'
      USING ERRCODE = 'P0003';
  END IF;

  -- 2. Verify and lock the target user
  SELECT u.id, u.auth_id, u.role, u.company_id
  INTO v_target_user
  FROM users u
  WHERE u.id = p_target_user_id
    AND u.company_id = p_company_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Target user not found in this company'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_target_user.role = 'owner' THEN
    RAISE EXCEPTION 'Target user is already an owner'
      USING ERRCODE = 'P0003';
  END IF;

  -- 3. Cannot transfer to yourself
  IF v_current_owner.id = v_target_user.id THEN
    RAISE EXCEPTION 'Cannot transfer ownership to yourself'
      USING ERRCODE = 'P0003';
  END IF;

  -- 4. Atomically swap roles
  --    Promote target to owner FIRST (ensures there's always >= 1 owner,
  --    which satisfies the last-owner guard trigger on UPDATE)
  UPDATE users SET role = 'owner'
  WHERE id = v_target_user.id;

  UPDATE users SET role = 'member'
  WHERE id = v_current_owner.id;

  -- 5. Return result
  RETURN QUERY
  SELECT
    v_current_owner.id AS current_owner_user_id,
    v_target_user.id AS new_owner_user_id,
    p_company_id AS company_id;
END;
$$;

-- Only callable by service_role
REVOKE EXECUTE ON FUNCTION public.transfer_ownership(UUID, UUID, UUID) FROM public;
REVOKE EXECUTE ON FUNCTION public.transfer_ownership(UUID, UUID, UUID) FROM anon;
REVOKE EXECUTE ON FUNCTION public.transfer_ownership(UUID, UUID, UUID) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.transfer_ownership(UUID, UUID, UUID) TO service_role;

COMMENT ON FUNCTION public.transfer_ownership(UUID, UUID, UUID) IS
  'Atomically transfers company ownership from current owner to a target member. '
  'The former owner is demoted to member. Service-role only.';
