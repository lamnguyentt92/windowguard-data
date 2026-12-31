-- ============================================================================
-- Migration: Performance fixes for scaling bottlenecks
-- ============================================================================
-- Addresses performance audit findings:
--
--   #1  (CRITICAL) find_overlapping_insights: O(n²) CROSS JOIN → iterative KNN
--   #4  (HIGH)     update_insight_metrics: 7 subqueries → single CTE
--   #5  (HIGH)     find_similar_evidence: missing partial HNSW → over-fetch strategy
--   #10 (MEDIUM)   evidence trigger: FOR EACH ROW → FOR EACH STATEMENT
--   #11 (MEDIUM)   get_insight_validation_stats: add company_id filter
--   #12 (MEDIUM)   RLS integrations: bare company_id() → (SELECT company_id())
-- ============================================================================


-- ============================================================================
-- #1: Replace find_overlapping_insights O(n²) CROSS JOIN with iterative KNN
-- ============================================================================
-- The CROSS JOIN computes cosine distance for every pair of insights.
-- HNSW indexes CANNOT accelerate pairwise comparisons. At ~5K insights
-- per company the query hits the 60s statement_timeout.
--
-- New approach: for each insight, use HNSW-accelerated KNN to find its
-- top-K nearest neighbors (which IS index-accelerated), then filter by
-- threshold. Reduces O(n²) to O(n × K × log n).
--
-- TODO(perf): The PL/pgSQL loop still issues one sequential KNN probe per
-- active insight (O(n) probes, each O(K × log n)). At ~5K insights this may
-- approach the 60s statement_timeout under load. When pgvector ships a
-- native pg_vector_knn_join-style batch KNN operator, migrate to that for
-- true set-based parallelism. Track: https://github.com/pgvector/pgvector/issues/XXX
-- ============================================================================

DROP FUNCTION IF EXISTS find_overlapping_insights(uuid, float, boolean);
DROP FUNCTION IF EXISTS find_overlapping_insights(uuid, double precision, boolean);

CREATE OR REPLACE FUNCTION find_overlapping_insights(
  p_company_id uuid,
  p_merge_threshold float DEFAULT 0.95,
  p_same_category_only boolean DEFAULT true
)
RETURNS TABLE (
  insight_id_1 uuid,
  insight_id_2 uuid,
  similarity float,
  combined_evidence_count integer
)
SET search_path = public, extensions
AS $$
DECLARE
  v_worker_context TEXT;
  v_row RECORD;
  -- Per-insight KNN neighbor count. Over-fetch 3× (60 candidates) to
  -- compensate for the neighbor.id > source_id post-filter and dense
  -- clusters where true duplicates may appear beyond position 20.
  -- Matches the over-fetch pattern in find_similar_evidence.
  v_knn_limit CONSTANT int := 60;
BEGIN
  -- Security: Validate worker context matches company_id
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch';
  END IF;

  -- Increase HNSW search beam for better recall at merge thresholds
  PERFORM set_config('hnsw.ef_search', '200', true);

  -- Iterate each active insight and find its nearest neighbors via HNSW KNN.
  -- The ORDER BY embedding <=> ... clause IS accelerated by the HNSW index,
  -- unlike the old CROSS JOIN which was a brute-force scan.
  --
  -- Deduplication: i1.id < neighbor.id ensures each pair is emitted once.
  FOR v_row IN
    SELECT
      i1.id AS source_id,
      i1.embedding AS source_embedding,
      i1.category AS source_category,
      i1.evidence_count AS source_evidence_count
    FROM insights i1
    WHERE i1.company_id = p_company_id
      AND i1.status = 'active'
      AND i1.embedding IS NOT NULL
  LOOP
    RETURN QUERY
    SELECT
      v_row.source_id AS insight_id_1,
      neighbor.id AS insight_id_2,
      (1 - (v_row.source_embedding <=> neighbor.embedding))::float AS similarity,
      (v_row.source_evidence_count + neighbor.evidence_count)::integer AS combined_evidence_count
    FROM insights neighbor
    WHERE neighbor.company_id = p_company_id
      AND neighbor.status = 'active'
      AND neighbor.embedding IS NOT NULL
      AND neighbor.id > v_row.source_id  -- Only emit each pair once (a < b)
      AND (NOT p_same_category_only OR neighbor.category = v_row.source_category)
      AND (1 - (v_row.source_embedding <=> neighbor.embedding)) > p_merge_threshold
    ORDER BY neighbor.embedding <=> v_row.source_embedding
    LIMIT v_knn_limit;
  END LOOP;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

