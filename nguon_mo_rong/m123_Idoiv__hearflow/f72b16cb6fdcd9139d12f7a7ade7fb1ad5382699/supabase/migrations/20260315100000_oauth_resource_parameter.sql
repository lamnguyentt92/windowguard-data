-- Migration: Add RFC 8707 resource parameter to OAuth authorization codes
-- The resource parameter binds authorization codes (and by extension, tokens)
-- to a specific MCP server URI, preventing token misuse across services.

-- ============================================================
-- Add resource column to oauth_authorization_codes
-- ============================================================

ALTER TABLE oauth_authorization_codes
  ADD COLUMN resource TEXT;

COMMENT ON COLUMN oauth_authorization_codes.resource IS
  'RFC 8707 resource indicator — the canonical URI of the MCP server this code was issued for';

-- ============================================================
-- Update redeem_authorization_code to return resource
-- Must DROP first because CREATE OR REPLACE cannot change
-- the return type of an existing function.
-- ============================================================

DROP FUNCTION IF EXISTS public.redeem_authorization_code(TEXT, TEXT);

CREATE FUNCTION public.redeem_authorization_code(
  p_code_hash TEXT,
  p_client_id TEXT
)
RETURNS TABLE(
  id UUID,
  client_id TEXT,
  user_id UUID,
  company_id UUID,
  redirect_uri TEXT,
  scope TEXT,
  code_challenge TEXT,
  code_challenge_method TEXT,
  expires_at TIMESTAMPTZ,
  resource TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  UPDATE oauth_authorization_codes oc
  SET used_at = now()
  WHERE oc.code_hash = p_code_hash
    AND oc.client_id = p_client_id
    AND oc.used_at IS NULL
    AND oc.expires_at > now()
  RETURNING
    oc.id,
    oc.client_id,
    oc.user_id,
    oc.company_id,
    oc.redirect_uri,
    oc.scope,
    oc.code_challenge,
    oc.code_challenge_method,
    oc.expires_at,
    oc.resource;
END;
$$;

REVOKE ALL ON FUNCTION public.redeem_authorization_code(TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.redeem_authorization_code(TEXT, TEXT) TO service_role;
