-- ============================================================================
-- Migration: Evidence & Insights Tables
-- ============================================================================
-- DEPENDENCIES:
--   - companies table from 20250101000003_core_tables.sql
--   - calls table from 20250101000004_integration_tables.sql
--   - crm_accounts table from 20250101000005_data_tables.sql
-- Core tables for AI-extracted evidence and insight clustering.
-- - Evidence: Individual observations/quotes from calls
-- - Insights: Clustered patterns from multiple evidence items
-- Includes vector embeddings for similarity search.
-- This file MUST run after data_tables.sql in migration order.
-- ============================================================================

-- ============================================================================
-- EVIDENCE CATEGORY ENUM
-- ============================================================================
-- Categories aligned with app constants (packages/shared/constants/evidenceCategories.ts)
-- ============================================================================

CREATE TYPE evidence_category AS ENUM (
  'feature_request',
  'pain_point',
  'bug',
  'pricing_feedback',
  'usability_issue',
  'workflow_gap',
  'blocker_deal_risk'
);

-- ============================================================================
-- SPEAKER ROLE ENUM
-- ============================================================================
-- Role of the speaker for evidence quality scoring.
-- Customer/prospect quotes carry more weight than internal team observations.
--
-- Values:
-- - customer: External customer (active or churned)
-- - prospect: Potential customer (not yet converted) - RESERVED for future use
-- - internal: Internal team member (sales, CS, support)
-- - unknown: Cannot determine from context
--
-- NOTE: The 'prospect' value is included in the DB enum for future expansion,
-- but AI extraction currently only produces customer/internal/unknown.
-- See: apps/web/workers/schemas/insight.schema.ts for extraction schema.
-- ============================================================================

CREATE TYPE speaker_role AS ENUM (
  'customer',
  'prospect',
  'internal',
  'unknown'
);

-- ============================================================================
-- EVIDENCE TABLE
-- ============================================================================
-- Individual AI-extracted observations from call transcripts.
-- Each evidence item represents a specific quote, observation, or finding.
-- ============================================================================

