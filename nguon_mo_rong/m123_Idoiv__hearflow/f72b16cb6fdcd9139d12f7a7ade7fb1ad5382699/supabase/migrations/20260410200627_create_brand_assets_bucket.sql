-- Create a public storage bucket for brand assets (logo used in transactional emails).
-- These assets must be publicly accessible without authentication so email clients
-- (Gmail, Outlook, etc.) can fetch them — the app URL is behind Cloudflare Access.

INSERT INTO storage.buckets (id, name, public)
VALUES ('brand-assets', 'brand-assets', true)
ON CONFLICT (id) DO NOTHING;

-- Allow anyone to read objects from the brand-assets bucket (public bucket).
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage'
      AND tablename  = 'objects'
      AND policyname = 'brand_assets_public_read'
  ) THEN
    CREATE POLICY "brand_assets_public_read"
      ON storage.objects
      FOR SELECT
      USING (bucket_id = 'brand-assets');
  END IF;
END
$$;
