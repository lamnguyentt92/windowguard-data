-- ============================================================================
-- Migration: Database Functions and RPCs
-- ============================================================================
-- Includes all RPCs, triggers, and helper functions.
-- ============================================================================

-- ============================================================================
-- TEST INFRASTRUCTURE HELPERS
-- ============================================================================
-- Functions to support integration testing with transaction isolation.
-- These are safe to include in production as they require service_role.
-- SECURITY: BLOCKED IN PRODUCTION by environment gate.
-- ============================================================================

-- Execute arbitrary SQL (for savepoint-based test isolation)
-- SECURITY: Only callable by service_role AND only in test/development/local environments
-- WARNING: This function should ONLY be used for test infrastructure.
CREATE OR REPLACE FUNCTION exec_sql(sql_query TEXT)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_environment TEXT;
  v_is_local_supabase BOOLEAN;
  v_role TEXT;
  v_server_addr TEXT;
BEGIN
  -- Get the configured environment (defaults to 'production' for safety)
  v_environment := COALESCE(current_setting('app.environment', true), '');
  v_role := current_setting('role', true);
  v_server_addr := inet_server_addr()::text;
  
  -- Detect local Supabase by checking:
  -- 1. Either direct connection (session_user = postgres/supabase_admin) OR
  -- 2. PostgREST connection with service_role (session_user = authenticator, role = service_role)
  -- AND the connection is from Docker internal network (172.x.x.x) or localhost
  v_is_local_supabase := (
    -- Check if we have service_role privileges
    (
      session_user IN ('postgres', 'supabase_admin')
      OR (session_user = 'authenticator' AND v_role = 'service_role')
    )
    -- AND verify we're in a local/Docker environment
    AND (
      v_server_addr IS NULL 
      OR v_server_addr ~ '^127\.'                        -- localhost (127.x.x.x)
      OR v_server_addr ~ '^172\.(1[6-9]|2[0-9]|3[0-1])\.'  -- Docker bridge (172.16-31.x.x)
      OR v_server_addr ~ '^10\.'                         -- Docker networks (10.x.x.x)
      OR v_server_addr ~ '^192\.168\.'                   -- Local networks (192.168.x.x)
      OR v_server_addr IN ('::1', '0.0.0.0')
    )
  );
  
  -- SECURITY CHECK 1: Environment gate
  -- Allow if:
  --   a) app.environment is explicitly set to test/development/local, OR
  --   b) We detect local Supabase development environment
  IF v_environment NOT IN ('test', 'development', 'local') AND NOT v_is_local_supabase THEN
    RAISE EXCEPTION 'SECURITY: exec_sql is BLOCKED in environment "%" - only allowed in test/development/local or local Supabase',
        COALESCE(NULLIF(v_environment, ''), 'production (default)');
  END IF;

  -- SECURITY CHECK 2: Verify we're running as service_role
  IF v_role IS DISTINCT FROM 'service_role' THEN
    -- Check 2a: Also reject if there's a JWT present (authenticated user)
    IF current_setting('request.jwt.claims', true) IS NOT NULL
       AND current_setting('request.jwt.claims', true) <> '' THEN
      RAISE EXCEPTION 'exec_sql is only allowed for service_role - JWT present';
    END IF;
    -- Check 2b: Verify the current user is postgres/supabase_admin (direct connection)
    IF session_user NOT IN ('postgres', 'supabase_admin') THEN
      RAISE EXCEPTION 'exec_sql is only allowed for service_role - invalid session_user: %', session_user;
    END IF;
  END IF;

  -- Execute the SQL
  EXECUTE sql_query;
END;
$$;

-- Revoke from all roles except service_role
REVOKE ALL ON FUNCTION exec_sql(TEXT) FROM public, anon, authenticated;

COMMENT ON FUNCTION exec_sql IS
  'TEST INFRASTRUCTURE: Execute arbitrary SQL for savepoint-based test isolation. '
  'SECURITY: BLOCKED IN PRODUCTION - Only executes when app.environment is test/development/local '
  'or when running in local Supabase (auto-detected via Docker network). '
  'Also requires service_role privileges. Used by integration tests to create SAVEPOINTs '
  'and roll back test data without affecting other tests. '
  'For remote test environments, configure via: ALTER DATABASE SET app.environment = ''test'';';

-- ============================================================================
-- WEBHOOK SECRET VALIDATION
-- ============================================================================

