-- Add DELETE policy for sobriety_tracking
CREATE POLICY "Users can delete own sobriety tracking" 
  ON public.sobriety_tracking
  FOR DELETE 
  TO public
  USING (auth.uid() = user_id);

-- Add DELETE policy for sobriety_pauses
CREATE POLICY "Users can delete own sobriety pauses" 
  ON public.sobriety_pauses
  FOR DELETE 
  TO public
  USING (auth.uid() = user_id);

-- Add DELETE policy for notification_settings
CREATE POLICY "Users can delete own notification settings" 
  ON public.notification_settings
  FOR DELETE 
  TO public
  USING (auth.uid() = user_id);

-- Add DELETE policy for timer_alerts
CREATE POLICY "Users can delete own timer alerts" 
  ON public.timer_alerts
  FOR DELETE 
  TO public
  USING (auth.uid() = user_id);