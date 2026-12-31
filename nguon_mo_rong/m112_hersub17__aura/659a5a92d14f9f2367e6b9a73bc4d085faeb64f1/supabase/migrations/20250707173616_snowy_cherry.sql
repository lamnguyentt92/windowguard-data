/*
  # Fix Photos Table Schema

  1. Schema Changes
    - Add path column to photos table if it doesn't exist
    - Make url column nullable
    - Add couple_id column if it doesn't exist
    - Create indexes for better performance

  2. Storage Configuration
    - Ensure user-photos bucket exists and is public
    - Create permissive storage policies for development
    - Grant necessary permissions
*/

-- Add path column to photos table if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'photos' AND column_name = 'path'
  ) THEN
    ALTER TABLE photos ADD COLUMN path text;
  END IF;
END $$;

-- Make url column nullable
ALTER TABLE photos ALTER COLUMN url DROP NOT NULL;

-- Add couple_id column if it doesn't exist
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

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_photos_path ON photos(path);
CREATE INDEX IF NOT EXISTS idx_photos_couple_id ON photos(couple_id);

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

-- Create extremely permissive storage policies for development
-- In production, you would want more restrictive policies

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

-- Refresh the schema cache to ensure the column is recognized
NOTIFY pgrst, 'reload schema';