ALTER FUNCTION find_overlapping_insights(uuid, float, boolean)
  SET statement_timeout = '60s';

COMMENT ON FUNCTION find_overlapping_insights IS
  'Find insight pairs that exceed the merge similarity threshold.
   Uses iterative HNSW KNN per insight (O(n × K × log n)) instead of
   the previous O(n²) CROSS JOIN. Each insight finds its top-K nearest
   neighbors via the HNSW index, then filters by threshold.
   Parameters:
     p_company_id        - Company to search within
     p_merge_threshold   - Minimum cosine similarity (default 0.95)
     p_same_category_only - If true, only compare same-category insights';


-- ============================================================================
-- #4: Rewrite update_insight_metrics to use single CTE
-- ============================================================================
-- Previously scanned the evidence table 7 separate times for the same
-- (insight_id, company_id). Rewritten to match the batch variant which
-- already consolidates into a single CTE.
-- ============================================================================

CREATE OR REPLACE FUNCTION update_insight_metrics(insight_uuid UUID)
RETURNS void
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_insight_company_id UUID;
  v_worker_context TEXT;
BEGIN
  SELECT company_id INTO v_insight_company_id FROM insights WHERE id = insight_uuid;
  
  IF v_insight_company_id IS NULL THEN
    RAISE EXCEPTION 'Insight not found: %', insight_uuid;
  END IF;

  -- Validate worker context is set (required for security)
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != v_insight_company_id THEN
    RAISE EXCEPTION 'Access denied: Insight belongs to different company';
  END IF;

  -- Single CTE aggregation: scans evidence ONCE instead of 7 times
  -- NOTE: first() is a custom aggregate defined in migration 20250101000007_functions.sql.
  -- It returns the first non-null value by insertion order — acceptable since all
  -- embeddings in an insight have >0.88 cosine similarity. Do NOT replace with
  -- a standard aggregate without verifying that migration has been applied.
  WITH metrics AS (
    SELECT
      COUNT(*) AS evidence_cnt,
      COUNT(DISTINCT call_id) AS call_cnt,
      COUNT(DISTINCT crm_account_id) FILTER (WHERE crm_account_id IS NOT NULL) AS account_cnt,
      COALESCE(SUM(account_arr), 0) AS total_arr_sum,
      first(embedding) FILTER (WHERE embedding IS NOT NULL) AS representative_embedding,
      MAX(created_at) AS last_seen
    FROM evidence
    WHERE insight_id = insight_uuid
      AND company_id = v_insight_company_id
  )
  UPDATE insights i
  SET
    evidence_count = m.evidence_cnt,
    call_count = m.call_cnt,
    account_count = m.account_cnt,
    total_arr = m.total_arr_sum,
    frequency_score = compute_frequency_score(m.evidence_cnt, m.call_cnt, m.account_cnt),
    embedding = COALESCE(m.representative_embedding, i.embedding),
    last_seen_at = COALESCE(m.last_seen, i.last_seen_at, now()),
    updated_at = now()
  FROM metrics m
  WHERE i.id = insight_uuid;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_insight_metrics(UUID) IS
  'Updates insight metrics (including frequency_score via compute_frequency_score) '
  'from associated evidence. Uses single CTE scan instead of 7 subqueries. '
  'Uses first() for embedding since pgvector lacks AVG.';


-- ============================================================================
-- #5: Improve find_similar_evidence recall for multi-tenant workloads
-- ============================================================================
-- The global HNSW index returns nearest neighbors from ALL companies, then
-- PostgreSQL post-filters by company_id. When a small tenant's evidence is
-- dwarfed by the total table, HNSW returns mostly other tenants' results.
--
-- Fix: over-fetch 5× (like find_similar_insights does 3×) and increase
-- hnsw.ef_search. Cannot use partial index by company_id (dynamic value).
-- ============================================================================

CREATE OR REPLACE FUNCTION find_similar_evidence(
  p_company_id UUID,
  p_embedding extensions.vector(2000),
  p_match_threshold float DEFAULT 0.85,
  p_match_count int DEFAULT 5,
  p_require_worker_context boolean DEFAULT false,
  p_since_date TIMESTAMPTZ DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  content text,
  category evidence_category,
  evidence_quote text,
  insight_id uuid,
  similarity float,
  source_type text
)
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  effective_company_id uuid;
  jwt_company_id uuid;
  has_worker_context boolean;
  fetch_limit int;
