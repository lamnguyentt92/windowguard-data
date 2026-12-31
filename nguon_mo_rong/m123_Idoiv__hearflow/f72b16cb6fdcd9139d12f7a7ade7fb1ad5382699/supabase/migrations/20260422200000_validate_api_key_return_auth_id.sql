-- Migration: validate_api_key returns users.auth_id
--
-- Context: withApiKeyAuth will mint a Supabase-format JWT after validating the
-- API key, so route handlers can use an RLS-enforced Supabase client instead
-- of a service-role one. The JWT `sub` claim must equal `auth.users.id`
-- (which public.users.auth_id references) so that auth.uid() matches
-- existing RLS policies like `users.auth_id = auth.uid()`.
--
-- Returning auth_id from this RPC avoids an extra lookup per authenticated
-- API-key request. No behavior change for existing callers — auth_id is
-- simply an additional column on the result row.
--
-- Behavior preserved:
--   - Unknown / inactive / revoked / expired keys still return 0 rows.
--   - Two-step validate (SELECT id -> UPDATE by PK) is unchanged.
--   - LEFT JOIN for orphaned-row resilience (see 20260418000001) unchanged.
--   - SECURITY DEFINER, search_path lock, service_role-only grants unchanged.

DROP FUNCTION IF EXISTS public.validate_api_key(TEXT);

CREATE OR REPLACE FUNCTION public.validate_api_key(p_key_hash TEXT)
RETURNS TABLE(
  api_key_id UUID,
  company_id UUID,
  user_id UUID,
  auth_id UUID,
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
  SELECT ak.id INTO v_key_id
  FROM api_keys ak
  WHERE ak.key_hash = p_key_hash
    AND ak.is_active = true
    AND ak.revoked_at IS NULL
    AND (ak.expires_at IS NULL OR ak.expires_at > now());

  IF v_key_id IS NULL THEN
    RETURN;
  END IF;

  UPDATE api_keys SET
    last_used_at = now(),
    usage_count = usage_count + 1
  WHERE id = v_key_id;

  RETURN QUERY
  SELECT
    ak.id,
    ak.company_id,
    ak.user_id,
    u.auth_id,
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

COMMENT ON FUNCTION public.validate_api_key IS
  'Validates an API key hash. Returns the key id, owning company/user, user auth_id (for JWT sub), scopes, rate limit, role, and subscription state. Used by withApiKeyAuth to mint a Supabase-format JWT for RLS-enforced queries.';
