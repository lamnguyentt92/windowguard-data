-- ============================================================================
-- Migration: Backfill auth.users.raw_app_meta_data.company_id
-- ============================================================================
-- INCIDENT: 2026-05-01 staging breakage. Affected users had
-- public.users.company_id set, but auth.users.raw_app_meta_data lacked the
-- company_id claim. JWTs issued for those users carried no company_id, so
-- public.company_id() returned NULL, and getPageAuthContext attempted a
-- Server-Component refreshSession() that raced the proxy's refresh and
-- failed. On failure, @supabase/ssr cleared the in-memory session — every
-- subsequent .from(table) call ran as the `anon` Postgres role and hit
-- "permission denied for table X" (SQLSTATE 42501). Pages broken: company
-- context, integrations, insights, dashboard, prefill agent.
--
-- HOW USERS GOT INTO THIS STATE:
--
-- 1. The INSERT trigger sync_user_metadata() (20250305000001_) only updates
--    auth.users when email_confirmed_at IS NOT NULL — to avoid GoTrue
--    re-issuing a confirmation email. Users whose email_confirmed_at flipped
--    from NULL to NOT NULL via OAuth or the auth-hook flow can be missed.
--
-- 2. The UPDATE trigger on company_id (20260324000001_) only fires when
--    OLD.company_id IS DISTINCT FROM NEW.company_id AND NEW.company_id IS
--    NOT NULL — i.e. it was added Apr 24 to fix the invite-acceptance gap.
--    Any user who joined a company BEFORE that migration deployed never had
--    their auth metadata synced.
--
-- 3. Edge: if accept-invite's auth.admin.updateUserById() call failed
--    (logged as non-fatal in the route handler), the user is left with a
--    stale claim until they re-login.
--
-- FIX: Run a one-time UPDATE that mirrors what the trigger would have done.
-- Use jsonb_set so existing keys (e.g. user_role) are preserved. Skip users
-- whose email isn't confirmed (same guard as the trigger).
--
-- IDEMPOTENT: The WHERE clause filters out rows already in sync, so re-running
-- this migration is a no-op.
-- ============================================================================

UPDATE auth.users au
SET    raw_app_meta_data = jsonb_set(
         COALESCE(au.raw_app_meta_data, '{}'::jsonb),
         '{company_id}',
         to_jsonb(u.company_id::text)
       )
FROM   public.users u
WHERE  u.auth_id = au.id
  AND  u.company_id IS NOT NULL
  AND  au.email_confirmed_at IS NOT NULL
  AND  (au.raw_app_meta_data ->> 'company_id') IS DISTINCT FROM u.company_id::text;

-- ----------------------------------------------------------------------------
-- Sanity log: how many rows the backfill touched. RAISE NOTICE so the value
-- shows up in supabase db push / migration logs without polluting any data
-- table.
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_remaining_mismatch BIGINT;
BEGIN
  SELECT count(*) INTO v_remaining_mismatch
  FROM   auth.users au
  JOIN   public.users u ON u.auth_id = au.id
  WHERE  u.company_id IS NOT NULL
    AND  au.email_confirmed_at IS NOT NULL
    AND  (au.raw_app_meta_data ->> 'company_id') IS DISTINCT FROM u.company_id::text;

  IF v_remaining_mismatch > 0 THEN
    RAISE WARNING 'Backfill complete but % confirmed users still have mismatched company_id metadata', v_remaining_mismatch;
  ELSE
    RAISE NOTICE 'Backfill complete: all confirmed users have synchronized auth.users.raw_app_meta_data.company_id';
  END IF;
END
$$;
