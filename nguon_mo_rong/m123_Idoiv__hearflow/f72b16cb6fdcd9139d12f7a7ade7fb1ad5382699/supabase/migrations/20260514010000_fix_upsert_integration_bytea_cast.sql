-- ============================================================================
-- Migration: Restore bytea cast in upsert_integration_within_limit
-- ============================================================================
-- The OAuth atomic-finalize migration (20260514000100) reset the function
-- body and dropped the `p_encrypted_credentials::bytea` cast that prior
-- versions (20260321, 20260329, 20260508) carried.
--
-- The `integrations.credentials` column is BYTEA, so passing the text
-- parameter directly raised:
--   ERROR: column "credentials" is of type bytea but expression is of type text
--
-- This caused POST /api/v1/integrations to return 500 (caught by the
-- "creates integration successfully for admin user" integration test).
--
-- Re-add the explicit ::bytea cast on both the UPDATE and INSERT paths.
-- Function signature, grants, and search_path are preserved.
--
-- ROLLBACK: re-apply 20260514000100_oauth_integration_atomic_finalize.sql.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.upsert_integration_within_limit(
  p_company_id uuid,
  p_provider text,
  p_max_integrations int,
  p_encrypted_credentials text,
  p_metadata jsonb DEFAULT NULL,
  p_finalize_active boolean DEFAULT false
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  existing_row record;
  active_count int;
  result_row record;
  v_status text := CASE WHEN p_finalize_active THEN 'active' ELSE 'pending' END;
BEGIN
  -- Lock company row to serialize concurrent integration creates
  PERFORM 1 FROM companies WHERE id = p_company_id FOR UPDATE;

  -- Check for existing integration for this provider
  SELECT id, status INTO existing_row FROM integrations
  WHERE company_id = p_company_id AND provider = p_provider;

  IF existing_row.id IS NOT NULL THEN
    IF existing_row.status = 'active' THEN
      -- Already active — caller should return 409
      RETURN jsonb_build_object('action', 'conflict', 'id', existing_row.id);
    END IF;

    -- Reconnection: update existing row (no limit check needed for reconnects).
    -- credentials column is BYTEA; cast text→bytea explicitly.
    UPDATE integrations SET
      credentials = p_encrypted_credentials::bytea,
      status = v_status,
      backfill_status = 'pending',
      error_message = NULL,
      last_sync_at = NULL,
      metadata = COALESCE(p_metadata, metadata),
      updated_at = now()
    WHERE id = existing_row.id
    RETURNING id, company_id, provider, status, last_sync_at,
              last_health_check_at, error_message, metadata,
              backfill_status, created_at, updated_at
    INTO result_row;

    RETURN jsonb_build_object('action', 'updated') || to_jsonb(result_row);
  END IF;

  -- New integration: count active ones under the lock
  SELECT count(*) INTO active_count FROM integrations
  WHERE company_id = p_company_id AND status IN ('active', 'pending');

  IF p_max_integrations IS NOT NULL AND active_count >= p_max_integrations THEN
    RETURN jsonb_build_object(
      'action', 'limit_exceeded',
      'current', active_count,
      'limit', p_max_integrations
    );
  END IF;

  -- Insert new integration. credentials column is BYTEA; cast text→bytea explicitly.
  INSERT INTO integrations (
    company_id, provider, credentials, status, backfill_status, metadata
  )
  VALUES (
    p_company_id, p_provider, p_encrypted_credentials::bytea, v_status, 'pending',
    COALESCE(p_metadata, '{}'::jsonb)
  )
  RETURNING id, company_id, provider, status, last_sync_at,
            last_health_check_at, error_message, metadata,
            backfill_status, created_at, updated_at
  INTO result_row;

  RETURN jsonb_build_object('action', 'created') || to_jsonb(result_row);
END;
$$;

COMMENT ON FUNCTION public.upsert_integration_within_limit IS
  'Atomically check integration limit and upsert. Prevents TOCTOU race between '
  'count and insert. When p_finalize_active=true, sets status=active and metadata '
  'in a single statement so OAuth callbacks do not leave a half-finalized window. '
  'credentials text→bytea cast restored 2026-05-14.';

-- Grants are unchanged from 20260514000100; restate for clarity.
REVOKE EXECUTE ON FUNCTION public.upsert_integration_within_limit(
  uuid, text, int, text, jsonb, boolean
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.upsert_integration_within_limit(
  uuid, text, int, text, jsonb, boolean
) TO service_role;
