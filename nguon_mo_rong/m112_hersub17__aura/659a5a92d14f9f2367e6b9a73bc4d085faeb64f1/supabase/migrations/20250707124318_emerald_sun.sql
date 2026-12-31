/*
  # Add Storage Bucket for Photos

  1. New Features
    - Create a storage bucket for photos
    - Set up RLS policies for the storage bucket
    - Allow users to upload and access their own photos
    - Allow users to access their partner's photos

  2. Security
    - Enable RLS on the storage bucket
    - Ensure users can only access photos from their relationship
    - Prevent unauthorized access to private photos
*/

-- Create a storage bucket for photos
INSERT INTO storage.buckets (id, name, public)
VALUES ('photos', 'photos', true)
ON CONFLICT (id) DO NOTHING;

-- Enable RLS on the storage bucket
UPDATE storage.buckets
SET public = false
WHERE id = 'photos';

-- Create RLS policies for the storage bucket

-- Allow users to read their own photos
CREATE POLICY "Users can read own photos in storage"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'photos' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow users to read their partner's photos
CREATE POLICY "Users can read partner photos in storage"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'photos' AND
  (storage.foldername(name))[1] IN (
    SELECT partner_id::text
    FROM profiles
    WHERE id = auth.uid() AND partner_id IS NOT NULL
  )
);

-- Allow users to upload photos to their own folder
CREATE POLICY "Users can upload photos to own folder"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'photos' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow users to update their own photos
CREATE POLICY "Users can update own photos in storage"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'photos' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow users to delete their own photos
CREATE POLICY "Users can delete own photos in storage"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'photos' AND
  (storage.foldername(name))[1] = auth.uid()::text
);