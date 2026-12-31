-- ============================================================================
-- Migration: Make delete_user_account explicitly clean up csv_submissions
-- ============================================================================
-- Follow-up to 20260411000001_account_deletion.sql.
--
-- csv_submissions.csv_upload_id has ON DELETE CASCADE, so deleting csv_uploads
-- already removes submissions. However, delete_company_account deletes
-- csv_submissions explicitly first, while delete_user_account relied on the
-- CASCADE. Align the two paths so neither silently depends on the CASCADE
-- contract. Behaviour is unchanged when the CASCADE is present.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.delete_user_account(p_user_id UUID, p_auth_id UUID)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_id UUID;
  v_other_owner_count INT;
BEGIN
  -- Look up the user's company
  SELECT company_id INTO v_company_id
  FROM users WHERE id = p_user_id;

  IF v_company_id IS NULL THEN
    RAISE EXCEPTION 'User not found'
      USING ERRCODE = 'P0002';
  END IF;

  -- Safety: ensure other owners exist (prevent last-owner removal)
  SELECT count(*) INTO v_other_owner_count
  FROM users
  WHERE company_id = v_company_id
    AND role = 'owner'
    AND id != p_user_id;

  IF v_other_owner_count = 0 THEN
    RAISE EXCEPTION 'Cannot delete the last owner — transfer ownership first'
      USING ERRCODE = 'P0008';
  END IF;

  -- Clean up non-cascading FK references
  -- invitations.invited_by -> users(id) NOT NULL, no CASCADE
  DELETE FROM invitations WHERE invited_by = p_user_id;

  -- csv_uploads.uploaded_by -> auth.users(id) NOT NULL, no CASCADE.
  -- csv_submissions.csv_upload_id has ON DELETE CASCADE, but we delete it
  -- explicitly first for consistency with delete_company_account and to avoid
  -- silently relying on the CASCADE contract.
  DELETE FROM csv_submissions
   WHERE csv_upload_id IN (SELECT id FROM csv_uploads WHERE uploaded_by = p_auth_id);
  DELETE FROM csv_uploads WHERE uploaded_by = p_auth_id;

  -- Delete the user row (CASCADE: dashboard_configurations, api_keys,
  -- oauth_authorization_codes, oauth_tokens; SET NULL: product_areas.owner_id,
  -- worker_dead_letter_queue.replayed_by)
  DELETE FROM users WHERE id = p_user_id;
END;
$$;

COMMENT ON FUNCTION public.delete_user_account(UUID, UUID) IS
  'Removes a co-owner from their company. Requires other owners to exist. '
  'Called by the account deletion API route after auth validation.';

REVOKE ALL ON FUNCTION public.delete_user_account(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.delete_user_account(UUID, UUID) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.delete_user_account(UUID, UUID) TO service_role;
