-- ============================================================================
-- Migration: replace_notion_sources_for_integration RPC
-- ============================================================================
-- POST /api/v1/integrations/notion/pages currently replaces the selected
-- Notion page set with two separate statements:
--   1) DELETE FROM notion_sources WHERE page_id NOT IN (new set)
--   2) INSERT ... ON CONFLICT DO UPDATE for the new set
-- A failure between (1) and (2) leaves the user's source selection in an
-- intermediate state (some deselected pages gone, some new pages not yet
-- saved). Because both statements run on the request thread without an
-- explicit transaction, neither rolls back.
--
-- This RPC performs both steps in a single transactional function, so any
-- failure aborts both. Returns the count of upserted rows for observability.
-- SECURITY INVOKER keeps RLS enforcement intact.
--
-- ROLLBACK: DROP FUNCTION public.replace_notion_sources_for_integration(uuid, uuid, jsonb);
-- ============================================================================

CREATE OR REPLACE FUNCTION public.replace_notion_sources_for_integration(
  p_company_id uuid,
  p_integration_id uuid,
  p_sources jsonb
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  deleted_count integer;
  upserted_count integer;
  new_page_ids text[];
BEGIN
  IF p_sources IS NULL OR jsonb_typeof(p_sources) <> 'array' THEN
    RAISE EXCEPTION 'replace_notion_sources_for_integration: p_sources must be a JSON array'
      USING ERRCODE = 'invalid_parameter_value';
  END IF;

  -- Extract the list of page IDs that should remain after the replace.
  SELECT array_agg(elem->>'page_id')
    INTO new_page_ids
    FROM jsonb_array_elements(p_sources) AS elem
    WHERE elem ? 'page_id';

  -- Treat an empty array as "no pages should remain": delete everything
  -- for this integration. The route guards against empty input with a
  -- min(1) Zod check, but we keep this explicit so the RPC is safe in
  -- isolation.
  IF new_page_ids IS NULL THEN
    new_page_ids := ARRAY[]::text[];
  END IF;

  -- Delete sources that aren't in the new selection.
  DELETE FROM public.notion_sources
   WHERE company_id = p_company_id
     AND integration_id = p_integration_id
     AND page_id <> ALL(new_page_ids);
  GET DIAGNOSTICS deleted_count = ROW_COUNT;

  -- Upsert the new selection in one statement. If this fails the DELETE
  -- above is rolled back as part of the same implicit transaction.
  INSERT INTO public.notion_sources (
    company_id,
    integration_id,
    page_id,
    page_title,
    page_url,
    source_type,
    purpose,
    sync_enabled
  )
  SELECT
    p_company_id,
    p_integration_id,
    elem->>'page_id',
    elem->>'page_title',
    elem->>'page_url',
    COALESCE(elem->>'source_type', 'page'),
    COALESCE(elem->>'purpose', 'feedback'),
    true
  FROM jsonb_array_elements(p_sources) AS elem
  WHERE elem ? 'page_id'
  ON CONFLICT (company_id, integration_id, page_id) DO UPDATE
    SET page_title  = EXCLUDED.page_title,
        page_url    = EXCLUDED.page_url,
        source_type = EXCLUDED.source_type,
        purpose     = EXCLUDED.purpose,
        sync_enabled = true,
        updated_at  = now();
  GET DIAGNOSTICS upserted_count = ROW_COUNT;

  RETURN jsonb_build_object(
    'deleted', deleted_count,
    'upserted', upserted_count
  );
END;
$$;

COMMENT ON FUNCTION public.replace_notion_sources_for_integration(uuid, uuid, jsonb) IS
  'Atomically replaces the set of selected Notion pages for an integration: '
  'deletes deselected rows and upserts new ones in a single transaction. '
  'Prevents partial-state writes when DELETE succeeds and INSERT fails.';

REVOKE EXECUTE ON FUNCTION public.replace_notion_sources_for_integration(uuid, uuid, jsonb)
  FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.replace_notion_sources_for_integration(uuid, uuid, jsonb)
  TO authenticated, service_role;
