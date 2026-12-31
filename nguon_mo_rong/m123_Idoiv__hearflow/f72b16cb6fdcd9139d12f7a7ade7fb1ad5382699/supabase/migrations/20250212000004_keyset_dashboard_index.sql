-- ============================================================================
-- Migration: Keyset Pagination Index for Dashboard
-- ============================================================================
-- Supports cursor-based (keyset) pagination on the insights dashboard.
-- Keyset pagination is O(log n) via index seek, vs offset pagination which
-- is O(n) as Postgres must scan and discard `offset` rows.
--
-- Matches the dashboard query pattern:
--   WHERE company_id = X AND status = 'active' AND pending_dedup = false
--   ORDER BY frequency_score DESC, id DESC
--
-- The id DESC tiebreaker ensures deterministic ordering when multiple
-- insights share the same frequency_score.
--
-- For production with large tables, consider applying with CONCURRENTLY
-- outside a transaction instead.
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_insights_keyset_dashboard
ON insights (company_id, frequency_score DESC, id DESC)
WHERE status = 'active' AND pending_dedup = false;
