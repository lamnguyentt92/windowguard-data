
-- Singleton table to track getUpdates offset
CREATE TABLE public.telegram_bot_state (
  id INT PRIMARY KEY CHECK (id = 1),
  update_offset BIGINT NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Seed the single row
INSERT INTO public.telegram_bot_state (id, update_offset) VALUES (1, 0);

-- Table for storing incoming messages
CREATE TABLE public.telegram_messages (
  update_id BIGINT PRIMARY KEY,
  user_id UUID,
  chat_id BIGINT NOT NULL,
  from_name TEXT,
  text TEXT,
  raw_update JSONB NOT NULL,
  processed BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_telegram_messages_chat_id ON public.telegram_messages (chat_id);
CREATE INDEX idx_telegram_messages_processed ON public.telegram_messages (processed);

-- RLS for telegram_messages: authenticated users can read
ALTER TABLE public.telegram_messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view telegram messages"
  ON public.telegram_messages FOR SELECT TO authenticated USING (true);

CREATE POLICY "Service role can insert telegram messages"
  ON public.telegram_messages FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Authenticated users can update telegram messages"
  ON public.telegram_messages FOR UPDATE TO authenticated USING (true);

-- RLS for bot state (only service_role should write, but allow read)
ALTER TABLE public.telegram_bot_state ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view bot state"
  ON public.telegram_bot_state FOR SELECT TO authenticated USING (true);

-- Enable realtime for telegram_messages
ALTER PUBLICATION supabase_realtime ADD TABLE public.telegram_messages;

-- Enable pg_cron and pg_net extensions
CREATE EXTENSION IF NOT EXISTS pg_cron;
CREATE EXTENSION IF NOT EXISTS pg_net;
