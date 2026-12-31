-- Create risk alert settings table
CREATE TABLE public.risk_alert_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  critical_threshold INTEGER NOT NULL DEFAULT 80,
  high_threshold INTEGER NOT NULL DEFAULT 60,
  medium_threshold INTEGER NOT NULL DEFAULT 40,
  enable_critical_alerts BOOLEAN NOT NULL DEFAULT true,
  enable_high_alerts BOOLEAN NOT NULL DEFAULT true,
  enable_medium_alerts BOOLEAN NOT NULL DEFAULT false,
  notify_on_new_high_risk_location BOOLEAN NOT NULL DEFAULT true,
  notify_on_threshold_breach BOOLEAN NOT NULL DEFAULT true,
  cooldown_minutes INTEGER NOT NULL DEFAULT 60,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  CONSTRAINT unique_user_settings UNIQUE (user_id)
);

-- Create risk alerts log table to track sent alerts
CREATE TABLE public.risk_alerts_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  country_code TEXT NOT NULL,
  state_code TEXT,
  risk_score INTEGER NOT NULL,
  risk_level TEXT NOT NULL,
  alert_type TEXT NOT NULL,
  triggered_by UUID,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.risk_alert_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.risk_alerts_log ENABLE ROW LEVEL SECURITY;

-- RLS policies for risk_alert_settings
CREATE POLICY "Users can view their own risk alert settings"
ON public.risk_alert_settings
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own risk alert settings"
ON public.risk_alert_settings
FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own risk alert settings"
ON public.risk_alert_settings
FOR UPDATE
USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own risk alert settings"
ON public.risk_alert_settings
FOR DELETE
USING (auth.uid() = user_id);

-- RLS policies for risk_alerts_log
CREATE POLICY "Admins and moderators can view risk alerts log"
ON public.risk_alerts_log
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

CREATE POLICY "Admins and moderators can insert risk alerts"
ON public.risk_alerts_log
FOR INSERT
WITH CHECK (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

-- Create updated_at trigger for risk_alert_settings
CREATE TRIGGER update_risk_alert_settings_updated_at
BEFORE UPDATE ON public.risk_alert_settings
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();