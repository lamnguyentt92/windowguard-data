-- Migration: Database Performance Advisory — Index Optimization
--
-- Based on Supabase Advisor findings:
--   1. Add 3 missing FK covering indexes (prevent full scans on FK lookups)
--   2. Drop 9 redundant single-column indexes (covered by existing compound indexes)
--
-- NOTE: Auth DB connection strategy (absolute → percentage-based) is a
-- Supabase Dashboard change, not a migration. Change in:
--   Dashboard → Settings → Database → Connection Pool
--
-- Remaining ~80 unused indexes are intentionally kept — app is early-stage,
-- many serve worker/cron/RLS paths not yet exercised at scale.
-- Revisit with pg_stat_user_indexes after 3-6 months of production traffic.

-- ============================================================================
-- Part 1: Add Missing FK Covering Indexes
-- ============================================================================

-- FK: fk_evidence_product_area_company → (product_area_id, company_id) REFERENCES product_areas
CREATE INDEX IF NOT EXISTS idx_evidence_product_area_company
  ON evidence (product_area_id, company_id);

-- FK: fk_insights_product_area_company → (product_area_id, company_id) REFERENCES product_areas
CREATE INDEX IF NOT EXISTS idx_insights_product_area_company
  ON insights (product_area_id, company_id);

-- FK: sheet_submissions_integration_id_fkey → (integration_id) REFERENCES integrations
CREATE INDEX IF NOT EXISTS idx_sheet_submissions_integration
  ON sheet_submissions (integration_id);

-- ============================================================================
-- Part 2: Drop Redundant Indexes
-- ============================================================================

-- calls: idx_calls_company (company_id) — covered by idx_calls_company_status (company_id, processing_status, date)
DROP INDEX IF EXISTS idx_calls_company;

-- calls: idx_calls_company_processing_status (company_id, processing_status) — covered by idx_calls_company_status (company_id, processing_status, date)
DROP INDEX IF EXISTS idx_calls_company_processing_status;

-- calls: idx_calls_provider (provider) — not useful without company_id in multi-tenant context
DROP INDEX IF EXISTS idx_calls_provider;

-- evidence: idx_evidence_company (company_id) — covered by idx_evidence_company_category (company_id, category) and others
DROP INDEX IF EXISTS idx_evidence_company;

-- insights: idx_insights_company (company_id) — covered by idx_insights_company_category (company_id, category) and others
DROP INDEX IF EXISTS idx_insights_company;

-- integrations: idx_integrations_company (company_id) — covered by idx_integrations_company_status (company_id, status)
DROP INDEX IF EXISTS idx_integrations_company;

-- worker_dead_letter_queue: idx_dlq_company_id (company_id) — covered by idx_dlq_unreplayed (company_id, task_id, failed_at)
DROP INDEX IF EXISTS idx_dlq_company_id;

-- worker_dead_letter_queue: idx_dlq_task_id (task_id) — covered by idx_dlq_admin_dashboard (failed_at, task_id, ...)
DROP INDEX IF EXISTS idx_dlq_task_id;

-- worker_dead_letter_queue: idx_dlq_failed_at (failed_at) — covered by idx_dlq_admin_dashboard (failed_at, task_id, ...)
DROP INDEX IF EXISTS idx_dlq_failed_at;