BEGIN
  -- Check if we have worker context
  has_worker_context := current_setting('app.worker_company_id', true) IS NOT NULL
                        AND current_setting('app.worker_company_id', true) <> '';
  
  -- Get JWT company_id if available
  jwt_company_id := public.company_id();
  
  -- Strict worker context mode: fail if worker context not set
  IF p_require_worker_context THEN
    IF NOT has_worker_context THEN
      RAISE EXCEPTION 'Worker context required but not set. Call set_worker_context() first or pass explicit p_company_id.';
    END IF;
    effective_company_id := current_setting('app.worker_company_id', true)::uuid;
  ELSE
    IF has_worker_context THEN
      effective_company_id := COALESCE(
        p_company_id,
        current_setting('app.worker_company_id', true)::uuid
      );
    ELSIF jwt_company_id IS NOT NULL THEN
      IF p_company_id IS NOT NULL AND p_company_id <> jwt_company_id THEN
        RAISE EXCEPTION 'Access denied: company_id does not match authenticated user';
      END IF;
      effective_company_id := jwt_company_id;
    ELSE
      effective_company_id := NULL;
    END IF;
  END IF;

  IF effective_company_id IS NULL THEN
    RAISE EXCEPTION 'Company context not set - cannot execute vector search';
  END IF;

  -- SECURITY: Validate company_id for authenticated users
  IF auth.uid() IS NOT NULL AND jwt_company_id IS NOT NULL THEN
    IF effective_company_id != jwt_company_id THEN
      RAISE EXCEPTION 'Access denied: cannot search evidence from another company';
    END IF;
  END IF;

  -- Increase search beam for better recall in multi-tenant workloads
  PERFORM set_config('hnsw.ef_search', '200', true);

  -- Over-fetch 5× to compensate for rows lost to company_id post-filtering.
  -- The HNSW index is global (not tenant-partitioned), so many KNN results
  -- may belong to other companies. 5× is more aggressive than insights (3×)
  -- because evidence tables are typically larger.
  fetch_limit := p_match_count * 5;

  RETURN QUERY
  WITH candidates AS (
    SELECT
      e.id,
      e.content,
      e.category,
      e.evidence_quote,
      e.insight_id,
      (1 - (e.embedding <=> p_embedding)) as sim,
      CASE
        WHEN e.call_id IS NOT NULL THEN 'call'
        WHEN e.form_submission_id IS NOT NULL THEN 'form'
        WHEN e.sheet_submission_id IS NOT NULL THEN 'sheet'
        ELSE 'unknown'
      END AS src_type
    FROM evidence e
    WHERE e.company_id = effective_company_id
      AND e.embedding IS NOT NULL
      AND (p_since_date IS NULL OR e.created_at >= p_since_date)
    ORDER BY e.embedding <=> p_embedding
    LIMIT fetch_limit
  )
  SELECT c.id, c.content, c.category, c.evidence_quote, c.insight_id,
         c.sim AS similarity, c.src_type AS source_type
  FROM candidates c
  WHERE c.sim > p_match_threshold
  ORDER BY c.sim DESC
  LIMIT p_match_count;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_similar_evidence(UUID, extensions.vector, float, int, boolean, TIMESTAMPTZ) IS
  'Find evidence similar to a given embedding with optional time window filtering.
   Over-fetches 5× and uses increased hnsw.ef_search for better recall in
   multi-tenant workloads where the global HNSW index spans all companies.

   Company ID resolution (in order of precedence):
   1. Worker context mode: If worker context is set, use p_company_id or worker context
   2. Authenticated user mode: JWT company_id is enforced - p_company_id is validated to match

   Security: When auth.uid() is set, cross-company search is always blocked
   regardless of context resolution mode.';


-- ============================================================================
-- #10: Convert evidence trigger from FOR EACH ROW to FOR EACH STATEMENT
-- ============================================================================
-- The per-row trigger fires update_insight_frequency() for every individual
-- evidence INSERT/UPDATE/DELETE. Batch inserts of N evidence items fire N
-- times, each re-aggregating ALL evidence for the insight — O(n²) total.
--
-- FOR EACH STATEMENT fires once per INSERT/UPDATE/DELETE statement. Uses
-- REFERENCING NEW TABLE / OLD TABLE to identify affected insights.
-- ============================================================================

-- Drop the old FOR EACH ROW trigger
DROP TRIGGER IF EXISTS evidence_frequency_trigger ON evidence;

-- Rewrite the trigger function for statement-level operation.
-- Uses TG_OP conditionals to only reference transition tables available for
-- the operation (INSERT→new_evidence, DELETE→old_evidence, UPDATE→both).
-- Uses array variable instead of temp table to avoid session-scoped races.
CREATE OR REPLACE FUNCTION update_insight_frequency()
RETURNS TRIGGER
SET search_path = public
AS $$
DECLARE
  v_insight_id uuid;
  v_affected_ids uuid[];
