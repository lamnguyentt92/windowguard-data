-- Migration: CSV Upload Tables
-- Purpose: Allow users to upload CSV files of feedback data for insight extraction.
--          CSV upload is a standalone manual import feature (not an integration provider).
--          It reuses the existing submission processing pipeline via SubmissionSourceOperations.
--
-- Tables created: csv_uploads, csv_submissions
-- Tables modified: evidence (new FK + updated CHECK constraint)
-- Functions modified: find_similar_evidence (new source_type 'csv')

BEGIN;

-- ============================================================================
-- 1. CSV_UPLOADS TABLE (upload metadata)
-- ============================================================================
-- Tracks each CSV file upload with column mapping, status, and content hash
-- for re-upload detection.

CREATE TABLE csv_uploads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  uploaded_by UUID NOT NULL REFERENCES auth.users(id),

  -- File metadata
  filename TEXT NOT NULL,
  label TEXT NOT NULL,
  content_hash TEXT NOT NULL,

  -- Column mapping: { feedbackText: "col_name", date?: "col_name", email?: "col_name", name?: "col_name" }
  column_mapping JSONB NOT NULL DEFAULT '{}'::JSONB,

  -- Stats
  row_count INTEGER NOT NULL DEFAULT 0,
  processed_count INTEGER NOT NULL DEFAULT 0,
  failed_count INTEGER NOT NULL DEFAULT 0,

  -- Status
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'processing', 'completed', 'partial_success', 'failed')),
  error_message TEXT,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Re-upload detection: one content hash per company
  CONSTRAINT csv_uploads_company_content_hash_unique UNIQUE (company_id, content_hash)
);

-- Indexes
CREATE INDEX idx_csv_uploads_company ON csv_uploads(company_id);
CREATE INDEX idx_csv_uploads_status ON csv_uploads(company_id, status);

COMMENT ON TABLE csv_uploads IS 'Metadata for user-uploaded CSV feedback files';
COMMENT ON COLUMN csv_uploads.label IS 'User-supplied source label (e.g. "Survicate NPS June 2024")';
COMMENT ON COLUMN csv_uploads.content_hash IS 'SHA-256 hash of raw CSV content for re-upload detection';
COMMENT ON COLUMN csv_uploads.column_mapping IS 'Maps CSV column headers to Hearflow fields: feedbackText (required), date, email, name';

-- ============================================================================
-- 2. CSV_SUBMISSIONS TABLE (individual rows)
-- ============================================================================
-- Each row from a CSV upload becomes a csv_submission, processed individually
-- through the AI insight extraction pipeline.

CREATE TABLE csv_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  csv_upload_id UUID NOT NULL REFERENCES csv_uploads(id) ON DELETE CASCADE,

  -- Row identification
  row_index INTEGER NOT NULL,

  -- Mapped fields from CSV
  feedback_text TEXT NOT NULL,
  submitted_date TIMESTAMPTZ,
  respondent_email TEXT,
  respondent_name TEXT,

  -- Synthesized response_text for AI processing (same pattern as sheet_submissions)
  response_text TEXT,

  -- Processing status (includes extraction_failed per 20260309 migration pattern)
  processing_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped', 'extraction_failed')),
  processing_error TEXT,
  processed_at TIMESTAMPTZ,

  -- Distributed lock (same pattern as form_submissions/sheet_submissions)
  processing_claim_token UUID,
  processing_claim_expires_at TIMESTAMPTZ,

  -- Content hash for evidence-level dedup
  content_hash TEXT NOT NULL,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Unique row per upload
  CONSTRAINT csv_submissions_upload_row_unique UNIQUE (company_id, csv_upload_id, row_index)
);

-- Indexes
CREATE INDEX idx_csv_submissions_company ON csv_submissions(company_id);
CREATE INDEX idx_csv_submissions_upload ON csv_submissions(csv_upload_id);
CREATE INDEX idx_csv_submissions_status ON csv_submissions(company_id, processing_status);
CREATE INDEX idx_csv_submissions_processing_pending
  ON csv_submissions(company_id, processing_status, created_at DESC)
  WHERE processing_status IN ('pending', 'failed');

COMMENT ON TABLE csv_submissions IS 'Individual rows from CSV uploads, each processed for insight extraction';
COMMENT ON COLUMN csv_submissions.feedback_text IS 'The mapped feedback text column value from the CSV';
COMMENT ON COLUMN csv_submissions.response_text IS 'Synthesized text for AI insight extraction';
COMMENT ON COLUMN csv_submissions.processing_claim_token IS 'Token for distributed lock during processing';

