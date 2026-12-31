-- =============================================================================
-- decrypt_integration_credentials: Auth-callable credential decryption
-- =============================================================================
-- Allows authenticated users to decrypt credentials for integrations owned by
-- their company, eliminating the need for service-role in web-app decryption
-- routes.
--
-- SECURITY:
--   1. Ownership verified via get_user_company_id() (derived from JWT, not user input)
--   2. SECURITY DEFINER — runs as function owner to access integrations table
--      and worker_audit_log without granting direct table access to authenticated role
--   3. Audit trail written to worker_audit_log for SOC2/GDPR compliance
--   4. Encryption key is a server-side env var, never exposed to client
--
-- ROLLBACK: DROP FUNCTION IF EXISTS decrypt_integration_credentials(UUID, TEXT);

CREATE OR REPLACE FUNCTION decrypt_integration_credentials(
  p_integration_id UUID,
  p_encryption_key TEXT
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_company_id UUID;
  v_credentials BYTEA;
  v_decrypted JSONB;
BEGIN
  -- Derive caller's company from JWT (not user-supplied) — prevents cross-tenant access
  v_company_id := public.get_user_company_id();

  IF v_company_id IS NULL THEN
    RAISE EXCEPTION 'Cannot determine caller company';
  END IF;

  IF p_encryption_key IS NULL OR p_encryption_key = '' THEN
    RAISE EXCEPTION 'Encryption key must not be null or empty';
  END IF;

  -- Only decrypt credentials for integrations owned by the caller's company
  SELECT credentials INTO v_credentials
  FROM integrations
  WHERE id = p_integration_id
    AND company_id = v_company_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Integration not found or not owned by caller';
  END IF;

  IF v_credentials IS NULL THEN
    RAISE EXCEPTION 'Integration has no encrypted credentials';
  END IF;

  -- Decrypt
  v_decrypted := extensions.pgp_sym_decrypt(
    v_credentials,
    p_encryption_key,
    'cipher-algo=aes256, compress-algo=0'
  )::JSONB;

  -- Audit log the access (same table as worker audit, for unified trail)
  INSERT INTO worker_audit_log (company_id, worker_id, operation, table_name, record_id, metadata)
  VALUES (
    v_company_id,
    'web-route',
    'decrypt',
    'integrations',
    p_integration_id,
    jsonb_build_object(
      'timestamp', now()::text,
      'caller', 'decrypt_integration_credentials',
      'auth_uid', COALESCE(auth.uid()::text, 'unknown')
    )
  );

  RETURN v_decrypted;
EXCEPTION
  WHEN OTHERS THEN
    RAISE EXCEPTION 'Failed to decrypt integration credentials: %', SQLERRM;
END;
$$;

-- Grant to authenticated (ownership verified internally via JWT)
GRANT EXECUTE ON FUNCTION decrypt_integration_credentials(UUID, TEXT) TO authenticated;
REVOKE ALL ON FUNCTION decrypt_integration_credentials(UUID, TEXT) FROM public, anon;

COMMENT ON FUNCTION decrypt_integration_credentials IS
  'Decrypts credentials for an integration owned by the caller''s company. '
  'Ownership verified via JWT company_id (get_user_company_id). '
  'Eliminates service-role dependency for web-app credential decryption routes.';
