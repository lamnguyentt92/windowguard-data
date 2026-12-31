/*
  # Fix Photo Storage Policies and Bucket

  1. Changes
    - Create user-photos bucket if it doesn't exist
    - Set bucket to private (not public)
    - Create proper RLS policies for the bucket
    - Fix SQL queries to handle NULL values properly
    - Ensure policies use the correct bucket ID

  2. Security
    - Only allow users to access photos from their own couple
    - Prevent access from other couples
    - Maintain proper access control
*/

-- Make sure the bucket exists and is properly configured
INSERT INTO storage.buckets (id, name, public)
VALUES ('user-photos', 'user-photos', false)
ON CONFLICT (id) DO UPDATE
SET public = false;

-- Drop existing policies that might be causing issues
DROP POLICY IF EXISTS "Users can upload shared couple photos" ON storage.objects;
DROP POLICY IF EXISTS "Users can view shared couple photos" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete shared couple photos" ON storage.objects;
DROP POLICY IF EXISTS "Users can update shared couple photos" ON storage.objects;

-- Create new policies with improved SQL that handles NULL values properly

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

-- Grant execute permission
GRANT EXECUTE ON FUNCTION storage.bucket_exists TO authenticated;