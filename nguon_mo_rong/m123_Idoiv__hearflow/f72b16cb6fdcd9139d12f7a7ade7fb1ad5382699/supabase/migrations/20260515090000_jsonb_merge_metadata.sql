-- ============================================================================
-- Migration: jsonb_merge_metadata RPC
-- ============================================================================
-- Routes under /api/v1/integrations/hubspot/{setup,field-mapping} have been
-- calling supabase.rpc("jsonb_merge_metadata", ...) since the HubSpot setup
-- feature shipped, expecting it to apply a single-statement
--   `metadata = COALESCE(metadata, '{}'::jsonb) || patch`
-- so concurrent updates that touch different keys don't clobber each other.
-- The function was never created in any migration — every call hit
-- PostgREST PGRST202 and fell through to the read-modify-write fallback,
-- which races: two concurrent PUTs reading the same `metadata`, each
-- merging their own patch on top, last-writer-wins overwrites the other.
--
-- Production trigger: HubSpot `setup` writes `hubspot_features` /
-- `hubspot_initial_sync_pending` at the same time `field-mapping` writes
-- `hubspot_field_mapping`. Either key could be silently dropped.
--
-- This migration creates the function with `SECURITY INVOKER` so RLS on
-- `integrations` continues to enforce company ownership. The table name is
-- whitelisted to prevent dynamic-SQL injection if callers ever pass
-- attacker-controlled input.
--
-- ROLLBACK: DROP FUNCTION public.jsonb_merge_metadata(text, uuid, jsonb);
-- ============================================================================

CREATE OR REPLACE FUNCTION public.jsonb_merge_metadata(
  p_table text,
  p_id uuid,
  p_patch jsonb
) RETURNS void
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  updated_count integer;
BEGIN
  -- Whitelist tables to prevent SQL injection via the dynamic identifier.
  -- Add new table names here when extending the helper to other tables.
  IF p_table NOT IN ('integrations') THEN
    RAISE EXCEPTION 'jsonb_merge_metadata: table % is not allowed', p_table
      USING ERRCODE = 'feature_not_supported';
  END IF;

  IF p_patch IS NULL OR jsonb_typeof(p_patch) <> 'object' THEN
    RAISE EXCEPTION 'jsonb_merge_metadata: p_patch must be a JSON object'
      USING ERRCODE = 'invalid_parameter_value';
  END IF;

  EXECUTE format(
    'UPDATE public.%I '
    'SET metadata = COALESCE(metadata, ''{}''::jsonb) || $1, '
    '    updated_at = now() '
    'WHERE id = $2',
    p_table
  ) USING p_patch, p_id;

  GET DIAGNOSTICS updated_count = ROW_COUNT;
  -- A 0-row update can mean: row missing, or RLS hid the row from the caller.
  -- Either way the caller's expectation that the merge applied is wrong, so
  -- surface it as an error rather than a silent no-op.
  IF updated_count = 0 THEN
    RAISE EXCEPTION 'jsonb_merge_metadata: no % row visible with id=%', p_table, p_id
      USING ERRCODE = 'no_data_found';
  END IF;
END;
$$;

COMMENT ON FUNCTION public.jsonb_merge_metadata(text, uuid, jsonb) IS
  'Atomically merges a JSON patch into the metadata column of a whitelisted '
  'table in a single UPDATE statement, preventing read-modify-write races '
  'between concurrent metadata writes. RLS-enforced (SECURITY INVOKER).';

REVOKE EXECUTE ON FUNCTION public.jsonb_merge_metadata(text, uuid, jsonb)
  FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.jsonb_merge_metadata(text, uuid, jsonb)
  TO authenticated, service_role;