CREATE TABLE evidence (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  call_id UUID NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
  
  -- Optional relationships
  crm_account_id UUID REFERENCES crm_accounts(id) ON DELETE SET NULL,
  product_area_id UUID REFERENCES product_areas(id) ON DELETE SET NULL,
  context_version_id UUID REFERENCES company_contexts(id) ON DELETE SET NULL,
  insight_id UUID, -- References insights (added later to avoid circular dependency)
  
  -- Core content
  content TEXT NOT NULL,
  category evidence_category NOT NULL DEFAULT 'pain_point',
  
  -- AI confidence and scoring
  confidence_score FLOAT NOT NULL DEFAULT 0.5
    CHECK (confidence_score >= 0 AND confidence_score <= 1),
  
  -- Evidence validation scoring
  relevance_score NUMERIC(5,4),
  is_low_relevance BOOLEAN DEFAULT false NOT NULL,
  
  -- RAG Enhancement columns
  evidence_quote TEXT,
  quote_speaker TEXT,
  needs_review BOOLEAN DEFAULT false,
  validation_metadata JSONB DEFAULT '{}'::JSONB,
  severity TEXT DEFAULT 'medium'
    CHECK (severity IN ('low', 'medium', 'high', 'critical')),
  sentiment TEXT DEFAULT 'neutral'
    CHECK (sentiment IN ('positive', 'neutral', 'negative')),
  
  -- Evidence anchoring (character offsets in canonical transcript)
  start_char INTEGER,
  end_char INTEGER,
  source_type TEXT DEFAULT 'original'
    CHECK (source_type IN ('original', 'summary', 'chunk')),
  transcript_canonical_hash TEXT,
  
  -- Revenue correlation (denormalized from crm_accounts for performance)
  account_arr DECIMAL(15, 2),
  account_lifecycle_stage TEXT,
  
  -- Speaker role for evidence quality scoring
  speaker_role speaker_role NOT NULL DEFAULT 'unknown',
  
  -- Vector embedding for similarity search (2000 dimensions - HNSW limit)
  embedding extensions.vector(2000),
  
  -- Embedding versioning for backfill tracking
  embedding_format_version INT NOT NULL DEFAULT 1,
  
  -- Idempotency tracking (content_hash is NOT NULL to ensure UNIQUE constraint works)
  content_hash TEXT NOT NULL,
  extraction_count INT DEFAULT 1,
  first_extracted_at TIMESTAMPTZ DEFAULT now(),
  extracted_at TIMESTAMPTZ DEFAULT now(),
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for evidence
CREATE INDEX idx_evidence_company ON evidence(company_id);
CREATE INDEX idx_evidence_call ON evidence(call_id);
CREATE INDEX idx_evidence_account ON evidence(crm_account_id) WHERE crm_account_id IS NOT NULL;
CREATE INDEX idx_evidence_product_area ON evidence(product_area_id) WHERE product_area_id IS NOT NULL;
CREATE INDEX idx_evidence_context ON evidence(context_version_id) WHERE context_version_id IS NOT NULL;
CREATE INDEX idx_evidence_category ON evidence(category);
CREATE INDEX idx_evidence_company_category ON evidence(company_id, category);
CREATE INDEX idx_evidence_created ON evidence(company_id, created_at DESC);
CREATE INDEX idx_evidence_insight ON evidence(insight_id) WHERE insight_id IS NOT NULL;

-- RAG Enhancement indexes
CREATE INDEX idx_evidence_needs_review 
  ON evidence(company_id, needs_review) 
  WHERE needs_review = true;
CREATE INDEX idx_evidence_confidence 
  ON evidence(company_id, confidence_score DESC);
CREATE INDEX idx_evidence_severity 
  ON evidence(company_id, severity);
CREATE INDEX idx_evidence_validation_metadata 
  ON evidence USING GIN (validation_metadata);

-- Idempotency constraint for ON CONFLICT (partial index cannot be used with ON CONFLICT)
-- content_hash is always generated by the application code before insert
ALTER TABLE evidence
ADD CONSTRAINT evidence_company_call_content_hash_unique
UNIQUE (company_id, call_id, content_hash);

-- Embedding version indexes
CREATE INDEX idx_evidence_company_embedding_version 
  ON evidence(company_id, embedding_format_version);
CREATE INDEX idx_evidence_v1_for_backfill 
  ON evidence(company_id, id) 
  WHERE embedding_format_version = 1 AND embedding IS NOT NULL;
CREATE INDEX idx_evidence_company_category_version 
  ON evidence(company_id, category, embedding_format_version);

-- ============================================================================
-- Product Area Cross-Company Validation Constraint for Evidence
-- ============================================================================
-- Enforces that product_area_id, when set, must belong to the same company
-- as the evidence. This prevents cross-tenant data leakage even if API layer
-- validation is bypassed.
-- Uses composite FK instead of CHECK constraint (subqueries not allowed in CHECK).
-- ============================================================================

ALTER TABLE evidence
  ADD CONSTRAINT fk_evidence_product_area_company
  FOREIGN KEY (product_area_id, company_id)
  REFERENCES product_areas(id, company_id)
  ON DELETE SET NULL;

-- Insight evidence index (for InsightDetailPanel queries)
CREATE INDEX idx_evidence_insight_created 
  ON evidence(insight_id, created_at DESC) 
  WHERE insight_id IS NOT NULL;

-- Index for evidence with transcript anchoring
CREATE INDEX idx_evidence_canonical_hash 
  ON evidence(transcript_canonical_hash) 
  WHERE transcript_canonical_hash IS NOT NULL;

COMMENT ON TABLE evidence IS 'AI-extracted evidence (observations/quotes) from call transcripts';
COMMENT ON COLUMN evidence.content IS 'The evidence text extracted from transcript';
COMMENT ON COLUMN evidence.category IS 'Classification of evidence type';
COMMENT ON COLUMN evidence.confidence_score IS 'AI confidence in extraction (0-1)';
COMMENT ON COLUMN evidence.embedding IS '2000-dimension vector for similarity search (HNSW limit)';
COMMENT ON COLUMN evidence.speaker_role IS 'Role of the speaker: customer, prospect, internal, or unknown';
COMMENT ON COLUMN evidence.embedding_format_version IS 'Version of embedding format (1=original, 2=normalized)';
COMMENT ON COLUMN evidence.content_hash IS 'Hash of content for idempotency checking';
COMMENT ON COLUMN evidence.evidence_quote IS 'Exact or near-exact quote from the transcript supporting this evidence.';
COMMENT ON COLUMN evidence.quote_speaker IS 'Name or role of the person who said the evidence quote (if identifiable).';
COMMENT ON COLUMN evidence.needs_review IS 'Flag indicating evidence requires human review (low confidence or citation issues).';
COMMENT ON COLUMN evidence.validation_metadata IS 'Metadata from validation pipeline: citation_valid, citation_score, citation_method, llm_confidence, confidence_tier, validated_at.';
COMMENT ON COLUMN evidence.severity IS 'Severity level for prioritization: low, medium, high, critical.';
COMMENT ON COLUMN evidence.sentiment IS 'Customer sentiment: positive, neutral, or negative.';
COMMENT ON COLUMN evidence.extraction_count IS 'Number of times this evidence was extracted (for re-extraction tracking).';
COMMENT ON COLUMN evidence.extracted_at IS 'Timestamp of most recent extraction.';
COMMENT ON COLUMN evidence.start_char IS 'Start character offset in the canonical transcript text.';
COMMENT ON COLUMN evidence.end_char IS 'End character offset in the canonical transcript text.';
COMMENT ON COLUMN evidence.source_type IS 'Where evidence was extracted from: original transcript, summary, or chunk.';
COMMENT ON COLUMN evidence.transcript_canonical_hash IS 'Hash of canonical transcript for offset validation.';

-- ============================================================================
-- INSIGHTS TABLE
-- ============================================================================
-- Clustered patterns from similar evidence items.
-- Each insight represents a higher-level pattern or theme discovered from multiple evidence items.
-- ============================================================================

CREATE TABLE insights (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  
  -- Insight content
  title TEXT NOT NULL,
  description TEXT,
  category evidence_category NOT NULL DEFAULT 'pain_point',
  
  -- Status
  status TEXT DEFAULT 'active',
  
  -- Deduplication visibility flag
  -- When true, insight is pending deduplication and should not be shown in dashboard
  -- Set to false after deduplication task completes
  -- NOTE: Default is false for existing rows (safe migration), true for new inserts (set below)
  pending_dedup BOOLEAN NOT NULL DEFAULT false,
  
  CONSTRAINT valid_status CHECK (status IN ('active', 'archived')),
  
  -- Clustering metrics
  evidence_count INT NOT NULL DEFAULT 0,
  call_count INT NOT NULL DEFAULT 0,
  account_count INT NOT NULL DEFAULT 0,
  frequency_score FLOAT NOT NULL DEFAULT 0,
  
  -- Revenue metrics
  total_arr DECIMAL(15, 2) DEFAULT 0,
  
  -- Product area (most common from evidence)
  product_area_id UUID REFERENCES product_areas(id) ON DELETE SET NULL,
  
  -- Vector embedding (centroid of clustered evidence, 2000 dimensions - HNSW limit)
  embedding extensions.vector(2000),
  
  -- Activity tracking
  first_seen_at TIMESTAMPTZ DEFAULT now(),
  last_seen_at TIMESTAMPTZ DEFAULT now(),
  
  -- Deduplication rotation tracking
  -- Used to rotate through insights for companies with >500 insights
  -- Ensures all insights eventually get analyzed during deduplication
  last_dedup_check_at TIMESTAMPTZ,
  
  -- Deterministic key for idempotent upserts
  -- sha256(company_id + call_id + category + normalized_title + evidence_anchor)
  -- Prevents duplicate insight creation on task retries
  deterministic_key TEXT,
  
  -- Flexible metadata (e.g., cross_category_merge flag)
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  
  -- Review tracking for quality control
  needs_review BOOLEAN DEFAULT false NOT NULL,
  review_reason TEXT,
  
  -- Feedback loop columns for user edit tracking
  original_title TEXT,
  user_edited_at TIMESTAMPTZ,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Unique constraint on deterministic_key for idempotent upserts
CREATE UNIQUE INDEX idx_insights_deterministic_key 
  ON insights(deterministic_key) 
  WHERE deterministic_key IS NOT NULL;

-- Indexes for insights
CREATE INDEX idx_insights_company ON insights(company_id);
CREATE INDEX idx_insights_first_seen ON insights(company_id, first_seen_at DESC);
CREATE INDEX idx_insights_last_seen ON insights(company_id, last_seen_at DESC);
CREATE INDEX idx_insights_product_area ON insights(product_area_id) WHERE product_area_id IS NOT NULL;
CREATE INDEX idx_insights_company_category ON insights(company_id, category);
-- Index for dashboard queries (filter out pending dedup)
CREATE INDEX idx_insights_company_visible 
  ON insights(company_id, last_seen_at DESC) 
  WHERE pending_dedup = false AND status = 'active';

-- Index for deduplication rotation (prioritize least recently checked)
CREATE INDEX idx_insights_dedup_rotation
  ON insights(company_id, last_dedup_check_at NULLS FIRST)
  WHERE status = 'active';

COMMENT ON TABLE insights IS 'Clustered insights from similar evidence items';
COMMENT ON COLUMN insights.title IS 'Human-readable insight title';
COMMENT ON COLUMN insights.description IS 'AI-generated insight description';
COMMENT ON COLUMN insights.evidence_count IS 'Number of evidence items in this insight';
COMMENT ON COLUMN insights.frequency_score IS 'Weighted score: evidence*1 + calls*2 + accounts*3';
COMMENT ON COLUMN insights.embedding IS 'Centroid vector of clustered evidence embeddings (2000 dimensions)';
COMMENT ON COLUMN insights.original_title IS 'Original AI-generated title before user edits';
COMMENT ON COLUMN insights.user_edited_at IS 'Timestamp of last user edit to title';

-- ============================================================================
-- TRACK INSIGHT EDIT FUNCTION AND TRIGGER
-- ============================================================================
-- Automatically tracks when users edit insight titles.
-- Preserves original AI-generated title for feedback loop analysis.
-- ============================================================================

CREATE OR REPLACE FUNCTION track_insight_edit()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  -- Only track if title actually changed and this looks like a user edit
  -- (not a system update that might change title programmatically)
  IF OLD.title IS DISTINCT FROM NEW.title THEN
    -- Preserve original title ONLY on the very first edit
    -- Using OLD.user_edited_at IS NULL ensures this happens exactly once,
    -- even if original_title is later cleared by an admin reset
    IF OLD.user_edited_at IS NULL THEN
      NEW.original_title := OLD.title;
    END IF;
    -- Always update the edit timestamp
    NEW.user_edited_at := now();
  END IF;
  
  RETURN NEW;
END;
$$;

-- Create trigger for tracking insight edits
DROP TRIGGER IF EXISTS track_insight_edit_trigger ON insights;
CREATE TRIGGER track_insight_edit_trigger
  BEFORE UPDATE ON insights
  FOR EACH ROW
  EXECUTE FUNCTION track_insight_edit();

-- ============================================================================
-- Change pending_dedup default for new inserts
-- ============================================================================
-- After table creation with DEFAULT false (safe for existing rows),
-- change default to true for all NEW inserts going forward.
-- This ensures:
--   1. Existing insights remain visible (pending_dedup = false)
--   2. New insights are hidden until deduplication completes (pending_dedup = true)
-- ============================================================================

ALTER TABLE insights
  ALTER COLUMN pending_dedup SET DEFAULT true;

-- ============================================================================
-- Product Area Cross-Company Validation Constraint
-- ============================================================================
-- Enforces that product_area_id, when set, must belong to the same company
-- as the insight. This prevents cross-tenant data leakage even if API layer
-- validation is bypassed.
-- Uses composite FK instead of CHECK constraint (subqueries not allowed in CHECK).
-- ============================================================================

ALTER TABLE insights
  ADD CONSTRAINT fk_insights_product_area_company
  FOREIGN KEY (product_area_id, company_id)
  REFERENCES product_areas(id, company_id)
  ON DELETE SET NULL;

-- ============================================================================
-- Add foreign key from evidence to insights (after insights table exists)
-- ============================================================================

ALTER TABLE evidence
  ADD CONSTRAINT fk_evidence_insight
  FOREIGN KEY (insight_id) REFERENCES insights(id) ON DELETE SET NULL;

-- ============================================================================
-- AI USAGE DAILY TABLE
-- ============================================================================
-- Table for persistent budget tracking and audit.
-- Used by workers to enforce daily AI token/call limits per company.
-- ============================================================================

CREATE TABLE IF NOT EXISTS ai_usage_daily (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  date DATE NOT NULL,
  total_tokens INTEGER NOT NULL DEFAULT 0,
  total_calls INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(company_id, date)
);

-- Indexes
CREATE INDEX idx_ai_usage_daily_date ON ai_usage_daily(date);
CREATE INDEX idx_ai_usage_daily_company_date ON ai_usage_daily(company_id, date DESC);

-- RLS policy
ALTER TABLE ai_usage_daily ENABLE ROW LEVEL SECURITY;

-- Worker access policy (service_role with worker context)
-- Uses app.worker_company_id which is set by set_worker_context() in workers
CREATE POLICY "Company scoped access"
  ON ai_usage_daily AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for defense-in-depth
ALTER TABLE ai_usage_daily FORCE ROW LEVEL SECURITY;

-- Revoke default grants (internal table - no user/anon access)
REVOKE ALL ON public.ai_usage_daily FROM anon;
REVOKE ALL ON public.ai_usage_daily FROM authenticated;

-- Only service_role (workers) should access this table
GRANT ALL ON public.ai_usage_daily TO service_role;

-- Auto-update updated_at timestamp
CREATE TRIGGER set_ai_usage_daily_updated_at
  BEFORE UPDATE ON ai_usage_daily
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

COMMENT ON TABLE ai_usage_daily IS 'Daily AI usage metrics per company for budget enforcement';
COMMENT ON COLUMN ai_usage_daily.total_tokens IS 'Total tokens used across all AI calls for the day';
COMMENT ON COLUMN ai_usage_daily.total_calls IS 'Total AI API calls made for the day';

-- ============================================================================
-- TOKEN RESERVATIONS TABLE
-- ============================================================================
-- Atomic token reservation for budget enforcement under concurrency.
-- Pattern: Reserve tokens before LLM call, consume on success, release on failure/expiry.
-- ============================================================================

CREATE TABLE IF NOT EXISTS token_reservations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  call_id UUID NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
  
  -- Reservation details
  reserved_tokens INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'reserved'
    CHECK (status IN ('reserved', 'consumed', 'released', 'expired')),
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL,
  consumed_at TIMESTAMPTZ,
  released_at TIMESTAMPTZ
);

-- Unique constraint: one active reservation per company+call
CREATE UNIQUE INDEX token_reservations_company_call_active
  ON token_reservations(company_id, call_id)
  WHERE status = 'reserved';

-- Indexes for token reservation queries
CREATE INDEX idx_token_reservations_company_status 
  ON token_reservations(company_id, status);
CREATE INDEX idx_token_reservations_expires 
  ON token_reservations(expires_at) 
  WHERE status = 'reserved';
CREATE INDEX idx_token_reservations_call 
  ON token_reservations(call_id);

-- RLS policy
ALTER TABLE token_reservations ENABLE ROW LEVEL SECURITY;

-- Worker access policy (service_role with worker context)
CREATE POLICY "Company scoped access"
  ON token_reservations AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for defense-in-depth
ALTER TABLE token_reservations FORCE ROW LEVEL SECURITY;

-- Revoke default grants (internal table - no user/anon access)
REVOKE ALL ON public.token_reservations FROM anon;
REVOKE ALL ON public.token_reservations FROM authenticated;

-- Only service_role (workers) should access this table
GRANT ALL ON public.token_reservations TO service_role;

-- Auto-expire reservations function
CREATE OR REPLACE FUNCTION expire_stale_reservations()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE token_reservations
  SET status = 'expired',
      released_at = now()
  WHERE status = 'reserved'
    AND expires_at < now();
END;
$$;

COMMENT ON TABLE token_reservations IS 'Atomic token reservations for AI budget enforcement';
COMMENT ON COLUMN token_reservations.status IS 'reserved=pending, consumed=used, released=cancelled, expired=timeout';
COMMENT ON COLUMN token_reservations.expires_at IS 'Auto-expire if not consumed within this time (typically 5 min)';

-- ============================================================================
-- INSIGHT DEDUP LOG TABLE
-- ============================================================================
-- Audit trail for insight deduplication decisions.
-- Stores signals and decision basis for debugging false positives/negatives.
-- ============================================================================

CREATE TABLE IF NOT EXISTS insight_dedup_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  
  -- Insights involved in the decision
  kept_insight_id UUID NOT NULL REFERENCES insights(id) ON DELETE CASCADE,
  merged_insight_id UUID REFERENCES insights(id) ON DELETE SET NULL,
  
  -- Decision details
  similarity_score FLOAT NOT NULL,
  decision_basis TEXT NOT NULL
    CHECK (decision_basis IN ('threshold', 'llm', 'manual')),
  decision TEXT NOT NULL
    CHECK (decision IN ('merged', 'kept_separate')),
  
  -- Signals used for the decision (for debugging)
  signals JSONB NOT NULL DEFAULT '{}'::jsonb,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for dedup log queries
CREATE INDEX idx_insight_dedup_log_company 
  ON insight_dedup_log(company_id);
CREATE INDEX idx_insight_dedup_log_kept 
  ON insight_dedup_log(kept_insight_id);
CREATE INDEX idx_insight_dedup_log_merged 
  ON insight_dedup_log(merged_insight_id) 
  WHERE merged_insight_id IS NOT NULL;
CREATE INDEX idx_insight_dedup_log_created 
  ON insight_dedup_log(company_id, created_at DESC);

-- RLS policy
ALTER TABLE insight_dedup_log ENABLE ROW LEVEL SECURITY;

-- Worker access policy (service_role with worker context)
CREATE POLICY "Company scoped access"
  ON insight_dedup_log AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for defense-in-depth
ALTER TABLE insight_dedup_log FORCE ROW LEVEL SECURITY;

-- Revoke default grants (internal table - no user/anon access)
REVOKE ALL ON public.insight_dedup_log FROM anon;
REVOKE ALL ON public.insight_dedup_log FROM authenticated;

-- Only service_role (workers) should access this table
GRANT ALL ON public.insight_dedup_log TO service_role;

COMMENT ON TABLE insight_dedup_log IS 'Audit trail for insight deduplication decisions';
COMMENT ON COLUMN insight_dedup_log.decision_basis IS 'How the decision was made: threshold, llm check, or manual';
COMMENT ON COLUMN insight_dedup_log.signals IS 'JSON with: category_match, shared_keywords, evidence_overlap, model_version, embedding_version';

-- ============================================================================
-- EVIDENCE VALIDATION INDEXES
-- ============================================================================
-- Additional indexes for evidence quality filtering and validation queries.
-- ============================================================================

-- Index for filtering low relevance evidence
CREATE INDEX idx_evidence_low_relevance 
  ON evidence(company_id, is_low_relevance) 
  WHERE is_low_relevance = true;

-- Index for insights that need review
CREATE INDEX idx_insights_needs_review 
  ON insights(company_id, needs_review) 
  WHERE needs_review = true;

-- Index for evidence with null relevance_score (needs scoring)
CREATE INDEX idx_evidence_relevance_score_null 
  ON evidence(company_id, id) 
  WHERE relevance_score IS NULL;

-- Index for stale pending dedup insights (for monitoring/cleanup)
CREATE INDEX idx_insights_stale_pending_dedup 
  ON insights(company_id, created_at) 
  WHERE pending_dedup = true;

-- ============================================================================
-- EVIDENCE CONTENT CONSTRAINT
-- ============================================================================
-- Ensures evidence content is not empty or whitespace-only.
-- ============================================================================

ALTER TABLE evidence
  ADD CONSTRAINT evidence_content_nonempty 
  CHECK (length(trim(content)) > 0);

-- ============================================================================
-- GOOGLE SHEETS SOURCES TABLE
-- ============================================================================
-- Stores configuration for Google Sheets data sources.
-- Each source tracks a specific spreadsheet/sheet for form submission ingestion.
-- ============================================================================

CREATE TABLE google_sheets_sources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
  integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,
  
  -- Spreadsheet identification
  spreadsheet_id TEXT NOT NULL,
  spreadsheet_name TEXT NOT NULL,
  sheet_name TEXT NOT NULL,
  
  -- Column mapping for form data
  column_mapping JSONB NOT NULL DEFAULT '{}'::JSONB,
  
  -- A1 notation range for partial sheet sync
  range_a1 TEXT,
  
  -- Sync configuration
  sync_enabled BOOLEAN NOT NULL DEFAULT true,
  header_row JSONB DEFAULT NULL,
  
  -- Sync tracking
  last_sync_at TIMESTAMPTZ,
  last_synced_at TIMESTAMPTZ,
  last_row_synced INTEGER DEFAULT 0,
  last_row_count INTEGER DEFAULT 0,
  
  -- Status
  status TEXT NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'inactive', 'error')),
  error_message TEXT,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for google_sheets_sources
