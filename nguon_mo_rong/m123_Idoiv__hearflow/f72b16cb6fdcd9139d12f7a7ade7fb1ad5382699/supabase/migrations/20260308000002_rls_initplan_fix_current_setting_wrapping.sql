-- ============================================================================
-- Migration: Fix RLS InitPlan — wrap current_setting() directly in (select)
-- ============================================================================
-- The previous optimization (20250302000003) wrapped the entire expression:
--   (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
--
-- But the Supabase Database Linter expects current_setting() to be the direct
-- child of the (select ...) subquery. NULLIF wrapping current_setting inside
-- the select prevents the linter from recognising the InitPlan pattern.
--
-- Fix: move (select ...) to wrap current_setting() directly:
--   NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
--
-- Reference: https://supabase.com/docs/guides/database/postgres/row-level-security#call-functions-with-select
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. calls — "Company scoped access"
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON calls;

CREATE POLICY "Company scoped access"
  ON calls AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 2. crm_accounts — "Company scoped access"
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON crm_accounts;

CREATE POLICY "Company scoped access"
  ON crm_accounts AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 3. product_areas — "Company scoped access"
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON product_areas;

CREATE POLICY "Company scoped access"
  ON product_areas AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 4. evidence — "Company scoped access"
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON evidence;

CREATE POLICY "Company scoped access"
  ON evidence AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 5. insights — "Company scoped access"
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON insights;

CREATE POLICY "Company scoped access"
  ON insights AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 6. token_reservations — "Company scoped access"
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON token_reservations;

CREATE POLICY "Company scoped access"
  ON token_reservations AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 7. insight_dedup_log — "Company scoped access"
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON insight_dedup_log;

CREATE POLICY "Company scoped access"
  ON insight_dedup_log AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 8. google_sheets_sources — "Workers can access company google_sheets_sources"
-- ============================================================================

DROP POLICY IF EXISTS "Workers can access company google_sheets_sources" ON google_sheets_sources;

CREATE POLICY "Workers can access company google_sheets_sources"
  ON google_sheets_sources AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 9. sheet_submissions — "Workers can access company sheet_submissions"
-- ============================================================================

DROP POLICY IF EXISTS "Workers can access company sheet_submissions" ON sheet_submissions;

CREATE POLICY "Workers can access company sheet_submissions"
  ON sheet_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 10. tally_forms — "tally_forms_worker_access"
-- ============================================================================

DROP POLICY IF EXISTS "tally_forms_worker_access" ON tally_forms;

CREATE POLICY "tally_forms_worker_access"
  ON tally_forms AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 11. form_submissions — "form_submissions_worker_access"
-- ============================================================================

DROP POLICY IF EXISTS "form_submissions_worker_access" ON form_submissions;

CREATE POLICY "form_submissions_worker_access"
  ON form_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


-- ============================================================================
-- 12. processing_costs — "processing_costs_worker_isolation"
-- ============================================================================

DROP POLICY IF EXISTS "processing_costs_worker_isolation" ON processing_costs;

CREATE POLICY "processing_costs_worker_isolation"
  ON processing_costs FOR ALL
  TO service_role
  USING (
    company_id = NULLIF((select current_setting('app.worker_company_id', true)), '')::uuid
  );


COMMIT;
