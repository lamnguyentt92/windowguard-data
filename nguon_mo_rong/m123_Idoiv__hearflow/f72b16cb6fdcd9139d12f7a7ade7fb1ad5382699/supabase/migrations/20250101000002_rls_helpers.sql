-- ============================================================================
-- Migration: RLS Helper Functions
-- ============================================================================
-- IMPORTANT: This migration MUST run before RLS policies are created.
-- The company_id() function is used in all RLS policies for tenant isolation.
-- ============================================================================

-- Get current user's company_id from JWT claims
-- SECURITY: Checks root-level claims first (set by custom_access_token_hook)
-- Falls back to app_metadata for backwards compatibility
-- NOTE: user_metadata fallback intentionally REMOVED - it's user-editable and cannot be trusted
-- NOTE: Uses PL/pgSQL with dynamic SQL to avoid parse-time dependency on auth.jwt()
-- This allows the function to work in non-Supabase environments (e.g., CI with raw PostgreSQL)
CREATE OR REPLACE FUNCTION public.company_id()
RETURNS UUID AS $$
DECLARE
  v_result UUID;
BEGIN
  -- Check if auth.jwt() function exists (it won't in non-Supabase environments like CI)
  IF EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'auth' AND p.proname = 'jwt'
  ) THEN
    -- Use dynamic SQL to avoid parse-time dependency on auth.jwt()
    EXECUTE $dyn$
      SELECT COALESCE(
        -- Root-level claim (set by custom_access_token_hook)
        auth.jwt() ->> 'company_id',
        -- Fallback: app_metadata path (server-controlled)
        auth.jwt() -> 'app_metadata' ->> 'company_id'
        -- SECURITY FIX: user_metadata fallback REMOVED
        -- user_metadata is user-editable and cannot be trusted for tenant isolation
      )::UUID
    $dyn$ INTO v_result;
  END IF;
  
  RETURN v_result;
EXCEPTION
  WHEN OTHERS THEN
    -- Gracefully return NULL on any error (e.g., auth schema doesn't exist)
    RETURN NULL;
END;
$$ LANGUAGE plpgsql STABLE SET search_path = '';

COMMENT ON FUNCTION public.company_id IS
  'Returns company_id from JWT claims for RLS policies. Checks root-level and app_metadata paths only. '
  'SECURITY: user_metadata fallback removed - it is user-editable and cannot be trusted. '
  'Returns NULL gracefully in non-Supabase environments (CI) where auth.jwt() does not exist.';

-- ============================================================================
-- UPDATED_AT TRIGGER FUNCTION
-- ============================================================================
-- Standard trigger function for auto-updating updated_at columns.
-- Used by multiple tables for timestamp maintenance.
-- MUST be defined here (early in migration order) before any triggers use it.
-- ============================================================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_updated_at_column IS
  'Trigger function to auto-update updated_at column to current timestamp on row update.';
