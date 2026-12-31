-- Add UPDATE policies for task_logs, activity_logs, and vice_logs
-- This allows users to edit their own time log entries

-- UPDATE policy for task_logs
CREATE POLICY "Users can update own task logs"
  ON public.task_logs FOR UPDATE
  USING (auth.uid() = user_id);

-- UPDATE policy for activity_logs
CREATE POLICY "Users can update own activity logs"
  ON public.activity_logs FOR UPDATE
  USING (auth.uid() = user_id);

-- UPDATE policy for vice_logs
CREATE POLICY "Users can update own vice logs"
  ON public.vice_logs FOR UPDATE
  USING (auth.uid() = user_id);