-- Create a function to validate webhook shared secret
-- The secret is stored as a database setting, configured via environment variable
CREATE OR REPLACE FUNCTION validate_webhook_secret(p_secret TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_expected_secret TEXT;
BEGIN
  -- If input secret is NULL or empty, reject (fail closed)
  IF p_secret IS NULL OR p_secret = '' THEN
    RETURN FALSE;
  END IF;

  -- Get the expected secret from database settings
  -- This should be set via: ALTER DATABASE SET app.webhook_shared_secret = 'your-secret';
  -- Or via connection string parameter
  v_expected_secret := current_setting('app.webhook_shared_secret', true);

  -- If no secret configured, reject all requests (fail closed)
  IF v_expected_secret IS NULL OR v_expected_secret = '' THEN
    RAISE WARNING 'app.webhook_shared_secret not configured - rejecting webhook RPC call';
    RETURN FALSE;
  END IF;

  -- Constant-time comparison using pgcrypto to prevent timing attacks
  -- We hash both secrets and compare the hashes to ensure constant time
  -- Note: We assume pgcrypto is installed in the extensions schema
  RETURN extensions.digest(p_secret, 'sha256') = extensions.digest(v_expected_secret, 'sha256');
END;
$$;

COMMENT ON FUNCTION validate_webhook_secret IS
  'SECURITY: Validates webhook shared secret against database setting. '
  'Configure via: ALTER DATABASE SET app.webhook_shared_secret = ''your-secret''; '
  'Returns FALSE if secret not configured (fail closed).';

-- Create the webhook disconnect integration function with all validations
CREATE OR REPLACE FUNCTION webhook_disconnect_integration(
  p_provider TEXT,
  p_external_user_id TEXT,
  p_webhook_secret TEXT DEFAULT NULL
) RETURNS TABLE (integration_id UUID, company_id UUID)
SECURITY DEFINER
SET search_path = public
LANGUAGE plpgsql
AS $$
BEGIN
  -- SECURITY: Validate shared secret first (fail fast)
  IF NOT validate_webhook_secret(p_webhook_secret) THEN
    RAISE EXCEPTION 'Invalid or missing webhook secret';
  END IF;

  -- Validate provider is an allowed value
  -- This prevents potential abuse and makes the API more defensive
  IF p_provider IS NULL OR p_provider NOT IN ('zoom', 'fireflies') THEN
    RAISE EXCEPTION 'Invalid provider: %. Must be one of: zoom, fireflies', COALESCE(p_provider, 'NULL');
  END IF;

  -- Validate external_user_id is not null or empty
  IF p_external_user_id IS NULL OR p_external_user_id = '' THEN
    RAISE EXCEPTION 'external_user_id must not be null or empty';
  END IF;

  -- Delete the integration row entirely
  -- Note: credentials column is NOT NULL, so we cannot just clear it
  -- This matches the disconnect endpoint behavior in apps/web/app/api/settings/integrations/[id]/route.ts
  RETURN QUERY
  DELETE FROM integrations i
  WHERE i.provider = p_provider
    AND i.metadata->>'external_user_id' = p_external_user_id
  RETURNING i.id, i.company_id;
END;
$$;

-- Grant execute to anon (webhook endpoints use anon client)
-- SECURITY NOTE: This RPC is callable by anon role, but requires a shared secret
-- that must match the app.webhook_shared_secret database setting.
-- The webhook handler also enforces HMAC-SHA256 signature verification.
GRANT EXECUTE ON FUNCTION webhook_disconnect_integration(TEXT, TEXT, TEXT) TO anon;

-- Add comment documenting usage
COMMENT ON FUNCTION webhook_disconnect_integration(TEXT, TEXT, TEXT) IS
  'SECURITY: Called by external webhook endpoints (Zoom deauth) with HMAC verification. '
  'Requires p_webhook_secret to match app.webhook_shared_secret database setting. '
  'Validates provider is one of: zoom, fireflies. '
  'No user JWT available in webhook context, hence SECURITY DEFINER + anon client. '
  'See docs/security/SECURITY.md for webhook security and service role patterns.';

-- ============================================================================
-- All RPC functions, triggers, and helpers for hearflow.
-- ============================================================================

-- ============================================================================
-- IMPORTANT: pgvector avg() edge case
-- ============================================================================
-- When averaging embeddings, pgvector does NOT support avg() aggregate.
-- Instead, we use first() to get a representative embedding from the cluster.
-- The first() aggregate returns the first embedding by insertion order,
-- not necessarily the most semantically representative. This is acceptable
-- since all embeddings in an insight have >0.88 cosine similarity.
-- ============================================================================

-- ============================================================================
-- Custom Aggregate: first() for vectors
-- ============================================================================

CREATE OR REPLACE FUNCTION first_agg(anyelement, anyelement)
RETURNS anyelement
LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
SET search_path = ''
AS $$ SELECT $1 $$;

DROP AGGREGATE IF EXISTS first(anyelement);
CREATE AGGREGATE first(anyelement) (
  SFUNC = first_agg,
  STYPE = anyelement,
  PARALLEL = SAFE
);

COMMENT ON AGGREGATE first(anyelement) IS
  'Returns the first non-null value in a group (order-dependent). Used for vector embeddings since pgvector lacks AVG support.';

-- ============================================================================
-- Encryption Functions
-- ============================================================================

-- Encrypt credentials using pgcrypto (AES-256)
CREATE OR REPLACE FUNCTION encrypt_credentials(
  plaintext_credentials JSONB,
  encryption_key TEXT
) RETURNS BYTEA
SET search_path = public, extensions
AS $$
BEGIN
  IF plaintext_credentials IS NULL OR encryption_key IS NULL OR encryption_key = '' THEN
    RAISE EXCEPTION 'Credentials and encryption key must not be null or empty';
  END IF;

  RETURN extensions.pgp_sym_encrypt(
    plaintext_credentials::TEXT,
    encryption_key,
    'cipher-algo=aes256, compress-algo=0'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Decrypt credentials
CREATE OR REPLACE FUNCTION decrypt_credentials(
  encrypted_credentials BYTEA,
  encryption_key TEXT
) RETURNS JSONB
SET search_path = public, extensions
AS $$
DECLARE
  decrypted_text TEXT;
BEGIN
  IF encrypted_credentials IS NULL OR encryption_key IS NULL OR encryption_key = '' THEN
    RAISE EXCEPTION 'Encrypted credentials and encryption key must not be null or empty';
  END IF;

  decrypted_text := extensions.pgp_sym_decrypt(
    encrypted_credentials,
    encryption_key,
    'cipher-algo=aes256, compress-algo=0'
  );

  RETURN decrypted_text::JSONB;
EXCEPTION
  WHEN OTHERS THEN
    RAISE EXCEPTION 'Failed to decrypt credentials: %', SQLERRM;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- SECURITY: Only service_role can encrypt credentials
-- Authenticated users should not directly call encryption functions;
-- they go through API routes which use service_role
GRANT EXECUTE ON FUNCTION encrypt_credentials TO service_role;
REVOKE ALL ON FUNCTION encrypt_credentials FROM public, anon, authenticated;
GRANT EXECUTE ON FUNCTION decrypt_credentials TO service_role;

COMMENT ON FUNCTION encrypt_credentials IS 'Encrypts integration credentials using AES-256 symmetric encryption.';
COMMENT ON FUNCTION decrypt_credentials IS 'Decrypts integration credentials. Only service role can decrypt.';

-- ============================================================================
-- Robust Company ID Function
-- ============================================================================

-- Get company_id with fallback to users table lookup
-- SECURITY: user_metadata fallback removed - it's user-editable and cannot be trusted
CREATE OR REPLACE FUNCTION public.get_user_company_id()
RETURNS UUID
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    (auth.jwt() ->> 'company_id')::uuid,
    (auth.jwt() -> 'app_metadata' ->> 'company_id')::uuid,
    -- REMOVED: (auth.jwt() -> 'user_metadata' ->> 'company_id')::uuid
    -- Security fix: user_metadata is user-editable and cannot be trusted
    NULLIF(current_setting('app.worker_company_id', true), '')::uuid,
    (SELECT u.company_id FROM public.users u WHERE u.auth_id = auth.uid())
  );
$$;

GRANT EXECUTE ON FUNCTION public.get_user_company_id() TO authenticated;

COMMENT ON FUNCTION public.get_user_company_id IS
  'Returns company_id with secure fallback chain. More robust than company_id() when JWT claims are not set.

   Resolution order (all server-controlled):
   1. JWT claim company_id (set by custom_access_token_hook)
   2. JWT app_metadata.company_id (server-controlled)
   3. Worker context (app.worker_company_id)
   4. Users table lookup (authoritative source)

   NOTE: user_metadata fallback was intentionally removed as a security fix.
   user_metadata is editable by users and cannot be trusted for tenant isolation.';

-- ============================================================================
-- Worker Context Functions
-- ============================================================================

-- Set worker context for service role operations
-- SECURITY: Only service_role should call this function to set worker context
CREATE OR REPLACE FUNCTION set_worker_context(
  p_company_id UUID,
  p_worker_id TEXT
)
RETURNS VOID
SET search_path = public
AS $$
BEGIN
  PERFORM set_config('app.worker_company_id', p_company_id::TEXT, false);
  PERFORM set_config('app.worker_id', p_worker_id, false);
  PERFORM set_config('app.worker_timestamp', NOW()::TEXT, false);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- SECURITY: Revoke from all public roles - only service_role should set worker context
-- This prevents authenticated users from manipulating the worker context to bypass RLS
REVOKE ALL ON FUNCTION set_worker_context(UUID, TEXT) FROM public, anon, authenticated;
GRANT EXECUTE ON FUNCTION set_worker_context(UUID, TEXT) TO service_role;

-- ============================================================================
-- Vector Search Functions
-- ============================================================================

-- Find similar evidence using cosine similarity
-- Supports optional strict worker context mode for defense-in-depth
-- Includes optional time window filtering for RAG context
CREATE OR REPLACE FUNCTION find_similar_evidence(
  p_company_id UUID,
  p_embedding extensions.vector(2000),
  p_match_threshold float DEFAULT 0.85,
  p_match_count int DEFAULT 5,
  p_require_worker_context boolean DEFAULT false,  -- Strict mode: require worker context
  p_since_date TIMESTAMPTZ DEFAULT NULL  -- Optional time window filter for RAG
)
RETURNS TABLE (
  id uuid,
  content text,
  category evidence_category,
  evidence_quote text,
  insight_id uuid,
  similarity float,
  source_type text  -- Indicates evidence source ('call', 'form', 'sheet')
)
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  effective_company_id uuid;
  jwt_company_id uuid;
  has_worker_context boolean;
BEGIN
  -- Check if we have worker context
  has_worker_context := current_setting('app.worker_company_id', true) IS NOT NULL
                        AND current_setting('app.worker_company_id', true) <> '';
  
  -- Get JWT company_id if available
  jwt_company_id := public.company_id();
  
  -- Strict worker context mode: fail if worker context not set
  IF p_require_worker_context THEN
    IF NOT has_worker_context THEN
      RAISE EXCEPTION 'Worker context required but not set. Call set_worker_context() first or pass explicit p_company_id.';
    END IF;
    -- In strict mode, only use worker context (ignore p_company_id for safety)
    effective_company_id := current_setting('app.worker_company_id', true)::uuid;
  ELSE
    -- Standard mode: use fallback chain with security validation
    IF has_worker_context THEN
      -- Worker context is set - workers are trusted, use p_company_id or worker context
      effective_company_id := COALESCE(
        p_company_id,
        current_setting('app.worker_company_id', true)::uuid
      );
    ELSIF jwt_company_id IS NOT NULL THEN
      -- Authenticated user context - validate p_company_id matches JWT if provided
      IF p_company_id IS NOT NULL AND p_company_id <> jwt_company_id THEN
        RAISE EXCEPTION 'Access denied: company_id does not match authenticated user';
      END IF;
      effective_company_id := jwt_company_id;
    ELSE
      -- No context available
      effective_company_id := NULL;
    END IF;
  END IF;

  IF effective_company_id IS NULL THEN
    RAISE EXCEPTION 'Company context not set - cannot execute vector search';
  END IF;

  -- SECURITY: Validate company_id for authenticated users
  -- If auth.uid() is set, user is authenticated (not service_role/anon without session)
  -- In that case, ensure they can only search their own company
  IF auth.uid() IS NOT NULL AND jwt_company_id IS NOT NULL THEN
    IF effective_company_id != jwt_company_id THEN
      RAISE EXCEPTION 'Access denied: cannot search evidence from another company';
    END IF;
  END IF;

  PERFORM set_config('hnsw.ef_search', '100', true);

  RETURN QUERY
  WITH distances AS (
    SELECT
      e.id,
      e.content,
      e.category,
      e.evidence_quote,
      e.insight_id,
      (1 - (e.embedding <=> p_embedding)) as similarity,
      CASE
        WHEN e.call_id IS NOT NULL THEN 'call'
        WHEN e.form_submission_id IS NOT NULL THEN 'form'
        WHEN e.sheet_submission_id IS NOT NULL THEN 'sheet'
        ELSE 'unknown'
      END AS source_type
    FROM evidence e
    WHERE e.company_id = effective_company_id
      AND e.embedding IS NOT NULL
      AND (p_since_date IS NULL OR e.created_at >= p_since_date)  -- Time window filter
  )
  SELECT d.id, d.content, d.category, d.evidence_quote, d.insight_id, d.similarity, d.source_type
  FROM distances d
  WHERE d.similarity > p_match_threshold
  ORDER BY d.similarity DESC
  LIMIT p_match_count;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_similar_evidence(UUID, extensions.vector, float, int, boolean, TIMESTAMPTZ) IS
  'Find evidence similar to a given embedding with optional time window filtering.

   Company ID resolution (in order of precedence):
   1. Worker context mode: If worker context is set, use p_company_id or worker context
   2. Authenticated user mode: JWT company_id is enforced - p_company_id is validated to match

   Parameters:
   - p_company_id: Explicit company filter (optional, uses context if NULL)
   - p_embedding: Query embedding vector (2000 dimensions)
   - p_match_threshold: Minimum cosine similarity (default 0.85)
   - p_match_count: Maximum results to return (default 5)
   - p_require_worker_context: If true, requires worker context (default false)
   - p_since_date: Filter evidence created on or after this date (optional, NULL = no filter)

   SECURITY: 
   - When called by authenticated users, p_company_id MUST match JWT company_id or is rejected
   - Set p_require_worker_context=true to enforce worker context mode.
   - This fails fast if called without proper worker context, providing
     defense-in-depth for critical operations that must run within worker context.

   Uses HNSW index for efficient approximate KNN search.
   For RAG context, typically use 30-day window: p_since_date := NOW() - INTERVAL ''30 days''

   Returns: id, content, category, evidence_quote, insight_id, similarity score, and source_type.';

-- Find similar insights using cosine similarity
-- Used by RelatedInsights component to show related insights in the UI
CREATE OR REPLACE FUNCTION find_similar_insights(
  p_company_id UUID,
  p_embedding extensions.vector(2000),
  p_limit int DEFAULT 5,
  p_threshold float DEFAULT 0.75
)
RETURNS TABLE (
  id uuid,
  title text,
  category evidence_category,
  evidence_count int,
  similarity float
)
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  effective_company_id uuid;
  jwt_company_id uuid;
  has_worker_context boolean;
BEGIN
  -- Check if we have worker context
  has_worker_context := current_setting('app.worker_company_id', true) IS NOT NULL
                        AND current_setting('app.worker_company_id', true) <> '';
  
  -- Get JWT company_id if available
  jwt_company_id := public.company_id();
  
  -- Company ID resolution with security validation
  IF has_worker_context THEN
    -- Worker context is set - workers are trusted, use p_company_id or worker context
    effective_company_id := COALESCE(
      p_company_id,
      current_setting('app.worker_company_id', true)::uuid
    );
  ELSIF jwt_company_id IS NOT NULL THEN
    -- Authenticated user context - validate p_company_id matches JWT if provided
    IF p_company_id IS NOT NULL AND p_company_id <> jwt_company_id THEN
      RAISE EXCEPTION 'Access denied: company_id does not match authenticated user';
    END IF;
    effective_company_id := jwt_company_id;
  ELSE
    -- No context available
    effective_company_id := NULL;
  END IF;

  IF effective_company_id IS NULL THEN
    RAISE EXCEPTION 'Company context not set - cannot execute vector search';
  END IF;

  -- Set search parameter for better recall
  PERFORM set_config('hnsw.ef_search', '100', true);

  -- Use CTE to calculate distance only ONCE per row (optimization)
  RETURN QUERY
  WITH distances AS (
    SELECT
      i.id,
      i.title,
      i.category,
      i.evidence_count,
      (1 - (i.embedding <=> p_embedding)) as similarity
    FROM insights i
    WHERE i.company_id = effective_company_id
      AND i.embedding IS NOT NULL
      AND i.pending_dedup = false  -- Only return visible insights
  )
  SELECT d.id, d.title, d.category, d.evidence_count, d.similarity
  FROM distances d
  WHERE d.similarity > p_threshold
  ORDER BY d.similarity DESC
  LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_similar_insights(UUID, extensions.vector, int, float) IS
  'Find insights similar to a given embedding for the RelatedInsights UI component.

   Company ID resolution (in order of precedence):
   1. Worker context mode: If worker context is set, use p_company_id or worker context
   2. Authenticated user mode: JWT company_id is enforced - p_company_id is validated to match

   SECURITY: 
   - When called by authenticated users, p_company_id MUST match JWT company_id or is rejected
   - Only returns insights where pending_dedup=false (visible insights)

   Returns: id, title, category, evidence_count, and similarity score.';

-- ============================================================================
-- Insight Management Functions
-- ============================================================================

-- Find or create insight based on vector similarity (HNSW KNN pattern)
CREATE OR REPLACE FUNCTION find_or_create_insight(
  p_company_id uuid,
  p_embedding extensions.vector(2000),
  p_similarity_threshold float DEFAULT 0.88,
  p_default_title text DEFAULT 'Untitled Insight',
  p_category evidence_category DEFAULT NULL,
  p_same_category_only boolean DEFAULT true
)
RETURNS uuid
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_insight_id uuid;
  v_worker_context TEXT;
  v_similarity float;
BEGIN
  -- Validate worker context is set (required for security)
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  -- Set HNSW search parameter for accuracy
  PERFORM set_config('hnsw.ef_search', '100', true);

  -- KNN pattern: get top candidate with ORDER BY <=> LIMIT 1, then check threshold
  -- This is O(log n) with HNSW index instead of O(n) full scan
  SELECT 
    i.id,
    (1 - (i.embedding <=> p_embedding))::float
  INTO v_insight_id, v_similarity
  FROM insights i
  WHERE i.company_id = p_company_id
    AND i.status = 'active'
    AND i.embedding IS NOT NULL
    AND (
      -- Category constraint: either disabled, no category specified, or must match
      NOT p_same_category_only 
      OR p_category IS NULL 
      OR i.category = p_category
    )
  ORDER BY i.embedding <=> p_embedding  -- KNN: index-friendly distance ordering
  LIMIT 1;

  -- Check if best match exceeds threshold
  IF v_insight_id IS NOT NULL AND v_similarity > p_similarity_threshold THEN
    RETURN v_insight_id;
  END IF;

  -- No sufficient match found, create new insight
  INSERT INTO insights (
    company_id,
    title,
    category,
    embedding,
    evidence_count
  ) VALUES (
    p_company_id,
    p_default_title,
    p_category,
    p_embedding,
    0  -- Will be incremented when evidence is linked
  )
  RETURNING id INTO v_insight_id;

  RETURN v_insight_id;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_or_create_insight IS
  'Find or create an insight for clustering using HNSW KNN pattern. '
  'Default threshold is 0.88 for enriched embeddings. '
  'Uses ORDER BY <=> LIMIT 1 pattern for index efficiency. '
  'Requires worker context to be set via set_worker_context().';

-- ============================================================================
-- Insight Metrics Functions
-- ============================================================================

-- Update metrics for a single insight
CREATE OR REPLACE FUNCTION update_insight_metrics(insight_uuid UUID)
RETURNS void
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_insight_company_id UUID;
  v_worker_context TEXT;
  v_last_seen TIMESTAMPTZ;
BEGIN
  SELECT company_id INTO v_insight_company_id FROM insights WHERE id = insight_uuid;
  
  IF v_insight_company_id IS NULL THEN
    RAISE EXCEPTION 'Insight not found: %', insight_uuid;
  END IF;

  -- Validate worker context is set (required for security)
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != v_insight_company_id THEN
    RAISE EXCEPTION 'Access denied: Insight belongs to different company';
  END IF;

  SELECT MAX(created_at) INTO v_last_seen 
  FROM evidence 
  WHERE insight_id = insight_uuid AND company_id = v_insight_company_id;

  UPDATE insights
  SET
    evidence_count = (SELECT COUNT(*) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id),
    call_count = (SELECT COUNT(DISTINCT call_id) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id),
    account_count = (SELECT COUNT(DISTINCT crm_account_id) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id AND crm_account_id IS NOT NULL),
    total_arr = COALESCE((SELECT SUM(account_arr) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id), 0),
    embedding = COALESCE(
      (SELECT first(embedding) FROM evidence WHERE insight_id = insight_uuid AND company_id = v_insight_company_id AND embedding IS NOT NULL),
      embedding
    ),
    last_seen_at = COALESCE(v_last_seen, last_seen_at, now()),
    updated_at = now()
  WHERE id = insight_uuid;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_insight_metrics(UUID) IS
  'Updates insight metrics from associated evidence. Uses first() for embedding since pgvector lacks AVG.';

-- Batch update all insight metrics for a company
CREATE OR REPLACE FUNCTION update_all_insight_metrics(p_company_id uuid)
RETURNS TABLE(updated_count integer, deleted_count integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_worker_context TEXT;
  v_updated integer;
  v_deleted integer;
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  WITH deleted_insights AS (
    DELETE FROM insights i
    WHERE i.company_id = p_company_id
      AND i.status = 'active'
      AND NOT EXISTS (
        SELECT 1 FROM evidence e
        WHERE e.insight_id = i.id
          AND e.company_id = p_company_id
      )
    RETURNING id
  )
  SELECT COUNT(*) INTO v_deleted FROM deleted_insights;

  WITH insight_metrics AS (
    SELECT
      insight_id,
      COUNT(*) as evidence_count,
      COUNT(DISTINCT call_id) as call_count,
      COUNT(DISTINCT crm_account_id) FILTER (WHERE crm_account_id IS NOT NULL) as account_count,
      COALESCE(SUM(account_arr), 0) as total_arr,
      first(embedding) as representative_embedding,
      MAX(created_at) as last_seen
    FROM evidence
    WHERE company_id = p_company_id
      AND insight_id IS NOT NULL
    GROUP BY insight_id
  ),
  updated_insights AS (
    UPDATE insights i
    SET
      evidence_count = im.evidence_count,
      call_count = im.call_count,
      account_count = im.account_count,
      total_arr = im.total_arr,
      embedding = COALESCE(im.representative_embedding, i.embedding),
      last_seen_at = im.last_seen,
      updated_at = now()
    FROM insight_metrics im
    WHERE i.id = im.insight_id
      AND i.company_id = p_company_id
    RETURNING i.id
  )
  SELECT COUNT(*) INTO v_updated FROM updated_insights;

  RETURN QUERY SELECT v_updated, v_deleted;
END;
$$;

COMMENT ON FUNCTION update_all_insight_metrics(UUID) IS
  'Batch updates metrics for all insights in a company. Uses first() for embedding since pgvector lacks AVG.';

-- Batch update metrics for specific insights by ID array
CREATE OR REPLACE FUNCTION update_insight_metrics_batch(
  p_insight_ids uuid[],
  p_company_id uuid
)
RETURNS TABLE(updated_count integer, deleted_count integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_worker_context TEXT;
  v_updated integer;
  v_deleted integer;
BEGIN
  -- Security: Validate worker context
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  -- Delete insights that have no evidence (orphaned after reassignment)
  WITH deleted_insights AS (
    DELETE FROM insights i
    WHERE i.id = ANY(p_insight_ids)
      AND i.company_id = p_company_id
      AND i.status = 'active'
      AND NOT EXISTS (
        SELECT 1 FROM evidence e
        WHERE e.insight_id = i.id
          AND e.company_id = p_company_id
      )
    RETURNING id
  )
  SELECT COUNT(*) INTO v_deleted FROM deleted_insights;

  -- Update metrics for insights that still have evidence
  WITH insight_metrics AS (
    SELECT
      e.insight_id,
      COUNT(*) as evidence_count,
      COUNT(DISTINCT e.call_id) as call_count,
      COUNT(DISTINCT e.crm_account_id) FILTER (WHERE e.crm_account_id IS NOT NULL) as account_count,
      COALESCE(SUM(e.account_arr), 0) as total_arr,
      first(e.embedding) as representative_embedding,
      MAX(e.created_at) as last_seen
    FROM evidence e
    WHERE e.company_id = p_company_id
      AND e.insight_id = ANY(p_insight_ids)
    GROUP BY e.insight_id
  ),
  updated_insights AS (
    UPDATE insights i
    SET
      evidence_count = im.evidence_count,
      call_count = im.call_count,
      account_count = im.account_count,
      total_arr = im.total_arr,
      embedding = COALESCE(im.representative_embedding, i.embedding),
      last_seen_at = im.last_seen,
      updated_at = now()
    FROM insight_metrics im
    WHERE i.id = im.insight_id
      AND i.company_id = p_company_id
    RETURNING i.id
  )
  SELECT COUNT(*) INTO v_updated FROM updated_insights;

  RETURN QUERY SELECT v_updated, v_deleted;
END;
$$;

COMMENT ON FUNCTION update_insight_metrics_batch(uuid[], uuid) IS
  'Batch updates metrics for specific insights by ID array. Used after clustering '
  'to update only affected insights rather than all insights in a company. '
  'Validates worker context for security. Returns (updated_count, deleted_count).';

-- ============================================================================
-- Insight Overlap Detection and Merging
-- ============================================================================

-- Drop any existing overloads to prevent conflicts (float and double precision are aliases)
DROP FUNCTION IF EXISTS find_overlapping_insights(uuid, float, boolean);
DROP FUNCTION IF EXISTS find_overlapping_insights(uuid, double precision, boolean);
DROP FUNCTION IF EXISTS find_overlapping_themes(uuid, float, boolean);
DROP FUNCTION IF EXISTS find_overlapping_themes(uuid, double precision, boolean);

CREATE OR REPLACE FUNCTION find_overlapping_insights(
  p_company_id uuid,
  p_merge_threshold float DEFAULT 0.95,
  p_same_category_only boolean DEFAULT true
)
RETURNS TABLE (
  insight_id_1 uuid,
  insight_id_2 uuid,
  similarity float,
  combined_evidence_count integer
)
SET search_path = public, extensions
AS $$
DECLARE
  v_worker_context TEXT;
BEGIN
  -- Security: Validate worker context matches company_id
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch';
  END IF;

  RETURN QUERY
  SELECT
    i1.id AS insight_id_1,
    i2.id AS insight_id_2,
    (1 - (i1.embedding <=> i2.embedding)) AS similarity,
    (i1.evidence_count + i2.evidence_count) AS combined_evidence_count
  FROM insights i1
  CROSS JOIN insights i2
  WHERE
    i1.company_id = p_company_id
    AND i2.company_id = p_company_id
    AND i1.id < i2.id  -- Avoid duplicate pairs and self-comparison
    AND i1.status = 'active'
    AND i2.status = 'active'
    -- Performance: Category pre-filtering reduces CROSS JOIN cost
    -- When same_category_only=true, we only compare insights of the same category
    -- This reduces O(n²) to O(sum of category_count²) which is much smaller
    AND (NOT p_same_category_only OR i1.category = i2.category)
    AND (1 - (i1.embedding <=> i2.embedding)) > p_merge_threshold
  ORDER BY similarity DESC
  LIMIT 100;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION find_overlapping_insights IS
  'Find insight pairs that exceed the merge similarity threshold.
   Parameters:
   - p_company_id: Company ID (required, validated against worker context)
   - p_merge_threshold: Similarity threshold for overlap detection (default 0.95)
   - p_same_category_only: Only compare insights of the same category (default true)
   
   Returns up to 100 overlapping insight pairs ordered by similarity.
   
   Performance note: When p_same_category_only=true, category pre-filtering 
   significantly reduces comparison count for large insight sets.
   
   Note: float and double precision are aliases in PostgreSQL, so this single
   function handles both JavaScript (double precision) and other numeric callers.';

CREATE OR REPLACE FUNCTION merge_insights(
  p_company_id uuid,
  p_source_insight_id uuid,
  p_target_insight_id uuid
)
RETURNS void
SET search_path = public
AS $$
DECLARE
  v_worker_context TEXT;
  v_source_company_id uuid;
  v_target_company_id uuid;
  v_lock_key bigint;
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch';
  END IF;

  -- ADVISORY LOCK STRATEGY:
  -- Uses pg_advisory_xact_lock (transaction-scoped) to prevent concurrent merges of the same insight pair.
  -- 
  -- Why advisory locks:
  -- - Row-level locks (SELECT FOR UPDATE) would deadlock when two tasks try to merge A->B and B->A
  -- - Advisory locks with deterministic key ordering prevent deadlocks
  --
  -- Lock key derivation:
  -- - Uses LEAST/GREATEST to ensure same key regardless of merge direction (A->B same as B->A)
  -- - hashtext() converts the concatenated UUIDs to a bigint for pg_advisory_xact_lock
  --
  -- Lock contention behavior:
  -- - If lock cannot be acquired immediately, the function blocks until the lock is available
  -- - Lock is automatically released when the transaction commits or rolls back
  -- - Typical lock hold time: <100ms (evidence update + delete + metrics update)
  --
  -- Monitoring lock contention:
  -- - SELECT * FROM pg_stat_activity WHERE wait_event_type = 'Lock' AND wait_event = 'advisory';
  -- - High contention suggests deduplication tasks are running too frequently or insight volume is very high
  v_lock_key := hashtext(
    LEAST(p_source_insight_id::text, p_target_insight_id::text) ||
    GREATEST(p_source_insight_id::text, p_target_insight_id::text)
  );
  PERFORM pg_advisory_xact_lock(v_lock_key);

  SELECT company_id INTO v_source_company_id FROM insights WHERE id = p_source_insight_id;
  SELECT company_id INTO v_target_company_id FROM insights WHERE id = p_target_insight_id;

  IF v_source_company_id IS NULL THEN
    RAISE EXCEPTION 'Source insight not found: %', p_source_insight_id;
  END IF;
  IF v_target_company_id IS NULL THEN
    RAISE EXCEPTION 'Target insight not found: %', p_target_insight_id;
  END IF;
  IF v_source_company_id != p_company_id OR v_target_company_id != p_company_id THEN
    RAISE EXCEPTION 'Insight company mismatch';
  END IF;

  UPDATE evidence
  SET insight_id = p_target_insight_id, updated_at = now()
  WHERE insight_id = p_source_insight_id AND company_id = p_company_id;

  DELETE FROM insights WHERE id = p_source_insight_id AND company_id = p_company_id;

  PERFORM update_insight_metrics(p_target_insight_id);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Smart insight merge with atomic comparison
CREATE OR REPLACE FUNCTION merge_insights_smart(
  p_company_id UUID,
  p_insight_id_1 UUID,
  p_insight_id_2 UUID
)
RETURNS UUID
SECURITY DEFINER
AS $$
DECLARE
  v_worker_context text;
  v_count_1 integer;
  v_count_2 integer;
  v_source_id uuid;
  v_target_id uuid;
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);
  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required';
  END IF;
  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch';
  END IF;

  SELECT evidence_count INTO v_count_1
  FROM insights WHERE id = p_insight_id_1 AND company_id = p_company_id FOR UPDATE;

  SELECT evidence_count INTO v_count_2
  FROM insights WHERE id = p_insight_id_2 AND company_id = p_company_id FOR UPDATE;

  IF v_count_1 IS NULL OR v_count_2 IS NULL THEN
    RETURN NULL;
  END IF;

  IF v_count_1 >= v_count_2 THEN
    v_target_id := p_insight_id_1;
    v_source_id := p_insight_id_2;
  ELSE
    v_target_id := p_insight_id_2;
    v_source_id := p_insight_id_1;
  END IF;

  PERFORM merge_insights(p_company_id, v_source_id, v_target_id);

  RETURN v_target_id;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- ============================================================================
-- Frequency Tracking Trigger
-- ============================================================================
-- Updates insight metrics when evidence is added, updated, or deleted.
-- 
-- Note: This trigger updates last_seen_at but NOT first_seen_at.
-- first_seen_at is intentionally immutable - it captures when the insight was
-- first created and should never change, even if all original evidence is
-- removed and new ones added.
-- ============================================================================

CREATE OR REPLACE FUNCTION update_insight_frequency()
RETURNS TRIGGER
SET search_path = public
AS $$
DECLARE
  v_insight_id uuid;
  v_company_id uuid;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_insight_id := OLD.insight_id;
    v_company_id := OLD.company_id;
  ELSE
    v_insight_id := NEW.insight_id;
    v_company_id := NEW.company_id;
  END IF;

  IF v_insight_id IS NULL THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  WITH metrics AS (
    SELECT
      COUNT(*) as evidence_cnt,
      COUNT(DISTINCT call_id) as call_cnt,
      COUNT(DISTINCT crm_account_id) FILTER (WHERE crm_account_id IS NOT NULL) as account_cnt,
      MAX(created_at) as last_seen
    FROM evidence
    WHERE insight_id = v_insight_id AND company_id = v_company_id
  )
  UPDATE insights SET
    evidence_count = (SELECT evidence_cnt FROM metrics),
    call_count = (SELECT call_cnt FROM metrics),
    account_count = (SELECT account_cnt FROM metrics),
    frequency_score = (
      (SELECT evidence_cnt FROM metrics) * 1.0 +
      (SELECT call_cnt FROM metrics) * 2.0 +
      (SELECT account_cnt FROM metrics) * 3.0
    ),
    last_seen_at = COALESCE((SELECT last_seen FROM metrics), last_seen_at),
    updated_at = NOW()
  WHERE id = v_insight_id;

  RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS evidence_frequency_trigger ON evidence;
CREATE TRIGGER evidence_frequency_trigger
AFTER INSERT OR UPDATE OR DELETE ON evidence
FOR EACH ROW EXECUTE FUNCTION update_insight_frequency();

-- ============================================================================
-- Authentication Hook
-- ============================================================================

CREATE OR REPLACE FUNCTION public.custom_access_token_hook(event jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  claims jsonb;
  user_company_id uuid;
  user_role text;
BEGIN
  claims := event->'claims';

  IF event->>'user_id' IS NULL THEN
    RAISE EXCEPTION 'No user_id found in event';
  END IF;

  SELECT company_id, role INTO user_company_id, user_role
  FROM public.users
  WHERE auth_id = (event->>'user_id')::uuid;

  IF user_company_id IS NOT NULL THEN
    claims := jsonb_set(claims, '{company_id}', to_jsonb(user_company_id));
  END IF;

  IF user_role IS NOT NULL THEN
    claims := jsonb_set(claims, '{user_role}', to_jsonb(user_role));
  END IF;

  event := jsonb_set(event, '{claims}', claims);
  RETURN event;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.custom_access_token_hook FROM public;
GRANT EXECUTE ON FUNCTION public.custom_access_token_hook TO service_role;
GRANT EXECUTE ON FUNCTION public.custom_access_token_hook TO supabase_auth_admin;
GRANT USAGE ON SCHEMA public TO supabase_auth_admin;
GRANT SELECT ON public.users TO supabase_auth_admin;

COMMENT ON FUNCTION public.custom_access_token_hook IS 
  'Supabase Auth hook that injects company_id and user_role into JWT claims';

-- ============================================================================
-- User Metadata Sync Trigger
-- NOTE: Updated in 20250305000001_fix_duplicate_confirmation_email.sql
-- to skip auth.users UPDATE for unconfirmed users (TASK-B.26).
-- ============================================================================

CREATE OR REPLACE FUNCTION public.sync_user_metadata()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE auth.users
  SET raw_app_meta_data = jsonb_set(
    COALESCE(raw_app_meta_data, '{}'::jsonb),
    '{company_id}',
    to_jsonb(NEW.company_id)
  )
  WHERE id = NEW.auth_id;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = '';

DROP TRIGGER IF EXISTS on_user_created ON public.users;
CREATE TRIGGER on_user_created
  AFTER INSERT ON public.users
  FOR EACH ROW EXECUTE FUNCTION public.sync_user_metadata();

-- ============================================================================
-- Signup Functions
-- ============================================================================

CREATE OR REPLACE FUNCTION public.signup_create_company_and_profile(
  p_auth_id UUID,
  p_email TEXT,
  p_full_name TEXT,
  p_company_name TEXT,
  p_slug TEXT
)
RETURNS TABLE (
  company_id UUID,
  company_name TEXT,
  company_slug TEXT,
  user_id UUID
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_id UUID;
  v_user_id UUID;
BEGIN
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'auth_id is required' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_email IS NULL OR length(trim(p_email)) = 0 THEN
    RAISE EXCEPTION 'email is required' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_company_name IS NULL OR length(trim(p_company_name)) = 0 THEN
    RAISE EXCEPTION 'company_name is required' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF p_slug IS NULL OR length(p_slug) < 3 THEN
    RAISE EXCEPTION 'slug must be at least 3 characters' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF NOT (p_slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$') THEN
    RAISE EXCEPTION 'Invalid slug format' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  IF EXISTS (SELECT 1 FROM users WHERE auth_id = p_auth_id) THEN
    RAISE EXCEPTION 'User profile already exists' USING ERRCODE = 'unique_violation';
  END IF;

  IF EXISTS (SELECT 1 FROM users WHERE email = lower(p_email)) THEN
    RAISE EXCEPTION 'Email already registered' USING ERRCODE = 'unique_violation';
  END IF;

  IF EXISTS (SELECT 1 FROM companies WHERE slug = p_slug) THEN
    RAISE EXCEPTION 'Company slug already taken' USING ERRCODE = 'unique_violation';
  END IF;

  IF EXISTS (SELECT 1 FROM companies WHERE lower(name) = lower(p_company_name)) THEN
    RAISE EXCEPTION 'Company name already taken' USING ERRCODE = 'unique_violation';
  END IF;

  INSERT INTO companies (name, slug, subscription_status, subscription_tier)
  VALUES (p_company_name, p_slug, 'trial', 'starter')
  RETURNING id INTO v_company_id;

  INSERT INTO users (auth_id, company_id, email, full_name, role)
  VALUES (p_auth_id, v_company_id, lower(p_email), p_full_name, 'owner')
  RETURNING id INTO v_user_id;

  RETURN QUERY SELECT v_company_id, p_company_name, p_slug, v_user_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT) TO anon;
GRANT EXECUTE ON FUNCTION public.signup_create_company_and_profile(UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.signup_cleanup_company(p_company_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  DELETE FROM companies WHERE id = p_company_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.signup_cleanup_company(UUID) TO service_role;

CREATE OR REPLACE FUNCTION public.check_orphaned_auth_users()
RETURNS TABLE (auth_user_id UUID, email TEXT, created_at TIMESTAMPTZ)
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT au.id, au.email, au.created_at
  FROM auth.users au
  LEFT JOIN public.users u ON u.auth_id = au.id
  WHERE u.id IS NULL
  ORDER BY au.created_at DESC;
$$;

GRANT EXECUTE ON FUNCTION public.check_orphaned_auth_users() TO service_role;

-- ============================================================================
-- Maintenance Functions
-- ============================================================================

CREATE OR REPLACE FUNCTION cleanup_orphaned_users()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  deleted_count integer;
BEGIN
  WITH deleted AS (
    DELETE FROM auth.users
    WHERE id NOT IN (SELECT auth_id FROM public.users)
    AND created_at < (now() - interval '24 hours')
    RETURNING id
  )
  SELECT count(*) INTO deleted_count FROM deleted;
  
  IF deleted_count > 0 THEN
    RAISE NOTICE 'Cleaned up % orphaned users', deleted_count;
  END IF;
END;
$$;

-- ============================================================================
-- Grant Permissions
-- ============================================================================

GRANT EXECUTE ON FUNCTION find_or_create_insight(uuid, extensions.vector, float, text, evidence_category, boolean) TO service_role;
GRANT EXECUTE ON FUNCTION update_all_insight_metrics(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION update_insight_metrics_batch(uuid[], uuid) TO service_role;
GRANT EXECUTE ON FUNCTION find_overlapping_insights(uuid, float, boolean) TO service_role;
GRANT EXECUTE ON FUNCTION merge_insights(uuid, uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION merge_insights_smart(uuid, uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION update_insight_frequency() TO service_role;

-- ============================================================================
-- ONBOARDING RPC FUNCTIONS
-- ============================================================================
-- Secure RPC functions for onboarding flow.
-- These use SECURITY DEFINER to allow atomic operations during signup.
-- ============================================================================

-- Check user status during onboarding
CREATE OR REPLACE FUNCTION check_user_status(
  p_email TEXT,
  p_auth_id UUID
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_record RECORD;
  v_result JSON;
BEGIN
  -- Validate inputs
  IF p_email IS NULL OR p_email = '' THEN
    RAISE EXCEPTION 'Email must not be null or empty';
  END IF;

  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'Auth ID must not be null';
  END IF;

  -- Check for existing user with this email
  SELECT id, auth_id, company_id
  INTO v_user_record
  FROM users
  WHERE email = p_email;

  IF NOT FOUND THEN
    -- No user with this email exists
    v_result := json_build_object('status', 'not_found');
  ELSIF v_user_record.auth_id = p_auth_id THEN
    -- This is the caller's own user record
    IF v_user_record.company_id IS NOT NULL THEN
      -- User has a company already
      v_result := json_build_object(
        'status', 'own_user_with_company',
        'user_id', v_user_record.id
      );
    ELSE
      -- User exists but has no company
      v_result := json_build_object(
        'status', 'own_user_without_company',
        'user_id', v_user_record.id
      );
    END IF;
  ELSE
    -- Different auth_id - check if it's orphaned (auth_id doesn't exist in auth.users)
    -- For security, we don't actually check auth.users, we just report conflict
    IF v_user_record.company_id IS NULL THEN
      -- Orphaned user without company - can be claimed
      v_result := json_build_object(
        'status', 'orphaned_user_without_company',
        'user_id', v_user_record.id
      );
    ELSE
      -- Different user with a company - conflict
      v_result := json_build_object('status', 'conflict');
    END IF;
  END IF;

  RETURN v_result;
END;
$$;

-- Grant execute to anon role (needed for onboarding before user has company)
GRANT EXECUTE ON FUNCTION check_user_status(TEXT, UUID) TO anon;
GRANT EXECUTE ON FUNCTION check_user_status(TEXT, UUID) TO authenticated;

COMMENT ON FUNCTION check_user_status(TEXT, UUID) IS
  'SECURITY DEFINER: Checks user status during onboarding. '
  'Returns: not_found | own_user_with_company | own_user_without_company | orphaned_user_without_company | conflict. '
  'Used by onboarding setup to determine if user can proceed or if there is a conflict.';

-- Create company and user in a single transaction during onboarding
CREATE OR REPLACE FUNCTION onboarding_setup_company_and_user(
  p_auth_id UUID,
  p_email TEXT,
  p_full_name TEXT,
  p_company_name TEXT,
  p_slug TEXT,
  p_existing_user_id UUID DEFAULT NULL
)
RETURNS TABLE (
  company_id UUID,
  company_name TEXT,
  company_slug TEXT,
  user_id UUID
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_id UUID;
  v_user_id UUID;
  v_existing_slug_count INT;
BEGIN
  -- Validate inputs
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'Auth ID must not be null';
  END IF;
  IF p_email IS NULL OR p_email = '' THEN
    RAISE EXCEPTION 'Email must not be null or empty';
  END IF;
  IF p_company_name IS NULL OR p_company_name = '' THEN
    RAISE EXCEPTION 'Company name must not be null or empty';
  END IF;
  IF p_slug IS NULL OR p_slug = '' THEN
    RAISE EXCEPTION 'Slug must not be null or empty';
  END IF;

  -- Check if slug is already taken
  SELECT COUNT(*) INTO v_existing_slug_count FROM companies WHERE slug = p_slug;
  IF v_existing_slug_count > 0 THEN
    RAISE EXCEPTION 'slug already taken: %', p_slug;
  END IF;

  -- Create company
  INSERT INTO companies (name, slug)
  VALUES (p_company_name, p_slug)
  RETURNING id INTO v_company_id;

  -- Create or update user
  IF p_existing_user_id IS NOT NULL THEN
    -- Update existing user
    UPDATE users
    SET company_id = v_company_id,
        full_name = COALESCE(p_full_name, full_name),
        role = 'owner',
        updated_at = NOW()
    WHERE id = p_existing_user_id
    RETURNING id INTO v_user_id;

    IF v_user_id IS NULL THEN
      RAISE EXCEPTION 'Failed to update existing user: %', p_existing_user_id;
    END IF;
  ELSE
    -- Create new user
    INSERT INTO users (auth_id, email, full_name, company_id, role)
    VALUES (p_auth_id, p_email, p_full_name, v_company_id, 'owner')
    RETURNING id INTO v_user_id;
  END IF;

  RETURN QUERY SELECT v_company_id, p_company_name, p_slug, v_user_id;
END;
$$;

-- Grant execute to anon role (needed for onboarding before user has company)
GRANT EXECUTE ON FUNCTION onboarding_setup_company_and_user(UUID, TEXT, TEXT, TEXT, TEXT, UUID) TO anon;
GRANT EXECUTE ON FUNCTION onboarding_setup_company_and_user(UUID, TEXT, TEXT, TEXT, TEXT, UUID) TO authenticated;

COMMENT ON FUNCTION onboarding_setup_company_and_user IS
  'SECURITY DEFINER: Creates company and user during onboarding in single transaction. '
  'Validates slug uniqueness. Returns company and user IDs on success.';

-- Create company context during onboarding
CREATE OR REPLACE FUNCTION onboarding_create_company_context(
  p_company_id UUID,
  p_user_id UUID,
  p_auth_id UUID,
  p_industry TEXT,
  p_product_offering TEXT,
  p_business_goals TEXT[],
  p_key_pain_points TEXT,
  p_competitors TEXT[],
  p_source TEXT,
  p_sync_time TEXT,
  p_sync_timezone TEXT,
  p_sync_day INTEGER DEFAULT 1  -- Day of week: 1=Monday, 7=Sunday
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_context_id UUID;
  v_user_company_id UUID;
  v_result JSON;
BEGIN
  -- Validate inputs
  IF p_company_id IS NULL THEN
    RAISE EXCEPTION 'Company ID must not be null';
  END IF;
  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'User ID must not be null';
  END IF;
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'Auth ID must not be null';
  END IF;
  IF p_product_offering IS NULL OR p_product_offering = '' THEN
    RAISE EXCEPTION 'Product offering must not be null or empty';
  END IF;

  -- SECURITY: Verify the caller owns this company
  -- This prevents unauthorized users from creating context for other companies
  SELECT company_id INTO v_user_company_id
  FROM users
  WHERE id = p_user_id AND auth_id = p_auth_id;

  IF v_user_company_id IS NULL THEN
    RAISE EXCEPTION 'User not found or auth_id mismatch';
  END IF;

  IF v_user_company_id != p_company_id THEN
    RAISE EXCEPTION 'User does not belong to the specified company';
  END IF;

  -- Create company context
  -- Note: The version_company_context trigger will automatically:
  -- 1. Deactivate any previous active context
  -- 2. Set the version number
  INSERT INTO company_contexts (
    company_id,
    company_description,
    product_lines,
    target_personas,
    business_goals,
    use_cases,
    competitors,
    industry,
    is_active,
    changed_by,
    change_reason,
    change_type,
    source
  )
  VALUES (
    p_company_id,
    p_product_offering,
    '[]'::jsonb,  -- product_lines - empty for now, can be enriched later
    '[]'::jsonb,  -- target_personas - empty for now, can be enriched later
    to_jsonb(COALESCE(p_business_goals, ARRAY[]::TEXT[])),
    CASE 
      WHEN p_key_pain_points IS NOT NULL AND p_key_pain_points != '' 
      THEN jsonb_build_array(jsonb_build_object('name', 'Key Pain Points', 'description', p_key_pain_points))
      ELSE '[]'::jsonb
    END,  -- use_cases - store key pain points as a use case
    p_competitors,
    p_industry,
    true,
    p_auth_id,  -- Use auth_id, not user_id (changed_by references auth.users)
    'Initial onboarding context from ' || COALESCE(p_source, 'manual'),
    'major',
    COALESCE(p_source, 'manual')
  )
  RETURNING id INTO v_context_id;

  -- Update company sync settings (weekly sync configuration)
  UPDATE companies
  SET settings = jsonb_set(
        jsonb_set(
          jsonb_set(
            COALESCE(settings, '{}'::jsonb),
            '{sync_time}',
            to_jsonb(COALESCE(p_sync_time, '03:00'))
          ),
          '{sync_timezone}',
          to_jsonb(COALESCE(p_sync_timezone, 'UTC'))
        ),
        '{sync_day}',
        to_jsonb(COALESCE(p_sync_day, 1))  -- Default: Monday
      ),
      updated_at = NOW()
  WHERE id = p_company_id;

  -- Build result
  v_result := json_build_object(
    'context_id', v_context_id,
    'company_id', p_company_id,
    'success', true
  );

  RETURN v_result;
END;
$$;

-- Grant execute to authenticated role (users must be logged in)
-- Drop old grant first to handle parameter change
DROP FUNCTION IF EXISTS onboarding_create_company_context(UUID, UUID, UUID, TEXT, TEXT, TEXT[], TEXT, TEXT[], TEXT, TEXT, TEXT);
GRANT EXECUTE ON FUNCTION onboarding_create_company_context(UUID, UUID, UUID, TEXT, TEXT, TEXT[], TEXT, TEXT[], TEXT, TEXT, TEXT, INTEGER) TO authenticated;

COMMENT ON FUNCTION onboarding_create_company_context IS
  'SECURITY DEFINER: Creates company context during onboarding. '
  'Validates that the caller owns the company before creating context. '
  'Also updates company weekly sync settings (sync_time, sync_timezone, sync_day). '
  'Returns context_id on success.';


-- ============================================================================
-- INTEGRATION ACTIVATION FUNCTIONS
-- ============================================================================
-- These functions handle integration status updates during onboarding.
-- They use SECURITY DEFINER because the user's JWT may not yet have the
-- 'user_role' claim populated when called during the onboarding flow.
-- ============================================================================

-- Function: activate_integration_after_backfill
-- Activates an integration after a backfill job is successfully queued.
-- Validates that the caller is an owner of the company that owns the integration.

CREATE OR REPLACE FUNCTION public.activate_integration_after_backfill(
  p_integration_id UUID,
  p_user_auth_id UUID,
  p_backfill_job_id TEXT
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_integration_company_id UUID;
  v_user_company_id UUID;
  v_user_role TEXT;
  v_result JSON;
BEGIN
  -- Validate inputs
  IF p_integration_id IS NULL THEN
    RAISE EXCEPTION 'Integration ID must not be null';
  END IF;
  IF p_user_auth_id IS NULL THEN
    RAISE EXCEPTION 'User auth ID must not be null';
  END IF;

  -- Get the integration's company_id
  SELECT company_id INTO v_integration_company_id
  FROM integrations
  WHERE id = p_integration_id;

  IF v_integration_company_id IS NULL THEN
    RAISE EXCEPTION 'Integration not found: %', p_integration_id;
  END IF;

  -- Get the user's company_id and role from the database
  SELECT company_id, role INTO v_user_company_id, v_user_role
  FROM users
  WHERE auth_id = p_user_auth_id;

  IF v_user_company_id IS NULL THEN
    RAISE EXCEPTION 'User not found for auth_id: %', p_user_auth_id;
  END IF;

  -- SECURITY: Verify the user belongs to the same company as the integration
  IF v_user_company_id != v_integration_company_id THEN
    RAISE EXCEPTION 'User does not have access to this integration';
  END IF;

  -- SECURITY: Verify the user has owner role
  IF v_user_role != 'owner' THEN
    RAISE EXCEPTION 'Only owners can activate integrations';
  END IF;

  -- Update the integration status
  UPDATE integrations
  SET 
    status = 'active',
    backfill_job_id = p_backfill_job_id,
    backfill_started_at = NOW(),
    updated_at = NOW()
  WHERE id = p_integration_id;

  -- Build result
  v_result := json_build_object(
    'success', true,
    'integration_id', p_integration_id,
    'status', 'active'
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.activate_integration_after_backfill(UUID, UUID, TEXT) TO authenticated;

COMMENT ON FUNCTION public.activate_integration_after_backfill IS 
  'SECURITY DEFINER: Activates an integration after a backfill job is queued. '
  'Validates that the caller owns the integration via database lookup (not JWT). '
  'This is needed because the JWT may not have user_role during onboarding flow.';


-- Function: mark_integration_error
-- Marks an integration as error when backfill job queueing fails.
-- Validates that the caller is an owner of the company that owns the integration.

CREATE OR REPLACE FUNCTION public.mark_integration_error(
  p_integration_id UUID,
  p_user_auth_id UUID,
  p_error_message TEXT
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_integration_company_id UUID;
  v_user_company_id UUID;
  v_user_role TEXT;
  v_result JSON;
BEGIN
  -- Validate inputs
  IF p_integration_id IS NULL THEN
    RAISE EXCEPTION 'Integration ID must not be null';
  END IF;
  IF p_user_auth_id IS NULL THEN
    RAISE EXCEPTION 'User auth ID must not be null';
  END IF;

  -- Get the integration's company_id
  SELECT company_id INTO v_integration_company_id
  FROM integrations
  WHERE id = p_integration_id;

  IF v_integration_company_id IS NULL THEN
    RAISE EXCEPTION 'Integration not found: %', p_integration_id;
  END IF;

  -- Get the user's company_id and role from the database
  SELECT company_id, role INTO v_user_company_id, v_user_role
  FROM users
  WHERE auth_id = p_user_auth_id;

  IF v_user_company_id IS NULL THEN
    RAISE EXCEPTION 'User not found for auth_id: %', p_user_auth_id;
  END IF;

  -- SECURITY: Verify the user belongs to the same company as the integration
  IF v_user_company_id != v_integration_company_id THEN
    RAISE EXCEPTION 'User does not have access to this integration';
  END IF;

  -- SECURITY: Verify the user has owner role
  IF v_user_role != 'owner' THEN
    RAISE EXCEPTION 'Only owners can modify integrations';
  END IF;

  -- Update the integration status to error
  UPDATE integrations
  SET 
    status = 'error',
    error_message = p_error_message,
    updated_at = NOW()
  WHERE id = p_integration_id;

  -- Build result
  v_result := json_build_object(
    'success', true,
    'integration_id', p_integration_id,
    'status', 'error'
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.mark_integration_error(UUID, UUID, TEXT) TO authenticated;

COMMENT ON FUNCTION public.mark_integration_error IS 
  'SECURITY DEFINER: Marks an integration as error when backfill queueing fails. '
  'Validates that the caller owns the integration via database lookup (not JWT). '
  'This is needed because the JWT may not have user_role during onboarding flow.';


-- ============================================================================
-- USER INSIGHTS VIEWED TRACKING
-- ============================================================================
-- Atomically updates a user's last_viewed_insights_at timestamp and returns
-- the PREVIOUS value. Used for the Insights "New" badge feature.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_user_insights_viewed_at(
  p_auth_id UUID
)
RETURNS TIMESTAMPTZ
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_previous_timestamp TIMESTAMPTZ;
  v_now TIMESTAMPTZ := NOW();
BEGIN
  -- Validate input
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'Auth ID must not be null';
  END IF;

  -- Get the current value and update in one atomic operation
  -- We use FOR UPDATE to lock the row during the transaction
  SELECT last_viewed_insights_at INTO v_previous_timestamp
  FROM users
  WHERE auth_id = p_auth_id
  FOR UPDATE;

  -- If user not found, return NULL (graceful handling)
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  -- Update the timestamp
  UPDATE users
  SET 
    last_viewed_insights_at = v_now,
    updated_at = v_now
  WHERE auth_id = p_auth_id;

  -- Return the PREVIOUS timestamp (before this update)
  RETURN v_previous_timestamp;
END;
$$;

GRANT EXECUTE ON FUNCTION public.update_user_insights_viewed_at(UUID) TO authenticated;

COMMENT ON FUNCTION public.update_user_insights_viewed_at IS 
  'Atomically updates a user''s last_viewed_insights_at to NOW() and returns the PREVIOUS value. '
  'Used by the Insights dashboard to calculate the "New" badge without race conditions. '
  'Returns NULL if the user is not found or has never viewed insights before.';

-- ============================================================================
-- GET CALL COUNTS BY PROVIDER
-- ============================================================================
-- Returns count of signals per provider for a company (for dashboard display)
-- Includes calls (Fireflies, Zoom), form_submissions (Tally), and sheet_submissions (Google Sheets)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_call_counts_by_provider(
  p_company_id UUID
)
RETURNS TABLE (
  provider TEXT,
  call_count BIGINT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Validate input
  IF p_company_id IS NULL THEN
    RAISE EXCEPTION 'Company ID must not be null';
  END IF;

  RETURN QUERY
  WITH all_signals AS (
    -- Calls from Fireflies, Zoom, etc.
    SELECT c.provider AS source_provider, 1 AS cnt
    FROM calls c
    WHERE c.company_id = p_company_id
    
    UNION ALL
    
    -- Form submissions from Tally (provider column contains 'tally')
    SELECT 'tally'::TEXT AS source_provider, 1 AS cnt
    FROM form_submissions fs
    WHERE fs.company_id = p_company_id
    
    UNION ALL
    
    -- Sheet submissions from Google Sheets
    SELECT 'google_sheets'::TEXT AS source_provider, 1 AS cnt
    FROM sheet_submissions ss
    WHERE ss.company_id = p_company_id
  )
  SELECT 
    source_provider AS provider,
    SUM(cnt)::BIGINT AS call_count
  FROM all_signals
  GROUP BY source_provider
  ORDER BY source_provider;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_call_counts_by_provider(UUID) TO authenticated;

COMMENT ON FUNCTION public.get_call_counts_by_provider IS 
  'Returns count of signals per provider for a company. Includes calls, form submissions, and sheet submissions. Used by integrations status dashboard.';

-- ============================================================================
-- Authenticated User Profile RPC
-- ============================================================================
-- Fixes RLS timing issue where profile fetch fails after signInWithPassword
-- because the authenticated session isn't available for the current request.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_authenticated_user_profile(p_auth_id UUID)
RETURNS TABLE (
  id UUID,
  email TEXT,
  full_name TEXT,
  role TEXT,
  company_id UUID,
  company_name TEXT,
  company_slug TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- SECURITY: Ensure caller can only access their own profile
  -- auth.uid() returns NULL for service_role, so service_role bypasses this check
  IF auth.uid() IS NOT NULL THEN
    IF p_auth_id IS NULL OR p_auth_id != auth.uid() THEN
      RAISE EXCEPTION 'Access denied: cannot access another user''s profile';
    END IF;
  END IF;

  RETURN QUERY
  SELECT
    u.id,
    u.email,
    u.full_name,
    u.role,
    u.company_id,
    c.name AS company_name,
    c.slug AS company_slug
  FROM public.users u
  LEFT JOIN public.companies c ON c.id = u.company_id
  WHERE u.auth_id = p_auth_id;
END;
$$;

COMMENT ON FUNCTION public.get_authenticated_user_profile IS
  'Securely fetches user profile after authentication. SECURITY: Validates p_auth_id matches auth.uid() for authenticated users; service_role bypasses this check for workers/tests. SECURITY DEFINER bypasses RLS timing issues during login.';

-- Revoke from PUBLIC first (implicit inclusion of all roles)
REVOKE EXECUTE ON FUNCTION public.get_authenticated_user_profile FROM public;
-- Explicit revoke from anon
REVOKE EXECUTE ON FUNCTION public.get_authenticated_user_profile FROM anon;
-- Grant to authenticated and service_role
GRANT EXECUTE ON FUNCTION public.get_authenticated_user_profile TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_authenticated_user_profile TO service_role;

-- ============================================================================
-- ARR Sync Trigger
-- ============================================================================
-- Propagates ARR changes from crm_accounts to denormalized evidence.account_arr
-- This ensures insight revenue metrics stay in sync when CRM data is updated.
-- ============================================================================

CREATE OR REPLACE FUNCTION sync_evidence_arr()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Only sync if ARR actually changed
  IF OLD.arr IS DISTINCT FROM NEW.arr THEN
    UPDATE evidence
    SET 
      account_arr = NEW.arr,
      updated_at = NOW()
    WHERE crm_account_id = NEW.id
      AND company_id = NEW.company_id;
  END IF;
  
  RETURN NEW;
END;
$$;

CREATE TRIGGER crm_account_arr_sync
  AFTER UPDATE ON crm_accounts
  FOR EACH ROW
  EXECUTE FUNCTION sync_evidence_arr();

COMMENT ON FUNCTION sync_evidence_arr IS
  'Syncs ARR changes from crm_accounts to denormalized evidence.account_arr. '
  'Ensures insight revenue metrics remain accurate when CRM data is updated.';

-- ============================================================================
-- INSIGHT VALIDATION STATISTICS
-- ============================================================================
-- Function to calculate validation statistics for an insight.
-- Used by admin dashboards, monitoring, and quality control workflows.
-- ============================================================================

CREATE OR REPLACE FUNCTION get_insight_validation_stats(p_insight_id UUID)
RETURNS JSON
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_total_evidence INT;
  v_validated_evidence INT;
  v_low_relevance_count INT;
  v_avg_relevance_score FLOAT;
  v_min_relevance_score FLOAT;
BEGIN
  SELECT
    COUNT(*) as total,
    COUNT(relevance_score) as validated,
    COUNT(*) FILTER (WHERE is_low_relevance = true) as low_relevance,
    AVG(relevance_score) as avg_score,
    MIN(relevance_score) as min_score
  INTO
    v_total_evidence,
    v_validated_evidence,
    v_low_relevance_count,
    v_avg_relevance_score,
    v_min_relevance_score
  FROM evidence
  WHERE insight_id = p_insight_id;

  RETURN json_build_object(
    'total_evidence', v_total_evidence,
    'validated_evidence', v_validated_evidence,
    'low_relevance_count', v_low_relevance_count,
    'low_relevance_percentage',
      CASE
        WHEN v_total_evidence > 0
        THEN ROUND((v_low_relevance_count::NUMERIC / v_total_evidence::NUMERIC * 100), 1)
        ELSE 0
      END,
    'avg_relevance_score', ROUND(v_avg_relevance_score::NUMERIC, 3),
    'min_relevance_score', ROUND(v_min_relevance_score::NUMERIC, 3)
  );
END;
$$;

COMMENT ON FUNCTION get_insight_validation_stats(UUID) IS 
  'Calculate validation statistics for an insight including relevance scores and low-relevance percentage. '
  'Returns: total_evidence, validated_evidence, low_relevance_count, low_relevance_percentage, avg/min scores.';

GRANT EXECUTE ON FUNCTION get_insight_validation_stats(UUID) TO authenticated;

-- ============================================================================
-- UPDATED_AT TRIGGERS FOR CORE TABLES
-- ============================================================================
-- Adds automatic updated_at timestamp triggers to core tables.
-- Uses the update_updated_at_column() trigger function defined elsewhere.
-- IDEMPOTENCY: Uses DROP TRIGGER IF EXISTS before CREATE TRIGGER.
-- ============================================================================

-- COMPANIES TABLE
DROP TRIGGER IF EXISTS update_companies_updated_at ON companies;
CREATE TRIGGER update_companies_updated_at
  BEFORE UPDATE ON companies
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- USERS TABLE
DROP TRIGGER IF EXISTS update_users_updated_at ON users;
CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- INTEGRATIONS TABLE
DROP TRIGGER IF EXISTS update_integrations_updated_at ON integrations;
CREATE TRIGGER update_integrations_updated_at
  BEFORE UPDATE ON integrations
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- CALLS TABLE
DROP TRIGGER IF EXISTS update_calls_updated_at ON calls;
CREATE TRIGGER update_calls_updated_at
  BEFORE UPDATE ON calls
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- SYNC_LOCKS TABLE
DROP TRIGGER IF EXISTS update_sync_locks_updated_at ON sync_locks;
CREATE TRIGGER update_sync_locks_updated_at
  BEFORE UPDATE ON sync_locks
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- CRM_ACCOUNTS TABLE
DROP TRIGGER IF EXISTS update_crm_accounts_updated_at ON crm_accounts;
CREATE TRIGGER update_crm_accounts_updated_at
  BEFORE UPDATE ON crm_accounts
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- PRODUCT_AREAS TABLE
DROP TRIGGER IF EXISTS update_product_areas_updated_at ON product_areas;
CREATE TRIGGER update_product_areas_updated_at
  BEFORE UPDATE ON product_areas
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- EMBEDDING_BACKFILL_PROGRESS TABLE
DROP TRIGGER IF EXISTS update_embedding_backfill_progress_updated_at ON embedding_backfill_progress;
CREATE TRIGGER update_embedding_backfill_progress_updated_at
  BEFORE UPDATE ON embedding_backfill_progress
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- EVIDENCE TABLE
DROP TRIGGER IF EXISTS update_evidence_updated_at ON evidence;
CREATE TRIGGER update_evidence_updated_at
  BEFORE UPDATE ON evidence
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- INSIGHTS TABLE
DROP TRIGGER IF EXISTS update_insights_updated_at ON insights;
CREATE TRIGGER update_insights_updated_at
  BEFORE UPDATE ON insights
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- STUCK PENDING DEDUP INSIGHTS RPC
-- ============================================================================
-- Returns insights with pending_dedup=true grouped by company for monitoring.
-- Used by admin observability endpoint for monitoring deduplication failures.
-- ============================================================================

CREATE OR REPLACE FUNCTION get_stuck_pending_dedup_insights()
RETURNS TABLE (
  company_id uuid,
  company_name text,
  stuck_count bigint,
  oldest_created timestamptz,
  minutes_stuck integer
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT 
    i.company_id,
    c.name AS company_name,
    COUNT(*) AS stuck_count,
    MIN(i.created_at) AS oldest_created,
    EXTRACT(EPOCH FROM (NOW() - MIN(i.created_at)))::integer / 60 AS minutes_stuck
  FROM insights i
  INNER JOIN companies c ON c.id = i.company_id
  WHERE i.pending_dedup = true
  GROUP BY i.company_id, c.name
  ORDER BY 
    -- Sort by severity: critical first (>= 60 min), then warning (>= 30 min), then normal
    CASE 
      WHEN EXTRACT(EPOCH FROM (NOW() - MIN(i.created_at)))::integer / 60 >= 60 THEN 0
      WHEN EXTRACT(EPOCH FROM (NOW() - MIN(i.created_at)))::integer / 60 >= 30 THEN 1
      ELSE 2
    END,
    -- Then by stuck count descending
    COUNT(*) DESC;
$$;

-- Grant execute permission to service_role only (admin observability endpoints use service role client)
GRANT EXECUTE ON FUNCTION get_stuck_pending_dedup_insights() TO service_role;

COMMENT ON FUNCTION get_stuck_pending_dedup_insights() IS 
  'Returns insights stuck in pending_dedup=true state grouped by company. Used by admin observability endpoint for monitoring deduplication failures.';

-- ============================================================================
-- ANALYTICS PROFILE RPC
-- ============================================================================
-- Consolidated RPC to fetch all analytics-related user and company data in a
-- single database call. Replaces 4+ sequential queries in AnalyticsProvider.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_analytics_profile(p_auth_id UUID)
RETURNS TABLE (
  -- User fields
  user_full_name TEXT,
  user_role TEXT,
  user_created_at TIMESTAMPTZ,
  
  -- Company fields
  company_id UUID,
  company_name TEXT,
  company_slug TEXT,
  company_subscription_tier TEXT,
  company_subscription_status TEXT,
  company_created_at TIMESTAMPTZ,
  
  -- Context fields (cast VARCHAR to TEXT for consistency)
  industry TEXT,
  
  -- Integration stats
  integration_count BIGINT,
  has_fireflies BOOLEAN,
  has_zoom BOOLEAN,
  has_tally BOOLEAN,
  has_google_sheets BOOLEAN,
  
  -- Insight/Evidence counts
  insight_count BIGINT,
  evidence_count BIGINT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_id UUID;
  v_integration_count BIGINT;
  v_has_fireflies BOOLEAN;
  v_has_zoom BOOLEAN;
  v_has_tally BOOLEAN;
  v_has_google_sheets BOOLEAN;
BEGIN
  -- SECURITY: Ensure caller can only access their own profile
  -- auth.uid() returns NULL for service_role, so service_role bypasses this check
  IF auth.uid() IS NOT NULL THEN
    IF p_auth_id IS NULL OR p_auth_id != auth.uid() THEN
      RAISE EXCEPTION 'Access denied: cannot access another user''s profile';
    END IF;
  END IF;

  -- Get the user's company_id first for subsequent queries
  SELECT u.company_id INTO v_company_id
  FROM public.users u
  WHERE u.auth_id = p_auth_id;
  
  -- If user doesn't exist or has no company, return empty result
  IF v_company_id IS NULL THEN
    RETURN;
  END IF;

  -- Pre-compute integration stats in a single aggregated query
  -- This consolidates 5 subqueries (COUNT + 4 EXISTS) into 1
  SELECT 
    COUNT(*) FILTER (WHERE i.status = 'active')::BIGINT,
    BOOL_OR(i.provider = 'fireflies' AND i.status = 'active'),
    BOOL_OR(i.provider = 'zoom' AND i.status = 'active'),
    BOOL_OR(i.provider = 'tally' AND i.status = 'active'),
    BOOL_OR(i.provider = 'google_sheets' AND i.status = 'active')
  INTO 
    v_integration_count,
    v_has_fireflies,
    v_has_zoom,
    v_has_tally,
    v_has_google_sheets
  FROM public.integrations i
  WHERE i.company_id = v_company_id;

  -- Return all analytics data
  RETURN QUERY
  SELECT
    -- User fields
    u.full_name AS user_full_name,
    u.role AS user_role,
    u.created_at AS user_created_at,
    
    -- Company fields
    c.id AS company_id,
    c.name AS company_name,
    c.slug AS company_slug,
    c.subscription_tier AS company_subscription_tier,
    c.subscription_status AS company_subscription_status,
    c.created_at AS company_created_at,
    
    -- Context fields (cast VARCHAR(100) to TEXT for consistency)
    ctx.industry::TEXT AS industry,
    
    -- Pre-computed integration stats (1 query instead of 5)
    COALESCE(v_integration_count, 0) AS integration_count,
    COALESCE(v_has_fireflies, FALSE) AS has_fireflies,
    COALESCE(v_has_zoom, FALSE) AS has_zoom,
    COALESCE(v_has_tally, FALSE) AS has_tally,
    COALESCE(v_has_google_sheets, FALSE) AS has_google_sheets,
    
    -- Counts (these remain as subqueries - different tables)
    (
      SELECT COUNT(*)::BIGINT
      FROM public.insights ins
      WHERE ins.company_id = v_company_id
    ) AS insight_count,
    (
      SELECT COUNT(*)::BIGINT
      FROM public.evidence e
      WHERE e.company_id = v_company_id
    ) AS evidence_count
    
  FROM public.users u
  LEFT JOIN public.companies c ON c.id = u.company_id
  LEFT JOIN public.company_contexts ctx ON ctx.company_id = u.company_id AND ctx.is_active = TRUE
  WHERE u.auth_id = p_auth_id;
END;
$$;

COMMENT ON FUNCTION public.get_analytics_profile IS
  'Consolidated RPC for analytics user identification. Returns user profile, company data, '
  'context, integration stats, and insight/evidence counts in a single call. '
  'SECURITY: Validates p_auth_id matches auth.uid() for authenticated users; '
  'service_role bypasses this check. Used by AnalyticsProvider to reduce auth flow latency. '
  'OPTIMIZATION: Integration stats computed via single aggregated query with FILTER clauses.';

-- Revoke from PUBLIC first (implicit inclusion of all roles)
REVOKE EXECUTE ON FUNCTION public.get_analytics_profile FROM public;
-- Explicit revoke from anon
REVOKE EXECUTE ON FUNCTION public.get_analytics_profile FROM anon;
-- Grant to authenticated and service_role
GRANT EXECUTE ON FUNCTION public.get_analytics_profile TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_analytics_profile TO service_role;
