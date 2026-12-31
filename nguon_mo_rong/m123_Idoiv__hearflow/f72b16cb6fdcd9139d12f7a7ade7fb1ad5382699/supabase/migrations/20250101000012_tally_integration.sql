-- ============================================================================
-- Migration: Tally Forms Integration
-- ============================================================================
-- DEPENDENCIES:
--   - integrations table from 20250101000004_integration_tables.sql
--   - insights table from 20250101000006_insight_tables.sql
--   - companies table from 20250101000003_core_tables.sql
-- Adds support for Tally form submissions as an insight source alongside calls.
-- ============================================================================

-- ============================================================================
-- 1. UPDATE INTEGRATIONS PROVIDER CONSTRAINT
-- ============================================================================
-- Add 'tally' to the allowed providers list

ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;

ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'external_supabase'));

-- ============================================================================
-- 2. TALLY_FORMS TABLE
-- ============================================================================
-- Tracks which Tally forms are selected for syncing by each company.
-- Users select specific forms after OAuth, not entire workspace.

CREATE TABLE tally_forms (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,

  -- Tally form identifiers
  external_form_id TEXT NOT NULL,
  form_name TEXT NOT NULL,

  -- Sync settings
  sync_enabled BOOLEAN NOT NULL DEFAULT true,
  last_sync_at TIMESTAMPTZ,

  -- Cached form field definitions (for display and processing)
  field_schema JSONB,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Unique form per integration
  CONSTRAINT tally_forms_integration_external_unique
    UNIQUE (integration_id, external_form_id)
);

-- Indexes for tally_forms
CREATE INDEX idx_tally_forms_company ON tally_forms(company_id);
CREATE INDEX idx_tally_forms_integration ON tally_forms(integration_id);
CREATE INDEX idx_tally_forms_sync_enabled
  ON tally_forms(integration_id, sync_enabled)
  WHERE sync_enabled = true;

COMMENT ON TABLE tally_forms IS 'Tally forms selected for syncing by company';
COMMENT ON COLUMN tally_forms.external_form_id IS 'Tally form ID from API';
COMMENT ON COLUMN tally_forms.field_schema IS 'Cached form field definitions for processing';
COMMENT ON COLUMN tally_forms.sync_enabled IS 'Whether this form should be synced';

-- ============================================================================
-- 3. FORM_SUBMISSIONS TABLE
-- ============================================================================
-- Stores form submissions from Tally (and future providers like Typeform).
-- Follows same pattern as calls table for processing status and locking.

CREATE TABLE form_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID REFERENCES integrations(id) ON DELETE SET NULL,
  tally_form_id UUID REFERENCES tally_forms(id) ON DELETE CASCADE,

  -- External reference
  external_id TEXT NOT NULL,
  provider TEXT NOT NULL DEFAULT 'tally'
    CHECK (provider IN ('tally', 'typeform', 'google_forms')),

  -- Submission metadata
  submitted_at TIMESTAMPTZ NOT NULL,
  anonymous_respondent_id TEXT,

  -- Response data
  -- fields: {field_id: {label: string, value: any, type: string}}
  fields JSONB NOT NULL DEFAULT '{}'::JSONB,

  -- Synthesized text for AI processing (Q&A format)
  response_text TEXT,

  -- Processing status (same pattern as calls table)
  processing_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped')),
  processing_error TEXT,
  processed_at TIMESTAMPTZ,

  -- Distributed lock for processing (same pattern as calls)
  processing_claim_token UUID,
  processing_claim_expires_at TIMESTAMPTZ,

  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Unique submission per company per provider
  CONSTRAINT form_submissions_company_external_provider_unique
    UNIQUE (company_id, external_id, provider)
);

-- Indexes for form_submissions
CREATE INDEX idx_form_submissions_company ON form_submissions(company_id);
CREATE INDEX idx_form_submissions_integration ON form_submissions(integration_id);
CREATE INDEX idx_form_submissions_tally_form ON form_submissions(tally_form_id);
CREATE INDEX idx_form_submissions_submitted
  ON form_submissions(company_id, submitted_at DESC);
CREATE INDEX idx_form_submissions_status
  ON form_submissions(company_id, processing_status);
CREATE INDEX idx_form_submissions_external ON form_submissions(external_id);
CREATE INDEX idx_form_submissions_processing_claim
  ON form_submissions(processing_status, processing_claim_expires_at)
  WHERE processing_status = 'pending';

COMMENT ON TABLE form_submissions IS 'Form submissions from Tally and other form providers';
COMMENT ON COLUMN form_submissions.external_id IS 'Provider-specific submission ID';
COMMENT ON COLUMN form_submissions.anonymous_respondent_id IS 'Hashed respondent ID for anonymization (no PII)';
COMMENT ON COLUMN form_submissions.fields IS 'Normalized response data: {field_id: {label, value, type}}';
COMMENT ON COLUMN form_submissions.response_text IS 'Synthesized Q&A text for AI insight extraction';
COMMENT ON COLUMN form_submissions.processing_claim_token IS 'Token for distributed lock during processing';

-- ============================================================================
-- 4. EXTEND EVIDENCE TABLE
-- ============================================================================
-- Add form_submission_id as alternative source to call_id.
-- Evidence can come from either calls OR form submissions.
-- Insights remain as clusters of evidence (no change needed to insights table).

