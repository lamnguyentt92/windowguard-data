-- Migration: OAuth security hardening
-- Adds: revoke_token_family function, revoke_oauth_token_by_hash function
-- Fixes: refresh token reuse detection (family revocation)
-- Fixes: token revocation by hash (for RFC 7009 revoke endpoint)

-- ============================================================
-- Function: revoke_token_family
-- Revokes ALL active tokens for a given client_id + user_id pair.
-- Called when refresh token reuse is detected (a strong signal
-- of token theft). Revokes both oauth_tokens and their api_keys.
-- ============================================================

CREATE OR REPLACE FUNCTION public.revoke_token_family(
  p_client_id TEXT,
  p_user_id UUID
)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_revoked_count INTEGER;
  v_api_keys_revoked INTEGER;
BEGIN
  -- Revoke all active API keys associated with this client+user's tokens
  UPDATE api_keys
  SET is_active = false, revoked_at = now()
  WHERE id IN (
    SELECT ot.api_key_id
    FROM oauth_tokens ot
    WHERE ot.client_id = p_client_id
      AND ot.user_id = p_user_id
      AND ot.revoked_at IS NULL
  )
  AND is_active = true;

  GET DIAGNOSTICS v_api_keys_revoked = ROW_COUNT;

  -- Revoke all active oauth_tokens for this client+user
  UPDATE oauth_tokens
  SET revoked_at = now()
  WHERE client_id = p_client_id
    AND user_id = p_user_id
    AND revoked_at IS NULL;

  GET DIAGNOSTICS v_revoked_count = ROW_COUNT;

  RETURN v_revoked_count + v_api_keys_revoked;
END;
$$;

REVOKE ALL ON FUNCTION public.revoke_token_family(TEXT, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.revoke_token_family(TEXT, UUID) TO service_role;

-- ============================================================
-- Function: revoke_oauth_token_by_hash
-- Revokes a token by access_token_hash or refresh_token_hash.
-- Used by the RFC 7009 token revocation endpoint.
-- Returns the number of tokens revoked (0 or 1).
-- ============================================================

CREATE OR REPLACE FUNCTION public.revoke_oauth_token_by_hash(
  p_token_hash TEXT,
  p_client_id TEXT,
  p_token_type_hint TEXT DEFAULT NULL
)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_token_record RECORD;
BEGIN
  -- Try to find by access_token_hash or refresh_token_hash
  -- If hint is provided, check that column first for efficiency
  IF p_token_type_hint = 'refresh_token' THEN
    SELECT id, api_key_id INTO v_token_record
    FROM oauth_tokens
    WHERE refresh_token_hash = p_token_hash
      AND client_id = p_client_id
      AND revoked_at IS NULL;
  ELSIF p_token_type_hint = 'access_token' THEN
    SELECT id, api_key_id INTO v_token_record
    FROM oauth_tokens
    WHERE access_token_hash = p_token_hash
      AND client_id = p_client_id
      AND revoked_at IS NULL;
  ELSE
    -- No hint: try access_token first, then refresh_token
    SELECT id, api_key_id INTO v_token_record
    FROM oauth_tokens
    WHERE (access_token_hash = p_token_hash OR refresh_token_hash = p_token_hash)
      AND client_id = p_client_id
      AND revoked_at IS NULL;
  END IF;

  IF v_token_record IS NULL THEN
    -- Per RFC 7009 §2.2: invalid tokens do not cause an error response
    RETURN 0;
  END IF;

  -- Revoke the token
  UPDATE oauth_tokens
  SET revoked_at = now()
  WHERE id = v_token_record.id
    AND revoked_at IS NULL;

  -- Revoke the associated API key
  UPDATE api_keys
  SET is_active = false, revoked_at = now()
  WHERE id = v_token_record.api_key_id
    AND is_active = true;

  RETURN 1;
END;
$$;

REVOKE ALL ON FUNCTION public.revoke_oauth_token_by_hash(TEXT, TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.revoke_oauth_token_by_hash(TEXT, TEXT, TEXT) TO service_role;

-- ============================================================
-- Table: ai_kill_switches
-- Durable fallback for Redis-based AI kill switch.
-- When Redis is unavailable, workers check/set kill switch state here.
-- Access: service-role only (RLS enabled, no policies).
-- ============================================================

CREATE TABLE ai_kill_switches (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid REFERENCES companies(id) ON DELETE CASCADE,
  scope text NOT NULL CHECK (scope IN ('company', 'global')),
  reason text NOT NULL,
  activated_at timestamptz NOT NULL DEFAULT now(),
  activated_by text,
  expires_at timestamptz,
  UNIQUE (company_id, scope)
);

ALTER TABLE ai_kill_switches ENABLE ROW LEVEL SECURITY;

CREATE INDEX idx_ai_kill_switches_company ON ai_kill_switches (company_id) WHERE company_id IS NOT NULL;
CREATE INDEX idx_ai_kill_switches_global ON ai_kill_switches (scope) WHERE scope = 'global';

COMMENT ON TABLE ai_kill_switches IS 'Durable fallback for Redis-based AI kill switch. Checked when Redis is unavailable.';
COMMENT ON COLUMN ai_kill_switches.company_id IS 'NULL for global kill switch, company UUID for per-company';
COMMENT ON COLUMN ai_kill_switches.expires_at IS 'NULL means no auto-expiry (requires manual deactivation)';
