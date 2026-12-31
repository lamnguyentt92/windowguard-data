-- ============================================================================
-- Migration: Restore `authenticated` EXECUTE grant on
--            upsert_integration_within_limit (6-param signature)
-- ============================================================================
-- Migration 20260514000100 dropped the 4-param function and created the
-- 6-param version, granting EXECUTE only to service_role. All three real
-- callers go through the user-JWT `createServerClient()` (authenticated role):
--
--   * apps/web/core/integrations/handleOAuthCallback.ts
--   * apps/web/app/api/v1/integrations/route.ts
--   * apps/web/app/api/v1/integrations/zendesk/callback/route.ts
--
-- Without the `authenticated` grant, every first-connect OAuth + API-key
-- integration create fails with:
--   ERROR: permission denied for function upsert_integration_within_limit
--
-- Integration tests didn't catch this because tests/integration/mocks/auth.ts
-- proxies rpc() through `testSupabase`, which is a SERVICE_ROLE client — so
-- the RPC succeeds in tests regardless of which auth wrapper invoked it.
--
-- The prior 4-param signature (20260510164154_harden_recent_function_grants)
-- granted EXECUTE to both `authenticated` and `service_role` for the same
-- reason. Restoring that pattern for the 6-param signature.
--
-- Safety: function remains SECURITY INVOKER, so RLS on `integrations` and
-- `companies` continues to enforce tenant isolation under the authenticated
-- role. The grant exposes no new attack surface beyond what the 4-param
-- version already permitted before 20260514000100 rewrote the signature.
--
-- ROLLBACK:
--   REVOKE EXECUTE ON FUNCTION public.upsert_integration_within_limit(
--     uuid, text, int, text, jsonb, boolean
--   ) FROM authenticated;
-- ============================================================================

GRANT EXECUTE ON FUNCTION public.upsert_integration_within_limit(
  uuid, text, int, text, jsonb, boolean
) TO authenticated;
