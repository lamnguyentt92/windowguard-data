-- ============================================================================
-- Migration: Row-Level Security Policies
-- ============================================================================
-- DEPENDENCY: Requires company_id() function from 20250101000002_rls_helpers.sql
-- All policies use company_id() to enforce multi-tenant isolation.
-- This file MUST run after rls_helpers.sql in migration order.
-- ============================================================================

-- ============================================================================
-- Enable RLS on all tenant-scoped tables
-- ============================================================================

ALTER TABLE companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE company_contexts ENABLE ROW LEVEL SECURITY;
ALTER TABLE integrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE calls ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE evidence ENABLE ROW LEVEL SECURITY;
ALTER TABLE insights ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_areas ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- Enable Realtime
-- ============================================================================

ALTER PUBLICATION supabase_realtime ADD TABLE 
  companies, 
  integrations, 
  calls, 
  evidence, 
  insights, 
  product_areas;

-- ============================================================================
-- RLS Policies for COMPANIES table
-- ============================================================================

CREATE POLICY "Users can view company"
  ON companies FOR SELECT
  TO authenticated
  USING (
    id = (SELECT public.company_id()) 
    OR 
    id IN (SELECT company_id FROM users WHERE auth_id = (SELECT auth.uid()))
  );

CREATE POLICY "Owners can update own company"
  ON companies FOR UPDATE
  TO authenticated
  USING (
    id = (SELECT public.company_id())
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );

-- ============================================================================
-- RLS Policies for USERS table
-- ============================================================================

CREATE POLICY "Users can view profiles"
  ON users FOR SELECT
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    OR 
    auth_id = (SELECT auth.uid())
  );

CREATE POLICY "Users can update own profile"
  ON users FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = auth_id)
  WITH CHECK (
    (SELECT auth.uid()) = auth_id
    AND company_id = (SELECT public.company_id())
  );

CREATE POLICY "Owners can insert users"
  ON users FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );

-- ============================================================================
-- RLS Policies for COMPANY_CONTEXTS table
-- ============================================================================

CREATE POLICY "Company members can view contexts"
  ON company_contexts FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "Owners can create contexts"
  ON company_contexts FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );

CREATE POLICY "Owners can update contexts"
  ON company_contexts FOR UPDATE
  TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND (auth.jwt() ->> 'user_role') = 'owner'
  )
  WITH CHECK (
    company_id = (SELECT public.company_id())
  );

-- ============================================================================
-- RLS Policies for INTEGRATIONS table
-- ============================================================================

CREATE POLICY "Company members can view integrations"
  ON integrations FOR SELECT
  TO authenticated
  USING (company_id = public.company_id());

CREATE POLICY "Owners can insert integrations"
  ON integrations FOR INSERT
  TO authenticated
  WITH CHECK (
    company_id = public.company_id()
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );

CREATE POLICY "Owners can update integrations"
  ON integrations FOR UPDATE
  TO authenticated
  USING (
    company_id = public.company_id()
    AND (auth.jwt() ->> 'user_role') = 'owner'
  )
  WITH CHECK (
    company_id = public.company_id()
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );

CREATE POLICY "Owners can delete integrations"
  ON integrations FOR DELETE
  TO authenticated
  USING (
    company_id = public.company_id()
    AND (auth.jwt() ->> 'user_role') = 'owner'
  );

-- ============================================================================
-- RLS Policies for CALLS table
-- ============================================================================

-- Access policy for worker context
CREATE POLICY "Company scoped access"
  ON calls AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

CREATE POLICY "Company scoped read"
  ON calls FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped insert"
  ON calls FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped update"
  ON calls FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped delete"
  ON calls FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- ============================================================================
-- RLS Policies for CRM_ACCOUNTS table
-- ============================================================================

-- Access policy for worker context
CREATE POLICY "Company scoped access"
  ON crm_accounts AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

CREATE POLICY "Company scoped read"
  ON crm_accounts FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped insert"
  ON crm_accounts FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped update"
  ON crm_accounts FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped delete"
  ON crm_accounts FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- ============================================================================
-- RLS Policies for EVIDENCE table
-- ============================================================================

-- Access policy for worker context
CREATE POLICY "Company scoped access"
  ON evidence AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

CREATE POLICY "Company scoped read"
  ON evidence FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped insert"
  ON evidence FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped update"
  ON evidence FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped delete"
  ON evidence FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- ============================================================================
-- RLS Policies for INSIGHTS table
-- ============================================================================

-- Access policy for worker context
CREATE POLICY "Company scoped access"
  ON insights AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

CREATE POLICY "Company scoped read"
  ON insights FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped insert"
  ON insights FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped update"
  ON insights FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped delete"
  ON insights FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- ============================================================================
-- RLS Policies for PRODUCT_AREAS table
-- ============================================================================

-- Access policy for worker context
CREATE POLICY "Company scoped access"
  ON product_areas AS PERMISSIVE FOR ALL
  TO service_role
  USING (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  )
  WITH CHECK (
    company_id = NULLIF(current_setting('app.worker_company_id', true), '')::uuid
  );

CREATE POLICY "Company scoped read"
  ON product_areas FOR SELECT
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped insert"
  ON product_areas FOR INSERT
  TO authenticated
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped update"
  ON product_areas FOR UPDATE
  TO authenticated
  USING (company_id = (SELECT public.company_id()))
  WITH CHECK (company_id = (SELECT public.company_id()));

CREATE POLICY "Company scoped delete"
  ON product_areas FOR DELETE
  TO authenticated
  USING (company_id = (SELECT public.company_id()));

