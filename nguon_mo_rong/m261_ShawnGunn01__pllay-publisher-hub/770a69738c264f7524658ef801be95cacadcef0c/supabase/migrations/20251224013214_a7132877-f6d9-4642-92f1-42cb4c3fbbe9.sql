-- Create error alert settings table
CREATE TABLE public.error_alert_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  is_enabled BOOLEAN DEFAULT true,
  error_rate_threshold NUMERIC(5,2) DEFAULT 5.00,
  time_window_minutes INTEGER DEFAULT 5,
  min_requests_threshold INTEGER DEFAULT 100,
  cooldown_minutes INTEGER DEFAULT 15,
  notify_via_email BOOLEAN DEFAULT true,
  notify_via_in_app BOOLEAN DEFAULT true,
  email_recipients TEXT[] DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(user_id)
);

-- Create error alerts log table
CREATE TABLE public.error_alerts_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  alert_type TEXT NOT NULL,
  error_rate NUMERIC(5,2) NOT NULL,
  total_requests INTEGER NOT NULL,
  error_count INTEGER NOT NULL,
  time_window_minutes INTEGER NOT NULL,
  threshold_exceeded NUMERIC(5,2) NOT NULL,
  triggered_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  acknowledged_at TIMESTAMP WITH TIME ZONE,
  acknowledged_by UUID,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.error_alert_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.error_alerts_log ENABLE ROW LEVEL SECURITY;

-- RLS policies for error_alert_settings
CREATE POLICY "Users can view their own alert settings"
ON public.error_alert_settings
FOR SELECT
USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users can insert their own alert settings"
ON public.error_alert_settings
FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own alert settings"
ON public.error_alert_settings
FOR UPDATE
USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'super_admin'));

-- RLS policies for error_alerts_log (admins only)
CREATE POLICY "Admins can view error alerts"
ON public.error_alerts_log
FOR SELECT
USING (public.has_role(auth.uid(), 'super_admin') OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "System can insert error alerts"
ON public.error_alerts_log
FOR INSERT
WITH CHECK (true);

CREATE POLICY "Admins can update error alerts"
ON public.error_alerts_log
FOR UPDATE
USING (public.has_role(auth.uid(), 'super_admin') OR public.has_role(auth.uid(), 'admin'));

-- Trigger for updated_at
CREATE TRIGGER update_error_alert_settings_updated_at
BEFORE UPDATE ON public.error_alert_settings
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();