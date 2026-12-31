-- Add from_backfill column to insights so the monthly quota counter can
-- distinguish backfill-origin clusters from ongoing-sync clusters.
--
-- Driven by:
--   - The pipeline already bypasses CheckInsightQuotaStep and the
--     ClusterInsightsStep quota gate when `isBackfill = true` (see
--     workers/pipeline/steps/checkQuotaStep.ts:29 and
--     workers/pipeline/steps/clusterInsightsStep.ts:154). Before this change,
--     those insights still landed in the `insights` table unmarked and were
--     counted against `insightsPerMonth` by the /api/v1/billing/usage endpoint
--     and InsightClusterRepository.countActiveThisMonth(), which caused the
--     QuotaBanner to flash "exhausted" the moment a new-integration backfill
--     finished and blocked any genuinely new ongoing-sync insights.
--   - With this column, the worker write path stamps `from_backfill = true`
--     for backfill runs, and the two read paths filter it out so the monthly
--     cap only governs ongoing-sync insights. Backfill is still bounded by
--     the per-tier backfill window (entitlements.backfillDays).
--
-- Default `false` is deliberate: existing rows (pre-migration) continue to
-- count against the monthly quota exactly as they did before, so behavior is
-- unchanged for companies that never ran a backfill under the new code path.

ALTER TABLE insights
  ADD COLUMN IF NOT EXISTS from_backfill BOOLEAN NOT NULL DEFAULT false;

COMMENT ON COLUMN insights.from_backfill IS
  'True when this insight was created during an integration backfill run '
  '(ProcessingContext.isBackfill = true). Excluded from the monthly insight '
  'quota count in countActiveThisMonth() and /api/v1/billing/usage so the '
  'plan cap (insightsPerMonth) only governs ongoing-sync insights. Backfill '
  'itself is bounded by entitlements.backfillDays instead of an insight count.';

-- Partial index matching the exact predicate used by both the worker quota
-- gate (countActiveThisMonth) and the billing usage endpoint. Keeps the
-- monthly quota count O(log n) on the subset of rows that actually count.
CREATE INDEX IF NOT EXISTS insights_monthly_quota_idx
  ON insights (company_id, created_at)
  WHERE status = 'active'
    AND pending_dedup = false
    AND evidence_count > 0
    AND from_backfill = false;

-- Extend find_or_create_insight() to accept the backfill origin flag so the
-- non-gray-zone clustering path (PostgresInsightClusterRepository.findOrCreate)
-- also marks rows correctly.
--
-- IMPORTANT: We DROP the existing 6-arg overload first instead of relying on
-- CREATE OR REPLACE. Postgres treats `CREATE OR REPLACE FUNCTION` with a
-- different parameter count as a NEW overload (because the function signature
-- includes the parameter list), not a replacement. Leaving both overloads
-- around would:
--   1. Make 3-arg callers (e.g. supabase/tests/database/03_rpc_isolation.test.sql)
--      ambiguous — Postgres errors with "function ... is not unique" because
--      both overloads can match when later args use defaults.
--   2. Leave the new 7-arg overload without the GRANT EXECUTE that the
--      original migration (20250101000007_functions.sql:1333) granted on the
--      6-arg signature, breaking service_role calls from the worker.
-- DROP-then-CREATE forces a single, unambiguous signature and we re-issue
-- the grant on the new one below.
DROP FUNCTION IF EXISTS find_or_create_insight(
  uuid,
  extensions.vector,
  float,
  text,
  evidence_category,
  boolean
);

CREATE FUNCTION find_or_create_insight(
  p_company_id uuid,
  p_embedding extensions.vector(2000),
  p_similarity_threshold float DEFAULT 0.88,
  p_default_title text DEFAULT 'Untitled Insight',
  p_category evidence_category DEFAULT NULL,
  p_same_category_only boolean DEFAULT true,
  p_from_backfill boolean DEFAULT false
)
RETURNS uuid
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_insight_id uuid;
  v_worker_context TEXT;
  v_similarity float;
BEGIN
  -- Validate worker context is set (required for security)
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  -- H3: Acquire advisory lock to prevent concurrent inserts creating duplicate insights.
  -- Uses hashtext(company_id::text) to get a stable int for the lock key.
  -- This serializes find_or_create_insight calls within the same company but allows
  -- different companies to proceed in parallel.
  PERFORM pg_advisory_xact_lock(hashtext(p_company_id::text));

  -- Set HNSW search parameter for accuracy
  PERFORM set_config('hnsw.ef_search', '100', true);

  -- KNN pattern: get top candidate with ORDER BY <=> LIMIT 1, then check threshold
  -- This is O(log n) with HNSW index instead of O(n) full scan
  SELECT
    i.id,
    (1 - (i.embedding <=> p_embedding))::float
  INTO v_insight_id, v_similarity
  FROM insights i
  WHERE i.company_id = p_company_id
    AND i.status = 'active'
    AND i.embedding IS NOT NULL
    AND (
      -- Category constraint: either disabled, no category specified, or must match
      NOT p_same_category_only
      OR p_category IS NULL
      OR i.category = p_category
    )
  ORDER BY i.embedding <=> p_embedding  -- KNN: index-friendly distance ordering
  LIMIT 1;

  -- Check if best match exceeds threshold
  IF v_insight_id IS NOT NULL AND v_similarity > p_similarity_threshold THEN
    RETURN v_insight_id;
  END IF;

  -- No sufficient match found, create new insight. Stamp `from_backfill` so
  -- the monthly quota counter can exclude backfill-origin rows.
  INSERT INTO insights (
    company_id,
    title,
    category,
    embedding,
    evidence_count,
    from_backfill
  ) VALUES (
    p_company_id,
    p_default_title,
    p_category,
    p_embedding,
    0,  -- Will be incremented when evidence is linked
    p_from_backfill
  )
  RETURNING id INTO v_insight_id;

  RETURN v_insight_id;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_or_create_insight IS
  'Find or create an insight for clustering using HNSW KNN pattern. '
  'Default threshold is 0.88 for enriched embeddings. '
  'Uses ORDER BY <=> LIMIT 1 pattern for index efficiency. '
  'Acquires advisory lock per company to prevent duplicate inserts. '
  'Requires worker context to be set via set_worker_context(). '
  'p_from_backfill: when true, created rows are excluded from monthly quota counts.';

-- Re-grant EXECUTE on the new 7-arg signature. The original grant in
-- 20250101000007_functions.sql:1333 was scoped to the 6-arg signature, which
-- the DROP above removed; without this re-grant the worker (running as
-- service_role) would fail with "permission denied for function".
GRANT EXECUTE ON FUNCTION find_or_create_insight(
  uuid,
  extensions.vector,
  float,
  text,
  evidence_category,
  boolean,
  boolean
) TO service_role;
