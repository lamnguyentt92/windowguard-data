-- Migration: Add status='active' filter to find_similar_insights
--
-- Performance optimization: exclude archived insights from vector similarity search.
-- Archived insights pollute HNSW nearest-neighbor results and waste compute.
-- The function is used by the RelatedInsights UI component.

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
BEGIN
  -- Check if we have worker context
  has_worker_context := current_setting('app.worker_company_id', true) IS NOT NULL
                        AND current_setting('app.worker_company_id', true) <> '';
  
  -- Get JWT company_id if available
  jwt_company_id := public.company_id();
  
  -- Company ID resolution with security validation
  IF has_worker_context THEN
    -- Worker context is set - workers are trusted, use p_company_id or worker context
    effective_company_id := COALESCE(
      p_company_id,
      current_setting('app.worker_company_id', true)::uuid
    );
  ELSIF jwt_company_id IS NOT NULL THEN
    -- Authenticated user context - validate p_company_id matches JWT if provided
    IF p_company_id IS NOT NULL AND p_company_id <> jwt_company_id THEN
      RAISE EXCEPTION 'Access denied: company_id does not match authenticated user';
    END IF;
    effective_company_id := jwt_company_id;
  ELSE
    -- No context available
    effective_company_id := NULL;
  END IF;

  IF effective_company_id IS NULL THEN
    RAISE EXCEPTION 'Company context not set - cannot execute vector search';
  END IF;

  -- Set search parameter for better recall
  PERFORM set_config('hnsw.ef_search', '100', true);

  -- Use CTE to calculate distance only ONCE per row (optimization)
  RETURN QUERY
  WITH distances AS (
    SELECT
      i.id,
      i.title,
      i.category,
      i.evidence_count,
      (1 - (i.embedding <=> p_embedding)) as similarity
    FROM insights i
    WHERE i.company_id = effective_company_id
      AND i.embedding IS NOT NULL
      AND i.pending_dedup = false  -- Only return visible insights
      AND i.status = 'active'     -- Exclude archived insights from similarity search
  )
  SELECT d.id, d.title, d.category, d.evidence_count, d.similarity
  FROM distances d
  WHERE d.similarity > p_threshold
  ORDER BY d.similarity DESC
  LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_similar_insights(UUID, extensions.vector, int, float) IS
  'Find insights similar to a given embedding for the RelatedInsights UI component.
   Filters by company_id, pending_dedup=false, and status=active.
   Uses cosine similarity with configurable threshold.';
