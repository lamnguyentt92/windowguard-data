-- Migration: MCP connector infrastructure
-- Creates: api_keys, oauth_clients, oauth_authorization_codes, oauth_tokens
-- Functions: validate_api_key, redeem_authorization_code, issue_oauth_token,
--            revoke_oauth_token, rotate_oauth_token, cleanup_expired_oauth_data,
--            insert_api_key_if_under_limit
-- Supports: API key auth (Bearer hf_live_*), OAuth 2.1 (DCR + PKCE)
--
-- Consolidated from:
--   20260311000001_mcp_connector_tables.sql
--   20260311200000_fix_rotate_oauth_token_race.sql
--   20260311300000_security_hardening.sql
--   20260312000001_fix_validate_api_key_toctou.sql
--   20260312000002_api_key_atomic_insert.sql

-- ============================================================
-- Table: api_keys
-- ============================================================

CREATE TABLE api_keys (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

  -- Key identification
  name TEXT NOT NULL,
  prefix VARCHAR(24) NOT NULL,          -- "hf_live_abcd...efgh" visible prefix for UI
  key_hash TEXT NOT NULL UNIQUE,         -- SHA-256 hash of full key (never store raw)

  -- Permissions
  scopes TEXT[] NOT NULL DEFAULT '{read}',

  -- Rate limiting
  rate_limit_per_minute INTEGER NOT NULL DEFAULT 120,

  -- Usage tracking
  last_used_at TIMESTAMPTZ,
  usage_count BIGINT NOT NULL DEFAULT 0,

  -- Lifecycle
  expires_at TIMESTAMPTZ,
  revoked_at TIMESTAMPTZ,
  is_active BOOLEAN NOT NULL DEFAULT true,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================
-- Indexes: api_keys
-- ============================================================

CREATE INDEX idx_api_keys_key_hash ON api_keys(key_hash) WHERE is_active = true;
CREATE INDEX idx_api_keys_company ON api_keys(company_id);
CREATE INDEX idx_api_keys_user ON api_keys(user_id);

-- ============================================================
-- Updated_at trigger: api_keys
-- ============================================================

DROP TRIGGER IF EXISTS update_api_keys_updated_at ON api_keys;
CREATE TRIGGER update_api_keys_updated_at
  BEFORE UPDATE ON api_keys
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- RLS Policies: api_keys
-- ============================================================

ALTER TABLE api_keys ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Owners can view company API keys"
  ON api_keys FOR SELECT
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND EXISTS (
      SELECT 1 FROM users
      WHERE auth_id = auth.uid()
      AND company_id = api_keys.company_id
      AND role = 'owner'
    )
  );

CREATE POLICY "Users can view own API keys"
  ON api_keys FOR SELECT
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND user_id = (SELECT id FROM users WHERE auth_id = auth.uid())
  );

CREATE POLICY "Owners can create API keys"
  ON api_keys FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND EXISTS (
      SELECT 1 FROM users
      WHERE auth_id = auth.uid()
      AND company_id = api_keys.company_id
      AND role = 'owner'
    )
  );

CREATE POLICY "Owners can update API keys"
  ON api_keys FOR UPDATE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND EXISTS (
      SELECT 1 FROM users
      WHERE auth_id = auth.uid()
      AND company_id = api_keys.company_id
      AND role = 'owner'
    )
  );

CREATE POLICY "Service role full access"
  ON api_keys FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- ============================================================
-- Table: oauth_clients (DCR registrations)
-- ============================================================

CREATE TABLE oauth_clients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id TEXT UNIQUE NOT NULL,
  client_secret_hash TEXT NOT NULL,
  client_name TEXT,
  redirect_uris TEXT[] NOT NULL,
  grant_types TEXT[] NOT NULL DEFAULT '{authorization_code}',
  response_types TEXT[] NOT NULL DEFAULT '{code}',
  scope TEXT NOT NULL DEFAULT 'read',
  logo_uri TEXT,
  client_uri TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

DROP TRIGGER IF EXISTS update_oauth_clients_updated_at ON oauth_clients;
CREATE TRIGGER update_oauth_clients_updated_at
  BEFORE UPDATE ON oauth_clients
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE oauth_clients ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Service role full access on oauth_clients"
  ON oauth_clients FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- ============================================================
-- Table: oauth_authorization_codes (short-lived, single-use)
-- ============================================================

