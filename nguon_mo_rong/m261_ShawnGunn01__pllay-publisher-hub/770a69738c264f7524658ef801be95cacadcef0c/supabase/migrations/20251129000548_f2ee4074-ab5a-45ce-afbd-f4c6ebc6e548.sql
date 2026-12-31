-- Table for API request metrics and logs
CREATE TABLE public.api_requests (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID REFERENCES public.publishers(id),
  endpoint TEXT NOT NULL,
  method TEXT NOT NULL,
  status_code INTEGER NOT NULL,
  response_time_ms INTEGER NOT NULL,
  error_code TEXT,
  request_id TEXT NOT NULL,
  game_id TEXT,
  environment TEXT DEFAULT 'production',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Table for webhook delivery events
CREATE TABLE public.webhook_events (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID REFERENCES public.publishers(id),
  webhook_url TEXT NOT NULL,
  event_type TEXT NOT NULL,
  status TEXT NOT NULL, -- 'success', 'failed', 'retrying'
  attempts INTEGER DEFAULT 1,
  response_code INTEGER,
  response_time_ms INTEGER,
  error_message TEXT,
  payload JSONB,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  last_attempt_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Table for daily game statistics
CREATE TABLE public.game_stats_daily (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  game_id TEXT NOT NULL,
  publisher_id UUID REFERENCES public.publishers(id),
  stat_date DATE NOT NULL,
  total_wagers INTEGER DEFAULT 0,
  unique_players INTEGER DEFAULT 0,
  total_revenue INTEGER DEFAULT 0,
  avg_wager_size INTEGER DEFAULT 0,
  match_type TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(game_id, stat_date, match_type)
);

-- Table for game error tracking
CREATE TABLE public.game_error_codes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  game_id TEXT NOT NULL,
  publisher_id UUID REFERENCES public.publishers(id),
  error_code TEXT NOT NULL,
  error_message TEXT NOT NULL,
  occurrence_count INTEGER DEFAULT 1,
  first_seen_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  last_seen_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.api_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.webhook_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.game_stats_daily ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.game_error_codes ENABLE ROW LEVEL SECURITY;

-- RLS Policies for api_requests
CREATE POLICY "Users can view API requests based on publisher access"
  ON public.api_requests FOR SELECT
  USING (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id));

-- RLS Policies for webhook_events
CREATE POLICY "Users can view webhook events based on publisher access"
  ON public.webhook_events FOR SELECT
  USING (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id));

-- RLS Policies for game_stats_daily
CREATE POLICY "Users can view game stats based on publisher access"
  ON public.game_stats_daily FOR SELECT
  USING (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id));

-- RLS Policies for game_error_codes
CREATE POLICY "Users can view game errors based on publisher access"
  ON public.game_error_codes FOR SELECT
  USING (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id));

-- Indexes for performance
CREATE INDEX idx_api_requests_publisher ON public.api_requests(publisher_id);
CREATE INDEX idx_api_requests_created_at ON public.api_requests(created_at DESC);
CREATE INDEX idx_api_requests_endpoint ON public.api_requests(endpoint);
CREATE INDEX idx_api_requests_game_id ON public.api_requests(game_id);

CREATE INDEX idx_webhook_events_publisher ON public.webhook_events(publisher_id);
CREATE INDEX idx_webhook_events_created_at ON public.webhook_events(created_at DESC);
CREATE INDEX idx_webhook_events_status ON public.webhook_events(status);

CREATE INDEX idx_game_stats_daily_game_id ON public.game_stats_daily(game_id);
CREATE INDEX idx_game_stats_daily_date ON public.game_stats_daily(stat_date DESC);
CREATE INDEX idx_game_stats_daily_publisher ON public.game_stats_daily(publisher_id);

CREATE INDEX idx_game_error_codes_game_id ON public.game_error_codes(game_id);
CREATE INDEX idx_game_error_codes_publisher ON public.game_error_codes(publisher_id);
CREATE INDEX idx_game_error_codes_last_seen ON public.game_error_codes(last_seen_at DESC);