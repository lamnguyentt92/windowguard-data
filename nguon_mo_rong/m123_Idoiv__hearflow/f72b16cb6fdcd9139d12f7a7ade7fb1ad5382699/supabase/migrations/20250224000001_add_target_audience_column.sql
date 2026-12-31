-- Add target_audience column to company_contexts
-- This persists the "Who are your customers?" onboarding answer,
-- which was previously collected in the form but never saved to the DB.

ALTER TABLE company_contexts
  ADD COLUMN IF NOT EXISTS target_audience TEXT;

COMMENT ON COLUMN company_contexts.target_audience IS
  'Free-text description of the company''s target customers/audience, collected during onboarding ("Who are your customers?")';

-- ============================================================================
-- Update onboarding_create_company_context to accept p_target_audience
-- ============================================================================

-- Drop all existing overloads so the GRANT targets only the new arity.
-- Using CASCADE without arg list is safer than listing specific signatures,
-- since an intermediate migration could have introduced an unlisted overload.
DROP FUNCTION IF EXISTS onboarding_create_company_context CASCADE;

CREATE OR REPLACE FUNCTION onboarding_create_company_context(
  p_company_id UUID,
  p_user_id UUID,
  p_auth_id UUID,
  p_industry TEXT,
  p_product_offering TEXT,
  p_business_goals TEXT[],
  p_key_pain_points TEXT,
  p_competitors TEXT[],
  p_source TEXT,
  p_sync_time TEXT,
  p_sync_timezone TEXT,
  p_sync_day INTEGER DEFAULT 1,
  p_target_audience TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_context_id UUID;
  v_user_company_id UUID;
  v_result JSON;
BEGIN
  -- Validate inputs
  IF p_company_id IS NULL THEN
    RAISE EXCEPTION 'Company ID must not be null';
  END IF;
  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'User ID must not be null';
  END IF;
  IF p_auth_id IS NULL THEN
    RAISE EXCEPTION 'Auth ID must not be null';
  END IF;
  IF p_product_offering IS NULL OR p_product_offering = '' THEN
    RAISE EXCEPTION 'Product offering must not be null or empty';
  END IF;

  -- SECURITY: Verify the caller owns this company
  SELECT company_id INTO v_user_company_id
  FROM users
  WHERE id = p_user_id AND auth_id = p_auth_id;

  IF v_user_company_id IS NULL THEN
    RAISE EXCEPTION 'User not found or auth_id mismatch';
  END IF;

  IF v_user_company_id != p_company_id THEN
    RAISE EXCEPTION 'User does not belong to the specified company';
  END IF;

  -- Create company context
  INSERT INTO company_contexts (
    company_id,
    company_description,
    target_audience,
    product_lines,
    target_personas,
    business_goals,
    use_cases,
    competitors,
    industry,
    is_active,
    changed_by,
    change_reason,
    change_type,
    source
  )
  VALUES (
    p_company_id,
    p_product_offering,
    p_target_audience,
    '[]'::jsonb,
    '[]'::jsonb,
    to_jsonb(COALESCE(p_business_goals, ARRAY[]::TEXT[])),
    CASE
      WHEN p_key_pain_points IS NOT NULL AND p_key_pain_points != ''
      THEN jsonb_build_array(jsonb_build_object('name', 'Key Pain Points', 'description', p_key_pain_points))
      ELSE '[]'::jsonb
    END,
    p_competitors,
    p_industry,
    true,
    p_auth_id,
    'Initial onboarding context from ' || COALESCE(p_source, 'manual'),
    'major',
    COALESCE(p_source, 'manual')
  )
  RETURNING id INTO v_context_id;

  -- Update company sync settings
  UPDATE companies
  SET settings = jsonb_set(
        jsonb_set(
          jsonb_set(
            COALESCE(settings, '{}'::jsonb),
            '{sync_time}',
            to_jsonb(COALESCE(p_sync_time, '03:00'))
          ),
          '{sync_timezone}',
          to_jsonb(COALESCE(p_sync_timezone, 'UTC'))
        ),
        '{sync_day}',
        to_jsonb(COALESCE(p_sync_day, 1))
      ),
      updated_at = NOW()
  WHERE id = p_company_id;

  -- Build result
  v_result := json_build_object(
    'context_id', v_context_id,
    'company_id', p_company_id,
    'success', true
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION onboarding_create_company_context(UUID, UUID, UUID, TEXT, TEXT, TEXT[], TEXT, TEXT[], TEXT, TEXT, TEXT, INTEGER, TEXT) TO authenticated;

COMMENT ON FUNCTION onboarding_create_company_context IS
  'SECURITY DEFINER: Creates company context during onboarding. '
  'Validates that the caller owns the company before creating context. '
  'Also updates company weekly sync settings (sync_time, sync_timezone, sync_day). '
  'Returns context_id on success.';
