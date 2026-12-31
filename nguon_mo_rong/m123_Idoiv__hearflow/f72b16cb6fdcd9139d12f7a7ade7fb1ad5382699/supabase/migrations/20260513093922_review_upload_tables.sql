-- Migration: Review Upload Tables
-- Purpose: Allow users to upload scraped product reviews (dash-separated text
--          files) for insight extraction. Review upload is a standalone manual
--          import feature mirroring the CSV upload pattern: virtual provider
--          `reviews_upload` (no row in `integrations` or `calls`), per-row
--          submissions in `review_submissions`, evidence linked via a new
--          `evidence.review_submission_id` FK.
--
-- Tables created: review_uploads, review_submissions
-- Tables modified: evidence (new FK + updated CHECK constraint)
-- Functions modified: find_similar_evidence (new source_type 'review')

BEGIN;

-- ============================================================================
-- 1. REVIEW_UPLOADS TABLE (upload metadata)
-- ============================================================================
-- Tracks each review-file upload with parser counts, status, and content hash
-- for re-upload detection.

CREATE TABLE review_uploads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  uploaded_by UUID NOT NULL REFERENCES auth.users(id),

  -- File metadata
  filename TEXT NOT NULL,
  label TEXT NOT NULL,
  source_label TEXT,
  content_hash TEXT NOT NULL,

  -- Stats
  total_rows INTEGER NOT NULL DEFAULT 0,
  processed_rows INTEGER NOT NULL DEFAULT 0,
  failed_rows INTEGER NOT NULL DEFAULT 0,
  skipped_rows INTEGER NOT NULL DEFAULT 0,

  -- Status
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'processing', 'completed', 'partial_success', 'failed')),
  error_message TEXT,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Re-upload detection: one content hash per company
  CONSTRAINT review_uploads_company_content_hash_unique UNIQUE (company_id, content_hash)
);

CREATE INDEX idx_review_uploads_company ON review_uploads(company_id);
CREATE INDEX idx_review_uploads_status ON review_uploads(company_id, status);

COMMENT ON TABLE review_uploads IS 'Metadata for user-uploaded scraped product review files (App Store, Play Store, Reddit, etc.)';
COMMENT ON COLUMN review_uploads.label IS 'User-supplied label (e.g. "DAZN App Store — Mar 2026")';
COMMENT ON COLUMN review_uploads.source_label IS 'Optional free-text source attribution (e.g. "App Store", "Play Store")';
COMMENT ON COLUMN review_uploads.content_hash IS 'SHA-256 hash of raw file contents for re-upload detection';
COMMENT ON COLUMN review_uploads.skipped_rows IS 'Rows the parser could not interpret (malformed header, body too short, etc.)';

-- ============================================================================
-- 2. REVIEW_SUBMISSIONS TABLE (individual reviews)
-- ============================================================================
-- Each parsed review becomes a review_submission, processed individually via
-- the shared submission pipeline.

CREATE TABLE review_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  review_upload_id UUID NOT NULL REFERENCES review_uploads(id) ON DELETE CASCADE,

  -- Row identification
  row_index INTEGER NOT NULL,

  -- Parsed metadata
  author_name TEXT,
  author_country TEXT,           -- 2-letter ISO code (GB, US, …)
  review_date TIMESTAMPTZ,
  rating SMALLINT CHECK (rating BETWEEN 1 AND 5),
  is_invited BOOLEAN NOT NULL DEFAULT false,
  title TEXT,
  body TEXT NOT NULL,
  company_reply TEXT,

  -- Synthesized response_text for AI processing
  response_text TEXT NOT NULL,

  -- JSONB metadata threaded to the extraction prompt (sourcePurpose: "reviews"
  -- biases extraction toward pain_point / pricing_feedback / bug / usability_issue).
  source_metadata JSONB NOT NULL DEFAULT '{"sourcePurpose":"reviews","provider":"reviews_upload"}'::jsonb,

  -- Per-row content hash for evidence dedup across uploads
  content_hash TEXT NOT NULL,

  -- Processing status (same shape as csv_submissions)
  processing_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped', 'extraction_failed')),
  processing_error TEXT,
  processed_at TIMESTAMPTZ,

  -- Distributed lock (mandatory: acquireSubmissionLock expects these columns)
  processing_claim_token UUID,
  processing_claim_expires_at TIMESTAMPTZ,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT review_submissions_upload_row_unique UNIQUE (company_id, review_upload_id, row_index)
);

CREATE INDEX idx_review_submissions_company ON review_submissions(company_id);
CREATE INDEX idx_review_submissions_upload ON review_submissions(review_upload_id);
CREATE INDEX idx_review_submissions_status ON review_submissions(company_id, processing_status);
CREATE INDEX idx_review_submissions_processing_pending
  ON review_submissions(company_id, processing_status, created_at DESC)
  WHERE processing_status IN ('pending', 'failed');

COMMENT ON TABLE review_submissions IS 'Individual reviews parsed from review_uploads, each processed for insight extraction';
COMMENT ON COLUMN review_submissions.response_text IS 'Synthesized text passed to the AI extraction prompt';
COMMENT ON COLUMN review_submissions.source_metadata IS 'JSONB metadata; sourcePurpose="reviews" biases extraction prompt selection';
COMMENT ON COLUMN review_submissions.processing_claim_token IS 'Token for distributed lock during processing';

-- ============================================================================
-- 3. EXTEND EVIDENCE TABLE
-- ============================================================================
-- Add review_submission_id as a 5th source type alongside call_id,
-- form_submission_id, sheet_submission_id, and csv_submission_id.

