/*
  # Add RLS policies for scenes and toys tables

  1. New Policies
    - Add comprehensive RLS policies for `scenes` table
    - Add comprehensive RLS policies for `toys` table
    - Allow authenticated users to manage their own data
    - Allow users to read their partner's data

  2. Security
    - Enable RLS on both tables if not already enabled
    - Use auth.uid() for user identification
    - Use partner_id from profiles for partner access
*/

-- Ensure RLS is enabled on scenes table
ALTER TABLE scenes ENABLE ROW LEVEL SECURITY;

-- Ensure RLS is enabled on toys table  
ALTER TABLE toys ENABLE ROW LEVEL SECURITY;

-- RLS Policies for scenes table

-- Allow users to read their own scenes
CREATE POLICY "Users can read own scenes"
  ON scenes
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

-- Allow users to read their partner's scenes
CREATE POLICY "Users can read partner scenes"
  ON scenes
  FOR SELECT
  TO authenticated
  USING (
    user_id IN (
      SELECT partner_id 
      FROM profiles 
      WHERE id = auth.uid() AND partner_id IS NOT NULL
    )
  );

-- Allow users to create their own scenes
CREATE POLICY "Users can create own scenes"
  ON scenes
  FOR INSERT
  TO authenticated
  WITH CHECK (user_id = auth.uid());

-- Allow users to update their own scenes
CREATE POLICY "Users can update own scenes"
  ON scenes
  FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Allow users to delete their own scenes
CREATE POLICY "Users can delete own scenes"
  ON scenes
  FOR DELETE
  TO authenticated
  USING (user_id = auth.uid());

-- RLS Policies for toys table

-- Allow users to read their own toys
CREATE POLICY "Users can read own toys"
  ON toys
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

-- Allow users to read their partner's toys
CREATE POLICY "Users can read partner toys"
  ON toys
  FOR SELECT
  TO authenticated
  USING (
    user_id IN (
      SELECT partner_id 
      FROM profiles 
      WHERE id = auth.uid() AND partner_id IS NOT NULL
    )
  );

-- Allow users to create their own toys
CREATE POLICY "Users can create own toys"
  ON toys
  FOR INSERT
  TO authenticated
  WITH CHECK (user_id = auth.uid());

-- Allow users to update their own toys
CREATE POLICY "Users can update own toys"
  ON toys
  FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Allow users to delete their own toys
CREATE POLICY "Users can delete own toys"
  ON toys
  FOR DELETE
  TO authenticated
  USING (user_id = auth.uid());