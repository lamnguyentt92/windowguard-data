/*
  # Fix Photo Storage Policies and Create Photos Table

  1. Schema Updates
    - Create photos table if it doesn't exist
    - Add proper columns and constraints
    - Enable RLS on photos table

  2. Storage Policies
    - Create user-photos bucket if it doesn't exist
    - Fix storage policies to use couple_id correctly
    - Add proper error handling for NULL values
    - Ensure policies work with the correct bucket ID

  3. Security
    - Proper RLS policies for photos table
    - Secure storage access based on couple_id
    - Prevent unauthorized access to photos
*/

-- Create photos table if it doesn't exist
CREATE TABLE IF NOT EXISTS photos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  url text NOT NULL,
  category text,
  is_private boolean DEFAULT false,
  uploaded_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now()
);

-- Enable RLS on photos table
ALTER TABLE photos ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for photos table

-- SELECT: Users can read their own photos and their partner's photos
CREATE POLICY "Photos: Read own and partner photos"
  ON photos
  FOR SELECT
  TO authenticated
  USING (
    uploaded_by = auth.uid() OR 
    uploaded_by IN (
      SELECT partner_id 
      FROM profiles 
      WHERE id = auth.uid() AND partner_id IS NOT NULL
    )
  );

-- INSERT: Users can create photos
CREATE POLICY "Photos: Create own photos"
  ON photos
  FOR INSERT
  TO authenticated
  WITH CHECK (uploaded_by = auth.uid());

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

-- Drop existing policies that might be causing issues
DROP POLICY IF EXISTS "Users can upload shared couple photos" ON storage.objects;
DROP POLICY IF EXISTS "Users can view shared couple photos" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete shared couple photos" ON storage.objects;
DROP POLICY IF EXISTS "Users can update shared couple photos" ON storage.objects;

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