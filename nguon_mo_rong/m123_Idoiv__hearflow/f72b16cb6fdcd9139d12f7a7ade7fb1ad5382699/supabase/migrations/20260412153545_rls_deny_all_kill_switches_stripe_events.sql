-- ============================================================================
-- Migration: Add explicit deny-all RLS policies for service-role-only tables
-- ============================================================================
-- Tables: ai_kill_switches, stripe_events
--
-- Both tables have RLS enabled + FORCE ROW LEVEL SECURITY but no policies,
-- triggering the Supabase linter warning "rls_enabled_no_policy". Both are
-- intentionally service-role-only (service_role bypasses RLS). This migration
-- adds explicit deny-all policies for anon/authenticated roles as
-- defense-in-depth, following the sync_locks pattern from
-- 20250101000004_integration_tables.sql.
--
-- Also grants service_role access to ai_kill_switches (was missing —
-- same root cause as 20260321000002_stripe_events_grant_service_role.sql).
--
-- ROLLBACK:
--   DROP POLICY IF EXISTS "ai_kill_switches_deny_all" ON ai_kill_switches;
--   DROP POLICY IF EXISTS "stripe_events_deny_all" ON stripe_events;
--   REVOKE SELECT, INSERT, UPDATE, DELETE ON TABLE ai_kill_switches FROM service_role;
-- ============================================================================

-- ============================================================================
-- 1. ai_kill_switches — grant service_role + deny-all policy
-- ============================================================================

-- Revoke from anon/authenticated (belt-and-suspenders)
REVOKE ALL ON public.ai_kill_switches FROM anon;
REVOKE ALL ON public.ai_kill_switches FROM authenticated;

-- Grant service_role access (workers do SELECT, UPSERT, DELETE via killSwitchDb.ts)
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE ai_kill_switches TO service_role;

-- Explicit deny-all policy for non-service roles
CREATE POLICY "ai_kill_switches_deny_all" ON ai_kill_switches
  FOR ALL
  TO authenticated, anon
  USING (false)
  WITH CHECK (false);

-- ============================================================================
-- 2. stripe_events — deny-all policy (GRANT already exists in 20260321000002)
-- ============================================================================

-- Revoke from anon/authenticated (belt-and-suspenders)
REVOKE ALL ON public.stripe_events FROM anon;
REVOKE ALL ON public.stripe_events FROM authenticated;

-- Explicit deny-all policy for non-service roles
CREATE POLICY "stripe_events_deny_all" ON stripe_events
  FOR ALL
  TO authenticated, anon
  USING (false)
  WITH CHECK (false);