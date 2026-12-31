-- Fix: cast prefix (VARCHAR) to TEXT in insert_api_key_if_under_limit return query
-- The RETURNS TABLE declares prefix as TEXT but the column is VARCHAR(24).
-- PostgreSQL needs an explicit cast in some contexts.

CREATE OR REPLACE FUNCTION public.insert_api_key_if_under_limit(
  p_company_id    UUID,
  p_user_id       UUID,
  p_name          TEXT,
  p_prefix        TEXT,
  p_key_hash      TEXT,
  p_scopes        TEXT[],
  p_expires_at    TIMESTAMPTZ DEFAULT NULL,
  p_max_keys      INT DEFAULT 25
)
RETURNS TABLE(
  id                    UUID,
  name                  TEXT,
  prefix                TEXT,
  scopes                TEXT[],
  rate_limit_per_minute INTEGER,
  created_at            TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_count INT;
  v_new_id UUID;
BEGIN
  -- Lock the company row to serialize concurrent key creation
  PERFORM 1 FROM companies WHERE companies.id = p_company_id FOR UPDATE;

  -- Count active keys under the lock
  SELECT count(*)::INT INTO v_count
  FROM api_keys ak
  WHERE ak.company_id = p_company_id
    AND ak.is_active = true;

  IF v_count >= p_max_keys THEN
    RAISE EXCEPTION 'MAX_API_KEYS_EXCEEDED'
      USING ERRCODE = 'P0001',
            HINT = format('Company %s has %s active keys (limit %s)', p_company_id, v_count, p_max_keys);
  END IF;

  INSERT INTO api_keys (company_id, user_id, name, prefix, key_hash, scopes, expires_at)
  VALUES (p_company_id, p_user_id, p_name, p_prefix, p_key_hash, p_scopes, p_expires_at)
  RETURNING api_keys.id INTO v_new_id;

  RETURN QUERY
  SELECT ak.id, ak.name, ak.prefix::TEXT, ak.scopes, ak.rate_limit_per_minute, ak.created_at
  FROM api_keys ak
  WHERE ak.id = v_new_id;
END;
$$;