-- 4.1 Add form_submission_id column to evidence
ALTER TABLE evidence
  ADD COLUMN form_submission_id UUID REFERENCES form_submissions(id) ON DELETE CASCADE;

-- 4.2 Make call_id nullable on evidence (evidence can come from either source)
ALTER TABLE evidence
  ALTER COLUMN call_id DROP NOT NULL;

-- 4.3 Add check constraint: evidence must have at least one source
-- Drop old constraint first (was defined in 000006 for call_id/sheet_submission_id)
ALTER TABLE evidence
  DROP CONSTRAINT IF EXISTS evidence_source_check;

-- OR constraint: at least one source must be present
ALTER TABLE evidence
  ADD CONSTRAINT evidence_source_check
  CHECK (
    (call_id IS NOT NULL) OR
    (form_submission_id IS NOT NULL) OR
    (sheet_submission_id IS NOT NULL)
  );

-- 4.4 Drop old unique constraint that requires call_id (it's now nullable)
ALTER TABLE evidence
  DROP CONSTRAINT IF EXISTS evidence_company_call_content_hash_unique;

-- 4.5 Add partial unique indexes for deduplication
-- These replace the single unique constraint to handle nullable call_id

-- Index for call-sourced evidence
CREATE UNIQUE INDEX idx_evidence_call_content_hash
  ON evidence(company_id, call_id, content_hash)
  WHERE call_id IS NOT NULL;

-- Index for form-sourced evidence
CREATE UNIQUE INDEX idx_evidence_form_content_hash
  ON evidence(company_id, form_submission_id, content_hash)
  WHERE form_submission_id IS NOT NULL;

-- Query index for form-sourced evidence
CREATE INDEX idx_evidence_form_submission
  ON evidence(form_submission_id)
  WHERE form_submission_id IS NOT NULL;

COMMENT ON COLUMN evidence.form_submission_id IS 'Form submission that generated this evidence (alternative to call_id)';

-- ============================================================================
-- 5. RLS POLICIES
-- ============================================================================
-- Standard company isolation policies for new tables
-- Pattern: Authenticated users use company_id() function, workers use service_role with app.worker_company_id

ALTER TABLE tally_forms ENABLE ROW LEVEL SECURITY;
ALTER TABLE form_submissions ENABLE ROW LEVEL SECURITY;

-- tally_forms: Authenticated user policies (uses company_id() from JWT)
CREATE POLICY "tally_forms_company_scoped_read"
  ON tally_forms FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "tally_forms_company_scoped_insert"
  ON tally_forms FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "tally_forms_company_scoped_update"
  ON tally_forms FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "tally_forms_company_scoped_delete"
  ON tally_forms FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- tally_forms: Worker context policy (for Trigger.dev tasks with service role)
CREATE POLICY "tally_forms_worker_access"
  ON tally_forms AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- form_submissions: Authenticated user policies (uses company_id() from JWT)
CREATE POLICY "form_submissions_company_scoped_read"
  ON form_submissions FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "form_submissions_company_scoped_insert"
  ON form_submissions FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "form_submissions_company_scoped_update"
  ON form_submissions FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "form_submissions_company_scoped_delete"
  ON form_submissions FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- form_submissions: Worker context policy (for Trigger.dev tasks with service role)
CREATE POLICY "form_submissions_worker_access"
  ON form_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for table owner (service_role) - required for worker context enforcement
ALTER TABLE tally_forms FORCE ROW LEVEL SECURITY;
ALTER TABLE form_submissions FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- TABLE-LEVEL GRANTS
-- ============================================================================
-- Revoke all default grants from anon (no anonymous access)
REVOKE ALL ON public.tally_forms FROM anon;
REVOKE ALL ON public.form_submissions FROM anon;

-- Revoke all from authenticated first (removes default privileges), then grant only CRUD
REVOKE ALL ON public.tally_forms FROM authenticated;
REVOKE ALL ON public.form_submissions FROM authenticated;

-- Authenticated users: Full CRUD (RLS handles row-level filtering)
GRANT SELECT, INSERT, UPDATE, DELETE ON public.tally_forms TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.form_submissions TO authenticated;

-- Service role (workers): Full access
GRANT ALL ON public.tally_forms TO service_role;
GRANT ALL ON public.form_submissions TO service_role;

-- ============================================================================
-- 6. UPDATED_AT TRIGGERS
-- ============================================================================
-- Auto-update updated_at timestamp on row modification

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = '';

CREATE TRIGGER set_tally_forms_updated_at
  BEFORE UPDATE ON tally_forms
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER set_form_submissions_updated_at
  BEFORE UPDATE ON form_submissions
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- 7. ADDITIONAL INDEXES
-- ============================================================================
-- Composite index for provider-based queries (used by daily sync)

CREATE INDEX idx_form_submissions_provider_status
  ON form_submissions(provider, processing_status);

-- Optimized index for polling query that fetches unprocessed submissions
-- Covers the common pattern: SELECT ... WHERE company_id = ? AND processing_status IN ('pending', 'failed') ORDER BY submitted_at DESC
CREATE INDEX idx_form_submissions_processing_pending
  ON form_submissions(company_id, processing_status, submitted_at DESC)
  WHERE processing_status IN ('pending', 'failed');

