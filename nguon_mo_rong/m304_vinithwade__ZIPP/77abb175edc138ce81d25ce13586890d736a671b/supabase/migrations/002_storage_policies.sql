-- ============================================================
-- Storage policies for 'sources' and 'podcasts' buckets.
-- Convention: each user gets a folder named after their UUID.
--   sources/{user_id}/{document_id}/{filename}
--   podcasts/{user_id}/{document_id}.mp3
--
-- Run this AFTER creating both buckets in the Storage UI.
-- ============================================================

-- SOURCES bucket --------------------------------------------------

create policy "sources: users can read own"
  on storage.objects for select
  using (
    bucket_id = 'sources'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "sources: users can upload own"
  on storage.objects for insert
  with check (
    bucket_id = 'sources'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "sources: users can update own"
  on storage.objects for update
  using (
    bucket_id = 'sources'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "sources: users can delete own"
  on storage.objects for delete
  using (
    bucket_id = 'sources'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- PODCASTS bucket -------------------------------------------------

create policy "podcasts: users can read own"
  on storage.objects for select
  using (
    bucket_id = 'podcasts'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "podcasts: users can delete own"
  on storage.objects for delete
  using (
    bucket_id = 'podcasts'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Note: writes to 'podcasts' happen from the server (service role bypasses RLS),
-- so we don't add an insert policy for clients.
