-- Migration: Create notification_recipients table for backoffice management
-- Manages who receives email notifications for proposals, orders, and other documents.

CREATE TABLE IF NOT EXISTS public.notification_recipients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'altro',
  -- role: 'utente' | 'cliente' | 'fornitore' | 'altro'
  document_types TEXT[] NOT NULL DEFAULT ARRAY['proposal'],
  -- document_types can contain: 'proposal', 'order', 'invoice', 'all'
  is_active BOOLEAN NOT NULL DEFAULT true,
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.notification_recipients ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own notification_recipients"
  ON public.notification_recipients FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own notification_recipients"
  ON public.notification_recipients FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own notification_recipients"
  ON public.notification_recipients FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own notification_recipients"
  ON public.notification_recipients FOR DELETE
  USING (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.update_notification_recipients_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER notification_recipients_updated_at
  BEFORE UPDATE ON public.notification_recipients
  FOR EACH ROW EXECUTE FUNCTION public.update_notification_recipients_updated_at();
