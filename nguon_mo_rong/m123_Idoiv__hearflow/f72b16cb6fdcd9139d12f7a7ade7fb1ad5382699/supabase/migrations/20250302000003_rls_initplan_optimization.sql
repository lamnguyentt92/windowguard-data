-- ============================================================================
-- Migration: RLS InitPlan Optimization
-- ============================================================================
-- Fixes auth_rls_initplan warnings from Supabase Database Linter.
--
-- Problem: Bare calls to auth.<function>() and current_setting() in RLS
-- policies cause PostgreSQL to re-evaluate them for every row (no InitPlan
-- caching). Wrapping in (select ...) makes the planner evaluate once and
-- reuse the result as a scalar subquery.
--
-- Also fixes multiple_permissive_policies on worker_audit_log by ensuring
-- the service-role policy uses TO service_role (not PUBLIC).
--
-- Reference: https://supabase.com/docs/guides/database/postgres/row-level-security#call-functions-with-select
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. worker_audit_log — Fix both initplan + multiple permissive policies
-- ============================================================================

-- Drop all existing variants (covers both pre- and post-production_readiness_audit states)
DROP POLICY IF EXISTS "Service role can manage audit logs" ON worker_audit_log;
DROP POLICY IF EXISTS "Service role with context can manage audit logs" ON worker_audit_log;
DROP POLICY IF EXISTS "Company admins can view audit logs" ON worker_audit_log;

-- Recreate: service_role policy with (select ...) wrapping, scoped TO service_role
CREATE POLICY "Service role with context can manage audit logs"
  ON worker_audit_log FOR ALL
  TO service_role
  USING (
    (select current_setting('app.worker_company_id', true)) IS NULL
    OR (select current_setting('app.worker_company_id', true)) = ''
    OR company_id = (select current_setting('app.worker_company_id', true))::UUID
  )
  WITH CHECK (
    (select current_setting('app.worker_company_id', true)) IS NULL
    OR (select current_setting('app.worker_company_id', true)) = ''
    OR company_id = (select current_setting('app.worker_company_id', true))::UUID
  );

-- Recreate: authenticated SELECT policy with (select ...) wrapping
CREATE POLICY "Company admins can view audit logs"
  ON worker_audit_log FOR SELECT
  TO authenticated
  USING (
    company_id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') IN ('admin', 'owner')
  );


-- ============================================================================
-- 2. calls — Company scoped access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON calls;

CREATE POLICY "Company scoped access"
  ON calls AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 3. crm_accounts — Company scoped access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON crm_accounts;

CREATE POLICY "Company scoped access"
  ON crm_accounts AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 4. evidence — Company scoped access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON evidence;

CREATE POLICY "Company scoped access"
  ON evidence AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 5. insight_dedup_log — Company scoped access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON insight_dedup_log;

CREATE POLICY "Company scoped access"
  ON insight_dedup_log AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 6. insights — Company scoped access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON insights;

CREATE POLICY "Company scoped access"
  ON insights AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 7. product_areas — Company scoped access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON product_areas;

CREATE POLICY "Company scoped access"
  ON product_areas AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 8. token_reservations — Company scoped access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Company scoped access" ON token_reservations;

CREATE POLICY "Company scoped access"
  ON token_reservations AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 9. google_sheets_sources — Workers can access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Workers can access company google_sheets_sources" ON google_sheets_sources;

CREATE POLICY "Workers can access company google_sheets_sources"
  ON google_sheets_sources AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 10. sheet_submissions — Workers can access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "Workers can access company sheet_submissions" ON sheet_submissions;

CREATE POLICY "Workers can access company sheet_submissions"
  ON sheet_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 11. form_submissions — Worker access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "form_submissions_worker_access" ON form_submissions;

CREATE POLICY "form_submissions_worker_access"
  ON form_submissions AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 12. tally_forms — Worker access (service_role)
-- ============================================================================

DROP POLICY IF EXISTS "tally_forms_worker_access" ON tally_forms;

CREATE POLICY "tally_forms_worker_access"
  ON tally_forms AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  )
  WITH CHECK (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 13. processing_costs — Worker isolation (service_role, USING only)
-- ============================================================================

DROP POLICY IF EXISTS "processing_costs_worker_isolation" ON processing_costs;

CREATE POLICY "processing_costs_worker_isolation"
  ON processing_costs FOR ALL
  TO service_role
  USING (
    company_id = (select NULLIF(current_setting('app.worker_company_id', true), '')::uuid)
  );


-- ============================================================================
-- 14. embedding_backfill_progress — Workers can manage (all roles)
-- ============================================================================

DROP POLICY IF EXISTS "Workers can manage backfill progress" ON embedding_backfill_progress;

CREATE POLICY "Workers can manage backfill progress"
  ON embedding_backfill_progress
  FOR ALL
  USING (
    company_id = COALESCE(
      (select current_setting('app.worker_company_id', true))::uuid,
      (select public.company_id())
    )
  )
  WITH CHECK (
    company_id = COALESCE(
      (select current_setting('app.worker_company_id', true))::uuid,
      (select public.company_id())
    )
  );


-- ============================================================================
-- 15. integrations — Owners can delete (authenticated)
-- ============================================================================

DROP POLICY IF EXISTS "Owners can delete integrations" ON integrations;

CREATE POLICY "Owners can delete integrations"
  ON integrations FOR DELETE
  TO authenticated
  USING (
    company_id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') = 'owner'
  );


-- ============================================================================
-- 16. integrations — Owners can insert (authenticated)
-- ============================================================================

DROP POLICY IF EXISTS "Owners can insert integrations" ON integrations;

CREATE POLICY "Owners can insert integrations"
  ON integrations FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') = 'owner'
  );


-- ============================================================================
-- 17. integrations — Owners can update (authenticated)
-- ============================================================================

DROP POLICY IF EXISTS "Owners can update integrations" ON integrations;

CREATE POLICY "Owners can update integrations"
  ON integrations FOR UPDATE
  TO authenticated
  USING (
    company_id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') = 'owner'
  )
  WITH CHECK (
    company_id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') = 'owner'
  );


-- ============================================================================
-- 18. company_contexts — Owners can create (authenticated)
-- ============================================================================

DROP POLICY IF EXISTS "Owners can create contexts" ON company_contexts;

CREATE POLICY "Owners can create contexts"
  ON company_contexts FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') = 'owner'
  );


-- ============================================================================
-- 19. company_contexts — Owners can update (authenticated)
-- ============================================================================

DROP POLICY IF EXISTS "Owners can update contexts" ON company_contexts;

CREATE POLICY "Owners can update contexts"
  ON company_contexts FOR UPDATE
  TO authenticated
  USING (
    company_id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') = 'owner'
  )
  WITH CHECK (
    company_id = (select public.company_id())
  );


-- ============================================================================
-- 20. users — Owners can insert (authenticated)
-- ============================================================================

DROP POLICY IF EXISTS "Owners can insert users" ON users;

CREATE POLICY "Owners can insert users"
  ON users FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') = 'owner'
  );


-- ============================================================================
-- 21. companies — Owners can update own company (authenticated)
-- ============================================================================

DROP POLICY IF EXISTS "Owners can update own company" ON companies;

CREATE POLICY "Owners can update own company"
  ON companies FOR UPDATE
  TO authenticated
  USING (
    id = (select public.company_id())
    AND ((select auth.jwt()) ->> 'user_role') = 'owner'
  );

COMMIT;
