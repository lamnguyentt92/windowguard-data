-- ============================================================================
-- Migration: Add UPDATE trigger for sync_user_metadata
-- ============================================================================
-- PROBLEM: The sync_user_metadata trigger only fires on INSERT into
-- public.users. When accept_invitation() UPDATEs an existing orphaned
-- user row (one that was created during signup but had no company_id),
-- the trigger does NOT fire. This means auth.users.raw_app_meta_data
-- is not updated with the new company_id.
--
-- The accept API route already calls admin.updateUserById() to set
-- app_metadata, and custom_access_token_hook reads company_id from
-- public.users at token issuance time. However, having raw_app_meta_data
-- in sync provides defense-in-depth: the RLS helper company_id() also
-- checks app_metadata as a fallback, and stale raw_app_meta_data can
-- cause issues if the JWT refresh happens before the admin API call
-- propagates.
--
-- FIX: Add an AFTER UPDATE trigger that fires when company_id changes
-- from NULL to a non-NULL value (i.e., user joins a company). Respects
-- the same email-confirmation guard as the INSERT trigger to avoid
-- duplicate confirmation emails.
--
-- REFERENCES: Multi-user per company bug — invited member sees empty workspace
-- ============================================================================

-- Add AFTER UPDATE trigger for company_id changes
DROP TRIGGER IF EXISTS on_user_company_updated ON public.users;
CREATE TRIGGER on_user_company_updated
  AFTER UPDATE OF company_id ON public.users
  FOR EACH ROW
  WHEN (OLD.company_id IS DISTINCT FROM NEW.company_id AND NEW.company_id IS NOT NULL)
  EXECUTE FUNCTION public.sync_user_metadata();