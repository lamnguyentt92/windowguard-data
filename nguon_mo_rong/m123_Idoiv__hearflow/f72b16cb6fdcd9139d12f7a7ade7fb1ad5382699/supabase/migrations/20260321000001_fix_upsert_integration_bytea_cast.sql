-- Fix: cast p_encrypted_credentials from text to bytea in upsert_integration_within_limit.
-- The credentials column is BYTEA but the RPC parameter is text, causing
-- "column credentials is of type bytea but expression is of type text" errors.

CREATE OR REPLACE FUNCTION upsert_integration_within_limit(
  p_company_id uuid,
  p_provider text,
  p_max_integrations int,
  p_encrypted_credentials text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
  existing_row record;
  active_count int;
  result_row record;
BEGIN
  PERFORM 1 FROM companies WHERE id = p_company_id FOR UPDATE;

  SELECT id, status INTO existing_row FROM integrations
  WHERE company_id = p_company_id AND provider = p_provider;

  IF existing_row.id IS NOT NULL THEN
    IF existing_row.status = 'active' THEN
      RETURN jsonb_build_object('action', 'conflict', 'id', existing_row.id);
    END IF;

    UPDATE integrations SET
      credentials = p_encrypted_credentials::bytea,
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

  SELECT count(*) INTO active_count FROM integrations
  WHERE company_id = p_company_id AND status IN ('active', 'pending');

  IF active_count >= p_max_integrations THEN
    RETURN jsonb_build_object(
      'action', 'limit_exceeded',
      'current', active_count,
      'limit', p_max_integrations
    );
  END IF;

  INSERT INTO integrations (company_id, provider, credentials, status, backfill_status)
  VALUES (p_company_id, p_provider, p_encrypted_credentials::bytea, 'pending', 'pending')
  RETURNING id, company_id, provider, status, last_sync_at,
            last_health_check_at, error_message, metadata,
            backfill_status, created_at, updated_at
  INTO result_row;

  RETURN jsonb_build_object('action', 'created') || to_jsonb(result_row);
END;
$$;
