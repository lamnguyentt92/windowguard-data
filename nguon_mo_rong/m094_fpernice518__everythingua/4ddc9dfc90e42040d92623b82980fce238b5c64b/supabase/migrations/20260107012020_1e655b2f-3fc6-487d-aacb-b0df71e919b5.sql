-- Create task_logs table for analytics tracking
CREATE TABLE public.task_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  task_id UUID NOT NULL REFERENCES public.tasks(id) ON DELETE CASCADE,
  user_id UUID NOT NULL,
  duration_minutes INTEGER NOT NULL,
  logged_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  notes TEXT
);

-- Enable Row Level Security
ALTER TABLE public.task_logs ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Users can view own task logs"
  ON public.task_logs FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own task logs"
  ON public.task_logs FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own task logs"
  ON public.task_logs FOR DELETE
  USING (auth.uid() = user_id);

-- Create meetings table for UA meeting directory
CREATE TABLE public.meetings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  day_of_week INTEGER CHECK (day_of_week >= 0 AND day_of_week <= 6),
  time_utc TIME NOT NULL,
  timezone TEXT DEFAULT 'America/New_York',
  duration_minutes INTEGER DEFAULT 60,
  meeting_url TEXT,
  phone_number TEXT,
  access_code TEXT,
  description TEXT,
  meeting_type TEXT DEFAULT 'online',
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.meetings ENABLE ROW LEVEL SECURITY;

-- Public read access for meetings
CREATE POLICY "Anyone can view meetings"
  ON public.meetings FOR SELECT
  USING (true);

-- Only admins can modify meetings (via has_role function)
CREATE POLICY "Admins can insert meetings"
  ON public.meetings FOR INSERT
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Admins can update meetings"
  ON public.meetings FOR UPDATE
  USING (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Admins can delete meetings"
  ON public.meetings FOR DELETE
  USING (public.has_role(auth.uid(), 'admin'));

-- Insert initial UA meeting data
INSERT INTO public.meetings (title, day_of_week, time_utc, timezone, duration_minutes, meeting_url, description, meeting_type) VALUES
  ('Daily UA Meeting', 0, '14:00', 'America/New_York', 60, 'https://zoom.us', 'Sunday daily meeting', 'online'),
  ('Daily UA Meeting', 1, '14:00', 'America/New_York', 60, 'https://zoom.us', 'Monday daily meeting', 'online'),
  ('Daily UA Meeting', 2, '14:00', 'America/New_York', 60, 'https://zoom.us', 'Tuesday daily meeting', 'online'),
  ('Daily UA Meeting', 3, '14:00', 'America/New_York', 60, 'https://zoom.us', 'Wednesday daily meeting', 'online'),
  ('Daily UA Meeting', 4, '14:00', 'America/New_York', 60, 'https://zoom.us', 'Thursday daily meeting', 'online'),
  ('Daily UA Meeting', 5, '14:00', 'America/New_York', 60, 'https://zoom.us', 'Friday daily meeting', 'online'),
  ('Daily UA Meeting', 6, '14:00', 'America/New_York', 60, 'https://zoom.us', 'Saturday daily meeting', 'online'),
  ('Morning Clarity', 1, '11:00', 'America/New_York', 60, 'https://zoom.us', 'Monday morning clarity meeting', 'online'),
  ('Evening Serenity', 3, '20:00', 'America/New_York', 60, 'https://zoom.us', 'Wednesday evening meeting', 'online'),
  ('Weekend Warrior', 6, '10:00', 'America/New_York', 90, 'https://zoom.us', 'Saturday extended meeting', 'online');