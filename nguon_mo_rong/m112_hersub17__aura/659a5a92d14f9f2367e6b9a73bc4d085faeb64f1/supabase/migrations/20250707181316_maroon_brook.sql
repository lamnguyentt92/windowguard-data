/*
  # Fix Photo Display Issues

  1. Schema Updates
    - Make the photos table url column nullable
    - Add a public_url column to store the complete URL for display
    - Create a trigger to automatically generate public_url from path
    - Update existing photos to populate public_url

  2. Storage Configuration
    - Ensure user-photos bucket is public for image display
    - Create permissive storage policies for development
*/

-- Add public_url column to photos table if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'photos' AND column_name = 'public_url'
  ) THEN
    ALTER TABLE photos ADD COLUMN public_url text;
  END IF;
END $$;

-- Make sure url column is nullable
ALTER TABLE photos ALTER COLUMN url DROP NOT NULL;

-- Create function to generate public URL from path
CREATE OR REPLACE FUNCTION generate_photo_public_url()
RETURNS TRIGGER AS $$
DECLARE
  base_url text;
BEGIN
  -- Get the Supabase project URL from the current request
  base_url := current_setting('request.headers', true)::json->'origin';
  
  -- If we couldn't get it from headers, use a fallback approach
  IF base_url IS NULL THEN
    -- Try to get it from auth.jwt()
    base_url := (SELECT COALESCE(
      (SELECT current_setting('request.jwt.claims', true)::json->>'iss'),
      (SELECT regexp_replace(current_setting('request.url', true), '^(https?://[^/]+).*', '\1'))
    ));
  END IF;
  
  -- If we still don't have it, use a placeholder that frontend can replace
  IF base_url IS NULL OR base_url = '' OR base_url::text = 'null' THEN
    base_url := '{{SUPABASE_URL}}';
  END IF;
  
  -- Generate the public URL
  IF NEW.path IS NOT NULL THEN
    NEW.public_url := base_url || '/storage/v1/object/public/user-photos/' || NEW.path;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger to automatically generate public_url
DROP TRIGGER IF EXISTS generate_photo_public_url_trigger ON photos;
CREATE TRIGGER generate_photo_public_url_trigger
BEFORE INSERT OR UPDATE ON photos
FOR EACH ROW
WHEN (NEW.path IS NOT NULL AND (NEW.public_url IS NULL OR NEW.path IS DISTINCT FROM OLD.path))
EXECUTE FUNCTION generate_photo_public_url();

-- Update existing photos to generate public_url
UPDATE photos
SET public_url = NULL
WHERE path IS NOT NULL AND public_url IS NULL;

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