-- ============================================================================
-- Migration: Fix validate_invitation_token replay vulnerability
-- ============================================================================
-- The original validate_invitation_token (introduced in
-- 20260320000005_team_invitations.sql) was anon-callable AND performed an
-- UPDATE that flipped pending→expired for the matched row. Anyone who could
-- observe a token hash in logs (proxy access logs, browser network tab on a
-- shared machine, leaked Sentry breadcrumbs) could replay the call and
-- mutate state. The function was also marked SECURITY DEFINER, so the
-- mutation bypassed RLS.
--
-- Fix:
--   1. Convert validate_invitation_token to a pure SELECT. Effective status
--      is computed on the fly from `expires_at` so anonymous callers still
--      see the correct state without a write.
--   2. Move persistence into a new service-role-only RPC,
--      `expire_invitation_if_lapsed`, that the accept-flow API calls when it
--      already has a server-side context. Anonymous browsers cannot invoke it.
-- ============================================================================

-- 1. Replace validate_invitation_token with a read-only version
CREATE OR REPLACE FUNCTION public.validate_invitation_token(p_token_hash TEXT)
RETURNS TABLE (
  invitation_id UUID,
  company_name TEXT,
  company_slug TEXT,
  email TEXT,
  role TEXT,
  status TEXT,
  expires_at TIMESTAMPTZ,
  invited_by_name TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Pure SELECT — no UPDATE. The effective status is derived from
  -- `expires_at` so a still-pending row whose deadline has passed is
  -- reported as 'expired' to the caller without persisting the change.
  -- The accept-flow API persists the transition via expire_invitation_if_lapsed
  -- once the user has authenticated (service-role only).
  RETURN QUERY
  SELECT
    i.id AS invitation_id,
    c.name AS company_name,
    c.slug AS company_slug,
    i.email,
    i.role,
    CASE
      WHEN i.status = 'pending' AND i.expires_at < NOW() THEN 'expired'
      ELSE i.status
    END AS status,
    i.expires_at,
    u.full_name AS invited_by_name
  FROM invitations i
  JOIN companies c ON c.id = i.company_id
  JOIN users u ON u.id = i.invited_by
  WHERE i.token_hash = p_token_hash
    AND i.status IN ('pending', 'expired');
END;
$$;

COMMENT ON FUNCTION public.validate_invitation_token(TEXT) IS
  'Validates an invitation token hash and returns invitation details. '
  'READ-ONLY: effective status is computed from expires_at without persisting. '
  'Persistence of the pending→expired transition happens in '
  'expire_invitation_if_lapsed (service-role only) so anon callers cannot '
  'replay this RPC to mutate state from observed token hashes.';

-- 2. Add a service-role-only persistence helper.
-- Called by the accept-flow API once the user is authenticated; not exposed
-- to anon/authenticated, so a leaked token cannot be replayed by a browser.
CREATE OR REPLACE FUNCTION public.expire_invitation_if_lapsed(p_token_hash TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE invitations
  SET status = 'expired'
  WHERE invitations.token_hash = p_token_hash
    AND invitations.status = 'pending'
    AND invitations.expires_at < NOW();
END;
$$;

REVOKE EXECUTE ON FUNCTION public.expire_invitation_if_lapsed(TEXT) FROM public;
REVOKE EXECUTE ON FUNCTION public.expire_invitation_if_lapsed(TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.expire_invitation_if_lapsed(TEXT) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.expire_invitation_if_lapsed(TEXT) TO service_role;

COMMENT ON FUNCTION public.expire_invitation_if_lapsed(TEXT) IS
  'Persists the pending→expired transition for a lapsed invitation. '
  'Service-role only — invoked by the accept-flow API after the user is '
  'authenticated, so anon callers cannot replay this RPC from a leaked token.';
