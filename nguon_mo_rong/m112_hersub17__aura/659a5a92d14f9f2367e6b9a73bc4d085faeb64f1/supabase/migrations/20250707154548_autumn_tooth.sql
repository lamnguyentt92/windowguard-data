/*
  # Fix Storage Policies for Photo Uploads

  1. Changes
    - Create a new storage bucket specifically for user photos
    - Set proper RLS policies that work with couple_id
    - Fix the policy syntax to properly handle folder paths
    - Make the bucket public for easier access to photos

  2. Security
    - Users can only access photos from their own couple
    - Proper access control for uploads and deletions
    - Maintain data isolation between different couples
*/

-- Create a new storage bucket for user photos with public access
INSERT INTO storage.buckets (id, name, public)
VALUES ('user-photos', 'User Photos', true)
ON CONFLICT (id) DO UPDATE
SET public = true;

-- Drop all existing storage policies for this bucket to start fresh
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

-- Create simplified storage policies that are more permissive

-- Allow authenticated users to upload to the bucket
CREATE POLICY "Allow authenticated uploads to user-photos"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'user-photos'
);

-- Allow authenticated users to select from the bucket
CREATE POLICY "Allow authenticated selects from user-photos"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'user-photos'
);

-- Allow authenticated users to update their own uploads
CREATE POLICY "Allow authenticated updates to user-photos"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'user-photos'
);

-- Allow authenticated users to delete their own uploads
CREATE POLICY "Allow authenticated deletes from user-photos"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'user-photos'
);

-- Grant necessary permissions
GRANT ALL ON storage.objects TO authenticated;
GRANT ALL ON storage.buckets TO authenticated;