CREATE INDEX idx_google_sheets_sources_company 
  ON google_sheets_sources(company_id);
CREATE INDEX idx_google_sheets_sources_integration 
  ON google_sheets_sources(integration_id);
CREATE INDEX idx_google_sheets_sources_spreadsheet 
  ON google_sheets_sources(spreadsheet_id);

-- Unique constraint: one source per sheet per integration
CREATE UNIQUE INDEX idx_google_sheets_sources_unique_sheet 
  ON google_sheets_sources(integration_id, spreadsheet_id, sheet_name);

-- RLS policies for google_sheets_sources
ALTER TABLE google_sheets_sources ENABLE ROW LEVEL SECURITY;

-- User access policy (uses company_id() helper for JWT claim fallback)
CREATE POLICY "Users can view own company google_sheets_sources"
  ON google_sheets_sources AS PERMISSIVE FOR SELECT
  TO authenticated
  USING (company_id = public.company_id());

CREATE POLICY "Users can insert own company google_sheets_sources"
  ON google_sheets_sources AS PERMISSIVE FOR INSERT
  TO authenticated
  WITH CHECK (company_id = public.company_id());

CREATE POLICY "Users can update own company google_sheets_sources"
  ON google_sheets_sources AS PERMISSIVE FOR UPDATE
  TO authenticated
  USING (company_id = public.company_id())
  WITH CHECK (company_id = public.company_id());

