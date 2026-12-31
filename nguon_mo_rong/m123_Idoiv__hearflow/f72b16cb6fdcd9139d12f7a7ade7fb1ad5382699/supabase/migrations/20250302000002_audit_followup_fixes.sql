-- ============================================================================
-- Migration: Audit Follow-up Fixes
-- ============================================================================
-- Addresses follow-up findings from the production readiness audit review:
--
-- 1. Advisory lock hash collision (H3 follow-up):
--    Use two-argument pg_advisory_xact_lock to avoid 32-bit hash collisions.
--
-- 2. signup_cleanup_company window (C1 follow-up):
--    Widen age check from 5 minutes to 15 minutes for slow connections.
-- ============================================================================


-- ============================================================================
-- 1. find_or_create_insight — Fix advisory lock hash collision
-- ============================================================================
-- Previously: hashtext(p_company_id::text) returns a 32-bit int. With many
-- companies, birthday-bound collision probability is non-trivial — two
-- different companies could share a lock key, serializing unrelated work.
--
-- Fix: Use two-argument pg_advisory_xact_lock with two independent int4
-- values derived from different halves of the UUID hex representation.
-- This gives 64 bits of lock space, making collisions negligible.
-- ============================================================================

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
  v_uuid_hex TEXT;
BEGIN
  -- Validate worker context is set (required for security)
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  -- H3 follow-up: Acquire advisory lock using two-argument form for 64-bit key space.
  -- Derives two independent int4 values from the first 16 hex chars of the UUID,
  -- avoiding the birthday-bound collision risk of the single-argument hashtext form.
  v_uuid_hex := replace(p_company_id::text, '-', '');
  PERFORM pg_advisory_xact_lock(
    ('x' || substr(v_uuid_hex, 1, 8))::bit(32)::int,
    ('x' || substr(v_uuid_hex, 9, 8))::bit(32)::int
  );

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
  'Acquires 64-bit advisory lock per company (two-arg form) to prevent duplicate inserts. '
  'Requires worker context to be set via set_worker_context().';


-- ============================================================================
-- 2. signup_cleanup_company — Widen age check to 15 minutes
-- ============================================================================
-- Previously: 5-minute window could be too tight for slow mobile connections
-- or SMTP delays during onboarding. 15 minutes provides the same protection
-- against accidental deletion of established companies while being more
-- resilient to real-world latency.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.signup_cleanup_company(p_company_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_company_created_at TIMESTAMPTZ;
  v_user_count INT;
BEGIN
  -- Verify the company exists and get its creation time
  SELECT created_at INTO v_company_created_at
  FROM companies
  WHERE id = p_company_id;

  IF v_company_created_at IS NULL THEN
    RAISE EXCEPTION 'Company not found: %', p_company_id;
  END IF;

  -- SECURITY: Only allow cleanup of recently created companies (within 15 minutes)
  -- This prevents accidental or malicious deletion of established companies.
  -- 15 minutes accommodates slow mobile connections and SMTP delays during onboarding.
  IF v_company_created_at < (now() - interval '15 minutes') THEN
    RAISE EXCEPTION 'Cannot cleanup company older than 15 minutes: %. Created at: %',
      p_company_id, v_company_created_at;
  END IF;

  -- SECURITY: Verify the company has at most 1 user (the one just created during onboarding)
  -- Prevents deletion if other users have been added somehow.
  SELECT COUNT(*) INTO v_user_count
  FROM users
  WHERE company_id = p_company_id;

  IF v_user_count > 1 THEN
    RAISE EXCEPTION 'Cannot cleanup company with % users: %', v_user_count, p_company_id;
  END IF;

  -- Safe to delete — CASCADE will clean up the single user and empty tables
  DELETE FROM companies WHERE id = p_company_id;
END;
$$;

-- Keep grant to service_role only (anon cannot call this)
GRANT EXECUTE ON FUNCTION public.signup_cleanup_company(UUID) TO service_role;
REVOKE EXECUTE ON FUNCTION public.signup_cleanup_company(UUID) FROM anon;
REVOKE EXECUTE ON FUNCTION public.signup_cleanup_company(UUID) FROM authenticated;
