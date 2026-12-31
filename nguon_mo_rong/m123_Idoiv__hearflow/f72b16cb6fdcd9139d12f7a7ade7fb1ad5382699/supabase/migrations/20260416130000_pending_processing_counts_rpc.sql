-- ============================================================================
-- RPC: pending/processing signal counts per provider
-- ============================================================================
-- The syncing banner is driven by `isActivelyBackfilling()` which only
-- captures the initial-ingestion phase (fetching records from a provider).
-- After ingestion finishes, rows sit in `calls` / `form_submissions` /
-- `sheet_submissions` / `csv_submissions` with `processing_status IN
-- ('pending','processing')` until the AI pipeline processes them into
-- insights.
--
-- For providers that push large volumes (HubSpot tickets, Slack messages)
-- the ingestion finishes in seconds but AI processing can take minutes —
-- leaving the banner blank even though the user is actively waiting on
-- insights. This RPC lets the status endpoint surface that "still
-- analyzing" phase per provider so the banner can include them.
--
-- Returns COUNT(*) per provider of rows where processing_status is
-- 'pending' or 'processing'. Mirrors the table coverage of
-- get_call_counts_by_provider (calls, form_submissions, sheet_submissions,
-- csv_submissions) so the two counts are directly comparable.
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

  -- SECURITY: Verify the calling user belongs to this company.
  -- service_role bypasses check (used by workers).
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
  'or in progress. Used by the syncing banner to keep providers visible while '
  'their records finish analysis, even after the initial ingest backfill '
  'completes.';

REVOKE EXECUTE ON FUNCTION public.get_pending_processing_counts_by_provider FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_pending_processing_counts_by_provider(UUID)
  TO authenticated, service_role;
