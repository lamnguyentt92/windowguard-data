
DROP POLICY IF EXISTS "System inserts notifications" ON public.notifications;
CREATE POLICY "Self or admin inserts notifications" ON public.notifications
  FOR INSERT WITH CHECK (auth.uid() = user_id OR public.has_role(auth.uid(),'admin'));