CREATE POLICY "Users can delete own company google_sheets_sources"
  ON google_sheets_sources AS PERMISSIVE FOR DELETE
  TO authenticated
  USING (company_id = public.company_id());

-- Worker access policy (service_role with worker context)
CREATE POLICY "Workers can access company google_sheets_sources"
  ON google_sheets_sources AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for defense-in-depth
ALTER TABLE google_sheets_sources FORCE ROW LEVEL SECURITY;

-- Grant access to authenticated users
GRANT SELECT, INSERT, UPDATE, DELETE ON public.google_sheets_sources TO authenticated;
GRANT ALL ON public.google_sheets_sources TO service_role;

-- Auto-update updated_at timestamp
CREATE TRIGGER set_google_sheets_sources_updated_at
  BEFORE UPDATE ON google_sheets_sources
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

COMMENT ON TABLE google_sheets_sources IS 'Google Sheets sources for form submission data ingestion';
COMMENT ON COLUMN google_sheets_sources.spreadsheet_id IS 'Google Sheets spreadsheet ID from URL';
COMMENT ON COLUMN google_sheets_sources.column_mapping IS 'JSON mapping of sheet columns to form fields';
COMMENT ON COLUMN google_sheets_sources.last_row_synced IS 'Last row number synced for incremental updates';
COMMENT ON COLUMN google_sheets_sources.range_a1 IS 'A1 notation range for partial sheet sync (e.g., A1:Z100)';
COMMENT ON COLUMN google_sheets_sources.sync_enabled IS 'Whether automatic sync is enabled for this source';
COMMENT ON COLUMN google_sheets_sources.header_row IS 'Row number containing column headers (default: 1)';
COMMENT ON COLUMN google_sheets_sources.last_row_count IS 'Total row count from last sync for change detection';

