/*
  # Update profiles table policy

  1. Changes
    - Modify "Users can view their own profile" policy to include public role
    - Ensures both authenticated and public users can access their own profiles
*/

-- Drop existing policy
DROP POLICY IF EXISTS "Users can view their own profile" ON profiles;

-- Create updated policy that includes public role
CREATE POLICY "Users can view their own profile"
  ON profiles FOR SELECT
  TO public, authenticated
  USING (auth.uid() = id);