
-- AIRA call/message log
CREATE TABLE public.aira_call_logs (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  channel TEXT NOT NULL DEFAULT 'phone',
  direction TEXT NOT NULL DEFAULT 'inbound',
  caller_id TEXT,
  caller_name TEXT,
  status TEXT NOT NULL DEFAULT 'pending',
  summary TEXT,
  action_taken TEXT,
  client_id UUID REFERENCES public.clients(id) ON DELETE SET NULL,
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.aira_call_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own call logs" ON public.aira_call_logs FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own call logs" ON public.aira_call_logs FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own call logs" ON public.aira_call_logs FOR UPDATE TO authenticated USING (auth.uid() = user_id);

-- AIRA settings
CREATE TABLE public.aira_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE,
  is_active BOOLEAN NOT NULL DEFAULT false,
  avatar_gender TEXT NOT NULL DEFAULT 'female',
  avatar_name TEXT NOT NULL DEFAULT 'AIRA',
  voice_lang TEXT NOT NULL DEFAULT 'it-IT',
  voice_rate NUMERIC NOT NULL DEFAULT 1.0,
  voice_pitch NUMERIC NOT NULL DEFAULT 1.0,
  twilio_phone TEXT,
  escalation_phone TEXT,
  auto_answer BOOLEAN NOT NULL DEFAULT true,
  greeting_message TEXT DEFAULT 'Buongiorno, sono AIRA, l''assistente AI. Come posso aiutarla?',
  channels JSONB DEFAULT '{"phone": true, "sms": true, "telegram": true, "whatsapp": false, "messenger": false}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.aira_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own aira settings" ON public.aira_settings FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own aira settings" ON public.aira_settings FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own aira settings" ON public.aira_settings FOR UPDATE TO authenticated USING (auth.uid() = user_id);

-- Enable realtime for call logs
ALTER PUBLICATION supabase_realtime ADD TABLE public.aira_call_logs;
