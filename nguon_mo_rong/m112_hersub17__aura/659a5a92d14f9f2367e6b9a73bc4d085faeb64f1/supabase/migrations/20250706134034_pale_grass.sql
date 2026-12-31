/*
  # Automatic Partner Role Assignment

  1. New Function
    - `set_user_role_and_assign_partner` - Sets user role and automatically assigns opposite role to partner
    - Handles both 'dominant' -> 'submissive' and 'submissive' -> 'dominant' assignments
    - Updates JWT claims for both users

  2. Security
    - Uses SECURITY DEFINER for elevated privileges
    - Validates that user has a partner before attempting assignment
    - Prevents role conflicts
*/

-- Create function to set user role and automatically assign opposite role to partner
CREATE OR REPLACE FUNCTION public.set_user_role_and_assign_partner(
  user_id uuid,
  user_role text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  partner_id_var uuid;
  partner_role text;
  couple_id_var uuid;
BEGIN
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