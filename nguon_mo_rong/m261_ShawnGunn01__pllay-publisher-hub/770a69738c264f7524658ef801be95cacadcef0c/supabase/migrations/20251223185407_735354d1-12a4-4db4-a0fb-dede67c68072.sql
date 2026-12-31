-- Create table for CEO digest settings
CREATE TABLE public.ceo_digest_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  email TEXT NOT NULL,
  is_enabled BOOLEAN DEFAULT true,
  send_day INTEGER DEFAULT 1, -- 0=Sunday, 1=Monday, etc.
  send_hour INTEGER DEFAULT 9, -- Hour in UTC (9 = 9am UTC)
  last_sent_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(user_id)
);

-- Enable RLS
ALTER TABLE public.ceo_digest_settings ENABLE ROW LEVEL SECURITY;

-- Only allow users to manage their own settings
CREATE POLICY "Users can view their own digest settings"
ON public.ceo_digest_settings
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own digest settings"
ON public.ceo_digest_settings
FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own digest settings"
ON public.ceo_digest_settings
FOR UPDATE
USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own digest settings"
ON public.ceo_digest_settings
FOR DELETE
USING (auth.uid() = user_id);

-- Create trigger for updated_at
CREATE TRIGGER update_ceo_digest_settings_updated_at
BEFORE UPDATE ON public.ceo_digest_settings
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();