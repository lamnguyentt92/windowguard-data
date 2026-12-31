/*
  # Fix create_user_profile function to accept JSONB parameter

  1. Changes
    - Redefine function to accept single JSONB parameter instead of individual parameters
    - This matches how the client-side supabase.rpc() call sends the data
    - Extract parameters from the JSONB object within the function

  2. Function Updates
    - Single parameter: params jsonb
    - Extract user_id, display_name_param, sex_param, photo_url_param from params
    - This fixes the "Could not find the function" error (PGRST202)
*/

-- Drop the existing function
DROP FUNCTION IF EXISTS public.create_user_profile(text, text, text, uuid);

-- Create the function with JSONB parameter to match client-side RPC calls
CREATE OR REPLACE FUNCTION public.create_user_profile(params jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  user_id_param uuid;
  display_name_param text;
  sex_param text;
  photo_url_param text;
BEGIN
  -- Extract parameters from JSONB
  user_id_param := (params->>'user_id')::uuid;
  display_name_param := params->>'display_name_param';
  sex_param := params->>'sex_param';
  photo_url_param := params->>'photo_url_param';

  -- Insert the profile
  INSERT INTO public.profiles (
    id, 
    display_name, 
    role, 
    partner_id, 
    couple_id, 
    sex, 
    photo_url
  )
  VALUES (
    user_id_param,
    display_name_param,
    NULL,
    NULL,
    NULL,
    sex_param,
    photo_url_param
  )
  ON CONFLICT (id) DO NOTHING;
END;
$$;

-- Grant necessary permissions
GRANT EXECUTE ON FUNCTION public.create_user_profile TO authenticated;