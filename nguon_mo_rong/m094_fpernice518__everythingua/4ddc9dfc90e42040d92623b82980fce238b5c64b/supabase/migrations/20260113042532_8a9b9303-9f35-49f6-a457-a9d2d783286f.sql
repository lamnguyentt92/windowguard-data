-- Create storage bucket for pre-generated UA audio files
INSERT INTO storage.buckets (id, name, public, file_size_limit)
VALUES ('ua-audio', 'ua-audio', true, 52428800)
ON CONFLICT (id) DO NOTHING;

-- Allow public read access to audio files
CREATE POLICY "Public read access for UA audio"
ON storage.objects FOR SELECT
USING (bucket_id = 'ua-audio');