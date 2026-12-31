-- ============================================================================
-- Fix: Re-apply EXECUTE grant for insert_api_key_if_under_limit
-- ============================================================================
-- The service_role EXECUTE grant on this function was lost in production,
-- causing "permission denied for function insert_api_key_if_under_limit"
-- (PostgreSQL error 42501) when creating API keys.
--
-- Grant history:
--   20260311000001 — GRANT EXECUTE TO service_role, authenticated
--   20260312000001 — CREATE OR REPLACE (prefix cast fix) without re-granting
--   20260313000001 — REVOKE EXECUTE FROM authenticated (intentional hardening)
--
-- This migration defensively re-applies the correct grant state:
--   service_role  → EXECUTE (required: API route uses createServiceClient)
--   authenticated → no EXECUTE (intentional: function accepts caller-supplied
--                   company_id/user_id without validating auth.uid())
--   PUBLIC        → no EXECUTE
--
-- Idempotent: safe to run even if grants are already correct.
--
-- Note: Supabase's ALTER DEFAULT PRIVILEGES auto-grants EXECUTE to anon,
-- authenticated, and service_role on new functions. REVOKE FROM PUBLIC alone
-- does not remove these explicit grants — we must revoke from each role.
-- ============================================================================

REVOKE ALL ON FUNCTION public.insert_api_key_if_under_limit(UUID, UUID, TEXT, TEXT, TEXT, TEXT[], TIMESTAMPTZ, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.insert_api_key_if_under_limit(UUID, UUID, TEXT, TEXT, TEXT, TEXT[], TIMESTAMPTZ, INT) FROM anon;
REVOKE ALL ON FUNCTION public.insert_api_key_if_under_limit(UUID, UUID, TEXT, TEXT, TEXT, TEXT[], TIMESTAMPTZ, INT) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.insert_api_key_if_under_limit(UUID, UUID, TEXT, TEXT, TEXT, TEXT[], TIMESTAMPTZ, INT) TO service_role;
