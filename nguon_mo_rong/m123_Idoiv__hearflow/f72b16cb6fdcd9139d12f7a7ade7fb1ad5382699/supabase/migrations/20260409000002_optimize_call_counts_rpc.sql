-- ============================================================================
-- Optimize get_call_counts_by_provider: use COUNT(*) instead of row-per-signal
-- ============================================================================
-- Problem: The previous implementation materializes one CTE row per completed
-- signal across 4 tables (SELECT provider, 1 AS cnt ... UNION ALL), then
-- SUM(cnt) GROUP BY. For companies with 100K+ completed signals, the CTE
-- creates 100K+ intermediate rows before aggregation — extremely slow.
--
-- Fix: Push COUNT(*) down into each branch so the CTE produces at most
-- ~10 rows (one per provider per table), then SUM across those.
-- Same function signature and return type — no caller changes needed.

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
    -- Calls from Fireflies, Zoom, etc. (only completed) — pre-aggregated per provider
    SELECT c.provider AS source_provider, COUNT(*)::BIGINT AS cnt
    FROM calls c
    WHERE c.company_id = p_company_id
      AND c.processing_status = 'completed'
    GROUP BY c.provider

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
  'Returns count of completed signals per provider for a company. Includes calls, form submissions, sheet submissions, and CSV submissions. Only counts rows with processing_status = completed to align with dashboard metrics. Uses pre-aggregated COUNT(*) per table for efficiency.';

-- Security hardening: restrict execution to authenticated and service_role only
REVOKE EXECUTE ON FUNCTION public.get_call_counts_by_provider FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_call_counts_by_provider TO authenticated, service_role;
