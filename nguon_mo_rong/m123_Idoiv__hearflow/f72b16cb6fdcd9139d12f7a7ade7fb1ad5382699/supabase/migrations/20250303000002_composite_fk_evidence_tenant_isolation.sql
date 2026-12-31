-- ============================================================================
-- Migration: Composite FK constraints for evidence tenant isolation (R5)
-- ============================================================================
-- Replaces simple single-column FKs on evidence (call_id, sheet_submission_id,
-- form_submission_id) with composite FKs that include company_id.
-- This prevents cross-tenant evidence linking at the database level:
-- an evidence row's company_id must match the referenced source row's company_id.
--
-- Strategy: NOT VALID + VALIDATE for each FK to avoid AccessExclusiveLock on
-- the referenced tables. NOT VALID takes only a ShareRowExclusiveLock on the
-- referencing table and no lock on the referenced table.
-- ============================================================================


-- ============================================================================
-- PART 1: Unique indexes on referenced tables
-- ============================================================================
-- Composite FKs require a unique constraint/index on the referenced columns.
-- The PK alone (id) is not sufficient for (id, company_id) FK references.
-- ============================================================================

CREATE UNIQUE INDEX IF NOT EXISTS idx_calls_id_company
  ON calls(id, company_id);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sheet_submissions_id_company
  ON sheet_submissions(id, company_id);

CREATE UNIQUE INDEX IF NOT EXISTS idx_form_submissions_id_company
  ON form_submissions(id, company_id);


-- ============================================================================
-- PART 2: Replace evidence.call_id FK with composite FK
-- ============================================================================
-- Old: evidence(call_id) → calls(id) ON DELETE CASCADE
-- New: evidence(call_id, company_id) → calls(id, company_id) ON DELETE CASCADE
-- ============================================================================

ALTER TABLE evidence
  DROP CONSTRAINT IF EXISTS evidence_call_id_fkey;

ALTER TABLE evidence
  ADD CONSTRAINT fk_evidence_call_company
  FOREIGN KEY (call_id, company_id)
  REFERENCES calls(id, company_id)
  ON DELETE CASCADE
  NOT VALID;

ALTER TABLE evidence
  VALIDATE CONSTRAINT fk_evidence_call_company;


-- ============================================================================
-- PART 3: Replace evidence.sheet_submission_id FK with composite FK
-- ============================================================================
-- Old: evidence(sheet_submission_id) → sheet_submissions(id) ON DELETE SET NULL
-- New: evidence(sheet_submission_id, company_id) → sheet_submissions(id, company_id) ON DELETE CASCADE
--
-- Using CASCADE instead of SET NULL because SET NULL on a composite FK would
-- null ALL referencing columns — including company_id — orphaning evidence
-- rows from RLS. Evidence without its parent submission is meaningless anyway.
-- Hard deletes of submissions are prevented by soft-delete (20250303000001).
-- ============================================================================

ALTER TABLE evidence
  DROP CONSTRAINT IF EXISTS evidence_sheet_submission_id_fkey;

ALTER TABLE evidence
  ADD CONSTRAINT fk_evidence_sheet_submission_company
  FOREIGN KEY (sheet_submission_id, company_id)
  REFERENCES sheet_submissions(id, company_id)
  ON DELETE CASCADE
  NOT VALID;

ALTER TABLE evidence
  VALIDATE CONSTRAINT fk_evidence_sheet_submission_company;


-- ============================================================================
-- PART 4: Replace evidence.form_submission_id FK with composite FK
-- ============================================================================
-- Old: evidence(form_submission_id) → form_submissions(id) ON DELETE SET NULL
-- New: evidence(form_submission_id, company_id) → form_submissions(id, company_id) ON DELETE CASCADE
--
-- Same rationale as PART 3: SET NULL on composite FK would null company_id.
-- ============================================================================

ALTER TABLE evidence
  DROP CONSTRAINT IF EXISTS evidence_form_submission_id_fkey;

ALTER TABLE evidence
  ADD CONSTRAINT fk_evidence_form_submission_company
  FOREIGN KEY (form_submission_id, company_id)
  REFERENCES form_submissions(id, company_id)
  ON DELETE CASCADE
  NOT VALID;

ALTER TABLE evidence
  VALIDATE CONSTRAINT fk_evidence_form_submission_company;
