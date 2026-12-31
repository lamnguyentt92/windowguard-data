-- ============================================================================
-- Migration: Atomic Gmail label replacement RPC
-- Created: 2026-03-23
-- Purpose: Replace gmail_labels rows atomically during label selection saves
-- ============================================================================

CREATE OR REPLACE FUNCTION public.replace_gmail_labels(
  p_integration_id UUID,
  p_company_id UUID,
  p_labels JSONB
)
RETURNS VOID
LANGUAGE plpgsql
-- SECURITY INVOKER is intentional: RLS policies on gmail_labels enforce tenant
-- isolation when called by authenticated users (JWT-scoped). Worker code that
-- calls this RPC uses set_worker_context() first, so RLS still applies correctly.
-- Do NOT change to SECURITY DEFINER without reviewing the RLS implications.
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF COALESCE(jsonb_typeof(p_labels), 'null') <> 'array' THEN
    RAISE EXCEPTION 'p_labels must be a JSON array';
  END IF;

  IF jsonb_array_length(COALESCE(p_labels, '[]'::jsonb)) = 0 THEN
    DELETE FROM public.gmail_labels
    WHERE integration_id = p_integration_id
      AND company_id = p_company_id;

    RETURN;
  END IF;

  WITH input_labels AS (
    SELECT DISTINCT ON (external_label_id)
      external_label_id,
      label_name,
      label_type,
      COALESCE(sync_enabled, true) AS sync_enabled
    FROM jsonb_to_recordset(p_labels) AS labels(
      external_label_id TEXT,
      label_name TEXT,
      label_type TEXT,
      sync_enabled BOOLEAN
    )
    ORDER BY external_label_id
  )
  INSERT INTO public.gmail_labels (
    company_id,
    integration_id,
    external_label_id,
    label_name,
    label_type,
    sync_enabled
  )
  SELECT
    p_company_id,
    p_integration_id,
    input_labels.external_label_id,
    input_labels.label_name,
    input_labels.label_type,
    input_labels.sync_enabled
  FROM input_labels
  ON CONFLICT (company_id, integration_id, external_label_id)
  DO UPDATE SET
    label_name = EXCLUDED.label_name,
    label_type = EXCLUDED.label_type,
    sync_enabled = EXCLUDED.sync_enabled,
    updated_at = NOW();

  WITH input_label_ids AS (
    SELECT external_label_id
    FROM jsonb_to_recordset(p_labels) AS labels(
      external_label_id TEXT,
      label_name TEXT,
      label_type TEXT,
      sync_enabled BOOLEAN
    )
  )
  DELETE FROM public.gmail_labels AS gmail_label
  WHERE gmail_label.integration_id = p_integration_id
    AND gmail_label.company_id = p_company_id
    AND NOT EXISTS (
      SELECT 1
      FROM input_label_ids
      WHERE input_label_ids.external_label_id = gmail_label.external_label_id
    );
END;
$$;

REVOKE ALL ON FUNCTION public.replace_gmail_labels(UUID, UUID, JSONB) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.replace_gmail_labels(UUID, UUID, JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.replace_gmail_labels(UUID, UUID, JSONB) TO service_role;

COMMENT ON FUNCTION public.replace_gmail_labels(UUID, UUID, JSONB) IS
  'Atomically replaces selected Gmail labels for an integration using caller-scoped RLS policies.';