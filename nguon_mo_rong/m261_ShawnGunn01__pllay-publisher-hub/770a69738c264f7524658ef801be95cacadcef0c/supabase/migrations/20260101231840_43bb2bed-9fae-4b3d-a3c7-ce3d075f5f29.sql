-- Publisher Webhooks Configuration Table
CREATE TABLE public.publisher_webhooks (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  event_types TEXT[] NOT NULL DEFAULT '{}',
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'disabled', 'paused')),
  secret_hash TEXT,
  secret_prefix TEXT,
  description TEXT,
  failure_count INTEGER DEFAULT 0,
  last_triggered_at TIMESTAMP WITH TIME ZONE,
  last_status TEXT,
  last_response_code INTEGER,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.publisher_webhooks ENABLE ROW LEVEL SECURITY;

-- RLS Policies for publisher_webhooks
CREATE POLICY "Users can view webhooks for publishers they have access to"
ON public.publisher_webhooks
FOR SELECT
USING (has_publisher_access(auth.uid(), publisher_id));

CREATE POLICY "Users can create webhooks for publishers they have access to"
ON public.publisher_webhooks
FOR INSERT
WITH CHECK (has_publisher_access(auth.uid(), publisher_id));

CREATE POLICY "Users can update webhooks for publishers they have access to"
ON public.publisher_webhooks
FOR UPDATE
USING (has_publisher_access(auth.uid(), publisher_id));

CREATE POLICY "Users can delete webhooks for publishers they have access to"
ON public.publisher_webhooks
FOR DELETE
USING (has_publisher_access(auth.uid(), publisher_id));

-- Add updated_at trigger
CREATE TRIGGER update_publisher_webhooks_updated_at
BEFORE UPDATE ON public.publisher_webhooks
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Publisher Environments Table
CREATE TABLE public.publisher_environments (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  environment TEXT NOT NULL CHECK (environment IN ('sandbox', 'live')),
  is_active BOOLEAN DEFAULT true,
  api_version TEXT DEFAULT 'v1',
  rate_limit_per_minute INTEGER DEFAULT 1000,
  webhook_url TEXT,
  allowed_origins TEXT[] DEFAULT '{}',
  ip_allowlist TEXT[] DEFAULT '{}',
  settings JSONB DEFAULT '{}',
  last_activity_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(publisher_id, environment)
);

-- Enable RLS
ALTER TABLE public.publisher_environments ENABLE ROW LEVEL SECURITY;

-- RLS Policies for publisher_environments
CREATE POLICY "Users can view environments for publishers they have access to"
ON public.publisher_environments
FOR SELECT
USING (has_publisher_access(auth.uid(), publisher_id));

CREATE POLICY "Users can create environments for publishers they have access to"
ON public.publisher_environments
FOR INSERT
WITH CHECK (has_publisher_access(auth.uid(), publisher_id));

CREATE POLICY "Users can update environments for publishers they have access to"
ON public.publisher_environments
FOR UPDATE
USING (has_publisher_access(auth.uid(), publisher_id));

CREATE POLICY "Users can delete environments for publishers they have access to"
ON public.publisher_environments
FOR DELETE
USING (has_publisher_access(auth.uid(), publisher_id));

-- Add updated_at trigger
CREATE TRIGGER update_publisher_environments_updated_at
BEFORE UPDATE ON public.publisher_environments
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Integration Checklist Table (tracks per-environment setup steps)
CREATE TABLE public.publisher_integration_checklist (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  environment_id UUID NOT NULL REFERENCES public.publisher_environments(id) ON DELETE CASCADE,
  step_key TEXT NOT NULL,
  step_name TEXT NOT NULL,
  is_completed BOOLEAN DEFAULT false,
  completed_at TIMESTAMP WITH TIME ZONE,
  completed_by UUID,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(environment_id, step_key)
);

-- Enable RLS
ALTER TABLE public.publisher_integration_checklist ENABLE ROW LEVEL SECURITY;

-- RLS Policies for integration checklist (via environment -> publisher)
CREATE POLICY "Users can view checklist for environments they have access to"
ON public.publisher_integration_checklist
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.publisher_environments pe
    WHERE pe.id = environment_id
    AND has_publisher_access(auth.uid(), pe.publisher_id)
  )
);

CREATE POLICY "Users can update checklist for environments they have access to"
ON public.publisher_integration_checklist
FOR UPDATE
USING (
  EXISTS (
    SELECT 1 FROM public.publisher_environments pe
    WHERE pe.id = environment_id
    AND has_publisher_access(auth.uid(), pe.publisher_id)
  )
);

CREATE POLICY "Users can insert checklist items for environments they have access to"
ON public.publisher_integration_checklist
FOR INSERT
WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.publisher_environments pe
    WHERE pe.id = environment_id
    AND has_publisher_access(auth.uid(), pe.publisher_id)
  )
);

-- Add updated_at trigger
CREATE TRIGGER update_publisher_integration_checklist_updated_at
BEFORE UPDATE ON public.publisher_integration_checklist
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Create indexes for performance
CREATE INDEX idx_publisher_webhooks_publisher_id ON public.publisher_webhooks(publisher_id);
CREATE INDEX idx_publisher_webhooks_status ON public.publisher_webhooks(status);
CREATE INDEX idx_publisher_environments_publisher_id ON public.publisher_environments(publisher_id);
CREATE INDEX idx_publisher_environments_environment ON public.publisher_environments(environment);
CREATE INDEX idx_publisher_integration_checklist_environment_id ON public.publisher_integration_checklist(environment_id);