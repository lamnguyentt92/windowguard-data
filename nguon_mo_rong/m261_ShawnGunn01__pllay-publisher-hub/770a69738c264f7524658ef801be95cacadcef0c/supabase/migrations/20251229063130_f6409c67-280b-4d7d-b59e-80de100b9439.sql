-- Create publisher_api_keys table for external API authentication
CREATE TABLE public.publisher_api_keys (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  key_hash TEXT NOT NULL,
  key_prefix TEXT NOT NULL,
  scopes TEXT[] NOT NULL DEFAULT ARRAY['matches:read', 'matches:write', 'players:read', 'players:write'],
  environment TEXT NOT NULL DEFAULT 'SANDBOX' CHECK (environment IN ('LIVE', 'SANDBOX')),
  status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'INACTIVE', 'REVOKED')),
  rate_limit_per_minute INTEGER NOT NULL DEFAULT 60,
  last_used_at TIMESTAMP WITH TIME ZONE,
  expires_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create index for fast key lookup
CREATE INDEX idx_publisher_api_keys_key_prefix ON public.publisher_api_keys(key_prefix);
CREATE INDEX idx_publisher_api_keys_publisher_id ON public.publisher_api_keys(publisher_id);

-- Enable RLS
ALTER TABLE public.publisher_api_keys ENABLE ROW LEVEL SECURITY;

-- RLS policies for publisher_api_keys
CREATE POLICY "Super admins can manage all API keys"
ON public.publisher_api_keys FOR ALL
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users can view API keys for their assigned publishers"
ON public.publisher_api_keys FOR SELECT
USING (public.has_publisher_access(auth.uid(), publisher_id));

-- Create API request log table for rate limiting and analytics
CREATE TABLE public.api_request_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  api_key_id UUID REFERENCES public.publisher_api_keys(id) ON DELETE SET NULL,
  publisher_id UUID REFERENCES public.publishers(id) ON DELETE SET NULL,
  endpoint TEXT NOT NULL,
  method TEXT NOT NULL,
  status_code INTEGER NOT NULL,
  response_time_ms INTEGER,
  request_id TEXT NOT NULL,
  ip_address TEXT,
  user_agent TEXT,
  error_message TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create index for rate limiting lookups
CREATE INDEX idx_api_request_log_key_created ON public.api_request_log(api_key_id, created_at DESC);
CREATE INDEX idx_api_request_log_publisher ON public.api_request_log(publisher_id, created_at DESC);

-- Enable RLS
ALTER TABLE public.api_request_log ENABLE ROW LEVEL SECURITY;

-- RLS policies for api_request_log
CREATE POLICY "Super admins can view all API logs"
ON public.api_request_log FOR SELECT
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users can view logs for their assigned publishers"
ON public.api_request_log FOR SELECT
USING (public.has_publisher_access(auth.uid(), publisher_id));

-- Add trigger for updated_at on publisher_api_keys
CREATE TRIGGER update_publisher_api_keys_updated_at
BEFORE UPDATE ON public.publisher_api_keys
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();