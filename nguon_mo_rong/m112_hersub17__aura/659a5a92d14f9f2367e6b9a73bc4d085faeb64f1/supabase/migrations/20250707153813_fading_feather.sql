/*
  # Fix Photo Storage and Vault Page Issues

  1. Schema Updates
    - Add couple_id column to photos table if it doesn't exist
    - Update existing photos to have couple_id based on uploader's profile
    - Create proper indexes for performance

  2. Storage Policies
    - Create user-photos bucket if it doesn't exist
    - Set proper RLS policies for storage access
    - Fix policy syntax to prevent errors

  3. Database Policies
    - Update RLS policies for photos table
    - Ensure proper access control for couples
*/

-- Create photos table if it doesn't exist
CREATE TABLE IF NOT EXISTS photos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  url text NOT NULL,
  category text,
  is_private boolean DEFAULT false,
  uploaded_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  couple_id uuid REFERENCES couples(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now()
);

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

-- Enable RLS on photos table
ALTER TABLE photos ENABLE ROW LEVEL SECURITY;

-- Drop existing RLS policies for photos table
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

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_photos_uploaded_by ON photos(uploaded_by);
CREATE INDEX IF NOT EXISTS idx_photos_couple_id ON photos(couple_id);
CREATE INDEX IF NOT EXISTS idx_photos_is_private ON photos(is_private);

-- Create a function to check if a bucket exists
CREATE OR REPLACE FUNCTION storage.bucket_exists(bucket_name TEXT)
RETURNS BOOLEAN AS $$
DECLARE
  bucket_exists BOOLEAN;
BEGIN
  SELECT EXISTS(
    SELECT 1 FROM storage.buckets WHERE id = bucket_name
  ) INTO bucket_exists;
  
  RETURN bucket_exists;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create user-photos bucket if it doesn't exist
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM storage.buckets WHERE id = 'user-photos') THEN
    INSERT INTO storage.buckets (id, name, public)
    VALUES ('user-photos', 'User Photos', false);
  ELSE
    -- Make sure the bucket is not public
    UPDATE storage.buckets
    SET public = false
    WHERE id = 'user-photos';
  END IF;
END $$;

-- Drop existing storage policies
DO $$
BEGIN
  BEGIN
    DROP POLICY IF EXISTS "Users can upload shared couple photos" ON storage.objects;
  EXCEPTION WHEN OTHERS THEN
    -- Policy doesn't exist, ignore
  END;
  
  BEGIN
    DROP POLICY IF EXISTS "Users can view shared couple photos" ON storage.objects;
  EXCEPTION WHEN OTHERS THEN
    -- Policy doesn't exist, ignore
  END;
  
  BEGIN
    DROP POLICY IF EXISTS "Users can delete shared couple photos" ON storage.objects;
  EXCEPTION WHEN OTHERS THEN
    -- Policy doesn't exist, ignore
  END;
  
  BEGIN
    DROP POLICY IF EXISTS "Users can update shared couple photos" ON storage.objects;
  EXCEPTION WHEN OTHERS THEN
    -- Policy doesn't exist, ignore
  END;
END $$;

-- Create new storage policies with improved SQL that handles NULL values properly

-- Allow users to upload photos to their couple's folder
CREATE POLICY "Users can upload shared couple photos"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'user-photos' AND
  EXISTS (
    SELECT 1 FROM public.profiles p 
    WHERE p.id = auth.uid() 
    AND p.couple_id IS NOT NULL
    AND p.couple_id::text = split_part(name, '/', 1)
  )
);

-- Allow users to view photos from their couple
CREATE POLICY "Users can view shared couple photos"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  EXISTS (
    SELECT 1 FROM public.profiles p 
    WHERE p.id = auth.uid() 
    AND p.couple_id IS NOT NULL
    AND p.couple_id::text = split_part(name, '/', 1)
  )
);

-- Allow users to delete photos from their couple
CREATE POLICY "Users can delete shared couple photos"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  EXISTS (
    SELECT 1 FROM public.profiles p 
    WHERE p.id = auth.uid() 
    AND p.couple_id IS NOT NULL
    AND p.couple_id::text = split_part(name, '/', 1)
  )
);

-- Allow users to update photos from their couple
CREATE POLICY "Users can update shared couple photos"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  EXISTS (
    SELECT 1 FROM public.profiles p 
    WHERE p.id = auth.uid() 
    AND p.couple_id IS NOT NULL
    AND p.couple_id::text = split_part(name, '/', 1)
  )
);

-- Grant necessary permissions
GRANT ALL ON storage.objects TO authenticated;
GRANT ALL ON storage.buckets TO authenticated;
GRANT EXECUTE ON FUNCTION storage.bucket_exists TO authenticated;