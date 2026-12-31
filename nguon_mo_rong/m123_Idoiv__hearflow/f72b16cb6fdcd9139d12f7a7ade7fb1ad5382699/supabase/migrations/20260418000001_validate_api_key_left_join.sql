-- Migration: Make validate_api_key resilient to orphaned api_keys rows
--
-- Context: 20260418000000 added a JOIN to users + companies to return
-- subscription tier alongside key validation. That join was an INNER JOIN —
-- if an api_keys row ever points to a missing users/companies row (out-of-band
-- DB ops, partial restores, future schema changes that loosen the FK),
-- validate_api_key returns 0 rows and the wrapper surfaces a misleading
-- "Invalid or expired API key" 401 instead of a clear data-integrity error.
--
-- Today the FKs are NOT NULL with ON DELETE CASCADE so orphans should not
-- exist via normal app paths, but conflating "unknown key" with "orphaned key"
-- makes incident triage hard. This migration switches to LEFT JOIN so the
-- key still resolves; the wrapper checks the joined columns explicitly and
-- returns 500 (data integrity) when they are NULL, distinct from 401.
--
-- Behavior preserved:
--   - Unknown / inactive / revoked / expired keys still return 0 rows.
--   - Two-step validate (SELECT id -> UPDATE by PK) is unchanged.
--   - SECURITY DEFINER, search_path lock, service_role-only grants unchanged.

DROP FUNCTION IF EXISTS public.validate_api_key(TEXT);

CREATE OR REPLACE FUNCTION public.validate_api_key(p_key_hash TEXT)
RETURNS TABLE(
  api_key_id UUID,
  company_id UUID,
  user_id UUID,
  scopes TEXT[],
  rate_limit_per_minute INTEGER,
  user_role TEXT,
  subscription_tier TEXT,
  subscription_status TEXT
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

  -- LEFT JOIN: resolve the key even if users/companies row is missing.
  -- The auth wrapper distinguishes "valid key, missing FK row" (500) from
  -- "unknown key" (401) by checking whether user_role / subscription_tier
  -- come back NULL.
  RETURN QUERY
  SELECT
    ak.id,
    ak.company_id,
    ak.user_id,
    ak.scopes,
    ak.rate_limit_per_minute,
    u.role::TEXT,
    c.subscription_tier,
    c.subscription_status
  FROM api_keys ak
  LEFT JOIN users u ON u.id = ak.user_id
  LEFT JOIN companies c ON c.id = ak.company_id
  WHERE ak.id = v_key_id;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_api_key(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.validate_api_key(TEXT) TO service_role;