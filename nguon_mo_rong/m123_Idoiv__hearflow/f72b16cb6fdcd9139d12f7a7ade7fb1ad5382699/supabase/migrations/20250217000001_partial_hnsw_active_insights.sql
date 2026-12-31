-- Migration: Partial HNSW index for active, non-pending-dedup insights
--
-- C-1 Fix: The existing HNSW index (idx_insights_embedding) covers ALL insights,
-- but find_similar_insights() filters WHERE pending_dedup = false AND status = 'active'.
-- HNSW returns LIMIT rows from the full index, then post-filters, so the caller
-- may receive fewer results than requested.
--
-- This partial index ensures the HNSW scan only considers rows matching the
-- function's predicates, so LIMIT N reliably returns N results (if N exist).
--
-- Additionally, update find_similar_insights() to over-fetch (3× multiplier)
-- as a safety net for the similarity threshold filter.

-- ============================================================================
-- PARTIAL HNSW INDEX for active, visible insights
-- ============================================================================
-- CONCURRENTLY avoids locking the table during index build.
-- The WHERE clause matches find_similar_insights() predicates exactly.

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_insights_embedding_active
  ON insights USING hnsw (embedding extensions.vector_cosine_ops)
  WITH (m = 32, ef_construction = 128)
  WHERE pending_dedup = false AND status = 'active' AND embedding IS NOT NULL;

-- ============================================================================
-- Updated find_similar_insights() with over-fetch multiplier
-- ============================================================================
-- The inner query fetches 3× p_limit rows from the HNSW index, then the outer
-- query applies the similarity threshold and trims to p_limit. This ensures
-- the caller gets up to p_limit results even when some fall below threshold.

CREATE OR REPLACE FUNCTION find_similar_insights(
  p_company_id UUID,
  p_embedding extensions.vector(2000),
  p_limit int DEFAULT 5,
  p_threshold float DEFAULT 0.75
)
RETURNS TABLE (
  id uuid,
  title text,
  category evidence_category,
  evidence_count int,
  similarity float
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
  
  -- Company ID resolution with security validation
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

  IF effective_company_id IS NULL THEN
    RAISE EXCEPTION 'Company context not set - cannot execute vector search';
  END IF;

  -- Set search parameter for better recall
  PERFORM set_config('hnsw.ef_search', '100', true);

  -- Over-fetch 3× to compensate for rows lost to threshold filtering.
  -- The partial HNSW index ensures we only scan active, non-pending-dedup rows.
  fetch_limit := p_limit * 3;

  RETURN QUERY
  WITH candidates AS (
    SELECT
      i.id,
      i.title,
      i.category,
      i.evidence_count,
      (1 - (i.embedding <=> p_embedding)) as similarity
    FROM insights i
    WHERE i.company_id = effective_company_id
      AND i.embedding IS NOT NULL
      AND i.pending_dedup = false
      AND i.status = 'active'
    ORDER BY i.embedding <=> p_embedding
    LIMIT fetch_limit
  )
  SELECT c.id, c.title, c.category, c.evidence_count, c.similarity
  FROM candidates c
  WHERE c.similarity > p_threshold
  ORDER BY c.similarity DESC
  LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_similar_insights(UUID, extensions.vector, int, float) IS
  'Find insights similar to a given embedding for the RelatedInsights UI component.
   Filters by company_id, pending_dedup=false, and status=active.
   Uses cosine similarity with configurable threshold.
   Over-fetches 3× and uses partial HNSW index for reliable result counts.';