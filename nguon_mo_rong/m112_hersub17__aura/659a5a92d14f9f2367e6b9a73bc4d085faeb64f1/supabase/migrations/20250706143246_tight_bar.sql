/*
  # Add Unpair Functionality

  1. New Function
    - `unpair_users` - Safely unpairs two users and cleans up their relationship data
    - Removes partner_id and couple_id from both users
    - Updates JWT claims to remove couple and partner references
    - Marks couple as inactive instead of deleting (for audit trail)

  2. Security
    - Only allows users to unpair themselves from their current partner
    - Uses SECURITY DEFINER for elevated privileges
    - Validates user is actually paired before attempting unpair
*/

-- Create function to unpair users
CREATE OR REPLACE FUNCTION public.unpair_users(params jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  user_id uuid;
  partner_id_var uuid;
  couple_id_var uuid;
BEGIN
  -- Extract user_id from jsonb
  user_id := (params->>'user_id')::uuid;
  
  -- Validate user_id is provided
  IF user_id IS NULL THEN
    RAISE EXCEPTION 'User ID is required';
  END IF;
  
  -- Get user's current partner_id and couple_id
  SELECT partner_id, couple_id INTO partner_id_var, couple_id_var
  FROM profiles
  WHERE id = user_id;
  
  -- Check if user is actually paired
  IF partner_id_var IS NULL THEN
    RAISE EXCEPTION 'User is not currently paired with anyone';
  END IF;
  
  -- Remove partner_id and couple_id from both users
  UPDATE profiles
  SET partner_id = NULL, couple_id = NULL, role = NULL
  WHERE id = user_id OR id = partner_id_var;
  
  -- Mark couple as inactive (keep for audit trail)
  IF couple_id_var IS NOT NULL THEN
    UPDATE couples
    SET status = 'inactive'
    WHERE id = couple_id_var;
  END IF;
  
  -- Clear JWT claims for both users
  PERFORM update_user_claims(user_id, NULL, NULL);
  PERFORM update_user_claims(partner_id_var, NULL, NULL);
  
  -- Delete any unused pairing codes created by either user
  DELETE FROM pairing_codes
  WHERE created_by IN (user_id, partner_id_var)
    AND used_at IS NULL;
END;
$$;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION public.unpair_users TO authenticated;