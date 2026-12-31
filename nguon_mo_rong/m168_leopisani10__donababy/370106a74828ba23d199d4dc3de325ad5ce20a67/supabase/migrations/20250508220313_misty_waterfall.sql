/*
  # Fix babysitter policies

  1. Changes
    - Add insert policy for babysitters
    - Ensure proper access control
*/

-- Drop existing policies
DROP POLICY IF EXISTS "Babysitters can insert own profile" ON babysitters;

-- Create new insert policy
CREATE POLICY "Babysitters can insert own profile"
  ON babysitters FOR INSERT
  WITH CHECK (auth.uid() = id);

-- Update select policy to include profile join
CREATE POLICY "Everyone can view babysitters with profiles"
  ON babysitters FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = babysitters.id
    )
  );