-- Migration: find_similar_evidence returns real provider as source_type
-- Purpose: The Q&A Agent (Ask Insights) relied on source_type from
--          find_similar_evidence to answer source-filter questions like
--          "which insights contain evidence from Slack?". Previously the
--          function classified only by the evidence FK column, collapsing
--          Slack, Gmail, Google Meet, Notion, Asana, HubSpot, Zoom,
--          Fireflies, and manual_upload all into 'call', so the model
--          correctly reported "no Slack evidence". This migration joins
--          calls.provider / form_submissions.provider and returns the
--          actual provider string as source_type.
--
-- Tables modified: none
-- Functions modified: find_similar_evidence (source_type classification)

BEGIN;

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

  -- Over-fetch 5x to compensate for rows lost to company_id post-filtering.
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
      -- Resolve the actual provider via the source relation, not just the FK
      -- that's populated. Calls and form_submissions carry their own
      -- `provider` column (zoom, fireflies, google_meet, slack, gmail,
      -- notion, asana, hubspot, manual_upload, tally, ...). Sheet and CSV
      -- ingestion do not have a provider column, so we fall back to a
      -- static label matching the submission table.
      COALESCE(
        c.provider,
        f.provider,
        CASE
          WHEN e.sheet_submission_id IS NOT NULL THEN 'sheet'
          WHEN e.csv_submission_id IS NOT NULL THEN 'csv'
          ELSE 'unknown'
        END
      ) AS src_type
    FROM evidence e
    LEFT JOIN calls c ON c.id = e.call_id
    LEFT JOIN form_submissions f ON f.id = e.form_submission_id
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
   Over-fetches 5x and uses increased hnsw.ef_search for better recall in
   multi-tenant workloads where the global HNSW index spans all companies.
   Source types reflect the actual ingestion provider by joining
   calls.provider / form_submissions.provider:
     calls       → zoom, fireflies, google_meet, slack, gmail, notion,
                   asana, hubspot, manual_upload, external_supabase
     forms       → tally
     sheets      → ''sheet''
     csv         → ''csv''
     other       → ''unknown''';

COMMIT;
