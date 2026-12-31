-- Atomic integration upsert with limit enforcement.
-- Serializes concurrent integration creates per company using SELECT FOR UPDATE
-- to prevent TOCTOU races between counting active integrations and inserting.

CREATE OR REPLACE FUNCTION upsert_integration_within_limit(
  p_company_id uuid,
  p_provider text,
  p_max_integrations int,
  p_encrypted_credentials text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER  -- Runs with caller's privileges; RLS applies
AS $$
DECLARE
  existing_row record;
  active_count int;
  result_row record;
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

    -- Reconnection: update existing row (no limit check needed for reconnects)
    UPDATE integrations SET
      credentials = p_encrypted_credentials,
      status = 'pending',
      backfill_status = 'pending',
      error_message = NULL,
      last_sync_at = NULL,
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

  -- Insert new integration
  INSERT INTO integrations (company_id, provider, credentials, status, backfill_status)
  VALUES (p_company_id, p_provider, p_encrypted_credentials, 'pending', 'pending')
  RETURNING id, company_id, provider, status, last_sync_at,
            last_health_check_at, error_message, metadata,
            backfill_status, created_at, updated_at
  INTO result_row;

  RETURN jsonb_build_object('action', 'created') || to_jsonb(result_row);
END;
$$;

COMMENT ON FUNCTION upsert_integration_within_limit IS
  'Atomically check integration limit and upsert. Prevents TOCTOU race between count and insert.';
