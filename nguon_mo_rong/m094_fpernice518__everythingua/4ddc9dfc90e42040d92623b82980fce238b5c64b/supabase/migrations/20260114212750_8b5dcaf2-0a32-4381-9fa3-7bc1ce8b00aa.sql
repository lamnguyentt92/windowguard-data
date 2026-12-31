-- Phase 1: Create timers table for cross-device sync
CREATE TABLE public.timers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  mode text NOT NULL CHECK (mode IN ('countdown', 'stopwatch')),
  initial_time integer NOT NULL DEFAULT 0,
  is_running boolean NOT NULL DEFAULT false,
  is_complete boolean NOT NULL DEFAULT false,
  started_at timestamptz,
  accumulated_time integer NOT NULL DEFAULT 0,
  linked_item_id text,
  linked_item_type text,
  linked_item_name text,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

-- Enable RLS
ALTER TABLE public.timers ENABLE ROW LEVEL SECURITY;

-- RLS policies for timers
CREATE POLICY "Users can view own timers" ON public.timers
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create own timers" ON public.timers
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own timers" ON public.timers
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own timers" ON public.timers
  FOR DELETE USING (auth.uid() = user_id);

-- Trigger for updated_at
CREATE TRIGGER update_timers_updated_at
  BEFORE UPDATE ON public.timers
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Phase 7: Extend meetings table for user-created meetings
ALTER TABLE public.meetings 
ADD COLUMN IF NOT EXISTS user_id uuid,
ADD COLUMN IF NOT EXISTS is_user_created boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS phone_numbers jsonb DEFAULT '[]',
ADD COLUMN IF NOT EXISTS attachments jsonb DEFAULT '[]',
ADD COLUMN IF NOT EXISTS expires_at timestamptz;

-- RLS policies for user-created meetings
CREATE POLICY "Users can create own meetings" ON public.meetings
  FOR INSERT WITH CHECK (
    (is_user_created = true AND auth.uid() = user_id) OR 
    has_role(auth.uid(), 'admin'::app_role)
  );

CREATE POLICY "Users can update own user-created meetings" ON public.meetings
  FOR UPDATE USING (
    (is_user_created = true AND auth.uid() = user_id) OR 
    has_role(auth.uid(), 'admin'::app_role)
  );

CREATE POLICY "Users can delete own user-created meetings" ON public.meetings
  FOR DELETE USING (
    (is_user_created = true AND auth.uid() = user_id) OR 
    has_role(auth.uid(), 'admin'::app_role)
  );