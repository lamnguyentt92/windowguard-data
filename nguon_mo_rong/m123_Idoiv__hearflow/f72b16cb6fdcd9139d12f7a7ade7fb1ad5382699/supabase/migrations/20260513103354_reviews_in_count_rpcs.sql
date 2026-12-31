-- Migration: Add review_submissions to the per-provider count RPCs
-- Purpose: Without this, the dashboard "Connect a data source" checklist,
--          the syncing banner, and the integrations directory all stay blind
--          to review uploads — so users who upload reviews still see the
--          "no data source connected" empty state.
--
-- Review submissions attribute by source_metadata->>'provider', not by a
-- hard-coded label, so:
--   * Scraper-origin rows count toward `app_store_reviews`,
--     `google_play_reviews`, or `reddit_reviews` per scraper.
--   * Manual `.txt` uploads count toward `reviews_upload`.
--
-- Touches:
--   - get_call_counts_by_provider           (completed-row counts per provider)
--   - get_pending_processing_counts_by_provider (pending/processing per provider)

BEGIN;

-- ============================================================================
-- get_call_counts_by_provider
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
DECLARE
  v_caller_company_id UUID;
BEGIN
  IF p_company_id IS NULL THEN
    RAISE EXCEPTION 'Company ID must not be null';
  END IF;

  IF current_setting('role', true) != 'service_role' THEN
    SELECT u.company_id INTO v_caller_company_id
    FROM users u WHERE u.auth_id = auth.uid();

    IF v_caller_company_id IS NULL OR v_caller_company_id != p_company_id THEN
      RAISE EXCEPTION 'Access denied: you do not belong to this company';
    END IF;
  END IF;

  RETURN QUERY
  WITH all_signals AS (
    SELECT c.provider AS source_provider, 1 AS cnt
    FROM calls c
    WHERE c.company_id = p_company_id
      AND c.processing_status = 'completed'

    UNION ALL

    SELECT 'tally'::TEXT AS source_provider, 1 AS cnt
    FROM form_submissions fs
    WHERE fs.company_id = p_company_id
      AND fs.processing_status = 'completed'

    UNION ALL

    SELECT 'google_sheets'::TEXT AS source_provider, 1 AS cnt
    FROM sheet_submissions ss
    WHERE ss.company_id = p_company_id
      AND ss.processing_status = 'completed'

    UNION ALL

    SELECT 'csv_upload'::TEXT AS source_provider, 1 AS cnt
    FROM csv_submissions cs
    WHERE cs.company_id = p_company_id
      AND cs.processing_status = 'completed'

    UNION ALL

    -- Review submissions attribute by source_metadata->>'provider' so
    -- scraper-origin rows count toward their specific provider
    -- (app_store_reviews / google_play_reviews / reddit_reviews) while
    -- manual .txt uploads count toward reviews_upload. The COALESCE
    -- fallback is defensive — rows seeded before the split lack the
    -- field; treat them as legacy reviews_upload.
    SELECT
      COALESCE(rs.source_metadata->>'provider', 'reviews_upload')::TEXT AS source_provider,
      1 AS cnt
    FROM review_submissions rs
    WHERE rs.company_id = p_company_id
      AND rs.processing_status = 'completed'
  )
  SELECT
    source_provider AS provider,
    SUM(cnt)::BIGINT AS call_count
  FROM all_signals
  GROUP BY source_provider
  ORDER BY source_provider;
END;
$$;

COMMENT ON FUNCTION public.get_call_counts_by_provider IS
  'Returns count of completed signals per provider for a company. Includes '
  'calls, form submissions, sheet submissions, CSV submissions, and review '
  'submissions. Review rows attribute via source_metadata->>provider so '
  'scrapers count toward the matching app_store_reviews / google_play_reviews '
  '/ reddit_reviews while manual uploads count toward reviews_upload.';

-- ============================================================================
-- get_pending_processing_counts_by_provider
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_pending_processing_counts_by_provider(
  p_company_id UUID
)
RETURNS TABLE (
  provider TEXT,
  pending_count BIGINT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller_company_id UUID;
BEGIN
  IF p_company_id IS NULL THEN
    RAISE EXCEPTION 'Company ID must not be null';
  END IF;

  IF current_setting('role', true) != 'service_role' THEN
    SELECT u.company_id INTO v_caller_company_id
    FROM users u WHERE u.auth_id = auth.uid();

    IF v_caller_company_id IS NULL OR v_caller_company_id != p_company_id THEN
      RAISE EXCEPTION 'Access denied: you do not belong to this company';
    END IF;
  END IF;

  RETURN QUERY
  WITH counts AS (
    SELECT c.provider AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM calls c
    WHERE c.company_id = p_company_id
      AND c.processing_status IN ('pending', 'processing')
    GROUP BY c.provider

    UNION ALL

    SELECT 'tally'::TEXT AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM form_submissions fs
    WHERE fs.company_id = p_company_id
      AND fs.processing_status IN ('pending', 'processing')

    UNION ALL

    SELECT 'google_sheets'::TEXT AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM sheet_submissions ss
    WHERE ss.company_id = p_company_id
      AND ss.processing_status IN ('pending', 'processing')

    UNION ALL

    SELECT 'csv_upload'::TEXT AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM csv_submissions cs
    WHERE cs.company_id = p_company_id
      AND cs.processing_status IN ('pending', 'processing')

    UNION ALL

    -- Per-provider review attribution: same shape as the completed-counts
    -- RPC above. Grouped via the WITH (final GROUP BY) below.
    SELECT
      COALESCE(rs.source_metadata->>'provider', 'reviews_upload')::TEXT AS source_provider,
      COUNT(*)::BIGINT AS cnt
    FROM review_submissions rs
    WHERE rs.company_id = p_company_id
      AND rs.processing_status IN ('pending', 'processing')
    GROUP BY source_provider
  )
  SELECT
    source_provider AS provider,
    SUM(cnt)::BIGINT AS pending_count
  FROM counts
  WHERE cnt > 0
  GROUP BY source_provider
  ORDER BY source_provider;
END;
$$;

COMMENT ON FUNCTION public.get_pending_processing_counts_by_provider IS
  'Returns count of signals per provider whose AI processing is still pending '
  'or in progress. Includes calls, form/sheet/CSV/review submissions. Used by '
  'the syncing banner to keep providers visible while their records finish '
  'analysis, even after the initial ingest backfill completes.';

REVOKE EXECUTE ON FUNCTION public.get_pending_processing_counts_by_provider FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_pending_processing_counts_by_provider(UUID)
  TO authenticated, service_role;

COMMIT;
