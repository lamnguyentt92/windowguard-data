/*
  # Fix handle_pairing function and dependencies

  1. Database Updates
    - Create missing update_user_claims function
    - Ensure couple_id column exists in profiles table
    - Fix handle_pairing function with proper error handling
    - Remove dependency on JWT claims updates for now

  2. Security
    - Maintain proper RLS policies
    - Use SECURITY DEFINER for elevated privileges
    - Add proper error handling
*/

-- First, ensure couple_id column exists in profiles table
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS couple_id uuid REFERENCES couples(id);

-- Create or replace the update_user_claims function (simplified version)
CREATE OR REPLACE FUNCTION public.update_user_claims(
  user_id uuid,
  couple_id_param uuid DEFAULT NULL,
  partner_id_param uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- For now, this function is a placeholder
  -- JWT claims are typically managed by Supabase automatically
  -- We'll just log the attempt and return successfully
  RAISE NOTICE 'JWT claims update requested for user % with couple_id % and partner_id %', 
    user_id, couple_id_param, partner_id_param;
  
  -- In a production environment, you might update auth.users metadata here
  -- But for now, we'll keep it simple and just return
  RETURN;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.update_user_claims TO authenticated;

-- Create or replace handle_pairing function with better error handling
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
  IF pairing_code_param IS NULL OR pairing_code_param = '' THEN
    RAISE EXCEPTION 'Pairing code is required';
  END IF;
  
  IF user_id IS NULL THEN
    RAISE EXCEPTION 'User ID is required';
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
  
  -- Check if either user is already paired
  IF EXISTS (
    SELECT 1 FROM profiles 
    WHERE id IN (code_record.created_by, user_id) 
    AND partner_id IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'One or both users are already paired with someone else';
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
  
  -- Update JWT claims for both users (this is now safe since the function exists)
  PERFORM update_user_claims(code_record.created_by, couple_uuid, user_id);
  PERFORM update_user_claims(user_id, couple_uuid, code_record.created_by);
  
  RAISE NOTICE 'Successfully paired users % and %', code_record.created_by, user_id;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.handle_pairing TO authenticated;

-- Create index on couple_id if it doesn't exist
CREATE INDEX IF NOT EXISTS idx_profiles_couple_id ON profiles(couple_id);