-- ============================================================================
-- SHEET SUBMISSIONS TABLE
-- ============================================================================
-- Stores individual form submissions from Google Sheets.
-- Each row represents a form response that can be processed for insights.
-- ============================================================================

CREATE TABLE sheet_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,

  -- Integration reference for direct access
  integration_id UUID REFERENCES integrations(id) ON DELETE SET NULL,
  sheet_source_id UUID NOT NULL REFERENCES google_sheets_sources(id) ON DELETE CASCADE,

  -- Row identification
  row_index INTEGER NOT NULL, -- 0-based index for programmatic access
  
  -- Form data
  timestamp TIMESTAMPTZ,
  respondent_email TEXT,
  form_data JSONB NOT NULL DEFAULT '{}'::JSONB,
  
  -- Raw row values for debugging/reprocessing
  values JSONB,
  response_text TEXT,
  
  -- Processing status
  processing_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (processing_status IN ('pending', 'processing', 'completed', 'failed', 'skipped')),
  processing_error TEXT,
  processed_at TIMESTAMPTZ,
  
  -- Distributed lock for submission processing
  processing_claim_token UUID,
  processing_claim_expires_at TIMESTAMPTZ,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes for sheet_submissions
CREATE INDEX idx_sheet_submissions_company
  ON sheet_submissions(company_id);
