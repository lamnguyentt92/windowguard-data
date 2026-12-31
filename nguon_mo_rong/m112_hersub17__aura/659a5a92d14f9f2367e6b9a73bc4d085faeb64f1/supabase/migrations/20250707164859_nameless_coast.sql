/*
  # Fix Photos Table Schema

  1. Schema Changes
    - Add couple_id column to photos table if it doesn't exist
    - Update existing photos to have couple_id based on uploader's profile
    - Refresh the schema cache to ensure the column is recognized

  2. RLS Policy Updates
    - Ensure policies are correctly configured for the photos table
    - Use couple_id for access control

  3. Security
    - Maintain proper access control for couples
    - Prevent access to photos from other couples
*/

-- Add couple_id column to photos table if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'photos' AND column_name = 'couple_id'
  ) THEN
    ALTER TABLE photos ADD COLUMN couple_id uuid REFERENCES couples(id) ON DELETE CASCADE;
  END IF;
END $$;

-- Update existing photos to have couple_id based on uploader's profile
UPDATE photos p
SET couple_id = profiles.couple_id
FROM profiles
WHERE p.uploaded_by = profiles.id
AND profiles.couple_id IS NOT NULL
AND p.couple_id IS NULL;

-- Create index for better performance if it doesn't exist
CREATE INDEX IF NOT EXISTS idx_photos_couple_id ON photos(couple_id);

-- Refresh the schema cache to ensure the column is recognized
NOTIFY pgrst, 'reload schema';

-- Drop existing RLS policies for photos table to recreate them
DROP POLICY IF EXISTS "Photos: Read own and partner photos" ON photos;
DROP POLICY IF EXISTS "Photos: Create own photos" ON photos;
DROP POLICY IF EXISTS "Photos: Update own photos" ON photos;
DROP POLICY IF EXISTS "Photos: Delete own photos" ON photos;
DROP POLICY IF EXISTS "Photos: Read couple photos" ON photos;
DROP POLICY IF EXISTS "Photos: Create couple photos" ON photos;

-- Create new RLS policies for photos table

-- SELECT: Users can read photos from their couple
CREATE POLICY "Photos: Read couple photos"
  ON photos
  FOR SELECT
  TO authenticated
  USING (
    couple_id IN (
      SELECT p.couple_id FROM profiles p 
      WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL
    )
  );

-- INSERT: Users can create photos for their couple
CREATE POLICY "Photos: Create couple photos"
  ON photos
  FOR INSERT
  TO authenticated
  WITH CHECK (
    uploaded_by = auth.uid() AND
    couple_id IN (
      SELECT p.couple_id FROM profiles p 
      WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL
    )
  );

-- UPDATE: Users can update their own photos
CREATE POLICY "Photos: Update own photos"
  ON photos
  FOR UPDATE
  TO authenticated
  USING (uploaded_by = auth.uid())
  WITH CHECK (uploaded_by = auth.uid());

-- DELETE: Users can delete their own photos
CREATE POLICY "Photos: Delete own photos"
  ON photos
  FOR DELETE
  TO authenticated
  USING (uploaded_by = auth.uid());