-- ============================================================================
-- 3. EXTEND EVIDENCE TABLE
-- ============================================================================
-- Add csv_submission_id as a 4th source type alongside call_id,
-- form_submission_id, and sheet_submission_id.

-- 3.1 Add csv_submission_id FK column
ALTER TABLE evidence
  ADD COLUMN csv_submission_id UUID REFERENCES csv_submissions(id) ON DELETE CASCADE;

-- 3.2 Update source check constraint to include CSV
ALTER TABLE evidence
  DROP CONSTRAINT IF EXISTS evidence_source_check;

ALTER TABLE evidence
  ADD CONSTRAINT evidence_source_check
  CHECK (
    (call_id IS NOT NULL) OR
    (form_submission_id IS NOT NULL) OR
    (sheet_submission_id IS NOT NULL) OR
    (csv_submission_id IS NOT NULL)
  );

-- 3.3 Partial unique index for CSV-sourced evidence dedup
CREATE UNIQUE INDEX idx_evidence_csv_content_hash
  ON evidence(company_id, csv_submission_id, content_hash)
  WHERE csv_submission_id IS NOT NULL;

-- 3.4 Query index for CSV-sourced evidence
CREATE INDEX idx_evidence_csv_submission
  ON evidence(csv_submission_id)
  WHERE csv_submission_id IS NOT NULL;

COMMENT ON COLUMN evidence.csv_submission_id IS 'CSV submission that generated this evidence (alternative to call_id/form_submission_id/sheet_submission_id)';

-- ============================================================================
-- 4. UPDATE find_similar_evidence FUNCTION
-- ============================================================================
-- Add 'csv' to the source_type CASE statement.
-- Full function recreation required (CREATE OR REPLACE).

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
      CASE
        WHEN e.call_id IS NOT NULL THEN 'call'
        WHEN e.form_submission_id IS NOT NULL THEN 'form'
        WHEN e.sheet_submission_id IS NOT NULL THEN 'sheet'
        WHEN e.csv_submission_id IS NOT NULL THEN 'csv'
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
   Source types: call, form, sheet, csv, unknown.';

-- ============================================================================
-- 5. RLS POLICIES
-- ============================================================================
-- Standard company isolation policies following tally migration pattern.

ALTER TABLE csv_uploads ENABLE ROW LEVEL SECURITY;
ALTER TABLE csv_submissions ENABLE ROW LEVEL SECURITY;

-- csv_uploads: Authenticated user policies
CREATE POLICY "csv_uploads_company_scoped_read"
  ON csv_uploads FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "csv_uploads_company_scoped_insert"
  ON csv_uploads FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "csv_uploads_company_scoped_update"
  ON csv_uploads FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "csv_uploads_company_scoped_delete"
  ON csv_uploads FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- csv_uploads: Worker context policy
CREATE POLICY "csv_uploads_worker_access"
  ON csv_uploads AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- csv_submissions: Authenticated user policies
CREATE POLICY "csv_submissions_company_scoped_read"
  ON csv_submissions FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "csv_submissions_company_scoped_insert"
  ON csv_submissions FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "csv_submissions_company_scoped_update"
  ON csv_submissions FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "csv_submissions_company_scoped_delete"
  ON csv_submissions FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- csv_submissions: Worker context policy
CREATE POLICY "csv_submissions_worker_access"
  ON csv_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for table owner (defense-in-depth)
ALTER TABLE csv_uploads FORCE ROW LEVEL SECURITY;
ALTER TABLE csv_submissions FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 6. TABLE-LEVEL GRANTS
-- ============================================================================

REVOKE ALL ON public.csv_uploads FROM anon;
REVOKE ALL ON public.csv_submissions FROM anon;

REVOKE ALL ON public.csv_uploads FROM authenticated;
REVOKE ALL ON public.csv_submissions FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.csv_uploads TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.csv_submissions TO authenticated;

GRANT ALL ON public.csv_uploads TO service_role;
GRANT ALL ON public.csv_submissions TO service_role;

-- ============================================================================
-- 7. UPDATED_AT TRIGGERS
-- ============================================================================

CREATE TRIGGER set_csv_uploads_updated_at
  BEFORE UPDATE ON csv_uploads
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_csv_submissions_updated_at
  BEFORE UPDATE ON csv_submissions
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

COMMIT;
