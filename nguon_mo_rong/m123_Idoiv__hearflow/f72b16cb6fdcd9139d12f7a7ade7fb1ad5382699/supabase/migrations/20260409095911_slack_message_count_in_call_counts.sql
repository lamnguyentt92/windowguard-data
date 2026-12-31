-- ============================================================================
-- Count individual Slack messages instead of transcript rows
-- ============================================================================
-- Problem: Slack messages are grouped into thread/daily-batch transcripts,
-- so one row in `calls` may represent 5-50 individual messages. The
-- get_call_counts_by_provider RPC returns COUNT(*) which under-reports
-- the true number of Slack messages ingested (e.g. shows "1 message"
-- when 15 messages were processed).
--
-- Fix: For provider='slack', SUM the metadata->>'messageCount' values
-- (falling back to COUNT(*) when metadata is missing for legacy rows).
-- All other providers continue using COUNT(*).
-- ============================================================================

-- Step 1: No backfill for legacy Slack rows.
-- The RPC uses COALESCE(metadata->>'messageCount', 1) which correctly
-- falls back to 1 per transcript row for legacy records that lack the
-- messageCount metadata key. This is more accurate than attempting a
-- heuristic line-count which would overcount (counting all text lines,
-- not just speaker turns). New Slack ingestion code sets messageCount
-- accurately at write time; legacy rows degrade gracefully.

-- Step 2: Update the RPC to use SUM(messageCount) for Slack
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
  -- Validate input
  IF p_company_id IS NULL THEN
    RAISE EXCEPTION 'Company ID must not be null';
  END IF;

  -- SECURITY: Verify the calling user belongs to this company
  -- service_role bypasses check (used by workers)
  IF current_setting('role', true) != 'service_role' THEN
    SELECT u.company_id INTO v_caller_company_id
    FROM users u WHERE u.auth_id = auth.uid();

    IF v_caller_company_id IS NULL OR v_caller_company_id != p_company_id THEN
      RAISE EXCEPTION 'Access denied: you do not belong to this company';
    END IF;
  END IF;

  RETURN QUERY
  WITH counts AS (
    -- Non-Slack calls (Fireflies, Zoom, etc.) — COUNT(*) as before
    SELECT c.provider AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM calls c
    WHERE c.company_id = p_company_id
      AND c.processing_status = 'completed'
      AND c.provider != 'slack'
    GROUP BY c.provider

    UNION ALL

    -- Slack: sum individual message counts from metadata.
    -- Each row contributes its messageCount, or 1 for legacy rows
    -- that don't have the metadata key yet.
    SELECT
      'slack'::TEXT AS source_provider,
      SUM(COALESCE((c.metadata->>'messageCount')::INT, 1))::BIGINT AS cnt
    FROM calls c
    WHERE c.company_id = p_company_id
      AND c.processing_status = 'completed'
      AND c.provider = 'slack'
    HAVING COUNT(*) > 0

    UNION ALL

    -- Form submissions from Tally (only completed)
    SELECT 'tally'::TEXT AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM form_submissions fs
    WHERE fs.company_id = p_company_id
      AND fs.processing_status = 'completed'

    UNION ALL

    -- Sheet submissions from Google Sheets (only completed)
    SELECT 'google_sheets'::TEXT AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM sheet_submissions ss
    WHERE ss.company_id = p_company_id
      AND ss.processing_status = 'completed'

    UNION ALL

    -- CSV submissions from CSV uploads (only completed)
    SELECT 'csv_upload'::TEXT AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM csv_submissions cs
    WHERE cs.company_id = p_company_id
      AND cs.processing_status = 'completed'
  )
  SELECT
    source_provider AS provider,
    SUM(cnt)::BIGINT AS call_count
  FROM counts
  GROUP BY source_provider
  ORDER BY source_provider;
END;
$$;

COMMENT ON FUNCTION public.get_call_counts_by_provider IS
  'Returns count of completed signals per provider for a company. For Slack, sums individual message counts from calls.metadata.messageCount instead of counting transcript rows. Includes calls, form submissions, sheet submissions, and CSV submissions.';

-- Security hardening: restrict execution to authenticated and service_role only
REVOKE EXECUTE ON FUNCTION public.get_call_counts_by_provider FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_call_counts_by_provider TO authenticated, service_role;