CREATE INDEX idx_sheet_submissions_status
  ON sheet_submissions(processing_status);
CREATE INDEX idx_sheet_submissions_timestamp 
  ON sheet_submissions(timestamp DESC);

-- UNIQUE index for ON CONFLICT upsert pattern in batchIngestion.ts
-- Supports: ON CONFLICT (company_id, sheet_source_id, row_index) DO NOTHING
CREATE UNIQUE INDEX idx_sheet_submissions_unique_source_row 
  ON sheet_submissions(company_id, sheet_source_id, row_index);

-- RLS policies for sheet_submissions
ALTER TABLE sheet_submissions ENABLE ROW LEVEL SECURITY;

-- User access policy (uses company_id() helper for JWT claim fallback)
CREATE POLICY "Users can view own company sheet_submissions"
  ON sheet_submissions AS PERMISSIVE FOR SELECT
  TO authenticated
  USING (company_id = public.company_id());

CREATE POLICY "Users can insert own company sheet_submissions"
  ON sheet_submissions AS PERMISSIVE FOR INSERT
  TO authenticated
  WITH CHECK (company_id = public.company_id());

CREATE POLICY "Users can update own company sheet_submissions"
  ON sheet_submissions AS PERMISSIVE FOR UPDATE
  TO authenticated
  USING (company_id = public.company_id())
  WITH CHECK (company_id = public.company_id());

