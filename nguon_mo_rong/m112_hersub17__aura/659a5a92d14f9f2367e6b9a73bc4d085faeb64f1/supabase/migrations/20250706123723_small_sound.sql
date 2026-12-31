/*
  # Fix create_user_profile function parameter order

  1. Changes
    - Reorder function parameters to alphabetical order for PostgREST compatibility
    - This fixes the "Could not find the function" error when calling via RPC

  2. Function Updates
    - Parameters now in alphabetical order: display_name_param, photo_url_param, sex_param, user_id
    - Function body remains the same, just parameter order changed
*/

-- Drop the existing function
DROP FUNCTION IF EXISTS public.create_user_profile(uuid, text, text, text);

-- Recreate the function with parameters in alphabetical order
CREATE OR REPLACE FUNCTION public.create_user_profile(
  display_name_param text,
  photo_url_param text DEFAULT NULL,
  sex_param text DEFAULT NULL,
  user_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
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
    user_id,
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