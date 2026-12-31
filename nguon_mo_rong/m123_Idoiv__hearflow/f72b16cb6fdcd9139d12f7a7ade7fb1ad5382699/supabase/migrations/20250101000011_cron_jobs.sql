-- ============================================================================
-- Migration: Cron Jobs
-- ============================================================================
-- pg_cron scheduled jobs for maintenance tasks.
-- Keep separate for environment-specific timing adjustments.
-- ============================================================================

-- Note: pg_cron is available on Supabase platform but might not be in local dev
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- ============================================================================
-- Cron Secret Validation Helper
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_cron_secret_hash()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT current_setting('app.cron_secret_hash', true);
$$;

REVOKE ALL ON FUNCTION public.get_cron_secret_hash() FROM public, anon, authenticated;

COMMENT ON FUNCTION public.get_cron_secret_hash() IS
  'Internal helper to retrieve cron secret hash for validation.';

-- ============================================================================
-- List Integrations Ready for Sync (Cron Job Helper)
-- ============================================================================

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
  expected_token text;
  v_current_dow int;  -- Current day of week (1=Monday, 7=Sunday)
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

  -- Defense-in-depth: validate caller token
  expected_token := 'hearflow-cron-sync-v1';
  
  IF p_caller_token IS NULL OR p_caller_token != expected_token THEN
    RETURN;
  END IF;

  -- Get current day of week (ISO 8601: 1=Monday, 7=Sunday)
  -- PostgreSQL EXTRACT(isodow) returns 1-7 where 1=Monday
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
    -- Weekly sync filter: only sync on the company's configured sync_day
    -- Default to Monday (1) if not configured
    AND COALESCE((c.settings->>'sync_day')::int, 1) = v_current_dow
  ORDER BY i.last_sync_at ASC NULLS FIRST, i.id ASC
  LIMIT p_limit
  OFFSET p_offset;
END;
$$;

REVOKE ALL ON FUNCTION public.list_integrations_ready_for_sync(timestamptz, int, int, text) FROM public;
GRANT EXECUTE ON FUNCTION public.list_integrations_ready_for_sync(timestamptz, int, int, text) TO anon;

COMMENT ON FUNCTION public.list_integrations_ready_for_sync IS
  'Cron job helper: returns active integrations ready for sync with caller token validation.';

-- ============================================================================
-- Schedule Cron Jobs
-- ============================================================================

DO $outer$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'cron') THEN
    -- Schedule orphaned user cleanup (hourly)
    IF NOT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'cleanup_orphaned_users') THEN
      PERFORM cron.schedule(
        'cleanup_orphaned_users',
        '0 * * * *',
        'SELECT cleanup_orphaned_users()'
      );
    END IF;
    
    -- Schedule expired sync_locks cleanup (every 15 minutes)
    -- Prevents unbounded growth of the sync_locks table from expired locks
    IF NOT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'cleanup_expired_sync_locks') THEN
      PERFORM cron.schedule(
        'cleanup_expired_sync_locks',
        '*/15 * * * *',
        $inner$DELETE FROM sync_locks WHERE expires_at < NOW() - INTERVAL '1 hour'$inner$
      );
    END IF;
  END IF;
END;
$outer$;
