-- Allow unlimited integration tiers to pass NULL into the atomic integration
-- upsert RPC instead of relying on an arbitrary high sentinel value.
--
-- ROLLBACK: Recreate public.upsert_integration_within_limit with the previous
-- predicate `active_count >= p_max_integrations`.

CREATE OR REPLACE FUNCTION public.upsert_integration_within_limit(
  p_company_id uuid,
  p_provider text,
  p_max_integrations int,
  p_encrypted_credentials text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  existing_row record;
  active_count int;
  result_row record;
BEGIN
  PERFORM 1 FROM public.companies WHERE id = p_company_id FOR UPDATE;

  SELECT id, status INTO existing_row FROM public.integrations
  WHERE company_id = p_company_id AND provider = p_provider;

  IF existing_row.id IS NOT NULL THEN
    IF existing_row.status = 'active' THEN
      RETURN jsonb_build_object('action', 'conflict', 'id', existing_row.id);
    END IF;

    UPDATE public.integrations SET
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

  SELECT count(*) INTO active_count FROM public.integrations
  WHERE company_id = p_company_id AND status IN ('active', 'pending');

  IF p_max_integrations IS NOT NULL AND active_count >= p_max_integrations THEN
    RETURN jsonb_build_object(
      'action', 'limit_exceeded',
      'current', active_count,
      'limit', p_max_integrations
    );
  END IF;

  INSERT INTO public.integrations (company_id, provider, credentials, status, backfill_status)
  VALUES (p_company_id, p_provider, p_encrypted_credentials::bytea, 'pending', 'pending')
  RETURNING id, company_id, provider, status, last_sync_at,
            last_health_check_at, error_message, metadata,
            backfill_status, created_at, updated_at
  INTO result_row;

  RETURN jsonb_build_object('action', 'created') || to_jsonb(result_row);
END;
$$;

COMMENT ON FUNCTION public.upsert_integration_within_limit(uuid, text, int, text) IS
  'Atomically upserts an integration while enforcing tier limits. p_max_integrations NULL means unlimited.';
