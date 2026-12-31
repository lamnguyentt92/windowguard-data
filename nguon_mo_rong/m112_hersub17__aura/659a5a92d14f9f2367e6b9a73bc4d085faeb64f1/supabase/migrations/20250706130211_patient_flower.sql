/*
  # Fix handle_pairing function for PostgREST compatibility

  1. Function Updates
    - Redefine handle_pairing to accept single jsonb parameter
    - Extract pairing_code_param and user_id from jsonb object
    - Maintain same logic but with PostgREST-compatible signature

  2. Security
    - Keep SECURITY DEFINER for elevated privileges
    - Maintain proper error handling and validation
*/

-- Drop the existing function with named parameters
DROP FUNCTION IF EXISTS public.handle_pairing(text, uuid);

-- Create the function with a single jsonb parameter for PostgREST compatibility
CREATE OR REPLACE FUNCTION public.handle_pairing(params jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  pairing_code_param text;
  user_id uuid;
  code_record pairing_codes%ROWTYPE;
  couple_uuid uuid;
BEGIN
  -- Extract parameters from jsonb
  pairing_code_param := params->>'pairing_code_param';
  user_id := (params->>'user_id')::uuid;
  
  -- Validate required parameters
  IF pairing_code_param IS NULL OR user_id IS NULL THEN
    RAISE EXCEPTION 'Missing required parameters: pairing_code_param and user_id';
  END IF;
  
  -- Find and validate pairing code
  SELECT * INTO code_record
  FROM pairing_codes
  WHERE code = pairing_code_param
    AND used_at IS NULL
    AND expires_at > now();
    
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invalid or expired pairing code';
  END IF;
  
  IF code_record.created_by = user_id THEN
    RAISE EXCEPTION 'Cannot use your own pairing code';
  END IF;
  
  -- Mark code as used
  UPDATE pairing_codes
  SET used_at = now(), used_by = user_id
  WHERE id = code_record.id;
  
  -- Create couple
  INSERT INTO couples (user1_id, user2_id, status)
  VALUES (code_record.created_by, user_id, 'active')
  RETURNING id INTO couple_uuid;
  
  -- Update both users' profiles
  UPDATE profiles
  SET partner_id = user_id, couple_id = couple_uuid
  WHERE id = code_record.created_by;
  
  UPDATE profiles
  SET partner_id = code_record.created_by, couple_id = couple_uuid
  WHERE id = user_id;
  
  -- Update JWT claims for both users
  PERFORM update_user_claims(code_record.created_by, couple_uuid, user_id);
  PERFORM update_user_claims(user_id, couple_uuid, code_record.created_by);
END;
$$;