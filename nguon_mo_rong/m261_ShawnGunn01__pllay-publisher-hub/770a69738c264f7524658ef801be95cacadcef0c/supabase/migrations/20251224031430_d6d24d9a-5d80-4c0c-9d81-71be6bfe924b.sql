-- Create automated risk settings table
CREATE TABLE public.automated_risk_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  freeze_wallet_threshold INTEGER NOT NULL DEFAULT 85,
  pause_payouts_threshold INTEGER NOT NULL DEFAULT 70,
  auto_freeze_enabled BOOLEAN NOT NULL DEFAULT true,
  auto_pause_enabled BOOLEAN NOT NULL DEFAULT true,
  notify_on_action BOOLEAN NOT NULL DEFAULT true,
  cooldown_hours INTEGER NOT NULL DEFAULT 24,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create automated risk actions log table
CREATE TABLE public.automated_risk_actions_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  player_id TEXT NOT NULL,
  action_type TEXT NOT NULL,
  reason TEXT NOT NULL,
  risk_score INTEGER NOT NULL,
  risk_tier TEXT NOT NULL,
  triggered_by TEXT NOT NULL,
  threshold_value INTEGER NOT NULL DEFAULT 0,
  anomalies_detected JSONB,
  patterns_detected JSONB,
  performed_by TEXT NOT NULL DEFAULT 'system',
  acknowledged_at TIMESTAMP WITH TIME ZONE,
  acknowledged_by TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.automated_risk_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.automated_risk_actions_log ENABLE ROW LEVEL SECURITY;

-- RLS policies for automated_risk_settings
CREATE POLICY "Users can view their own settings"
ON public.automated_risk_settings
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own settings"
ON public.automated_risk_settings
FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own settings"
ON public.automated_risk_settings
FOR UPDATE
USING (auth.uid() = user_id);

-- RLS policies for automated_risk_actions_log (viewable by all authenticated users for audit)
CREATE POLICY "Authenticated users can view action logs"
ON public.automated_risk_actions_log
FOR SELECT
USING (auth.role() = 'authenticated');

CREATE POLICY "Service role can insert action logs"
ON public.automated_risk_actions_log
FOR INSERT
WITH CHECK (true);

-- Create index for faster queries
CREATE INDEX idx_automated_risk_actions_player_id ON public.automated_risk_actions_log(player_id);
CREATE INDEX idx_automated_risk_actions_created_at ON public.automated_risk_actions_log(created_at DESC);
CREATE INDEX idx_automated_risk_actions_action_type ON public.automated_risk_actions_log(action_type);