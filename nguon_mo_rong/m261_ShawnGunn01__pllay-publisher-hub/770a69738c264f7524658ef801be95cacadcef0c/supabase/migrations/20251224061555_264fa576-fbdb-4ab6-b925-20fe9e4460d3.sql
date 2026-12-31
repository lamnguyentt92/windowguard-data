-- Create storage bucket for case evidence files
INSERT INTO storage.buckets (id, name, public)
VALUES ('case-evidence', 'case-evidence', false);

-- Create RLS policies for case evidence bucket
CREATE POLICY "Authenticated users can upload case evidence"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'case-evidence');

CREATE POLICY "Authenticated users can view case evidence"
ON storage.objects FOR SELECT
TO authenticated
USING (bucket_id = 'case-evidence');

CREATE POLICY "Authenticated users can update case evidence"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'case-evidence');

CREATE POLICY "Authenticated users can delete case evidence"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'case-evidence');