-- ============================================================================
-- Migration: Add Composite FK Covering Indexes for Evidence Table
-- ============================================================================
-- Fixes Supabase linter "unindexed_foreign_keys" warnings for 3 composite
-- foreign keys created in 20250303000002_composite_fk_evidence_tenant_isolation.sql:
--
--   1. fk_evidence_call_company          → (call_id, company_id)
--   2. fk_evidence_sheet_submission_company → (sheet_submission_id, company_id)
--   3. fk_evidence_form_submission_company  → (form_submission_id, company_id)
--
-- Without covering indexes, CASCADE deletes on the referenced tables
-- (calls, sheet_submissions, form_submissions) must seq-scan evidence
-- to find matching rows. These indexes make those lookups efficient.
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_evidence_call_company
  ON evidence (call_id, company_id);

CREATE INDEX IF NOT EXISTS idx_evidence_sheet_submission_company
  ON evidence (sheet_submission_id, company_id);

CREATE INDEX IF NOT EXISTS idx_evidence_form_submission_company
  ON evidence (form_submission_id, company_id);