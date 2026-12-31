-- ============================================================================
-- Migration: Add composite index for cron sync backfill filter
-- ============================================================================
-- The list_integrations_ready_for_sync() function (added in 20260325000002)
-- filters on status = 'active' AND backfill_status IN ('completed', 'partial_success').
-- Existing indexes cover stuck/queued backfill states but not the sync-ready states.
--
-- Related indexes:
--   idx_integrations_stuck_backfill  — (backfill_status, backfill_started_at) WHERE backfill_status = 'in_progress'
--   idx_integrations_backfill_queued — (backfill_status, backfill_queued_at)  WHERE backfill_status = 'pending'
-- ============================================================================

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_integrations_active_backfill_ready
  ON public.integrations (status, backfill_status)
  WHERE status = 'active'
    AND backfill_status IN ('completed', 'partial_success');
