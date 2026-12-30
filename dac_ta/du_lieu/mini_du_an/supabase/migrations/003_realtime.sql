ALTER PUBLICATION supabase_realtime ADD TABLE public.announcements;
ALTER PUBLICATION supabase_realtime ADD TABLE announcements;
CREATE POLICY read_own ON public.messages FOR SELECT USING (auth.uid() IS NOT NULL);
