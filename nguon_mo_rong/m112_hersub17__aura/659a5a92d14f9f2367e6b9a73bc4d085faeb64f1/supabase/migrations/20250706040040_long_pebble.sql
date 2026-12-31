/*
  # Fix Profile Creation RLS Issue

  1. Changes
    - Add database function to handle new user profile creation
    - Add trigger to automatically create profile when user signs up
    - Remove client-side INSERT policy for profiles table
    - Use SECURITY DEFINER to bypass RLS for profile creation

  2. Security
    - Profile creation is now handled server-side with proper privileges
    - RLS policies remain for SELECT and UPDATE operations
*/

-- Create function to handle new user profile creation
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name, role, partner_id)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'display_name', NEW.email),
    NULL,
    NULL
  );
  RETURN NEW;
END;
$$;

-- Create trigger to automatically create profile on user signup
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Remove the problematic INSERT policy for profiles
DROP POLICY IF EXISTS "Users can insert own profile" ON profiles;

-- The SELECT and UPDATE policies remain unchanged as they work correctly