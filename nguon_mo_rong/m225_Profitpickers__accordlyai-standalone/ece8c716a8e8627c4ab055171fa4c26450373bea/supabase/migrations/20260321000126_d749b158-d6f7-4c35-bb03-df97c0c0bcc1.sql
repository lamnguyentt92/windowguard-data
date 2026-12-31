INSERT INTO storage.buckets (id, name, public) VALUES ('marketing', 'marketing', true);

CREATE POLICY "Users can upload marketing files" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'marketing' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "Users can view own marketing files" ON storage.objects
  FOR SELECT TO authenticated
  USING (bucket_id = 'marketing' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "Users can delete own marketing files" ON storage.objects
  FOR DELETE TO authenticated
  USING (bucket_id = 'marketing' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "Public can view marketing files" ON storage.objects
  FOR SELECT TO anon
  USING (bucket_id = 'marketing');