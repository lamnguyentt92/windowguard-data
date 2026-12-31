-- Migration: Harden worker vector-search context and review-upload ownership
-- Purpose:
--   1. Worker-context vector RPCs must use app.worker_company_id as the source
--      of truth. A caller-supplied p_company_id may be NULL or match the worker
--      GUC, but must not override it.
--   2. Authenticated review_upload INSERTs must set uploaded_by = auth.uid().
--   3. Add a company-scoped review_submission_id index for evidence cascades.
--
-- ROLLBACK:
--   Re-run the previous find_similar_insights definition from
--   20250217000001_partial_hnsw_active_insights.sql and the previous
--   find_similar_evidence definition from
--   20260513223257_restore_find_similar_evidence_provider_source_type.sql.
--   Recreate review_uploads_company_scoped_insert without the uploaded_by
--   predicate and DROP INDEX idx_evidence_company_review_submission.

CREATE OR REPLACE FUNCTION public.find_similar_insights(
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
  worker_company_id uuid;
  fetch_limit int;
BEGIN
  worker_company_id := NULLIF(current_setting('app.worker_company_id', true), '')::uuid;
  jwt_company_id := public.company_id();

  IF worker_company_id IS NOT NULL THEN
    IF p_company_id IS NOT NULL AND p_company_id <> worker_company_id THEN
      RAISE EXCEPTION 'Access denied: worker-context / p_company_id mismatch';
    END IF;
    effective_company_id := worker_company_id;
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

  PERFORM set_config('hnsw.ef_search', '100', true);
  fetch_limit := p_limit * 3;

  RETURN QUERY
  WITH candidates AS (
    SELECT
      i.id,
      i.title,
      i.category,
      i.evidence_count,
      (1 - (i.embedding <=> p_embedding)) as similarity
    FROM public.insights i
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

COMMENT ON FUNCTION public.find_similar_insights(UUID, extensions.vector, int, float) IS
  'Find insights similar to a given embedding for the RelatedInsights UI component.
   Worker context is authoritative: p_company_id must be NULL or match app.worker_company_id.
   Filters by company_id, pending_dedup=false, and status=active.
   Uses cosine similarity with configurable threshold.
   Over-fetches 3x and uses partial HNSW index for reliable result counts.';

CREATE OR REPLACE FUNCTION public.find_similar_evidence(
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
  worker_company_id uuid;
  fetch_limit int;
BEGIN
  worker_company_id := NULLIF(current_setting('app.worker_company_id', true), '')::uuid;
  jwt_company_id := public.company_id();

  IF p_require_worker_context THEN
    IF worker_company_id IS NULL THEN
      RAISE EXCEPTION 'Worker context required but not set. Call set_worker_context() first or pass explicit p_company_id.';
    END IF;
    IF p_company_id IS NOT NULL AND p_company_id <> worker_company_id THEN
      RAISE EXCEPTION 'Access denied: worker-context / p_company_id mismatch';
    END IF;
    effective_company_id := worker_company_id;
  ELSE
    IF worker_company_id IS NOT NULL THEN
      IF p_company_id IS NOT NULL AND p_company_id <> worker_company_id THEN
        RAISE EXCEPTION 'Access denied: worker-context / p_company_id mismatch';
      END IF;
      effective_company_id := worker_company_id;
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

  IF auth.uid() IS NOT NULL AND jwt_company_id IS NOT NULL THEN
    IF effective_company_id != jwt_company_id THEN
      RAISE EXCEPTION 'Access denied: cannot search evidence from another company';
    END IF;
  END IF;

  PERFORM set_config('hnsw.ef_search', '200', true);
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
      COALESCE(
        c.provider,
        f.provider,
        CASE
          WHEN e.sheet_submission_id IS NOT NULL THEN 'sheet'
          WHEN e.csv_submission_id IS NOT NULL THEN 'csv'
          WHEN e.review_submission_id IS NOT NULL THEN 'review'
          ELSE 'unknown'
        END
      ) AS src_type
    FROM public.evidence e
    LEFT JOIN public.calls c ON c.id = e.call_id
    LEFT JOIN public.form_submissions f ON f.id = e.form_submission_id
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

COMMENT ON FUNCTION public.find_similar_evidence(UUID, extensions.vector, float, int, boolean, TIMESTAMPTZ) IS
  'Find evidence similar to a given embedding with optional time window filtering.
   Worker context is authoritative: p_company_id must be NULL or match app.worker_company_id.
   Source types reflect provider for calls/forms and review/csv/sheet for direct submissions.';

DROP POLICY IF EXISTS "review_uploads_company_scoped_insert" ON public.review_uploads;

CREATE POLICY "review_uploads_company_scoped_insert"
  ON public.review_uploads FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND uploaded_by = (SELECT auth.uid())
  );

-- Note: Cannot use CONCURRENTLY inside a Supabase migration pipeline
-- (SQLSTATE 25001). For production, apply manually with CONCURRENTLY if the
-- table is large enough that lock duration matters.
CREATE INDEX IF NOT EXISTS idx_evidence_company_review_submission
  ON public.evidence(company_id, review_submission_id);