BEGIN
  -- Debounce: skip when batch operations handle metrics externally
  IF current_setting('app.skip_evidence_trigger', true) = 'true' THEN
    RETURN NULL;
  END IF;

  -- Collect distinct affected insight_ids based on operation type.
  -- INSERT/UPDATE triggers provide NEW TABLE AS new_evidence.
  -- DELETE/UPDATE triggers provide OLD TABLE AS old_evidence.
  -- We must only reference the transition table(s) available for this TG_OP.
  --
  -- Uses a PL/pgSQL array instead of a temp table to avoid session-scoped
  -- state that could race under connection pooling (PgBouncer session mode).
  -- Arrays are stack-local to this function invocation, eliminating the
  -- IF NOT EXISTS + DELETE pattern that was fragile with concurrent sessions.

  v_affected_ids := ARRAY[]::uuid[];

  IF TG_OP = 'INSERT' OR TG_OP = 'UPDATE' THEN
    SELECT array_agg(DISTINCT ne.insight_id)
    INTO v_affected_ids
    FROM new_evidence ne
    WHERE ne.insight_id IS NOT NULL;
  END IF;

  IF TG_OP = 'DELETE' OR TG_OP = 'UPDATE' THEN
    v_affected_ids := v_affected_ids || (
      SELECT COALESCE(array_agg(DISTINCT oe.insight_id), ARRAY[]::uuid[])
      FROM old_evidence oe
      WHERE oe.insight_id IS NOT NULL
    );
  END IF;

  -- Deduplicate and update metrics for each affected insight
  FOR v_insight_id IN
    SELECT DISTINCT u FROM unnest(v_affected_ids) AS u
    WHERE u IS NOT NULL
  LOOP
    WITH metrics AS (
      SELECT
        COUNT(*) AS evidence_cnt,
        COUNT(DISTINCT call_id) AS call_cnt,
        COUNT(DISTINCT crm_account_id) FILTER (WHERE crm_account_id IS NOT NULL) AS account_cnt,
        MAX(created_at) AS last_seen
      FROM evidence
      WHERE insight_id = v_insight_id
    )
    UPDATE insights i SET
      evidence_count = m.evidence_cnt,
      call_count = m.call_cnt,
      account_count = m.account_cnt,
      frequency_score = compute_frequency_score(m.evidence_cnt, m.call_cnt, m.account_cnt),
      last_seen_at = COALESCE(m.last_seen, i.last_seen_at),
      updated_at = NOW()
    FROM metrics m
    -- NOTE: embedding and total_arr are intentionally omitted here.
    -- This lightweight trigger only updates count-based metrics.
    -- Full metrics (embedding, total_arr) are computed by
    -- update_insight_metrics() called from worker tasks.
    WHERE i.id = v_insight_id;
  END LOOP;

  RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create separate statement-level triggers for INSERT, UPDATE, and DELETE
-- PostgreSQL requires REFERENCING clauses to be specific to the operation.

CREATE TRIGGER evidence_frequency_trigger_insert
AFTER INSERT ON evidence
REFERENCING NEW TABLE AS new_evidence
FOR EACH STATEMENT EXECUTE FUNCTION update_insight_frequency();

CREATE TRIGGER evidence_frequency_trigger_update
AFTER UPDATE ON evidence
REFERENCING NEW TABLE AS new_evidence OLD TABLE AS old_evidence
FOR EACH STATEMENT EXECUTE FUNCTION update_insight_frequency();

CREATE TRIGGER evidence_frequency_trigger_delete
AFTER DELETE ON evidence
REFERENCING OLD TABLE AS old_evidence
FOR EACH STATEMENT EXECUTE FUNCTION update_insight_frequency();

COMMENT ON FUNCTION update_insight_frequency() IS
  'Statement-level trigger that updates insight metrics when evidence changes.
   Fires once per statement (not per row), collecting all affected insight_ids
   and re-aggregating each once. Uses TG_OP conditionals to only reference
   transition tables available for the operation (INSERT→new_evidence,
   DELETE→old_evidence, UPDATE→both). Respects app.skip_evidence_trigger debounce.';


-- ============================================================================
-- #11: Add company_id filter to get_insight_validation_stats
-- ============================================================================
-- The function is SECURITY DEFINER (bypasses RLS) but has no company_id
-- validation. Adding p_company_id parameter:
--   1. Validates tenant isolation in SECURITY DEFINER context
--   2. Enables optimal index usage on idx_evidence_insight_metrics
-- ============================================================================

