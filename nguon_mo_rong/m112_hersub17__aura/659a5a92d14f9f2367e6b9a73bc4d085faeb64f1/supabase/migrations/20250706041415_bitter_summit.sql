/*
  # Fix User Signup Issues

  1. Database Changes
    - Create a more robust profile creation trigger
    - Add a function to safely create profiles
    - Update RLS policies to allow profile creation during signup

  2. Security
    - Ensure RLS policies work correctly with automatic profile creation
    - Add proper error handling for profile creation
*/

-- Drop existing trigger and function
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user();

-- Create improved function to handle new user profile creation
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  -- Insert profile with proper error handling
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
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1)),
    NULL,
    NULL,
    NULL,
    NEW.raw_user_meta_data->>'sex',
    NEW.raw_user_meta_data->>'photo_url'
  );
  
  RETURN NEW;
EXCEPTION
  WHEN others THEN
    -- Log the error but don't fail the user creation
    RAISE WARNING 'Failed to create profile for user %: %', NEW.id, SQLERRM;
    RETURN NEW;
END;
$$;

-- Recreate trigger
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Update the profiles INSERT policy to be more permissive during signup
DROP POLICY IF EXISTS "Users: Create own profile" ON profiles;

CREATE POLICY "Users: Create own profile"
ON profiles
FOR INSERT
TO authenticated
WITH CHECK (
  id = auth.uid()
);

-- Add a policy that allows the trigger to insert profiles
-- This uses the service role context when the trigger runs
CREATE POLICY "System: Create profiles via trigger"
ON profiles
FOR INSERT
TO service_role
WITH CHECK (true);

-- Create a function to manually create profile if trigger fails
CREATE OR REPLACE FUNCTION public.create_user_profile(
  user_id uuid,
  display_name_param text,
  sex_param text DEFAULT NULL,
  photo_url_param text DEFAULT NULL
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
GRANT EXECUTE ON FUNCTION public.handle_new_user TO service_role;

-- Ensure the profiles table has proper permissions
GRANT SELECT, INSERT, UPDATE ON profiles TO authenticated;
GRANT ALL ON profiles TO service_role;