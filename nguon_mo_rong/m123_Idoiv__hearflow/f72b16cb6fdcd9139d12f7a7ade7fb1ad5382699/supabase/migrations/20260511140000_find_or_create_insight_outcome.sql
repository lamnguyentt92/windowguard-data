-- Extend find_or_create_insight to return (insight_id, outcome) so callers
-- can emit an OTel counter on dedup behaviour. Postgres requires DROP first
-- when the OUT signature changes; the 8-arg input signature stays identical
-- to 20260417140000_insights_embedding_format_version.sql.
--
-- Outcome enum:
--   'reused'  — HNSW similarity > threshold; existing row id returned.
--   'created' — no match above threshold; new insights row inserted.
--
-- Note: the gray-zone LLM nuance check runs OUTSIDE this RPC in the worker
-- cluster step (clusterInsightsStep.ts → createInsightCluster). The RPC
-- itself never emits 'gray_zone_needs_llm'.
--
-- ROLLBACK: restore the prior signature by reapplying
-- 20260417140000_insights_embedding_format_version.sql's CREATE block (which
-- returns plain uuid). Callers would need to revert to `SELECT
-- find_or_create_insight(...)` and stop reading the outcome column.

DROP FUNCTION IF EXISTS find_or_create_insight(
  uuid,
  extensions.vector,
  float,
  text,
  evidence_category,
  boolean,
  boolean,
  smallint
);

CREATE FUNCTION find_or_create_insight(
  p_company_id uuid,
  p_embedding extensions.vector(2000),
  p_similarity_threshold float DEFAULT 0.88,
  p_default_title text DEFAULT 'Untitled Insight',
  p_category evidence_category DEFAULT NULL,
  p_same_category_only boolean DEFAULT true,
  p_from_backfill boolean DEFAULT false,
  p_embedding_format_version smallint DEFAULT 2
)
RETURNS TABLE(insight_id uuid, outcome text)
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_insight_id uuid;
  v_worker_context TEXT;
  v_similarity float;
BEGIN
  v_worker_context := current_setting('app.worker_company_id', true);

  IF v_worker_context IS NULL OR v_worker_context = '' THEN
    RAISE EXCEPTION 'Worker context required: app.worker_company_id must be set';
  END IF;

  IF v_worker_context::UUID != p_company_id THEN
    RAISE EXCEPTION 'Company ID mismatch: worker context=%, param=%', v_worker_context, p_company_id;
  END IF;

  PERFORM pg_advisory_xact_lock(hashtext(p_company_id::text));
  PERFORM set_config('hnsw.ef_search', '100', true);

  SELECT
    i.id,
    (1 - (i.embedding <=> p_embedding))::float
  INTO v_insight_id, v_similarity
  FROM insights i
  WHERE i.company_id = p_company_id
    AND i.status = 'active'
    AND i.embedding IS NOT NULL
    AND (
      NOT p_same_category_only
      OR p_category IS NULL
      OR i.category = p_category
    )
  ORDER BY i.embedding <=> p_embedding
  LIMIT 1;

  IF v_insight_id IS NOT NULL AND v_similarity > p_similarity_threshold THEN
    insight_id := v_insight_id;
    outcome    := 'reused';
    RETURN NEXT;
    RETURN;
  END IF;

  INSERT INTO insights (
    company_id,
    title,
    category,
    embedding,
    evidence_count,
    from_backfill,
    embedding_format_version
  ) VALUES (
    p_company_id,
    p_default_title,
    p_category,
    p_embedding,
    0,
    p_from_backfill,
    p_embedding_format_version
  )
  RETURNING id INTO v_insight_id;

  insight_id := v_insight_id;
  outcome    := 'created';
  RETURN NEXT;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_or_create_insight IS
  'Find-or-create an insight cluster via HNSW KNN. '
  'Returns (insight_id, outcome) where outcome is "reused" for a similarity '
  'hit > threshold or "created" for a fresh insert. The gray-zone LLM nuance '
  'check runs OUTSIDE this RPC in the cluster step (clusterInsightsStep.ts) — '
  'this function never emits "gray_zone_needs_llm". '
  'Acquires per-company advisory lock to prevent duplicate inserts. '
  'Requires worker context via set_worker_context(). '
  'p_from_backfill: true excludes the row from monthly quota counts. '
  'p_embedding_format_version: 1=legacy category-prefixed text, 2=current '
  'prefix-less text. Defaults to 2; callers should pass 1 only when they '
  'explicitly generated the embedding with the legacy format.';

-- SECURITY DEFINER grant management — explicit REVOKE then targeted GRANT
-- to service_role only. Worker context is checked inside the function body,
-- but caller-supplied IDs (p_company_id) make broad authenticated/anon
-- grants unsafe — the worker harness must call this via the service-role
-- client which holds the verified company context.
REVOKE ALL ON FUNCTION find_or_create_insight(
  uuid,
  extensions.vector,
  float,
  text,
  evidence_category,
  boolean,
  boolean,
  smallint
) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION find_or_create_insight(
  uuid,
  extensions.vector,
  float,
  text,
  evidence_category,
  boolean,
  boolean,
  smallint
) FROM anon;
REVOKE EXECUTE ON FUNCTION find_or_create_insight(
  uuid,
  extensions.vector,
  float,
  text,
  evidence_category,
  boolean,
  boolean,
  smallint
) FROM authenticated;
GRANT EXECUTE ON FUNCTION find_or_create_insight(
  uuid,
  extensions.vector,
  float,
  text,
  evidence_category,
  boolean,
  boolean,
  smallint
) TO service_role;
