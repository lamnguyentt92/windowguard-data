/*
  # Fix Photo Storage Policies

  1. Changes
    - Create a new migration to fix the storage policies for user-photos bucket
    - Update the policies to correctly handle couple_id in the path
    - Ensure proper access control for photo uploads and downloads

  2. Security
    - Maintain proper access control for couples
    - Prevent access to photos from other couples
    - Allow both partners to access photos within their couple
*/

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
  (
    -- Get the user's couple_id and ensure it matches the first part of the path
    (SELECT p.couple_id FROM public.profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)::text = split_part(name, '/', 1)
  )
);

-- Allow users to view photos from their couple
CREATE POLICY "Users can view shared couple photos"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  (
    -- Get the user's couple_id and ensure it matches the first part of the path
    (SELECT p.couple_id FROM public.profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)::text = split_part(name, '/', 1)
  )
);

-- Allow users to delete photos from their couple
CREATE POLICY "Users can delete shared couple photos"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  (
    -- Get the user's couple_id and ensure it matches the first part of the path
    (SELECT p.couple_id FROM public.profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)::text = split_part(name, '/', 1)
  )
);

-- Allow users to update photos from their couple
CREATE POLICY "Users can update shared couple photos"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'user-photos' AND
  (
    -- Get the user's couple_id and ensure it matches the first part of the path
    (SELECT p.couple_id FROM public.profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)::text = split_part(name, '/', 1)
  )
);

-- Make sure the bucket exists and is properly configured
INSERT INTO storage.buckets (id, name, public)
VALUES ('user-photos', 'user-photos', false)
ON CONFLICT (id) DO UPDATE
SET public = false;