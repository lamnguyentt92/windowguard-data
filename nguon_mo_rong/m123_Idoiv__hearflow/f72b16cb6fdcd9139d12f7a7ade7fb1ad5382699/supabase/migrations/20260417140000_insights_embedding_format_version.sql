-- Add embedding_format_version to insights so the re-embedding backfill and
-- the cross-category dedup pre-pass can tell which cluster embeddings were
-- produced with the legacy `"{category}: "` prefix vs. the new prefix-less
-- format.
--
-- Context:
--   - `INSIGHT_EMBEDDING_INCLUDE_CATEGORY` now defaults to false, so new
--     insights are embedded as `"{title}. Evidence: {quote}"` instead of
--     `"{category}: {title}. Evidence: {quote}"`.
--   - Pre-migration rows carry the prefix penalty (~0.05 cosine), which can
--     drop true cross-category paraphrases below CLUSTER_GRAY_ZONE_MIN=0.88
--     and make the pre-pass miss them.
--   - The backfill task (`reembedInsightsWithoutCategoryPrefix`) scans rows
--     at format version 1, recomputes the embedding without the prefix, and
--     stamps the row at format version 2. Once a company is fully backfilled,
--     the cross-category pre-pass operates on a homogeneous v2 space.
--
-- Rows ALREADY in the table keep the DEFAULT 1 set by the first ALTER, so
-- nothing is silently reclassified. We then flip the column default to 2
-- so future INSERTs (including the find_or_create_insight RPC below and
-- tests / manual writes that don't pass the new column) get the correct
-- value without requiring every caller to plumb the flag.

ALTER TABLE insights
  ADD COLUMN IF NOT EXISTS embedding_format_version smallint NOT NULL DEFAULT 1;

COMMENT ON COLUMN insights.embedding_format_version IS
  'Format of the text used to generate insights.embedding. '
  '1 = legacy ("{category}: {title}. Evidence: {quote}"). '
  '2 = current ("{title}. Evidence: {quote}", no category prefix). '
  'Set by the embedding write path or the reembed backfill task; '
  'consumed by the cross-category dedup pre-pass to avoid mixing formats.';

-- Flip the default AFTER the column add so pre-existing rows stay at 1
-- while new inserts default to 2.
ALTER TABLE insights
  ALTER COLUMN embedding_format_version SET DEFAULT 2;

-- Partial index used by the backfill task to page through remaining v1 rows.
-- Matches the exact predicate in reembedInsights.ts so the scan is O(log n).
CREATE INDEX IF NOT EXISTS idx_insights_embedding_v1_backfill
  ON insights (company_id, id)
  WHERE embedding_format_version = 1
    AND status = 'active'
    AND embedding IS NOT NULL;

-- Extend find_or_create_insight() to accept the embedding format version so
-- the non-gray-zone clustering path stamps rows correctly at insert time.
-- Follows the same DROP-then-CREATE pattern as
-- 20260416120000_add_insights_from_backfill.sql: adding a default-valued
-- parameter would leave two overloads and make callers ambiguous, so we
-- drop the 7-arg signature and replace it with an 8-arg version.
DROP FUNCTION IF EXISTS find_or_create_insight(
  uuid,
  extensions.vector,
  float,
  text,
  evidence_category,
  boolean,
  boolean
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
RETURNS uuid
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
    RETURN v_insight_id;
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

  RETURN v_insight_id;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_or_create_insight IS
  'Find or create an insight for clustering using HNSW KNN pattern. '
  'Default threshold is 0.88 for enriched embeddings. '
  'Acquires advisory lock per company to prevent duplicate inserts. '
  'Requires worker context via set_worker_context(). '
  'p_from_backfill: true excludes the row from monthly quota counts. '
  'p_embedding_format_version: 1=legacy category-prefixed text, 2=current '
  'prefix-less text. Defaults to 2; the caller should pass 1 only when it '
  'explicitly generated the embedding with the legacy format.';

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
