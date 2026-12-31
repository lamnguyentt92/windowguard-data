-- ============================================================================
-- Migration: Fix dashboard_configurations RLS + remove redundant index
-- ============================================================================
-- Fixes:
--   1. RLS policies only checked user_id but not company_id, allowing cross-
--      tenant access for users who belong to multiple companies.
--   2. Explicit index idx_dashboard_config_user_company is redundant — the
--      UNIQUE constraint already creates an implicit unique index.
-- ============================================================================

-- Drop redundant index (UNIQUE constraint uq_dashboard_config_user_company
-- already creates an implicit btree index on (user_id, company_id))
DROP INDEX IF EXISTS idx_dashboard_config_user_company;

-- Drop existing insufficiently-scoped policies
DROP POLICY IF EXISTS dashboard_configurations_select ON public.dashboard_configurations;
DROP POLICY IF EXISTS dashboard_configurations_insert ON public.dashboard_configurations;
DROP POLICY IF EXISTS dashboard_configurations_update ON public.dashboard_configurations;
DROP POLICY IF EXISTS dashboard_configurations_delete ON public.dashboard_configurations;

-- Recreate with company_id tenant isolation via public.company_id() helper —
-- matches the standard pattern used in 20250101000008_rls_policies.sql
CREATE POLICY dashboard_configurations_select ON public.dashboard_configurations
  FOR SELECT TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
        AND u.company_id = dashboard_configurations.company_id
    )
  );

CREATE POLICY dashboard_configurations_insert ON public.dashboard_configurations
  FOR INSERT TO authenticated
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
        AND u.company_id = dashboard_configurations.company_id
    )
  );

CREATE POLICY dashboard_configurations_update ON public.dashboard_configurations
  FOR UPDATE TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
        AND u.company_id = dashboard_configurations.company_id
    )
  )
  WITH CHECK (
    company_id = (SELECT public.company_id())
    AND user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
        AND u.company_id = dashboard_configurations.company_id
    )
  );

CREATE POLICY dashboard_configurations_delete ON public.dashboard_configurations
  FOR DELETE TO authenticated
  USING (
    company_id = (SELECT public.company_id())
    AND user_id IN (
      SELECT u.id FROM public.users u
      WHERE u.auth_id = (SELECT auth.uid())
        AND u.company_id = dashboard_configurations.company_id
    )
  );
