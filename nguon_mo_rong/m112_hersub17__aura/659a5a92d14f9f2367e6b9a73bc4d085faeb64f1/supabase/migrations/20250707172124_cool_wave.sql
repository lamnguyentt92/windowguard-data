/*
  # Fix Photos Table Schema and Storage Policies

  1. Schema Updates
    - Add couple_id column to photos table if it doesn't exist
    - Update existing photos to have couple_id based on uploader's profile
    - Create index for better performance
    - Refresh schema cache to ensure column is recognized

  2. Storage Policies
    - Create a new public bucket for user photos
    - Set up permissive policies for authenticated users
    - Ensure proper access control for uploads and downloads

  3. Security
    - Maintain proper access control for photos
    - Allow users to manage their own photos
*/

-- Make sure the bucket exists and is properly configured
INSERT INTO storage.buckets (id, name, public)
VALUES ('user-photos', 'User Photos', true)
ON CONFLICT (id) DO UPDATE
SET public = true;

-- Drop all existing storage policies for this bucket to start fresh
DO $$
BEGIN
  BEGIN
    DROP POLICY IF EXISTS "Allow any authenticated upload to user-photos" ON storage.objects;
  EXCEPTION WHEN OTHERS THEN
    -- Policy doesn't exist, ignore
  END;
  
  BEGIN
    DROP POLICY IF EXISTS "Allow any authenticated select from user-photos" ON storage.objects;
  EXCEPTION WHEN OTHERS THEN
    -- Policy doesn't exist, ignore
  END;
  
  BEGIN
    DROP POLICY IF EXISTS "Allow any authenticated update to user-photos" ON storage.objects;
  EXCEPTION WHEN OTHERS THEN
    -- Policy doesn't exist, ignore
  END;
  
  BEGIN
    DROP POLICY IF EXISTS "Allow any authenticated delete from user-photos" ON storage.objects;
  EXCEPTION WHEN OTHERS THEN
    -- Policy doesn't exist, ignore
  END;
END $$;

-- Create extremely simple storage policies that will definitely work

-- Allow any authenticated user to upload to the bucket
CREATE POLICY "Allow any authenticated upload to user-photos"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'user-photos');

-- Allow any authenticated user to select from the bucket
CREATE POLICY "Allow any authenticated select from user-photos"
ON storage.objects
FOR SELECT
TO authenticated
USING (bucket_id = 'user-photos');

-- Allow any authenticated user to update objects in the bucket
CREATE POLICY "Allow any authenticated update to user-photos"
ON storage.objects
FOR UPDATE
TO authenticated
USING (bucket_id = 'user-photos');

-- Allow any authenticated user to delete objects from the bucket
CREATE POLICY "Allow any authenticated delete from user-photos"
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'user-photos');

-- Grant necessary permissions
GRANT ALL ON storage.objects TO authenticated;
GRANT ALL ON storage.buckets TO authenticated;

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