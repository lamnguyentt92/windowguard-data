-- ============================================================================
-- Migration: Company-wide evidence quality summary function
-- ============================================================================
-- New aggregate function for the EvidenceQualityWidget. Summarises high vs low
-- quality evidence across ALL insights for a company, using the existing
-- `is_low_relevance` computed column on the evidence table.
--
-- Pattern follows get_insight_validation_stats (SECURITY DEFINER, tenant isolation
-- via JWT company_id() / worker context).
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_evidence_quality_summary(
  p_company_id UUID DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_total_evidence        INT;
  v_high_quality_count    INT;
  v_low_quality_count     INT;
  v_avg_relevance_score   FLOAT;
  v_effective_company_id  UUID;
  v_jwt_company_id        UUID;
  v_worker_context        TEXT;
BEGIN
  -- Resolve company_id for tenant isolation (same pattern as get_insight_validation_stats)
  v_worker_context := current_setting('app.worker_company_id', true);
  v_jwt_company_id := public.company_id();

  IF v_worker_context IS NOT NULL AND v_worker_context <> '' THEN
    v_effective_company_id := COALESCE(p_company_id, v_worker_context::UUID);
  ELSIF v_jwt_company_id IS NOT NULL THEN
    v_effective_company_id := v_jwt_company_id;
    IF p_company_id IS NOT NULL AND p_company_id <> v_jwt_company_id THEN
      RAISE EXCEPTION 'Access denied: company_id mismatch';
    END IF;
  ELSE
    RAISE EXCEPTION 'Company context required: set worker context or authenticate via JWT';
  END IF;

  SELECT
    COUNT(*)                                           AS total,
    COUNT(*) FILTER (WHERE is_low_relevance IS NOT TRUE) AS high_quality,
    COUNT(*) FILTER (WHERE is_low_relevance = TRUE)    AS low_quality,
    AVG(relevance_score)                               AS avg_score
  INTO
    v_total_evidence,
    v_high_quality_count,
    v_low_quality_count,
    v_avg_relevance_score
  FROM public.evidence
  WHERE company_id = v_effective_company_id;

  RETURN json_build_object(
    'total_evidence',         v_total_evidence,
    'high_quality_count',     v_high_quality_count,
    'low_quality_count',      v_low_quality_count,
    'low_quality_percentage',
      CASE
        WHEN v_total_evidence > 0
        THEN ROUND((v_low_quality_count::NUMERIC / v_total_evidence::NUMERIC * 100), 1)
        ELSE 0
      END,
    'avg_relevance_score',    ROUND(COALESCE(v_avg_relevance_score, 0)::NUMERIC, 3)
  );
END;
$$;

COMMENT ON FUNCTION public.get_evidence_quality_summary(UUID) IS
  'Aggregate evidence quality stats for a company: total, high/low quality counts, '
  'low quality percentage, and average relevance score. '
  'Tenant-isolated via JWT company_id() or worker context.';

GRANT EXECUTE ON FUNCTION public.get_evidence_quality_summary(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_evidence_quality_summary(UUID) TO service_role;
