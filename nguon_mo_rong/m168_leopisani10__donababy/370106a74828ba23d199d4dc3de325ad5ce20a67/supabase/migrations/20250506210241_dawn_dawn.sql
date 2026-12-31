/*
  # Update profiles SELECT policy
  
  1. Changes
    - Restrict profile viewing to authenticated users
    - Users can only view their own profile
*/

-- Drop existing policy
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON profiles;

-- Create new restrictive policy
CREATE POLICY "Users can view their own profile"
  ON profiles FOR SELECT
  TO authenticated
  USING (auth.uid() = id);