CREATE POLICY "Users can delete own company sheet_submissions"
  ON sheet_submissions AS PERMISSIVE FOR DELETE
  TO authenticated
  USING (company_id = public.company_id());

-- Worker access policy (service_role with worker context)
CREATE POLICY "Workers can access company sheet_submissions"
  ON sheet_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

-- Force RLS for defense-in-depth
ALTER TABLE sheet_submissions FORCE ROW LEVEL SECURITY;

-- Grant access to authenticated users (explicit revoke to prevent drift)
REVOKE ALL ON public.sheet_submissions FROM authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.sheet_submissions TO authenticated;
GRANT ALL ON public.sheet_submissions TO service_role;

-- Auto-update updated_at timestamp
CREATE TRIGGER set_sheet_submissions_updated_at
  BEFORE UPDATE ON sheet_submissions
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

COMMENT ON TABLE sheet_submissions IS 'Form submissions from Google Sheets for insight extraction';
COMMENT ON COLUMN sheet_submissions.form_data IS 'JSON of all form field responses';
COMMENT ON COLUMN sheet_submissions.integration_id IS 'Direct reference to integration for efficient queries';
COMMENT ON COLUMN sheet_submissions.sheet_source_id IS 'Reference to parent google_sheets_sources record';
COMMENT ON COLUMN sheet_submissions.row_index IS '0-based row index for programmatic access';
COMMENT ON COLUMN sheet_submissions.values IS 'Raw row values array from Google Sheets API';
COMMENT ON COLUMN sheet_submissions.response_text IS 'Concatenated text response for AI processing';
COMMENT ON COLUMN sheet_submissions.processing_claim_token IS 'Token for distributed lock during processing';
COMMENT ON COLUMN sheet_submissions.processing_claim_expires_at IS 'Expiration time for processing claim';

