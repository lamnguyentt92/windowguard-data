/*
  # Fix Toys Table - Add couple_id Column and Update RLS Policies

  1. Schema Changes
    - Add couple_id column to toys table
    - Update existing toys to have couple_id based on creator's profile
    - Add index for better performance

  2. RLS Policy Updates
    - Update toys policies to use couple_id for access control
    - Ensure consistent access control across all tables
    - Allow couple members to read, create, and update toys

  3. Security
    - Maintain proper access control for couples
    - Prevent access to toys from other couples
    - Allow both partners to access toys within their couple
*/

-- Add couple_id column to toys table
ALTER TABLE toys ADD COLUMN IF NOT EXISTS couple_id uuid REFERENCES couples(id) ON DELETE CASCADE;

-- Update existing toys to have couple_id based on creator's profile
UPDATE toys t
SET couple_id = p.couple_id
FROM profiles p
WHERE t.added_by = p.id
AND p.couple_id IS NOT NULL
AND t.couple_id IS NULL;

-- Create index for better performance
CREATE INDEX IF NOT EXISTS idx_toys_couple_id ON toys(couple_id);

-- Drop all existing RLS policies for toys
DROP POLICY IF EXISTS "Toys: Read own and partner toys" ON toys;
DROP POLICY IF EXISTS "Toys: Create own toys" ON toys;
DROP POLICY IF EXISTS "Toys: Update own toys" ON toys;
DROP POLICY IF EXISTS "Toys: Delete own toys" ON toys;

-- Create new RLS policies using couple_id

-- SELECT: Users can read toys belonging to their couple
CREATE POLICY "Toys: Read couple toys"
  ON toys
  FOR SELECT
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- INSERT: Users can create toys for their couple
CREATE POLICY "Toys: Create couple toys"
  ON toys
  FOR INSERT
  TO authenticated
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    added_by = auth.uid()
  );

-- UPDATE: Users can update toys in their couple
CREATE POLICY "Toys: Update couple toys"
  ON toys
  FOR UPDATE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  )
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- DELETE: Users can delete toys they created in their couple
CREATE POLICY "Toys: Delete own couple toys"
  ON toys
  FOR DELETE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    added_by = auth.uid()
  );