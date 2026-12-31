-- ============================================================================
-- Category Counts Performance Index
-- Created: 2025-02-08
-- Purpose: Optimize get_category_counts() RPC as data grows
-- ============================================================================
-- The GROUP BY category query in get_category_counts filters on
-- (company_id, status = 'active', pending_dedup = false). A partial
-- compound index avoids full-table scans at higher row volumes.

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_insights_category_counts
ON insights(company_id, category)
WHERE status = 'active' AND pending_dedup = false;
