-- ============================================================================
-- Migration: Performance Indexes (HNSW Vector Indexes)
-- ============================================================================
-- HNSW indexes for vector similarity search on embeddings.
-- These must run after tables are created.
-- ============================================================================

-- ============================================================================
-- HNSW Vector Indexes for Semantic Search
-- ============================================================================
-- Parameters:
-- - m = 32: Maximum number of connections per layer (higher = better recall, more memory)
-- - ef_construction = 128: Size of dynamic candidate list during build (higher = better quality)
-- These settings provide a good balance of speed and accuracy.
-- ============================================================================

-- Evidence embedding index for similarity search
CREATE INDEX idx_evidence_embedding ON evidence
  USING hnsw (embedding extensions.vector_cosine_ops)
  WITH (m = 32, ef_construction = 128);

-- Insights embedding index for insight matching
CREATE INDEX idx_insights_embedding ON insights
  USING hnsw (embedding extensions.vector_cosine_ops)
  WITH (m = 32, ef_construction = 128);

-- ============================================================================
-- Set default HNSW search parameter for improved recall
-- ============================================================================

ALTER DATABASE postgres SET hnsw.ef_search = 100;

-- ============================================================================
-- Additional Performance Indexes
-- ============================================================================

-- Evidence waiting for embedding generation
CREATE INDEX idx_evidence_no_embedding 
ON evidence(company_id, created_at) 
WHERE embedding IS NULL;

-- Evidence not yet assigned to insights (for worker processing)
CREATE INDEX idx_evidence_unassigned
ON evidence(company_id, created_at DESC)
WHERE insight_id IS NULL;

-- Insights waiting for embedding generation
CREATE INDEX idx_insights_no_embedding 
ON insights(company_id) 
WHERE embedding IS NULL;

-- Frequency-sorted insights
CREATE INDEX idx_insights_frequency
ON insights(company_id, frequency_score DESC);

-- Call count sorting for insights
CREATE INDEX idx_insights_call_count
ON insights(company_id, call_count DESC);

-- Insight status index
CREATE INDEX idx_insights_status ON insights(status);

-- Partial index for active insights by category (dashboard filtering)
-- Optimizes queries like: WHERE company_id = X AND category = Y AND status = 'active'
CREATE INDEX idx_insights_active_category
ON insights(company_id, category, last_seen_at DESC)
WHERE status = 'active' AND pending_dedup = false;

-- M2: Index for deduplication ordering by last_dedup_check_at
-- Optimizes the deduplicate-insights task query that orders by last_dedup_check_at NULLS FIRST
-- Critical for companies with 500+ insights to avoid full table scan
CREATE INDEX idx_insights_dedup_check_order
ON insights(company_id, last_dedup_check_at NULLS FIRST, evidence_count DESC)
WHERE status = 'active' AND embedding IS NOT NULL;

-- ============================================================================
-- Keyset Pagination Indexes
-- ============================================================================

-- Insights export keyset pagination (call_count DESC, id ASC)
CREATE INDEX idx_insights_keyset_export
ON insights (company_id, status, call_count DESC, id ASC)
WHERE pending_dedup = false;

-- Daily sync integration keyset pagination (last_sync_at NULLS FIRST, id ASC)
CREATE INDEX idx_integrations_keyset_sync
ON integrations (status, backfill_status, last_sync_at ASC NULLS FIRST, id ASC);

-- ============================================================================
-- Integration Performance Indexes
-- ============================================================================

-- Composite index for layout integration status queries
-- Optimizes the getIntegrationStatus() function in authenticated layout
CREATE INDEX idx_integrations_company_status 
ON integrations(company_id, status);

-- ============================================================================
-- Additional Missing Indexes (from migration squash review)
-- ============================================================================

-- Evidence speaker role filtering for customer voice queries
CREATE INDEX idx_evidence_speaker_role 
ON evidence(company_id, speaker_role) 
WHERE speaker_role = 'customer';

-- User-edited insights for feedback analysis
CREATE INDEX idx_insights_user_edited 
ON insights(company_id, user_edited_at DESC) 
WHERE user_edited_at IS NOT NULL;

-- Sheet submissions by source and row for lookup
CREATE INDEX idx_sheet_submissions_source_row 
ON sheet_submissions(sheet_source_id, row_index);

-- Sheet submissions processing claim for distributed lock queries
CREATE INDEX idx_sheet_submissions_processing_claim 
ON sheet_submissions(processing_status, processing_claim_expires_at);

-- Evidence sheet content hash for deduplication (partial index for non-null values)
CREATE UNIQUE INDEX idx_evidence_sheet_content_hash 
ON evidence(company_id, sheet_submission_id, content_hash) 
WHERE sheet_submission_id IS NOT NULL;

-- AI usage daily date range queries for budget monitoring
CREATE INDEX idx_ai_usage_daily_company_date_range 
ON ai_usage_daily(company_id, date DESC);

-- Worker audit log company and timestamp queries
CREATE INDEX idx_worker_audit_log_company_created 
ON worker_audit_log(company_id, created_at DESC);