-- ============================================================================
-- EVIDENCE SHEET SUBMISSION REFERENCE
-- ============================================================================
-- Add reference from evidence to sheet_submissions for form-based evidence.
-- ============================================================================

ALTER TABLE evidence
  ADD COLUMN sheet_submission_id UUID REFERENCES sheet_submissions(id) ON DELETE SET NULL;

CREATE INDEX idx_evidence_sheet_submission 
  ON evidence(sheet_submission_id) 
  WHERE sheet_submission_id IS NOT NULL;

COMMENT ON COLUMN evidence.sheet_submission_id IS 'Reference to form submission that generated this evidence';

-- ============================================================================
-- UPDATE EVIDENCE SOURCE CHECK CONSTRAINT
-- ============================================================================
-- Evidence must have at least one source.
-- Sources: call_id (transcript), sheet_submission_id (Google Sheets), form_submission_id (Tally)
-- Uses NOT VALID to avoid blocking table lock during migration.
-- Note: form_submission_id is added in migration 20250101000012_tally_integration.sql
-- ============================================================================

-- Drop old constraint if exists (for re-runnable migrations)
ALTER TABLE evidence
  DROP CONSTRAINT IF EXISTS evidence_source_check;

-- Add constraint requiring at least one source must be present
-- Note: This initially checks only call_id and sheet_submission_id.
-- Migration 20250101000012 will drop this and recreate with form_submission_id included.
ALTER TABLE evidence
  ADD CONSTRAINT evidence_source_check
  CHECK (
    (call_id IS NOT NULL) OR (sheet_submission_id IS NOT NULL)
  ) NOT VALID;

-- Validate existing data (non-blocking)
-- Note: In production, run this separately during low-traffic period
-- ALTER TABLE evidence VALIDATE CONSTRAINT evidence_source_check;

-- ============================================================================
-- STALE TOKEN RESERVATION CLEANUP CRON
-- ============================================================================
-- Cleans up expired token reservations every 10 minutes.
-- ============================================================================

DO $outer$
BEGIN
  -- Only create cron jobs if pg_cron extension exists
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    -- Schedule stale token reservation cleanup (every 10 minutes)
    IF NOT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'expire_token_reservations') THEN
      PERFORM cron.schedule(
        'expire_token_reservations',
        '*/10 * * * *',
        'SELECT expire_stale_reservations()'
      );
    END IF;
  END IF;
END;
$outer$;

-- ============================================================================
-- REVOKE EXCESSIVE ANON GRANTS
-- ============================================================================
-- Supabase auto-grants CRUD to anon on new tables. These internal tables should
-- not be accessible to unauthenticated users.
-- ============================================================================

REVOKE ALL ON public.google_sheets_sources FROM anon;
REVOKE ALL ON public.sheet_submissions FROM anon;
