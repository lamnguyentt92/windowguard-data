/*
  # Fix Scenes Table - Add couple_id Column and Update RLS Policies

  1. Schema Changes
    - Add couple_id column to scenes table
    - Update existing scenes to have couple_id based on creator's profile
    - Add index for better performance

  2. RLS Policy Updates
    - Update scenes policies to use couple_id for access control
    - Ensure consistent access control across all tables
    - Allow couple members to read, create, and update scenes

  3. Security
    - Maintain proper access control for couples
    - Prevent access to scenes from other couples
    - Allow both partners to access scenes within their couple
*/

-- Add couple_id column to scenes table
ALTER TABLE scenes ADD COLUMN IF NOT EXISTS couple_id uuid REFERENCES couples(id) ON DELETE CASCADE;

-- Update existing scenes to have couple_id based on creator's profile
UPDATE scenes s
SET couple_id = p.couple_id
FROM profiles p
WHERE s.created_by = p.id
AND p.couple_id IS NOT NULL
AND s.couple_id IS NULL;

-- Create index for better performance
CREATE INDEX IF NOT EXISTS idx_scenes_couple_id ON scenes(couple_id);

-- Drop all existing RLS policies for scenes
DROP POLICY IF EXISTS "Scenes: Read own and partner scenes" ON scenes;
DROP POLICY IF EXISTS "Scenes: Create own scenes" ON scenes;
DROP POLICY IF EXISTS "Scenes: Update own scenes" ON scenes;
DROP POLICY IF EXISTS "Scenes: Delete own scenes" ON scenes;

-- Create new RLS policies using couple_id

-- SELECT: Users can read scenes belonging to their couple
CREATE POLICY "Scenes: Read couple scenes"
  ON scenes
  FOR SELECT
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- INSERT: Users can create scenes for their couple
CREATE POLICY "Scenes: Create couple scenes"
  ON scenes
  FOR INSERT
  TO authenticated
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    created_by = auth.uid()
  );

-- UPDATE: Users can update scenes in their couple
CREATE POLICY "Scenes: Update couple scenes"
  ON scenes
  FOR UPDATE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  )
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- DELETE: Users can delete scenes they created in their couple
CREATE POLICY "Scenes: Delete own couple scenes"
  ON scenes
  FOR DELETE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    created_by = auth.uid()
  );