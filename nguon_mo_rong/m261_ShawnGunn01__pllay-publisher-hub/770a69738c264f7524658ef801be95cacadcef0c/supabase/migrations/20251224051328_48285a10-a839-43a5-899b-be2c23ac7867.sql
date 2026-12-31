-- Create table for storing historical CEO briefings
CREATE TABLE public.ceo_briefings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  briefing_type TEXT NOT NULL DEFAULT 'daily',
  summary TEXT NOT NULL,
  risks JSONB NOT NULL DEFAULT '[]'::jsonb,
  opportunities JSONB NOT NULL DEFAULT '[]'::jsonb,
  key_metrics JSONB NOT NULL DEFAULT '{}'::jsonb,
  confidence_score NUMERIC(3, 2) NOT NULL DEFAULT 0.85,
  generated_by TEXT NOT NULL DEFAULT 'ai',
  delivery_destination TEXT,
  explanation TEXT,
  raw_data JSONB
);

-- Enable Row Level Security
ALTER TABLE public.ceo_briefings ENABLE ROW LEVEL SECURITY;

-- Create policies for admin access
CREATE POLICY "Admins can view all briefings"
ON public.ceo_briefings
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = auth.uid()
    AND role IN ('admin', 'super_admin')
  )
);

CREATE POLICY "System can insert briefings"
ON public.ceo_briefings
FOR INSERT
WITH CHECK (true);

-- Create index for faster queries by date
CREATE INDEX idx_ceo_briefings_created_at ON public.ceo_briefings(created_at DESC);
CREATE INDEX idx_ceo_briefings_type ON public.ceo_briefings(briefing_type);