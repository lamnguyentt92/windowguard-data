/*
  # Fix Photos Schema and Storage Access

  1. Schema Updates
    - Make url column nullable
    - Add path column for storage references
    - Remove public_url column if it exists
    - Set storage bucket to public for easier access

  2. Security
    - Create permissive storage policies for development
    - Ensure proper access to the user-photos bucket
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

-- Drop public_url column if it exists (we'll use path instead)
DO $$ 
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'photos' AND column_name = 'public_url'
  ) THEN
    ALTER TABLE photos DROP COLUMN public_url;
  END IF;
END $$;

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