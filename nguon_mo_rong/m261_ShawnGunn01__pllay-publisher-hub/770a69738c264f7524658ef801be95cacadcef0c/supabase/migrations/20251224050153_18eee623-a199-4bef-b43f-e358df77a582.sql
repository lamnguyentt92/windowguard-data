-- Create table for agent schedules
CREATE TABLE public.agent_schedules (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  agent_id TEXT NOT NULL REFERENCES public.agent_configurations(agent_id) ON DELETE CASCADE,
  schedule_type TEXT NOT NULL CHECK (schedule_type IN ('cron', 'interval', 'event', 'manual')),
  cron_expression TEXT DEFAULT NULL,
  interval_minutes INTEGER DEFAULT NULL CHECK (interval_minutes IS NULL OR interval_minutes > 0),
  event_triggers TEXT[] DEFAULT '{}',
  is_active BOOLEAN NOT NULL DEFAULT true,
  timezone TEXT NOT NULL DEFAULT 'UTC',
  last_triggered_at TIMESTAMP WITH TIME ZONE DEFAULT NULL,
  next_run_at TIMESTAMP WITH TIME ZONE DEFAULT NULL,
  run_count INTEGER NOT NULL DEFAULT 0,
  failure_count INTEGER NOT NULL DEFAULT 0,
  max_retries INTEGER NOT NULL DEFAULT 3,
  timeout_seconds INTEGER NOT NULL DEFAULT 300,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(agent_id)
);

-- Enable RLS
ALTER TABLE public.agent_schedules ENABLE ROW LEVEL SECURITY;

-- RLS policies
CREATE POLICY "Admins can view agent schedules"
ON public.agent_schedules
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Admins can insert agent schedules"
ON public.agent_schedules
FOR INSERT
WITH CHECK (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Admins can update agent schedules"
ON public.agent_schedules
FOR UPDATE
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Admins can delete agent schedules"
ON public.agent_schedules
FOR DELETE
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

-- Create trigger for updated_at
CREATE TRIGGER update_agent_schedules_updated_at
BEFORE UPDATE ON public.agent_schedules
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Create table for agent execution history
CREATE TABLE public.agent_execution_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  agent_id TEXT NOT NULL,
  schedule_id UUID REFERENCES public.agent_schedules(id) ON DELETE SET NULL,
  trigger_type TEXT NOT NULL CHECK (trigger_type IN ('scheduled', 'event', 'manual')),
  trigger_source TEXT DEFAULT NULL,
  status TEXT NOT NULL CHECK (status IN ('running', 'completed', 'failed', 'timeout', 'cancelled')),
  started_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  completed_at TIMESTAMP WITH TIME ZONE DEFAULT NULL,
  duration_ms INTEGER DEFAULT NULL,
  input_data JSONB DEFAULT NULL,
  output_data JSONB DEFAULT NULL,
  error_message TEXT DEFAULT NULL,
  actions_taken INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.agent_execution_log ENABLE ROW LEVEL SECURITY;

-- RLS policies for execution log
CREATE POLICY "Admins can view agent execution log"
ON public.agent_execution_log
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "System can insert execution log"
ON public.agent_execution_log
FOR INSERT
WITH CHECK (true);

CREATE POLICY "Admins can update execution log"
ON public.agent_execution_log
FOR UPDATE
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

-- Insert default schedules for existing agents
INSERT INTO public.agent_schedules (agent_id, schedule_type, interval_minutes, event_triggers, is_active) VALUES
('risk-scoring', 'event', NULL, ARRAY['transaction.created', 'player.login', 'withdrawal.requested'], true),
('anomaly-detection', 'interval', 5, ARRAY['transaction.created'], true),
('payout-optimizer', 'cron', NULL, ARRAY[]::TEXT[], true),
('kyc-verification', 'event', NULL, ARRAY['document.uploaded', 'player.registered'], true),
('jurisdiction-monitor', 'event', NULL, ARRAY['player.login', 'wager.created'], true),
('churn-predictor', 'cron', NULL, ARRAY[]::TEXT[], false),
('publisher-health', 'interval', 15, ARRAY['api.error'], true),
('dispute-resolver', 'event', NULL, ARRAY['dispute.created', 'match.disputed'], true);

-- Update cron expressions for cron-type schedules
UPDATE public.agent_schedules SET cron_expression = '0 */6 * * *' WHERE agent_id = 'payout-optimizer';
UPDATE public.agent_schedules SET cron_expression = '0 2 * * *' WHERE agent_id = 'churn-predictor';