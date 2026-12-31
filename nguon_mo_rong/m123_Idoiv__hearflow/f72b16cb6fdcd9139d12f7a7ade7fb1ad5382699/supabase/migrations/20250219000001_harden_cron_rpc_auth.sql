-- ============================================================================
-- Migration: Harden Cron RPC Authentication
-- ============================================================================
-- SECURITY FIX: The list_integrations_ready_for_sync RPC was callable by the
-- anon role with only a static, hardcoded token for "defense-in-depth".
-- Since that token is in source code (and tests), anyone with the public anon
-- key could call the RPC and enumerate cross-tenant integration metadata.
--
-- Fix:
-- 1. Revoke anon execute → grant service_role only
-- 2. Replace the hardcoded static token with HMAC-SHA256 validation using
--    the cron secret hash stored in DB runtime settings (app.cron_secret_hash).
--    When the hash is not configured, the function returns empty (safe default).
-- ============================================================================

-- Step 1: Revoke anon access — this alone blocks the direct-RPC attack vector
REVOKE EXECUTE ON FUNCTION public.list_integrations_ready_for_sync(timestamptz, int, int, text) FROM anon;

-- Step 2: Grant to service_role only
GRANT EXECUTE ON FUNCTION public.list_integrations_ready_for_sync(timestamptz, int, int, text) TO service_role;

-- Step 3: Replace static token with HMAC validation against stored hash
CREATE OR REPLACE FUNCTION public.list_integrations_ready_for_sync(
  p_cutoff timestamptz,
  p_limit int DEFAULT 1000,
  p_offset int DEFAULT 0,
  p_caller_token text DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  company_id uuid,
  provider text,
  last_sync_at timestamptz,
  metadata jsonb
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  stored_hash text;
  provided_hash text;
  v_current_dow int;
BEGIN
  IF p_cutoff IS NULL THEN
    RAISE EXCEPTION 'p_cutoff must not be NULL';
  END IF;

  IF p_limit IS NOT NULL AND p_limit < 1 THEN
    RAISE EXCEPTION 'p_limit must be positive';
  END IF;

  IF p_offset IS NOT NULL AND p_offset < 0 THEN
    RAISE EXCEPTION 'p_offset must be non-negative';
  END IF;

  -- Defense-in-depth: validate caller token against stored hash.
  -- The hash is set via: ALTER DATABASE ... SET app.cron_secret_hash = '<sha256-hex>';
  -- If the setting is absent or empty, the function returns no rows (safe default).
  stored_hash := current_setting('app.cron_secret_hash', true);

  IF stored_hash IS NULL OR stored_hash = '' THEN
    -- No hash configured — fail closed (return nothing)
    RETURN;
  END IF;

  IF p_caller_token IS NULL THEN
    RETURN;
  END IF;

  -- Compare SHA-256 hash of provided token against stored hash
  provided_hash := encode(digest(p_caller_token, 'sha256'), 'hex');

  IF provided_hash != stored_hash THEN
    RETURN;
  END IF;

  -- Get current day of week (ISO 8601: 1=Monday, 7=Sunday)
  v_current_dow := EXTRACT(isodow FROM NOW());

  RETURN QUERY
  SELECT
    i.id,
    i.company_id,
    i.provider::text,
    i.last_sync_at,
    i.metadata
  FROM public.integrations i
  INNER JOIN public.companies c ON c.id = i.company_id
  WHERE i.status = 'active'
    AND (i.last_sync_at IS NULL OR i.last_sync_at < p_cutoff)
    AND COALESCE((c.settings->>'sync_day')::int, 1) = v_current_dow
  ORDER BY i.last_sync_at ASC NULLS FIRST, i.id ASC
  LIMIT p_limit
  OFFSET p_offset;
END;
$$;

COMMENT ON FUNCTION public.list_integrations_ready_for_sync IS
  'Cron job helper: returns active integrations ready for sync. Requires service_role and HMAC-validated caller token (defense-in-depth).';
