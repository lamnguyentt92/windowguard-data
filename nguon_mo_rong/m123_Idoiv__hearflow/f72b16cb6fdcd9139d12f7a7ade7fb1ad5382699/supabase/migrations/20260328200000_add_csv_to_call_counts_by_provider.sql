-- ============================================================================
-- Add CSV submissions to get_call_counts_by_provider
-- ============================================================================
-- Problem: The source breakdown widget on the dashboard only shows sources from
-- the integrations table (Fireflies, Zoom, Tally, Google Sheets, etc.).
-- CSV uploads are stored separately in csv_submissions and were never included
-- in the get_call_counts_by_provider RPC, so "CSV" never appears as a source.
--
-- Fix: Add a UNION ALL branch for csv_submissions with provider = 'csv_upload'
-- to match the SourceBadge component's PROVIDER_DISPLAY key.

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
  WITH all_signals AS (
    -- Calls from Fireflies, Zoom, etc. (only completed)
    SELECT c.provider AS source_provider, 1 AS cnt
    FROM calls c
    WHERE c.company_id = p_company_id
      AND c.processing_status = 'completed'

    UNION ALL

    -- Form submissions from Tally (only completed)
    SELECT 'tally'::TEXT AS source_provider, 1 AS cnt
    FROM form_submissions fs
    WHERE fs.company_id = p_company_id
      AND fs.processing_status = 'completed'

    UNION ALL

    -- Sheet submissions from Google Sheets (only completed)
    SELECT 'google_sheets'::TEXT AS source_provider, 1 AS cnt
    FROM sheet_submissions ss
    WHERE ss.company_id = p_company_id
      AND ss.processing_status = 'completed'

    UNION ALL

    -- CSV submissions from CSV uploads (only completed)
    SELECT 'csv_upload'::TEXT AS source_provider, 1 AS cnt
    FROM csv_submissions cs
    WHERE cs.company_id = p_company_id
      AND cs.processing_status = 'completed'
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
  'Returns count of completed signals per provider for a company. Includes calls, form submissions, sheet submissions, and CSV submissions. Only counts rows with processing_status = completed to align with dashboard metrics.';
