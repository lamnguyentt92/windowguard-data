-- ============================================================================
-- Migration: Account Deletion Support
-- ============================================================================
-- Adds SECURITY DEFINER RPCs for self-service account deletion and modifies
-- the last-owner guard trigger to allow controlled bypass during company
-- deletion.
--
-- Two deletion paths:
-- 1. delete_company_account: sole-member deletes entire company + all data
-- 2. delete_user_account: co-owner removes themselves, company stays
-- ============================================================================

-- ============================================================================
-- 1. Update prevent_last_owner_removal() to support controlled bypass
-- ============================================================================
-- The delete_company_account RPC sets a transaction-local session variable
-- app.bypass_owner_guard = 'true' before deleting the sole owner's user row.
-- This bypass is ONLY effective within the same transaction (set_config with
-- is_local = true), so it cannot leak to other sessions.

CREATE OR REPLACE FUNCTION public.prevent_last_owner_removal()
RETURNS TRIGGER AS $$
DECLARE
  v_owner_count INT;
BEGIN
  -- Allow bypass for controlled company deletion (set by delete_company_account RPC)
  -- The variable is transaction-local and only set by SECURITY DEFINER functions.
  IF current_setting('app.bypass_owner_guard', true) = 'true' THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD;
    ELSE RETURN NEW;
    END IF;
  END IF;

  IF TG_OP = 'DELETE' AND OLD.role != 'owner' THEN
    RETURN OLD;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    IF OLD.role != 'owner' THEN
      RETURN NEW;
    END IF;
    IF NEW.role = 'owner' AND OLD.company_id = NEW.company_id THEN
      RETURN NEW;
    END IF;
  END IF;

  PERFORM 1 FROM public.companies WHERE id = OLD.company_id FOR UPDATE;

  SELECT count(*) INTO v_owner_count
  FROM public.users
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
$$ LANGUAGE plpgsql SET search_path = '';

-- ============================================================================
-- 2. delete_company_account(p_company_id) — sole-member company deletion
-- ============================================================================
-- Called when the sole member of a company deletes their account.
-- Handles non-cascading FK cleanup, bypasses the last-owner guard,
-- deletes the user row, then deletes the company (CASCADE handles the rest).
--
-- SECURITY: EXECUTE granted only to service_role. The API route validates
-- ownership via withAdminAuth before calling this RPC.

CREATE OR REPLACE FUNCTION public.delete_company_account(p_company_id UUID)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_member_count INT;
BEGIN
  -- Safety: only allow for single-member companies
  SELECT count(*) INTO v_member_count
  FROM users WHERE company_id = p_company_id;

  IF v_member_count != 1 THEN
    RAISE EXCEPTION 'Company must have exactly 1 member for full account deletion'
      USING ERRCODE = 'P0001';
  END IF;

  -- Clean up tables with non-cascading FK constraints
  -- invitations.invited_by -> users(id) NOT NULL, no CASCADE
  DELETE FROM invitations WHERE company_id = p_company_id;

  -- csv_uploads.uploaded_by -> auth.users(id) NOT NULL, no CASCADE
  -- csv_submissions CASCADE from csv_uploads
  DELETE FROM csv_submissions WHERE company_id = p_company_id;
  DELETE FROM csv_uploads WHERE company_id = p_company_id;

  -- stripe_events: clean up (ON DELETE SET NULL but explicit cleanup is cleaner)
  DELETE FROM stripe_events WHERE company_id = p_company_id;

  -- Bypass the last-owner guard trigger (transaction-local, auto-cleared)
  PERFORM set_config('app.bypass_owner_guard', 'true', true);

  -- Delete users row first (CASCADE: dashboard_configurations, api_keys,
  -- oauth_authorization_codes, oauth_tokens; SET NULL: product_areas.owner_id)
  DELETE FROM users WHERE company_id = p_company_id;

  -- Clear the bypass
  PERFORM set_config('app.bypass_owner_guard', '', true);

  -- Delete company (CASCADE handles: insights, evidence, calls, integrations,
  -- company_contexts, processing_costs, worker_audit_log, crm_accounts,
  -- form_submissions, sheet_submissions, tally_forms, google_sheets_sources,
  -- slack_channels, gmail_labels, notion_sources, enrichment_documents,
  -- asana_sources, ai_kill_switches, sync_locks, etc.)
  DELETE FROM companies WHERE id = p_company_id;
END;
$$;

COMMENT ON FUNCTION public.delete_company_account(UUID) IS
  'Deletes a single-member company and all associated data. '
  'Called by the account deletion API route after Stripe cancellation and auth validation.';

-- ============================================================================
-- 3. delete_user_account(p_user_id, p_auth_id) — co-owner self-removal
-- ============================================================================
-- Called when a co-owner deletes their own account while other owners remain.
-- Handles non-cascading FK cleanup, then deletes the user row (CASCADE
-- handles the rest of user-scoped data).
--
-- SECURITY: EXECUTE granted only to service_role. The API route validates
-- ownership and co-owner status via withAdminAuth before calling this RPC.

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

  -- csv_uploads.uploaded_by -> auth.users(id) NOT NULL, no CASCADE
  -- csv_submissions CASCADE from csv_uploads via csv_upload_id FK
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

-- ============================================================================
-- 4. Permissions: service_role only
-- ============================================================================

REVOKE ALL ON FUNCTION public.delete_company_account(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.delete_company_account(UUID) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.delete_company_account(UUID) TO service_role;

REVOKE ALL ON FUNCTION public.delete_user_account(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.delete_user_account(UUID, UUID) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.delete_user_account(UUID, UUID) TO service_role;