CREATE TABLE oauth_authorization_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code_hash TEXT UNIQUE NOT NULL,
  client_id TEXT NOT NULL REFERENCES oauth_clients(client_id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  redirect_uri TEXT NOT NULL,
  scope TEXT NOT NULL DEFAULT 'read',
  code_challenge TEXT,
  code_challenge_method TEXT,
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_oauth_codes_hash ON oauth_authorization_codes(code_hash) WHERE used_at IS NULL;
CREATE INDEX idx_oauth_codes_expires ON oauth_authorization_codes(expires_at);

ALTER TABLE oauth_authorization_codes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Service role full access on oauth_authorization_codes"
  ON oauth_authorization_codes FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- ============================================================
-- Table: oauth_tokens (maps to API keys)
-- ============================================================

CREATE TABLE oauth_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id TEXT NOT NULL REFERENCES oauth_clients(client_id) ON DELETE CASCADE,
  api_key_id UUID NOT NULL REFERENCES api_keys(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  access_token_hash TEXT UNIQUE NOT NULL,
  refresh_token_hash TEXT UNIQUE NOT NULL,
  scope TEXT NOT NULL DEFAULT 'read',
  access_token_expires_at TIMESTAMPTZ NOT NULL,
  refresh_token_expires_at TIMESTAMPTZ NOT NULL,
  revoked_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_oauth_tokens_access ON oauth_tokens(access_token_hash) WHERE revoked_at IS NULL;
CREATE INDEX idx_oauth_tokens_refresh ON oauth_tokens(refresh_token_hash) WHERE revoked_at IS NULL;
CREATE INDEX idx_oauth_tokens_api_key ON oauth_tokens(api_key_id);
CREATE INDEX idx_oauth_tokens_refresh_expires ON oauth_tokens(refresh_token_expires_at) WHERE revoked_at IS NULL;
CREATE INDEX idx_oauth_tokens_client ON oauth_tokens(client_id) WHERE revoked_at IS NULL;

DROP TRIGGER IF EXISTS update_oauth_tokens_updated_at ON oauth_tokens;
CREATE TRIGGER update_oauth_tokens_updated_at
  BEFORE UPDATE ON oauth_tokens
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE oauth_tokens ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Service role full access on oauth_tokens"
  ON oauth_tokens FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- ============================================================
-- Function: validate_api_key
-- Called during API key authentication (no JWT context available)
-- SECURITY DEFINER: runs as function owner to bypass RLS
-- Returns user_role so withApiKeyAuth can use the real role.
--
-- Note: RETURN QUERY does NOT set FOUND in PL/pgSQL, so we use
-- GET DIAGNOSTICS to check ROW_COUNT for usage tracking.
-- ============================================================

CREATE OR REPLACE FUNCTION public.validate_api_key(p_key_hash TEXT)
RETURNS TABLE(
  api_key_id UUID,
  company_id UUID,
  user_id UUID,
  scopes TEXT[],
  rate_limit_per_minute INTEGER,
  user_role TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_key_id UUID;
BEGIN
  -- Look up the key and capture its ID
  SELECT ak.id INTO v_key_id
  FROM api_keys ak
  WHERE ak.key_hash = p_key_hash
    AND ak.is_active = true
    AND ak.revoked_at IS NULL
    AND (ak.expires_at IS NULL OR ak.expires_at > now());

  IF v_key_id IS NULL THEN
    RETURN;
  END IF;

  -- Track usage by PK — no duplicated conditions, no TOCTOU window
  UPDATE api_keys SET
    last_used_at = now(),
    usage_count = usage_count + 1
  WHERE id = v_key_id;

  -- Return the validated key data
  RETURN QUERY
  SELECT
    ak.id,
    ak.company_id,
    ak.user_id,
    ak.scopes,
    ak.rate_limit_per_minute,
    u.role::TEXT
  FROM api_keys ak
  JOIN users u ON u.id = ak.user_id
  WHERE ak.id = v_key_id;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_api_key(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.validate_api_key(TEXT) TO service_role;

-- ============================================================
-- Function: redeem_authorization_code (atomic, single-use)
-- Uses UPDATE...RETURNING to prevent double-redemption race conditions.
-- ============================================================

CREATE OR REPLACE FUNCTION public.redeem_authorization_code(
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
  expires_at TIMESTAMPTZ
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
    oc.expires_at;
END;
$$;

REVOKE ALL ON FUNCTION public.redeem_authorization_code(TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.redeem_authorization_code(TEXT, TEXT) TO service_role;

-- ============================================================
-- Function: issue_oauth_token (atomic API key + token record creation)
-- Creates both records in a single transaction to prevent orphaned API keys.
-- ============================================================

CREATE OR REPLACE FUNCTION public.issue_oauth_token(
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
SET search_path = public
AS $$
DECLARE
  v_api_key_id UUID;
BEGIN
  INSERT INTO api_keys (
    company_id, user_id, name, prefix, key_hash, scopes, expires_at
  ) VALUES (
    p_company_id, p_user_id, p_key_name, p_key_prefix, p_key_hash,
    p_scopes, p_key_expires_at
  ) RETURNING id INTO v_api_key_id;

  INSERT INTO oauth_tokens (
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

REVOKE ALL ON FUNCTION public.issue_oauth_token(TEXT, UUID, UUID, TEXT, VARCHAR, TEXT, TEXT[], TIMESTAMPTZ, TEXT, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.issue_oauth_token(TEXT, UUID, UUID, TEXT, VARCHAR, TEXT, TEXT[], TIMESTAMPTZ, TEXT, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ) TO service_role;

-- ============================================================
-- Function: revoke_oauth_token (atomic old-token + API key revocation)
-- Raises P0002 if the token was already revoked (consistent with
-- rotate_oauth_token behavior, aids replay/bug detection).
-- ============================================================

CREATE OR REPLACE FUNCTION public.revoke_oauth_token(
  p_token_id UUID,
  p_api_key_id UUID
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_rows_affected INTEGER;
BEGIN
  UPDATE oauth_tokens
  SET revoked_at = now()
  WHERE id = p_token_id
    AND revoked_at IS NULL;

  GET DIAGNOSTICS v_rows_affected = ROW_COUNT;

  IF v_rows_affected = 0 THEN
    RAISE EXCEPTION 'Token not found or already revoked'
      USING ERRCODE = 'P0002';  -- no_data_found
  END IF;

  UPDATE api_keys
  SET is_active = false, revoked_at = now()
  WHERE id = p_api_key_id
    AND is_active = true;
END;
$$;

REVOKE ALL ON FUNCTION public.revoke_oauth_token(UUID, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.revoke_oauth_token(UUID, UUID) TO service_role;

-- ============================================================
-- Function: cleanup_expired_oauth_data
-- Called from scheduled task to purge expired codes, revoked tokens,
-- and unused OAuth clients. Also deletes old revoked api_keys
-- (cascades to oauth_tokens) to prevent unbounded table growth.
-- ============================================================

CREATE OR REPLACE FUNCTION public.cleanup_expired_oauth_data()
RETURNS TABLE(codes_deleted BIGINT, tokens_revoked BIGINT, clients_deleted BIGINT, old_keys_deleted BIGINT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_codes_deleted BIGINT;
  v_tokens_revoked BIGINT;
  v_clients_deleted BIGINT;
  v_old_keys_deleted BIGINT;
BEGIN
  -- 1. Delete expired authorization codes (>1 hour past expiry)
  DELETE FROM oauth_authorization_codes
  WHERE expires_at < now() - INTERVAL '1 hour';
  GET DIAGNOSTICS v_codes_deleted = ROW_COUNT;

  -- 2. Revoke tokens whose refresh token has expired
  UPDATE oauth_tokens SET revoked_at = now()
  WHERE revoked_at IS NULL
    AND refresh_token_expires_at < now();
  GET DIAGNOSTICS v_tokens_revoked = ROW_COUNT;

  -- 3. Delete old revoked API keys (cascades to oauth_tokens via FK)
  -- This covers both OAuth-issued and manually-revoked keys
  DELETE FROM api_keys
  WHERE is_active = false
    AND revoked_at IS NOT NULL
    AND revoked_at < now() - INTERVAL '30 days';
  GET DIAGNOSTICS v_old_keys_deleted = ROW_COUNT;

  -- 4. Delete orphaned OAuth clients (no tokens/codes after 7 days)
  DELETE FROM oauth_clients oc
  WHERE oc.created_at < now() - INTERVAL '7 days'
    AND NOT EXISTS (
      SELECT 1 FROM oauth_authorization_codes oac WHERE oac.client_id = oc.client_id
    )
    AND NOT EXISTS (
      SELECT 1 FROM oauth_tokens ot WHERE ot.client_id = oc.client_id
    );
  GET DIAGNOSTICS v_clients_deleted = ROW_COUNT;

  RETURN QUERY SELECT v_codes_deleted, v_tokens_revoked, v_clients_deleted, v_old_keys_deleted;
END;
$$;

REVOKE ALL ON FUNCTION public.cleanup_expired_oauth_data() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.cleanup_expired_oauth_data() TO service_role;

-- ============================================================
-- Function: rotate_oauth_token (atomic revoke old + issue new)
-- Combines revoke + issue in a single transaction. Checks ROW_COUNT
-- after revoking to guard against double-rotation race conditions.
-- ============================================================

CREATE OR REPLACE FUNCTION public.rotate_oauth_token(
  -- Old token to revoke
  p_old_token_id UUID,
  p_old_api_key_id UUID,
  -- New token to issue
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
SET search_path = public
AS $$
DECLARE
  v_api_key_id UUID;
  v_rows_revoked INTEGER;
BEGIN
  -- Step 1: Revoke old token (atomic guard against double-rotation)
  UPDATE oauth_tokens
  SET revoked_at = now()
  WHERE id = p_old_token_id
    AND revoked_at IS NULL;

  GET DIAGNOSTICS v_rows_revoked = ROW_COUNT;

  IF v_rows_revoked = 0 THEN
    RAISE EXCEPTION 'Token already revoked or does not exist'
      USING ERRCODE = 'P0002';  -- no_data_found
  END IF;

  UPDATE api_keys
  SET is_active = false, revoked_at = now()
  WHERE id = p_old_api_key_id
    AND is_active = true;

  -- Step 2: Issue new API key + token record
  INSERT INTO api_keys (
    company_id, user_id, name, prefix, key_hash, scopes, expires_at
  ) VALUES (
    p_company_id, p_user_id, p_key_name, p_key_prefix, p_key_hash,
    p_scopes, p_key_expires_at
  ) RETURNING id INTO v_api_key_id;

  INSERT INTO oauth_tokens (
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

REVOKE ALL ON FUNCTION public.rotate_oauth_token(UUID, UUID, TEXT, UUID, UUID, TEXT, VARCHAR, TEXT, TEXT[], TIMESTAMPTZ, TEXT, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.rotate_oauth_token(UUID, UUID, TEXT, UUID, UUID, TEXT, VARCHAR, TEXT, TEXT[], TIMESTAMPTZ, TEXT, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ) TO service_role;

-- ============================================================
-- Function: insert_api_key_if_under_limit
-- Atomic API key insert with max-key count guard.
-- Uses SELECT ... FOR UPDATE on the company row to serialize
-- concurrent inserts, preventing TOCTOU races on key count.
-- ============================================================

CREATE OR REPLACE FUNCTION public.insert_api_key_if_under_limit(
  p_company_id    UUID,
  p_user_id       UUID,
  p_name          TEXT,
  p_prefix        TEXT,
  p_key_hash      TEXT,
  p_scopes        TEXT[],
  p_expires_at    TIMESTAMPTZ DEFAULT NULL,
  p_max_keys      INT DEFAULT 25
)
RETURNS TABLE(
  id                    UUID,
  name                  TEXT,
  prefix                TEXT,
  scopes                TEXT[],
  rate_limit_per_minute INTEGER,
  created_at            TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_count INT;
  v_new_id UUID;
BEGIN
  -- Lock the company row to serialize concurrent key creation
  PERFORM 1 FROM companies WHERE companies.id = p_company_id FOR UPDATE;

  -- Count active keys under the lock
  SELECT count(*)::INT INTO v_count
  FROM api_keys ak
  WHERE ak.company_id = p_company_id
    AND ak.is_active = true;

  IF v_count >= p_max_keys THEN
    RAISE EXCEPTION 'MAX_API_KEYS_EXCEEDED'
      USING ERRCODE = 'P0001',
            HINT = format('Company %s has %s active keys (limit %s)', p_company_id, v_count, p_max_keys);
  END IF;

  INSERT INTO api_keys (company_id, user_id, name, prefix, key_hash, scopes, expires_at)
  VALUES (p_company_id, p_user_id, p_name, p_prefix, p_key_hash, p_scopes, p_expires_at)
  RETURNING api_keys.id INTO v_new_id;

  RETURN QUERY
  SELECT ak.id, ak.name, ak.prefix, ak.scopes, ak.rate_limit_per_minute, ak.created_at
  FROM api_keys ak
  WHERE ak.id = v_new_id;
END;
$$;

REVOKE ALL ON FUNCTION public.insert_api_key_if_under_limit(UUID, UUID, TEXT, TEXT, TEXT, TEXT[], TIMESTAMPTZ, INT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.insert_api_key_if_under_limit(UUID, UUID, TEXT, TEXT, TEXT, TEXT[], TIMESTAMPTZ, INT) TO service_role;
GRANT EXECUTE ON FUNCTION public.insert_api_key_if_under_limit(UUID, UUID, TEXT, TEXT, TEXT, TEXT[], TIMESTAMPTZ, INT) TO authenticated;
