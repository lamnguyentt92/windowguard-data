/*
  # Fix profiles RLS policies

  1. Changes
    - Add INSERT policy for profiles table
    - Allow users to insert their own profile during registration
*/

-- Drop existing policies first to avoid conflicts
DROP POLICY IF EXISTS "Users can insert own profile" ON profiles;

-- Create new INSERT policy
CREATE POLICY "Users can insert own profile"
  ON profiles FOR INSERT
  WITH CHECK (auth.uid() = id);