-- ============================================================================
-- Security and Type Fixes Migration
-- Created: 2025-02-09
-- Purpose: Fix cross-tenant data leaks, missing REVOKEs, type cast errors,
--          and session-scoped worker context
-- ============================================================================

-- ============================================================================
-- F1: Fix batch_update_insights nonexistent ::insight_status cast
-- ============================================================================
-- The insights.status column uses a CHECK constraint, not a custom enum type.
-- Cast to ::text instead; the CHECK constraint on the column validates values.

CREATE OR REPLACE FUNCTION batch_update_insights(
  p_updates jsonb,
  p_company_id uuid
) RETURNS TABLE(
  insight_id uuid,
  success boolean,
  error_message text
)
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
  v_update record;
BEGIN
  -- Validate inputs
  IF p_updates IS NULL OR jsonb_array_length(p_updates) = 0 THEN
    RETURN;
  END IF;

  -- Process each update in the batch
  FOR v_update IN
    SELECT
      (item->>'id')::uuid as id,
      item->>'title' as title,
      item->>'description' as description,
      item->>'status' as status,
      (item->>'product_area_id')::uuid as product_area_id,
      (item->>'needs_review')::boolean as needs_review,
      item->>'review_reason' as review_reason
    FROM jsonb_array_elements(p_updates) as item
  LOOP
    BEGIN
      UPDATE insights
      SET
        title = COALESCE(v_update.title, title),
        description = COALESCE(v_update.description, description),
        status = COALESCE(v_update.status::text, status),
        product_area_id = COALESCE(v_update.product_area_id, product_area_id),
        needs_review = COALESCE(v_update.needs_review, needs_review),
        review_reason = COALESCE(v_update.review_reason, review_reason),
        updated_at = now()
      WHERE id = v_update.id
        AND company_id = p_company_id;

      IF FOUND THEN
        insight_id := v_update.id;
        success := true;
        error_message := NULL;
        RETURN NEXT;
      ELSE
        insight_id := v_update.id;
        success := false;
        error_message := 'Not found or access denied';
        RETURN NEXT;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      insight_id := v_update.id;
      success := false;
      error_message := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$$;

-- ============================================================================
-- F6: Add missing REVOKE for decrypt_credentials
-- ============================================================================
-- encrypt_credentials has REVOKE ALL FROM public, anon, authenticated.
-- decrypt_credentials was missing this REVOKE. PostgreSQL grants EXECUTE
-- to public by default on new functions, so without REVOKE any authenticated
-- user could call decrypt_credentials.

REVOKE ALL ON FUNCTION decrypt_credentials(bytea, text) FROM public, anon, authenticated;

-- ============================================================================
-- F7: Fix get_insight_validation_stats cross-tenant data leak
-- ============================================================================
-- Original: SECURITY DEFINER function queries evidence by insight_id with
-- no company_id filter. Any authenticated user who guesses an insight UUID
-- from another company can read its validation stats.
-- Fix: Add ownership check via auth.uid() -> users.company_id.

CREATE OR REPLACE FUNCTION get_insight_validation_stats(p_insight_id UUID)
RETURNS JSON
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_company_id UUID;
  v_insight_company_id UUID;
  v_total_evidence INT;
  v_validated_evidence INT;
  v_low_relevance_count INT;
  v_avg_relevance_score FLOAT;
  v_min_relevance_score FLOAT;
BEGIN
  -- SECURITY: Verify the caller owns this insight
  -- service_role bypasses check (used by workers)
  IF current_setting('role', true) != 'service_role' THEN
    SELECT u.company_id INTO v_caller_company_id
    FROM public.users u WHERE u.auth_id = auth.uid();

    SELECT i.company_id INTO v_insight_company_id
    FROM public.insights i WHERE i.id = p_insight_id;

    IF v_caller_company_id IS NULL OR v_insight_company_id IS NULL
       OR v_caller_company_id != v_insight_company_id THEN
      RAISE EXCEPTION 'Access denied: insight does not belong to your company';
    END IF;
  END IF;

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
  FROM public.evidence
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

-- ============================================================================
-- F8: Fix get_call_counts_by_provider missing ownership check
-- ============================================================================
-- Original: SECURITY DEFINER function accepts p_company_id with no
-- verification that the caller belongs to that company.
-- Fix: Verify auth.uid() -> users.company_id matches p_company_id.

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

-- ============================================================================
-- F11: Fix set_worker_context session-scoped settings
-- ============================================================================
-- Original: set_config(..., false) = session-scoped. With connection pooling,
-- Company A's worker context persists for Company B's next request.
-- Fix: set_config(..., true) = transaction-local.
-- IMPORTANT: All callers must wrap subsequent queries in the same transaction.

CREATE OR REPLACE FUNCTION set_worker_context(
  p_company_id UUID,
  p_worker_id TEXT
)
RETURNS VOID
SET search_path = public
AS $$
BEGIN
  PERFORM set_config('app.worker_company_id', p_company_id::TEXT, true);
  PERFORM set_config('app.worker_id', p_worker_id, true);
  PERFORM set_config('app.worker_timestamp', NOW()::TEXT, true);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Permissions unchanged (already correctly restricted to service_role)
-- REVOKE ALL ON FUNCTION set_worker_context(UUID, TEXT) FROM public, anon, authenticated;
-- GRANT EXECUTE ON FUNCTION set_worker_context(UUID, TEXT) TO service_role;

-- ============================================================================
-- Comments
-- ============================================================================
COMMENT ON FUNCTION batch_update_insights IS
  'Batch update multiple insights in a single operation. Performance optimization to replace N+1 pattern. Fixed: uses ::text cast instead of nonexistent ::insight_status type.';

COMMENT ON FUNCTION get_insight_validation_stats(UUID) IS
  'Calculate validation statistics for an insight. Fixed: includes company ownership check to prevent cross-tenant access.';

COMMENT ON FUNCTION public.get_call_counts_by_provider IS
  'Returns count of signals per provider for a company. Fixed: includes company membership check to prevent unauthorized access.';

COMMENT ON FUNCTION set_worker_context IS
  'Set worker context for service role operations. Fixed: uses transaction-local settings to prevent cross-tenant leakage with connection pooling.';
