/*
  # Fix set_user_role_and_assign_partner Function Signature

  1. Changes
    - Drop existing function with individual parameters
    - Recreate function with single jsonb parameter for PostgREST compatibility
    - Extract user_id and user_role from the jsonb parameter
    - Maintain all existing functionality and security

  2. Security
    - Preserves SECURITY DEFINER for elevated privileges
    - Maintains all validation and error handling
    - Keeps permission grants for authenticated users
*/

-- Drop the existing function
DROP FUNCTION IF EXISTS public.set_user_role_and_assign_partner(uuid, text);

-- Recreate function with jsonb parameter for PostgREST compatibility
CREATE OR REPLACE FUNCTION public.set_user_role_and_assign_partner(params jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  user_id uuid;
  user_role text;
  partner_id_var uuid;
  partner_role text;
  couple_id_var uuid;
BEGIN
  -- Extract parameters from jsonb
  user_id := (params->>'user_id')::uuid;
  user_role := params->>'user_role';
  
  -- Validate role
  IF user_role NOT IN ('dominant', 'submissive') THEN
    RAISE EXCEPTION 'Invalid role. Must be either dominant or submissive';
  END IF;
  
  -- Determine partner role
  IF user_role = 'dominant' THEN
    partner_role := 'submissive';
  ELSE
    partner_role := 'dominant';
  END IF;
  
  -- Get user's partner_id and couple_id
  SELECT partner_id, couple_id INTO partner_id_var, couple_id_var
  FROM profiles
  WHERE id = user_id;
  
  -- Check if user has a partner
  IF partner_id_var IS NULL THEN
    RAISE EXCEPTION 'User must be paired with a partner before setting roles';
  END IF;
  
  -- Update user's role
  UPDATE profiles
  SET role = user_role
  WHERE id = user_id;
  
  -- Update partner's role
  UPDATE profiles
  SET role = partner_role
  WHERE id = partner_id_var;
  
  -- Update JWT claims for both users if couple_id exists
  IF couple_id_var IS NOT NULL THEN
    PERFORM update_user_claims(user_id, couple_id_var, partner_id_var);
    PERFORM update_user_claims(partner_id_var, couple_id_var, user_id);
  END IF;
END;
$$;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION public.set_user_role_and_assign_partner TO authenticated;