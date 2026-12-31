-- Migration: find_dedup_candidate_pairs RPC + dedup-pool HNSW index
--
-- Adds a partial HNSW index that covers ALL active insights (including
-- pending_dedup=true), and a companion RPC that over-fetches K*3 neighbors
-- then trims to top-K above threshold. Used by the shadow-mode dedup pipeline
-- (Task 2+). The existing idx_insights_embedding_active index (pending_dedup=false)
-- is kept for find_similar_insights() which must exclude pending-dedup insights.

-- ============================================================================
-- PARTIAL HNSW INDEX — dedup pool (includes pending_dedup=true)
-- ============================================================================
-- CONCURRENTLY avoids locking the table during index build.
-- Predicate intentionally omits pending_dedup so all active insights are reachable.

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_insights_embedding_dedup_pool
  ON insights USING hnsw (embedding extensions.vector_cosine_ops)
  WITH (m = 32, ef_construction = 128)
  WHERE status = 'active' AND embedding IS NOT NULL;

COMMENT ON INDEX idx_insights_embedding_dedup_pool IS
  'Partial HNSW over all active insights INCLUDING pending_dedup=true.
   Used by find_dedup_candidate_pairs. The pending-hidden variant
   idx_insights_embedding_active remains for find_similar_insights.';

-- ============================================================================
-- find_dedup_candidate_pairs
-- ============================================================================
-- For each anchor insight ID, returns up to p_k neighbors from the full active
-- pool within the company (INCLUDING pending_dedup=true).
--
-- Over-fetch design:
--   Internally fetches p_k * overfetch_factor rows from the HNSW lateral scan,
--   then trims to the top p_k rows that exceed p_threshold.
--   raw_neighbor_count / effective_neighbor_count per anchor let the shadow-mode
--   caller measure post-filter recall loss without re-running the scan.
--
-- Auth:
--   Mirrors the dual-context pattern from find_similar_insights:
--   - Worker context: reads app.worker_company_id, validates p_company_id matches.
--   - JWT context: reads public.company_id(), validates p_company_id matches.
--   Either mismatch raises an exception (no silent empty-return).

CREATE OR REPLACE FUNCTION find_dedup_candidate_pairs(
  p_company_id  UUID,
  p_anchor_ids  UUID[],
  p_k           int   DEFAULT 20,
  p_threshold   float DEFAULT 0.78
)
RETURNS TABLE (
  source_id              uuid,
  target_id              uuid,
  similarity             float,
  raw_neighbor_count     int,
  effective_neighbor_count int
)
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  effective_company_id uuid;
  has_worker_context   boolean;
  overfetch_factor     int := 3;
BEGIN
  -- -------------------------------------------------------------------------
  -- Resolve effective company ID with security validation
  -- -------------------------------------------------------------------------
  has_worker_context := current_setting('app.worker_company_id', true) IS NOT NULL
                        AND current_setting('app.worker_company_id', true) <> '';

  IF has_worker_context THEN
    effective_company_id := COALESCE(
      p_company_id,
      current_setting('app.worker_company_id', true)::uuid
    );
    IF p_company_id IS NOT NULL
       AND p_company_id::text <> current_setting('app.worker_company_id', true) THEN
      RAISE EXCEPTION 'Access denied: worker-context / p_company_id mismatch';
    END IF;
  ELSE
    effective_company_id := public.company_id();
    IF effective_company_id IS NULL THEN
      RAISE EXCEPTION 'Company context not set';
    END IF;
    IF p_company_id IS NOT NULL AND p_company_id <> effective_company_id THEN
      RAISE EXCEPTION 'Access denied: JWT company_id mismatch';
    END IF;
  END IF;

  -- -------------------------------------------------------------------------
  -- Boost HNSW recall — Task 0 confirmed propagation into LATERAL works.
  -- -------------------------------------------------------------------------
  PERFORM set_config('hnsw.ef_search', '100', true);

  -- -------------------------------------------------------------------------
  -- Main query: over-fetch then trim
  -- -------------------------------------------------------------------------
  RETURN QUERY
  WITH source_insights AS (
    SELECT i.id, i.embedding
    FROM insights i
    WHERE i.company_id = effective_company_id
      AND i.id = ANY(p_anchor_ids)
      AND i.embedding IS NOT NULL
      AND i.status = 'active'
  ),
  raw_neighbors AS (
    SELECT
      s.id                                            AS src,
      n.id                                            AS tgt,
      (1 - (n.embedding <=> s.embedding))::float     AS sim,
      row_number() OVER (
        PARTITION BY s.id
        ORDER BY n.embedding <=> s.embedding
      )                                               AS rk
    FROM source_insights s
    CROSS JOIN LATERAL (
      SELECT i2.id, i2.embedding
      FROM insights i2
      WHERE i2.company_id = effective_company_id
        AND i2.status = 'active'
        AND i2.embedding IS NOT NULL
        AND i2.id <> s.id
      ORDER BY i2.embedding <=> s.embedding
      LIMIT p_k * overfetch_factor
    ) n
  ),
  counts AS (
    SELECT
      src,
      count(*)::int                                              AS raw_count,
      count(*) FILTER (WHERE sim >= p_threshold)::int           AS effective_count
    FROM raw_neighbors
    GROUP BY src
  )
  SELECT
    r.src                   AS source_id,
    r.tgt                   AS target_id,
    r.sim                   AS similarity,
    c.raw_count             AS raw_neighbor_count,
    c.effective_count       AS effective_neighbor_count
  FROM raw_neighbors r
  JOIN counts c ON c.src = r.src
  WHERE r.rk <= p_k
    AND r.sim >= p_threshold
  ORDER BY r.src, r.sim DESC;
END;
$$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION find_dedup_candidate_pairs(UUID, UUID[], int, float)
  TO authenticated, service_role;

COMMENT ON FUNCTION find_dedup_candidate_pairs IS
  'For each anchor ID, returns top-K pgvector neighbors from the full active
   pool within the company (INCLUDING pending_dedup=true). Internally fetches
   K * 3 and trims post-filter. Uses idx_insights_embedding_dedup_pool.
   Task 0 documents whether the PERFORM set_config(hnsw.ef_search) stays.';