-- ============================================================================
-- RLS Policies for EMBEDDING_BACKFILL_PROGRESS table
-- ============================================================================

ALTER TABLE embedding_backfill_progress ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Workers can manage backfill progress"
  ON embedding_backfill_progress
  FOR ALL
  USING (
    company_id = COALESCE(
      current_setting('app.worker_company_id', true)::uuid,
      public.company_id()
    )
  )
  WITH CHECK (
    company_id = COALESCE(
      current_setting('app.worker_company_id', true)::uuid,
      public.company_id()
    )
  );

-- ============================================================================
-- FORCE RLS on critical tables (defense-in-depth)
-- ============================================================================

ALTER TABLE calls FORCE ROW LEVEL SECURITY;
ALTER TABLE evidence FORCE ROW LEVEL SECURITY;
ALTER TABLE insights FORCE ROW LEVEL SECURITY;
ALTER TABLE crm_accounts FORCE ROW LEVEL SECURITY;
ALTER TABLE product_areas FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- TABLE-LEVEL GRANTS for authenticated role
-- ============================================================================
-- CRITICAL: Supabase requires explicit table-level grants when RLS is enabled.
-- Without these grants, queries fail with "permission denied for table X" even if
-- RLS policies would allow the operation.
--
-- RLS policies (above) control row-level access.
-- These grants control table-level access.
-- ============================================================================

-- First, revoke all default grants from anon (anon should have NO access to app tables)
REVOKE ALL ON public.companies FROM anon;
REVOKE ALL ON public.users FROM anon;
REVOKE ALL ON public.company_contexts FROM anon;
REVOKE ALL ON public.integrations FROM anon;
REVOKE ALL ON public.calls FROM anon;
REVOKE ALL ON public.crm_accounts FROM anon;
REVOKE ALL ON public.evidence FROM anon;
REVOKE ALL ON public.insights FROM anon;
REVOKE ALL ON public.product_areas FROM anon;
REVOKE ALL ON public.embedding_backfill_progress FROM anon;

-- Revoke unwanted privileges from authenticated (only grant what's needed)
-- These revokes ensure only explicitly granted permissions apply
REVOKE DELETE, INSERT, REFERENCES, TRIGGER, TRUNCATE ON public.companies FROM authenticated;
REVOKE DELETE, REFERENCES, TRIGGER, TRUNCATE ON public.users FROM authenticated;
REVOKE DELETE, REFERENCES, TRIGGER, TRUNCATE ON public.company_contexts FROM authenticated;
REVOKE REFERENCES, TRIGGER, TRUNCATE ON public.integrations FROM authenticated;
REVOKE REFERENCES, TRIGGER, TRUNCATE ON public.calls FROM authenticated;
REVOKE REFERENCES, TRIGGER, TRUNCATE ON public.crm_accounts FROM authenticated;
REVOKE REFERENCES, TRIGGER, TRUNCATE ON public.evidence FROM authenticated;
REVOKE REFERENCES, TRIGGER, TRUNCATE ON public.insights FROM authenticated;
REVOKE REFERENCES, TRIGGER, TRUNCATE ON public.product_areas FROM authenticated;
REVOKE ALL ON public.embedding_backfill_progress FROM authenticated;
REVOKE REFERENCES, TRIGGER, TRUNCATE ON public.google_sheets_sources FROM authenticated;
REVOKE REFERENCES, TRIGGER, TRUNCATE ON public.sheet_submissions FROM authenticated;

-- Companies: SELECT + UPDATE (INSERT via SECURITY DEFINER RPCs only)
GRANT SELECT, UPDATE ON public.companies TO authenticated;

-- Users: SELECT + UPDATE + INSERT (owners can invite)
GRANT SELECT, UPDATE, INSERT ON public.users TO authenticated;

-- Company Contexts: SELECT + INSERT + UPDATE (versioned, no delete)
GRANT SELECT, INSERT, UPDATE ON public.company_contexts TO authenticated;

-- Integrations: Full CRUD
GRANT SELECT, INSERT, UPDATE, DELETE ON public.integrations TO authenticated;

-- Calls: Full CRUD
GRANT SELECT, INSERT, UPDATE, DELETE ON public.calls TO authenticated;

-- CRM Accounts: Full CRUD
GRANT SELECT, INSERT, UPDATE, DELETE ON public.crm_accounts TO authenticated;

-- Evidence: Full CRUD
GRANT SELECT, INSERT, UPDATE, DELETE ON public.evidence TO authenticated;

-- Insights: Full CRUD
GRANT SELECT, INSERT, UPDATE, DELETE ON public.insights TO authenticated;

-- Product Areas: Full CRUD
GRANT SELECT, INSERT, UPDATE, DELETE ON public.product_areas TO authenticated;

-- ============================================================================
-- TABLE-LEVEL GRANTS for service_role (workers)
-- ============================================================================
-- CRITICAL: service_role bypasses RLS but still needs table-level grants.
-- Without these grants, workers fail with "permission denied for table X".
-- ============================================================================

GRANT ALL ON public.companies TO service_role;
GRANT ALL ON public.users TO service_role;
GRANT ALL ON public.company_contexts TO service_role;
GRANT ALL ON public.integrations TO service_role;
GRANT ALL ON public.calls TO service_role;
GRANT ALL ON public.crm_accounts TO service_role;
GRANT ALL ON public.evidence TO service_role;
GRANT ALL ON public.insights TO service_role;
GRANT ALL ON public.product_areas TO service_role;
GRANT ALL ON public.embedding_backfill_progress TO service_role;
-- NOTE: worker_audit_log grant moved to 20250101000010_worker_audit.sql (where table is created)

-- Also grant usage on sequences
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO service_role;
