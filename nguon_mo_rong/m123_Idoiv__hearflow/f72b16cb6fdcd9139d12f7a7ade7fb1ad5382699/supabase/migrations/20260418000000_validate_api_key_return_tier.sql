-- Migration: Extend validate_api_key to return subscription tier + status
--
-- Motivation: Every API-key request was making 3 DB round-trips
-- (validate_api_key, getCompanyTier SELECT on companies, set_worker_context).
-- Returning the tier fields from the validation RPC drops that to 2 and makes
-- the tier check atomic with validation. The auth wrapper parses the returned
-- strings with the same schemas as getCompanyTier (subscriptionTierSchema,
-- subscriptionStatusSchema) and computes the effective tier in-process.
--
-- Behavior preserved:
--   - Two-step validate (SELECT id -> UPDATE by PK) keeps the TOCTOU-safe
--     structure from the original 20260311000001 + 20260312000001 migrations.
--   - SECURITY DEFINER, search_path lock, service_role-only grants unchanged.

-- Drop existing function first: adding OUT columns changes the return type,
-- which CREATE OR REPLACE cannot do (SQLSTATE 42P13).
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

  -- Return the validated key data + company's tier/status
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
  JOIN users u ON u.id = ak.user_id
  JOIN companies c ON c.id = ak.company_id
  WHERE ak.id = v_key_id;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_api_key(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.validate_api_key(TEXT) TO service_role;