ALTER TABLE evidence
  ADD COLUMN review_submission_id UUID REFERENCES review_submissions(id) ON DELETE CASCADE;

ALTER TABLE evidence
  DROP CONSTRAINT IF EXISTS evidence_source_check;

ALTER TABLE evidence
  ADD CONSTRAINT evidence_source_check
  CHECK (
    (call_id IS NOT NULL) OR
    (form_submission_id IS NOT NULL) OR
    (sheet_submission_id IS NOT NULL) OR
    (csv_submission_id IS NOT NULL) OR
    (review_submission_id IS NOT NULL)
  );

CREATE UNIQUE INDEX idx_evidence_review_content_hash
  ON evidence(company_id, review_submission_id, content_hash)
  WHERE review_submission_id IS NOT NULL;

CREATE INDEX idx_evidence_review_submission
  ON evidence(review_submission_id)
  WHERE review_submission_id IS NOT NULL;

COMMENT ON COLUMN evidence.review_submission_id IS 'Review submission that generated this evidence (alternative to call_id/form_submission_id/sheet_submission_id/csv_submission_id)';

-- ============================================================================
-- 4. UPDATE find_similar_evidence FUNCTION
-- ============================================================================
-- Add 'review' to the source_type CASE statement.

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
  has_worker_context := current_setting('app.worker_company_id', true) IS NOT NULL
                        AND current_setting('app.worker_company_id', true) <> '';

  jwt_company_id := public.company_id();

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
      CASE
        WHEN e.call_id IS NOT NULL THEN 'call'
        WHEN e.form_submission_id IS NOT NULL THEN 'form'
        WHEN e.sheet_submission_id IS NOT NULL THEN 'sheet'
        WHEN e.csv_submission_id IS NOT NULL THEN 'csv'
        WHEN e.review_submission_id IS NOT NULL THEN 'review'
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
   Over-fetches 5x and uses increased hnsw.ef_search for better recall in
   multi-tenant workloads where the global HNSW index spans all companies.
   Source types: call, form, sheet, csv, review, unknown.';

-- ============================================================================
-- 5. RLS POLICIES
-- ============================================================================

ALTER TABLE review_uploads ENABLE ROW LEVEL SECURITY;
ALTER TABLE review_submissions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "review_uploads_company_scoped_read"
  ON review_uploads FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "review_uploads_company_scoped_insert"
  ON review_uploads FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "review_uploads_company_scoped_update"
  ON review_uploads FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "review_uploads_company_scoped_delete"
  ON review_uploads FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "review_uploads_worker_access"
  ON review_uploads AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

CREATE POLICY "review_submissions_company_scoped_read"
  ON review_submissions FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "review_submissions_company_scoped_insert"
  ON review_submissions FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "review_submissions_company_scoped_update"
  ON review_submissions FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "review_submissions_company_scoped_delete"
  ON review_submissions FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "review_submissions_worker_access"
  ON review_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

ALTER TABLE review_uploads FORCE ROW LEVEL SECURITY;
ALTER TABLE review_submissions FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 6. TABLE-LEVEL GRANTS
-- ============================================================================

REVOKE ALL ON public.review_uploads FROM anon;
REVOKE ALL ON public.review_submissions FROM anon;

REVOKE ALL ON public.review_uploads FROM authenticated;
REVOKE ALL ON public.review_submissions FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.review_uploads TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.review_submissions TO authenticated;

GRANT ALL ON public.review_uploads TO service_role;
GRANT ALL ON public.review_submissions TO service_role;

-- ============================================================================
-- 7. UPDATED_AT TRIGGERS
-- ============================================================================

CREATE TRIGGER set_review_uploads_updated_at
  BEFORE UPDATE ON review_uploads
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_review_submissions_updated_at
  BEFORE UPDATE ON review_submissions
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- 8. PROCESSING COST PER REVIEW SUBMISSION
-- ============================================================================
-- Mirror csv_submissions: denormalized per-submission processing spend.

ALTER TABLE review_submissions
  ADD COLUMN processing_cost_usd NUMERIC(12,6) NOT NULL DEFAULT 0;

COMMENT ON COLUMN review_submissions.processing_cost_usd IS
  'Denormalized per-submission processing cost in USD for review import processing';

-- ============================================================================
-- 9. PROCESSING_COSTS TABLE: add review_submission_id source type
-- ============================================================================

ALTER TABLE processing_costs
  ADD COLUMN IF NOT EXISTS review_submission_id UUID;

DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'fk_processing_costs_review_submission_id'
  ) THEN
    ALTER TABLE processing_costs
      ADD CONSTRAINT fk_processing_costs_review_submission_id
      FOREIGN KEY (review_submission_id) REFERENCES review_submissions(id) ON DELETE CASCADE;
  END IF;
END $$;

DO $$ BEGIN
  ALTER TABLE processing_costs DROP CONSTRAINT processing_costs_one_source;
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Constraint processing_costs_one_source does not exist, skipping drop.';
END $$;

ALTER TABLE processing_costs
  ADD CONSTRAINT processing_costs_one_source CHECK (
    (call_id IS NOT NULL)::int +
    (form_submission_id IS NOT NULL)::int +
    (sheet_submission_id IS NOT NULL)::int +
    (csv_submission_id IS NOT NULL)::int +
    (review_submission_id IS NOT NULL)::int = 1
  );

CREATE UNIQUE INDEX IF NOT EXISTS idx_processing_costs_review_unique
  ON processing_costs(review_submission_id) WHERE review_submission_id IS NOT NULL;

COMMIT;
