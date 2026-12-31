-- ============================================================================
-- Migration: Atomic OAuth integration finalization (H6 concurrency fix)
-- ============================================================================
-- Extends `upsert_integration_within_limit` to accept metadata and an optional
-- `p_finalize_active` flag so OAuth callbacks finalize the integration in a
-- single statement instead of insert-then-update.
--
-- Old behavior: RPC inserts/updates with status='pending'; caller does a
-- second UPDATE to flip to status='active' with metadata. Between the two
-- statements, a sync worker could read the row and skip backfill init, and a
-- double-click on Connect could race the metadata UPDATE.
--
-- New behavior: when `p_finalize_active=true`, the same statement writes the
-- final `status='active'` AND metadata, eliminating the half-finalized window.
--
-- Backward compatibility: all parameters added are optional with defaults
-- matching prior behavior. Existing callers (manual API-key integrations,
-- Zendesk callback if it doesn't pass metadata) continue to work unchanged.
--
-- The function is DROPped first because adding parameters changes the
-- signature; PostgREST resolves overloads by argument count, so leaving the
-- old signature in place would risk ambiguity.
-- ============================================================================

DROP FUNCTION IF EXISTS public.upsert_integration_within_limit(uuid, text, integer, text);

CREATE OR REPLACE FUNCTION public.upsert_integration_within_limit(
  p_company_id uuid,
  p_provider text,
  p_max_integrations int,
  p_encrypted_credentials text,
  p_metadata jsonb DEFAULT NULL,
  p_finalize_active boolean DEFAULT false
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER  -- Runs with caller's privileges; RLS applies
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
    -- When p_finalize_active=true we set status='active' directly and write
    -- metadata atomically — eliminates the OAuth two-step finalize race.
    UPDATE integrations SET
      credentials = p_encrypted_credentials,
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

  IF active_count >= p_max_integrations THEN
    RETURN jsonb_build_object(
      'action', 'limit_exceeded',
      'current', active_count,
      'limit', p_max_integrations
    );
  END IF;

  -- Insert new integration. When p_finalize_active=true the row lands as
  -- status='active' with metadata in a single statement — no follow-up UPDATE.
  INSERT INTO integrations (
    company_id, provider, credentials, status, backfill_status, metadata
  )
  VALUES (
    p_company_id, p_provider, p_encrypted_credentials, v_status, 'pending',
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
  'in a single statement so OAuth callbacks do not leave a half-finalized window.';

-- ── Grants ─────────────────────────────────────────────────────────────
REVOKE EXECUTE ON FUNCTION public.upsert_integration_within_limit(
  uuid, text, int, text, jsonb, boolean
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.upsert_integration_within_limit(
  uuid, text, int, text, jsonb, boolean
) TO service_role;
