-- Fix batch_update_insights: allow NULL clearing for product_area_id
--
-- The COALESCE pattern silently no-ops when a field is explicitly set to NULL
-- (e.g. clearing product_area_id). This migration switches nullable fields to
-- use a JSON key-presence check (item ? 'key') so that:
--   - Missing key  → keep existing value (no change)
--   - Key present with value → update to new value
--   - Key present with null  → set to NULL (clear)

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
SET search_path = ''
AS $$
DECLARE
  v_item jsonb;
BEGIN
  -- Validate inputs
  IF p_updates IS NULL OR jsonb_array_length(p_updates) = 0 THEN
    RETURN;
  END IF;

  -- Process each update in the batch
  FOR v_item IN
    SELECT item FROM jsonb_array_elements(p_updates) AS item
  LOOP
    BEGIN
      UPDATE public.insights
      SET
        title = COALESCE(v_item->>'title', title),
        description = COALESCE(v_item->>'description', description),
        status = COALESCE((v_item->>'status')::text, status),
        product_area_id = CASE
          WHEN v_item ? 'product_area_id'
          THEN (v_item->>'product_area_id')::uuid
          ELSE product_area_id
        END,
        needs_review = COALESCE((v_item->>'needs_review')::boolean, needs_review),
        review_reason = CASE
          WHEN v_item ? 'review_reason'
          THEN v_item->>'review_reason'
          ELSE review_reason
        END,
        updated_at = now()
      WHERE id = (v_item->>'id')::uuid
        AND company_id = p_company_id;

      IF FOUND THEN
        insight_id := (v_item->>'id')::uuid;
        success := true;
        error_message := NULL;
        RETURN NEXT;
      ELSE
        insight_id := (v_item->>'id')::uuid;
        success := false;
        error_message := 'Not found or access denied';
        RETURN NEXT;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      insight_id := (v_item->>'id')::uuid;
      success := false;
      error_message := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$$;
