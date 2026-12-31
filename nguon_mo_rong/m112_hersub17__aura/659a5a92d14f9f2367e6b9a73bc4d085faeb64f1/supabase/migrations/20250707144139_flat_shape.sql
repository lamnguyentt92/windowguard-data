/*
  # Create Photo Storage Bucket and Policies

  1. New Storage Bucket
    - Create 'user-photos' bucket for storing couple photos
    - Set appropriate permissions and RLS policies

  2. Storage Policies
    - Allow users to upload photos to their couple's folder
    - Allow users to view photos from their couple
    - Allow users to delete their own photos
    - Allow users to update their own photos

  3. Security
    - Enforce couple_id-based access control
    - Prevent access to photos from other couples
    - Maintain proper data isolation
*/

-- Create a storage bucket for user photos
INSERT INTO storage.buckets (id, name, public)
VALUES ('user-photos', 'user-photos', false)
ON CONFLICT (id) DO NOTHING;

-- Enable RLS on the storage bucket
UPDATE storage.buckets
SET public = false
WHERE id = 'user-photos';

-- Create RLS policies for the storage bucket

-- Allow users to upload photos to their couple's folder
CREATE POLICY "Users can upload shared couple photos"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'user-photos' AND
  (SELECT p.couple_id FROM public.profiles p WHERE p.id = auth.uid())::text = split_part(name, '/', 1)
);

-- Allow users to view photos from their couple
CREATE POLICY "Users can view shared couple photos"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  (SELECT p.couple_id FROM public.profiles p WHERE p.id = auth.uid())::text = split_part(name, '/', 1)
);

-- Allow users to delete their own photos
CREATE POLICY "Users can delete shared couple photos"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  (SELECT p.couple_id FROM public.profiles p WHERE p.id = auth.uid())::text = split_part(name, '/', 1)
);

-- Allow users to update shared couple photos
CREATE POLICY "Users can update shared couple photos"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  (SELECT p.couple_id FROM public.profiles p WHERE p.id = auth.uid())::text = split_part(name, '/', 1)
);