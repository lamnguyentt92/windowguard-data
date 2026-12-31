-- Sobriety tracking for consecutive logging days
CREATE TABLE public.sobriety_tracking (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL UNIQUE,
  current_streak integer DEFAULT 0,
  longest_streak integer DEFAULT 0,
  streak_start_date date,
  last_logged_date date,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Pause requests that require sponsor/accountability partner approval
CREATE TABLE public.sobriety_pauses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  requested_at timestamptz DEFAULT now(),
  start_date date NOT NULL,
  end_date date NOT NULL,
  reason text,
  status text DEFAULT 'pending',
  approved_by uuid,
  approved_at timestamptz,
  group_id uuid,
  created_at timestamptz DEFAULT now()
);

-- Notification settings for push reminders
CREATE TABLE public.notification_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL UNIQUE,
  enabled boolean DEFAULT true,
  reminder_times jsonb DEFAULT '["09:00", "12:00", "15:00", "18:00", "21:00"]'::jsonb,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Enable RLS on all new tables
ALTER TABLE public.sobriety_tracking ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sobriety_pauses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_settings ENABLE ROW LEVEL SECURITY;

-- Sobriety tracking policies
CREATE POLICY "Users can view own sobriety tracking"
ON public.sobriety_tracking FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own sobriety tracking"
ON public.sobriety_tracking FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own sobriety tracking"
ON public.sobriety_tracking FOR UPDATE
USING (auth.uid() = user_id);

-- Sobriety pauses policies
CREATE POLICY "Users can view own pause requests"
ON public.sobriety_pauses FOR SELECT
USING (auth.uid() = user_id OR auth.uid() = approved_by OR is_group_member(auth.uid(), group_id));

CREATE POLICY "Users can create own pause requests"
ON public.sobriety_pauses FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update pause requests they can approve"
ON public.sobriety_pauses FOR UPDATE
USING (auth.uid() = user_id OR auth.uid() = approved_by OR is_group_member(auth.uid(), group_id));

-- Notification settings policies
CREATE POLICY "Users can view own notification settings"
ON public.notification_settings FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own notification settings"
ON public.notification_settings FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own notification settings"
ON public.notification_settings FOR UPDATE
USING (auth.uid() = user_id);

-- Meeting attachments storage bucket
INSERT INTO storage.buckets (id, name, public)
VALUES ('meeting-attachments', 'meeting-attachments', false);

-- Storage policies for meeting attachments
CREATE POLICY "Users can upload own meeting attachments"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'meeting-attachments' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Users can view own meeting attachments"
ON storage.objects FOR SELECT
USING (bucket_id = 'meeting-attachments' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Users can delete own meeting attachments"
ON storage.objects FOR DELETE
USING (bucket_id = 'meeting-attachments' AND auth.uid()::text = (storage.foldername(name))[1]);

-- Trigger for updated_at on new tables
CREATE TRIGGER update_sobriety_tracking_updated_at
BEFORE UPDATE ON public.sobriety_tracking
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_notification_settings_updated_at
BEFORE UPDATE ON public.notification_settings
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();