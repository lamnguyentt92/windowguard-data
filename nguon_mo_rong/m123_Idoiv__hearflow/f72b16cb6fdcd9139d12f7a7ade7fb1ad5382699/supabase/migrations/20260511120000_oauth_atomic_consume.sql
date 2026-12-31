-- Migration: Atomic OAuth authorization-code consumption
--
-- Fixes a flow where `redeem_authorization_code` marked the code used BEFORE
-- the route validated redirect_uri / resource / PKCE and BEFORE
-- `issue_oauth_token` ran. A wrong PKCE verifier (or a transient DB error
-- mid-issuance) burned a valid auth code, so a legitimate retry could not
-- recover the same code.
--
-- The new flow splits the work in two:
--   1. `lookup_authorization_code`    — READ-ONLY fetch (no mutation).
--   2. `consume_authorization_code_and_issue_token` — atomic mark-used +
--      token insert in a single transaction.
--
-- The destructive UPDATE inside the consume function still prevents
-- double-redemption races: it includes `used_at IS NULL AND expires_at > now()`
-- in the WHERE clause, so concurrent callers cannot both win, and the loser
-- sees a P0001 raise that the route surfaces as a clean "Invalid or expired
-- authorization code" response.
--
-- The earlier `redeem_authorization_code` and `issue_oauth_token` functions
-- are intentionally left in place (no caller will use them after the route
-- update lands) so a deploy gap cannot break in-flight token exchanges.
-- Mark them deprecated so future readers see the new pair as the entry point.

CREATE OR REPLACE FUNCTION public.lookup_authorization_code(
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
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
STABLE
AS $$
  SELECT
    oc.id,
    oc.client_id,
    oc.user_id,
    oc.company_id,
    oc.redirect_uri,
    oc.scope,
    oc.code_challenge,
    oc.code_challenge_method,
    oc.expires_at,
    oc.resource
  FROM public.oauth_authorization_codes oc
  WHERE oc.code_hash = p_code_hash
    AND oc.client_id = p_client_id
    AND oc.used_at IS NULL
    AND oc.expires_at > now();
$$;

REVOKE EXECUTE ON FUNCTION public.lookup_authorization_code(TEXT, TEXT)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.lookup_authorization_code(TEXT, TEXT)
  TO service_role;

COMMENT ON FUNCTION public.lookup_authorization_code(TEXT, TEXT) IS
  'Read-only lookup of an unredeemed, unexpired authorization code. The route '
  'validates redirect_uri / resource / PKCE app-side, then calls '
  'consume_authorization_code_and_issue_token to atomically mark used + issue.';

CREATE OR REPLACE FUNCTION public.consume_authorization_code_and_issue_token(
  p_code_hash TEXT,
  p_client_id TEXT,
  p_user_id UUID,
  p_company_id UUID,
  p_key_name TEXT,
  p_key_prefix VARCHAR,
  p_key_hash TEXT,
  p_scopes TEXT[],
  p_key_expires_at TIMESTAMPTZ,
  p_access_token_hash TEXT,
  p_refresh_token_hash TEXT,
  p_scope TEXT,
  p_access_token_expires_at TIMESTAMPTZ,
  p_refresh_token_expires_at TIMESTAMPTZ
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_consumed UUID;
  v_api_key_id UUID;
BEGIN
  -- Atomically mark the code used. If another caller already consumed it,
  -- the UPDATE returns 0 rows; raise P0001 so the caller can surface
  -- "already used" without leaking which side of the race they lost.
  UPDATE public.oauth_authorization_codes
  SET used_at = now()
  WHERE code_hash = p_code_hash
    AND client_id = p_client_id
    AND used_at IS NULL
    AND expires_at > now()
  RETURNING id INTO v_consumed;

  IF v_consumed IS NULL THEN
    RAISE EXCEPTION 'Authorization code already used or expired'
      USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.api_keys (
    company_id, user_id, name, prefix, key_hash, scopes, expires_at
  ) VALUES (
    p_company_id, p_user_id, p_key_name, p_key_prefix, p_key_hash,
    p_scopes, p_key_expires_at
  ) RETURNING id INTO v_api_key_id;

  INSERT INTO public.oauth_tokens (
    client_id, api_key_id, user_id, company_id,
    access_token_hash, refresh_token_hash, scope,
    access_token_expires_at, refresh_token_expires_at
  ) VALUES (
    p_client_id, v_api_key_id, p_user_id, p_company_id,
    p_access_token_hash, p_refresh_token_hash, p_scope,
    p_access_token_expires_at, p_refresh_token_expires_at
  );

  RETURN v_api_key_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.consume_authorization_code_and_issue_token(
  TEXT, TEXT, UUID, UUID, TEXT, VARCHAR, TEXT, TEXT[], TIMESTAMPTZ,
  TEXT, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.consume_authorization_code_and_issue_token(
  TEXT, TEXT, UUID, UUID, TEXT, VARCHAR, TEXT, TEXT[], TIMESTAMPTZ,
  TEXT, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ
) TO service_role;

COMMENT ON FUNCTION public.consume_authorization_code_and_issue_token(
  TEXT, TEXT, UUID, UUID, TEXT, VARCHAR, TEXT, TEXT[], TIMESTAMPTZ,
  TEXT, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ
) IS
  'Atomically mark an authorization code used AND insert the api_key + '
  'oauth_tokens rows. PL/pgSQL function body is one transaction, so a token '
  'insert failure rolls the mark-used back. Raises P0001 if the code was '
  'already consumed (concurrent race) or expired.';

COMMENT ON FUNCTION public.redeem_authorization_code(TEXT, TEXT) IS
  'DEPRECATED — use lookup_authorization_code + '
  'consume_authorization_code_and_issue_token instead. The old function '
  'marked the code used before downstream validation, which burned valid '
  'codes on a wrong PKCE verifier or transient issuance failure.';

COMMENT ON FUNCTION public.issue_oauth_token(
  TEXT, UUID, UUID, TEXT, VARCHAR, TEXT, TEXT[], TIMESTAMPTZ,
  TEXT, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ
) IS
  'DEPRECATED — use consume_authorization_code_and_issue_token instead, '
  'which folds the auth-code consumption into the same transaction.';
