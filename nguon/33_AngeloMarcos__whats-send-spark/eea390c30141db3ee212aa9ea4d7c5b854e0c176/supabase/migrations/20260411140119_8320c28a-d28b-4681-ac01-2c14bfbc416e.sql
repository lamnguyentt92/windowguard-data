
CREATE TABLE public.prospection_logs (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  lead_name TEXT,
  lead_phone TEXT NOT NULL,
  lead_category TEXT,
  lead_city TEXT,
  lead_score INTEGER DEFAULT 0,
  message_sent TEXT,
  send_method TEXT NOT NULL DEFAULT 'whatsapp',
  status TEXT NOT NULL DEFAULT 'pending',
  error_message TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

ALTER TABLE public.prospection_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own prospection logs"
ON public.prospection_logs FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own prospection logs"
ON public.prospection_logs FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own prospection logs"
ON public.prospection_logs FOR UPDATE
USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own prospection logs"
ON public.prospection_logs FOR DELETE
USING (auth.uid() = user_id);

CREATE TRIGGER update_prospection_logs_updated_at
BEFORE UPDATE ON public.prospection_logs
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();
