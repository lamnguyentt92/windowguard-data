-- ============================================================================
-- Migration: Convert webhook_disconnect_integration from hard DELETE to soft-delete
-- ============================================================================
-- Problem: The Zoom deauth webhook hard-DELETEs integrations, destroying FK
-- relationships (calls, evidence, insights). Also, if a user reconnects before
-- the delayed deauth webhook arrives, the webhook deletes the freshly
-- reconnected integration (race condition).
--
-- Fix:
-- 1. Convert from DELETE to UPDATE (soft-delete), aligning with the user-
--    initiated disconnect behavior in the web API.
-- 2. Add a p_deauth_event_time parameter as a timestamp guard: only disconnect
--    integrations whose connected_at is BEFORE the deauth event was generated.
-- 3. Clean up sync_locks for the disconnected integration.
-- ============================================================================

-- Drop the old function signature first (required because we're changing return type)
DROP FUNCTION IF EXISTS webhook_disconnect_integration(TEXT, TEXT, TEXT);

-- Recreate with new parameter and soft-delete logic
CREATE OR REPLACE FUNCTION webhook_disconnect_integration(
  p_provider TEXT,
  p_external_user_id TEXT,
  p_webhook_secret TEXT DEFAULT NULL,
  p_deauth_event_time TIMESTAMPTZ DEFAULT NULL
) RETURNS TABLE (integration_id UUID, company_id UUID)
SECURITY DEFINER
SET search_path = public
LANGUAGE plpgsql
AS $$
DECLARE
  v_integration_id UUID;
  v_company_id UUID;
BEGIN
  -- SECURITY: Validate shared secret first (fail fast)
  IF NOT validate_webhook_secret(p_webhook_secret) THEN
    RAISE EXCEPTION 'Invalid or missing webhook secret';
  END IF;

  -- Validate provider is an allowed value
  IF p_provider IS NULL OR p_provider NOT IN ('zoom', 'fireflies') THEN
    RAISE EXCEPTION 'Invalid provider: %. Must be one of: zoom, fireflies', COALESCE(p_provider, 'NULL');
  END IF;

  -- Validate external_user_id is not null or empty
  IF p_external_user_id IS NULL OR p_external_user_id = '' THEN
    RAISE EXCEPTION 'external_user_id must not be null or empty';
  END IF;

  -- Soft-delete: deactivate instead of destroying data.
  -- Preserves historical signal data (calls, evidence, insights).
  -- On reconnect, the OAuth callback upserts the same row back to 'active'
  -- with fresh credentials, so all foreign-key relationships survive.
  --
  -- The p_deauth_event_time guard prevents a delayed deauth webhook from
  -- disconnecting a freshly reconnected integration. If the integration was
  -- reconnected AFTER the deauth event was generated, the UPDATE is a no-op.
  UPDATE integrations i
  SET
    status = 'inactive',
    credentials = NULL,
    error_message = NULL,
    health_status = 'unknown',
    consecutive_failures = 0,
    updated_at = NOW()
  WHERE i.provider = p_provider
    AND i.metadata->>'external_user_id' = p_external_user_id
    AND i.status != 'inactive'
    -- Timestamp guard: only disconnect if connected BEFORE the deauth event
    AND (
      p_deauth_event_time IS NULL
      OR (i.metadata->>'connected_at')::timestamptz < p_deauth_event_time
      OR i.metadata->>'connected_at' IS NULL
    )
  RETURNING i.id, i.company_id
  INTO v_integration_id, v_company_id;

  -- Clean up sync locks if we found and disconnected an integration
  IF v_integration_id IS NOT NULL THEN
    DELETE FROM sync_locks WHERE sync_locks.integration_id = v_integration_id;

    RETURN QUERY SELECT v_integration_id, v_company_id;
  END IF;

  -- No rows affected — either not found or guarded by timestamp
  RETURN;
END;
$$;

-- Grant execute to anon (webhook endpoints use anon client)
-- SECURITY NOTE: This RPC is callable by anon role, but requires a shared secret
-- that must match the app.webhook_shared_secret database setting.
-- The webhook handler also enforces HMAC-SHA256 signature verification.
GRANT EXECUTE ON FUNCTION webhook_disconnect_integration(TEXT, TEXT, TEXT, TIMESTAMPTZ) TO anon;

COMMENT ON FUNCTION webhook_disconnect_integration(TEXT, TEXT, TEXT, TIMESTAMPTZ) IS
  'SECURITY: Called by external webhook endpoints (Zoom deauth) with HMAC verification. '
  'Soft-deletes integration (status=inactive, credentials=NULL) instead of hard DELETE. '
  'p_deauth_event_time guards against race condition where reconnect happens before '
  'delayed deauth webhook arrives. Requires p_webhook_secret to match app.webhook_shared_secret. '
  'See docs/security/SECURITY.md for webhook security patterns.';
