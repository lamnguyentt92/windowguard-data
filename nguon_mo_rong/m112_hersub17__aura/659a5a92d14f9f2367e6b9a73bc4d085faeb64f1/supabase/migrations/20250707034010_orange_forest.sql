/*
  # Fix Date Nights Table - Add couple_id Column and Update RLS Policies

  1. Schema Changes
    - Add couple_id column to date_nights table
    - Update existing date nights to have couple_id based on creator's profile
    - Add index for better performance

  2. RLS Policy Updates
    - Update date_nights policies to use couple_id for access control
    - Ensure consistent access control across all tables
    - Allow couple members to read, create, and update date nights

  3. Security
    - Maintain proper access control for couples
    - Prevent access to date nights from other couples
    - Allow both partners to access date nights within their couple
*/

-- Add couple_id column to date_nights table
ALTER TABLE date_nights ADD COLUMN IF NOT EXISTS couple_id uuid REFERENCES couples(id) ON DELETE CASCADE;

-- Update existing date nights to have couple_id based on creator's profile
UPDATE date_nights d
SET couple_id = p.couple_id
FROM profiles p
WHERE d.created_by = p.id
AND p.couple_id IS NOT NULL
AND d.couple_id IS NULL;

-- Create index for better performance
CREATE INDEX IF NOT EXISTS idx_date_nights_couple_id ON date_nights(couple_id);

-- Drop all existing RLS policies for date_nights
DROP POLICY IF EXISTS "DateNights: Read own and partner date nights" ON date_nights;
DROP POLICY IF EXISTS "DateNights: Create own date nights" ON date_nights;
DROP POLICY IF EXISTS "DateNights: Update own date nights" ON date_nights;
DROP POLICY IF EXISTS "DateNights: Delete own date nights" ON date_nights;

-- Create new RLS policies using couple_id

-- SELECT: Users can read date nights belonging to their couple
CREATE POLICY "DateNights: Read couple date nights"
  ON date_nights
  FOR SELECT
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- INSERT: Users can create date nights for their couple
CREATE POLICY "DateNights: Create couple date nights"
  ON date_nights
  FOR INSERT
  TO authenticated
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    created_by = auth.uid()
  );

-- UPDATE: Users can update date nights in their couple
CREATE POLICY "DateNights: Update couple date nights"
  ON date_nights
  FOR UPDATE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  )
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- DELETE: Users can delete date nights they created in their couple
CREATE POLICY "DateNights: Delete own couple date nights"
  ON date_nights
  FOR DELETE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    created_by = auth.uid()
  );