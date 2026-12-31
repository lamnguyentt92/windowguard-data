-- ============================================================================
-- Migration: Filter cron sync by backfill_status
-- ============================================================================
-- BUG FIX: list_integrations_ready_for_sync() dispatched sync jobs for
-- integrations whose backfill had not yet completed. The sync worker already
-- guards against this (returns "skipped"), but the noop jobs consumed queue
-- capacity and added noise to logs.
--
-- Fix: Add backfill_status filter so only integrations with completed or
-- partial_success backfill are returned. This is defense-in-depth alongside
-- the existing worker-side guard in apps/web/workers/sync.ts.
-- ============================================================================

-- Normalize legacy integrations that may have NULL backfill_status.
-- Active integrations without a backfill_status are assumed to have completed
-- their initial backfill before tracking was added.
UPDATE public.integrations
   SET backfill_status = 'completed'
 WHERE backfill_status IS NULL
   AND status = 'active';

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

  -- Compare SHA-256 hash of provided token against stored hash.
  -- MUST use extensions.digest() because search_path = public (pgcrypto is in extensions).
  provided_hash := encode(extensions.digest(p_caller_token, 'sha256'), 'hex');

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
    AND i.backfill_status IN ('completed', 'partial_success')
    AND (i.last_sync_at IS NULL OR i.last_sync_at < p_cutoff)
    AND COALESCE((c.settings->>'sync_day')::int, 1) = v_current_dow
  ORDER BY i.last_sync_at ASC NULLS FIRST, i.id ASC
  LIMIT p_limit
  OFFSET p_offset;
END;
$$;

COMMENT ON FUNCTION public.list_integrations_ready_for_sync IS
  'Cron job helper: returns active integrations with completed backfill, ready for incremental sync. Requires service_role and HMAC-validated caller token (defense-in-depth).';
