
-- Storage RLS: public read for item-photos and avatars, owner-write
CREATE POLICY "Public read item-photos" ON storage.objects FOR SELECT USING (bucket_id = 'item-photos');
CREATE POLICY "Auth upload item-photos" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='item-photos' AND auth.uid()::text = (storage.foldername(name))[1]);
CREATE POLICY "Owner delete item-photos" ON storage.objects FOR DELETE TO authenticated USING (bucket_id='item-photos' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Public read avatars" ON storage.objects FOR SELECT USING (bucket_id = 'avatars');
CREATE POLICY "Auth upload avatars" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='avatars' AND auth.uid()::text = (storage.foldername(name))[1]);
CREATE POLICY "Auth update avatars" ON storage.objects FOR UPDATE TO authenticated USING (bucket_id='avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- verification (private). User uploads own; admins read all.
CREATE POLICY "Users upload own verification" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='verification' AND auth.uid()::text = (storage.foldername(name))[1]);
CREATE POLICY "Users read own verification" ON storage.objects FOR SELECT TO authenticated USING (bucket_id='verification' AND (auth.uid()::text = (storage.foldername(name))[1] OR public.has_role(auth.uid(),'admin')));

-- Lock down internal helpers
REVOKE EXECUTE ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.check_booking_conflict() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_item_rating() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.touch_updated_at() FROM PUBLIC, anon, authenticated;

-- Add search_path to trigger fns missing it
ALTER FUNCTION public.check_booking_conflict() SET search_path = public;
ALTER FUNCTION public.touch_updated_at() SET search_path = public;
