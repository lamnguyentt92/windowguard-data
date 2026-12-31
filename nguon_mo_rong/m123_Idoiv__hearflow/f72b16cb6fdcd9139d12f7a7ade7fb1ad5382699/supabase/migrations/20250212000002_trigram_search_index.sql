-- ============================================================================
-- Migration: GIN Trigram Index for Insight Title Search
-- ============================================================================
-- Without this index: ILIKE '%search%' forces sequential scan within company rows
-- With this index: GIN trigram scan, typically 10-100x faster for >1000 rows
--
-- Partial index matches the dashboard query pattern:
--   WHERE status = 'active' AND pending_dedup = false
--
-- Note: Trigram indexes require search terms >= 3 characters to be effective.
-- GIN indexes are larger than B-tree and slower to update, but insights.title
-- changes are infrequent (user edits only).
--
-- For production with large tables, consider applying with CONCURRENTLY
-- outside a transaction instead.
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_insights_title_trigram
ON insights USING gin (title extensions.gin_trgm_ops)
WHERE status = 'active' AND pending_dedup = false;