-- Drop old single-param version
DROP FUNCTION IF EXISTS get_insight_validation_stats(UUID);

CREATE OR REPLACE FUNCTION get_insight_validation_stats(
  p_insight_id UUID,
  p_company_id UUID DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_total_evidence INT;
  v_validated_evidence INT;
  v_low_relevance_count INT;
  v_avg_relevance_score FLOAT;
  v_min_relevance_score FLOAT;
  v_effective_company_id UUID;
  v_jwt_company_id UUID;
  v_worker_context TEXT;
BEGIN
  -- Resolve company_id for tenant isolation.
  -- NOTE: In service role contexts (no JWT or worker context), the caller is
  -- responsible for verifying ownership of p_company_id before invoking this
  -- function. See CLAUDE.md "Approved Service Role Exceptions" for details.
  v_worker_context := current_setting('app.worker_company_id', true);
  v_jwt_company_id := public.company_id();

  IF v_worker_context IS NOT NULL AND v_worker_context <> '' THEN
    v_effective_company_id := COALESCE(p_company_id, v_worker_context::UUID);
  ELSIF v_jwt_company_id IS NOT NULL THEN
    v_effective_company_id := v_jwt_company_id;
    IF p_company_id IS NOT NULL AND p_company_id <> v_jwt_company_id THEN
      RAISE EXCEPTION 'Access denied: company_id mismatch';
    END IF;
  ELSE
    -- No auth context available — deny access (consistent with find_similar_evidence)
    RAISE EXCEPTION 'Company context required: set worker context or authenticate via JWT';
  END IF;

  SELECT
    COUNT(*) as total,
    COUNT(relevance_score) as validated,
    COUNT(*) FILTER (WHERE is_low_relevance = true) as low_relevance,
    AVG(relevance_score) as avg_score,
    MIN(relevance_score) as min_score
  INTO
    v_total_evidence,
    v_validated_evidence,
    v_low_relevance_count,
    v_avg_relevance_score,
    v_min_relevance_score
  FROM public.evidence
  WHERE insight_id = p_insight_id
    AND company_id = v_effective_company_id;

  RETURN json_build_object(
    'total_evidence', v_total_evidence,
    'validated_evidence', v_validated_evidence,
    'low_relevance_count', v_low_relevance_count,
    'low_relevance_percentage',
      CASE
        WHEN v_total_evidence > 0
        THEN ROUND((v_low_relevance_count::NUMERIC / v_total_evidence::NUMERIC * 100), 1)
        ELSE 0
      END,
    'avg_relevance_score', ROUND(v_avg_relevance_score::NUMERIC, 3),
    'min_relevance_score', ROUND(v_min_relevance_score::NUMERIC, 3)
  );
END;
$$;

COMMENT ON FUNCTION get_insight_validation_stats(UUID, UUID) IS
  'Calculate validation statistics for an insight including relevance scores. '
  'Filters by company_id for tenant isolation in SECURITY DEFINER context. '
  'Uses idx_evidence_insight_metrics covering index when company_id is provided.';

GRANT EXECUTE ON FUNCTION get_insight_validation_stats(UUID, UUID) TO authenticated;


-- ============================================================================
-- #12: RLS policy consistency — wrap bare company_id() in (SELECT ...)
-- ============================================================================
-- Without (SELECT ...) wrapping, PostgreSQL MAY evaluate company_id()
-- per row instead of once per query. The insights and evidence tables
-- already use the subquery pattern. Fix integrations for consistency.
-- ============================================================================

-- Drop and recreate integrations RLS policies with (SELECT ...) wrapping

DROP POLICY IF EXISTS "Company members can view integrations" ON integrations;
CREATE POLICY "Company members can view integrations"
  ON integrations FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

DROP POLICY IF EXISTS "Owners can insert integrations" ON integrations;
CREATE POLICY "Owners can insert integrations"
  ON integrations FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );

DROP POLICY IF EXISTS "Owners can update integrations" ON integrations;
CREATE POLICY "Owners can update integrations"
  ON integrations FOR UPDATE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (auth.jwt() ->> 'user_role') = 'owner'
  )
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );

DROP POLICY IF EXISTS "Owners can delete integrations" ON integrations;
CREATE POLICY "Owners can delete integrations"
  ON integrations FOR DELETE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );


-- ============================================================================
-- Re-grant execute privileges after function drop/recreate
-- ============================================================================
-- find_overlapping_insights was dropped and recreated above (#1).
-- The original migration granted EXECUTE to service_role which was lost.
-- ============================================================================

GRANT EXECUTE ON FUNCTION find_overlapping_insights(uuid, float, boolean) TO service_role;
