-- Create simulation scenarios table
CREATE TABLE public.simulation_scenarios (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  scenario_id TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL DEFAULT 'general',
  complexity TEXT DEFAULT 'medium' CHECK (complexity IN ('simple', 'medium', 'complex')),
  duration_minutes INTEGER DEFAULT 60,
  data_config JSONB DEFAULT '{}',
  event_sequence JSONB DEFAULT '[]',
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create simulation sessions table
CREATE TABLE public.simulation_sessions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  session_id TEXT NOT NULL UNIQUE,
  scenario_id UUID REFERENCES public.simulation_scenarios(id),
  status TEXT NOT NULL DEFAULT 'idle' CHECK (status IN ('idle', 'running', 'paused', 'completed', 'failed')),
  mode TEXT NOT NULL DEFAULT 'mock' CHECK (mode IN ('live', 'mock')),
  speed_multiplier NUMERIC DEFAULT 1.0,
  started_at TIMESTAMP WITH TIME ZONE,
  paused_at TIMESTAMP WITH TIME ZONE,
  completed_at TIMESTAMP WITH TIME ZONE,
  current_event_index INTEGER DEFAULT 0,
  total_events_generated INTEGER DEFAULT 0,
  config JSONB DEFAULT '{}',
  created_by UUID,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create simulation events log table
CREATE TABLE public.simulation_events (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  session_id UUID REFERENCES public.simulation_sessions(id) ON DELETE CASCADE,
  event_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  domain TEXT NOT NULL,
  source TEXT NOT NULL,
  policy_applied TEXT,
  agent_involved TEXT,
  data JSONB DEFAULT '{}',
  result JSONB,
  simulated_at TIMESTAMP WITH TIME ZONE NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create simulation settings table (global)
CREATE TABLE public.simulation_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  is_mock_mode BOOLEAN DEFAULT false,
  default_scenario_id UUID REFERENCES public.simulation_scenarios(id),
  default_speed_multiplier NUMERIC DEFAULT 1.0,
  auto_seed_on_start BOOLEAN DEFAULT true,
  log_all_events BOOLEAN DEFAULT true,
  notify_on_completion BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(user_id)
);

-- Create indexes for performance
CREATE INDEX idx_simulation_events_session ON public.simulation_events(session_id);
CREATE INDEX idx_simulation_events_type ON public.simulation_events(event_type);
CREATE INDEX idx_simulation_events_domain ON public.simulation_events(domain);
CREATE INDEX idx_simulation_events_simulated_at ON public.simulation_events(simulated_at DESC);
CREATE INDEX idx_simulation_sessions_status ON public.simulation_sessions(status);

-- Enable RLS
ALTER TABLE public.simulation_scenarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.simulation_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.simulation_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.simulation_settings ENABLE ROW LEVEL SECURITY;

-- RLS Policies for simulation_scenarios (read-only for all authenticated)
CREATE POLICY "Authenticated users can view scenarios"
  ON public.simulation_scenarios FOR SELECT
  USING (auth.role() = 'authenticated');

CREATE POLICY "Super admins can manage scenarios"
  ON public.simulation_scenarios FOR ALL
  USING (public.has_role(auth.uid(), 'super_admin'));

-- RLS Policies for simulation_sessions
CREATE POLICY "Users can view simulation sessions"
  ON public.simulation_sessions FOR SELECT
  USING (auth.role() = 'authenticated');

CREATE POLICY "Users can create simulation sessions"
  ON public.simulation_sessions FOR INSERT
  WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Super admins can manage all sessions"
  ON public.simulation_sessions FOR ALL
  USING (public.has_role(auth.uid(), 'super_admin'));

-- RLS Policies for simulation_events
CREATE POLICY "Users can view simulation events"
  ON public.simulation_events FOR SELECT
  USING (auth.role() = 'authenticated');

CREATE POLICY "System can insert simulation events"
  ON public.simulation_events FOR INSERT
  WITH CHECK (auth.role() = 'authenticated');

-- RLS Policies for simulation_settings
CREATE POLICY "Users can view own settings"
  ON public.simulation_settings FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can manage own settings"
  ON public.simulation_settings FOR ALL
  USING (auth.uid() = user_id);

-- Insert predefined scenarios
INSERT INTO public.simulation_scenarios (scenario_id, name, description, category, complexity, duration_minutes, data_config, event_sequence) VALUES
('scenario_normal_day', 'Normal Business Day', 'Simulates a typical day with steady wager volume, normal dispute rate, and standard publisher activity', 'operations', 'simple', 30, 
  '{"wagers_per_hour": 150, "dispute_rate": 0.02, "publisher_count": 5, "player_count": 500}'::jsonb,
  '[{"type": "wager_created", "frequency": 150}, {"type": "match_completed", "frequency": 145}, {"type": "dispute_filed", "frequency": 3}, {"type": "payout_processed", "frequency": 50}]'::jsonb),

('scenario_high_volume', 'High Volume Event', 'Simulates a peak traffic event like a major tournament with 5x normal volume', 'stress_test', 'complex', 60,
  '{"wagers_per_hour": 750, "dispute_rate": 0.03, "publisher_count": 10, "player_count": 2500}'::jsonb,
  '[{"type": "wager_created", "frequency": 750}, {"type": "match_completed", "frequency": 700}, {"type": "dispute_filed", "frequency": 23}, {"type": "api_spike", "frequency": 100}]'::jsonb),

('scenario_fraud_attack', 'Fraud Attack Simulation', 'Simulates coordinated collusion attempt with suspicious betting patterns', 'security', 'complex', 45,
  '{"suspicious_players": 15, "collusion_rings": 3, "attack_intensity": "high"}'::jsonb,
  '[{"type": "suspicious_wager", "frequency": 50}, {"type": "collusion_detected", "frequency": 3}, {"type": "wallet_freeze", "frequency": 8}, {"type": "fraud_alert", "frequency": 15}]'::jsonb),

('scenario_compliance_audit', 'Compliance Audit', 'Simulates regulatory inspection with KYC checks and jurisdiction validations', 'compliance', 'medium', 30,
  '{"kyc_reviews": 50, "jurisdiction_checks": 100, "flagged_users": 5}'::jsonb,
  '[{"type": "kyc_submitted", "frequency": 50}, {"type": "jurisdiction_check", "frequency": 100}, {"type": "compliance_flag", "frequency": 5}, {"type": "document_request", "frequency": 10}]'::jsonb),

('scenario_publisher_onboarding', 'Publisher Onboarding Wave', 'Simulates multiple publishers going through onboarding simultaneously', 'growth', 'medium', 60,
  '{"new_publishers": 5, "games_per_publisher": 3, "api_integrations": 15}'::jsonb,
  '[{"type": "publisher_created", "frequency": 5}, {"type": "game_created", "frequency": 15}, {"type": "api_key_generated", "frequency": 5}, {"type": "sandbox_test", "frequency": 25}]'::jsonb),

('scenario_system_incident', 'System Incident Response', 'Simulates platform health incident with cascading failures and recovery', 'incident', 'complex', 30,
  '{"incident_severity": "high", "affected_services": 3, "recovery_time_minutes": 15}'::jsonb,
  '[{"type": "health_alert", "frequency": 10}, {"type": "service_degradation", "frequency": 3}, {"type": "incident_created", "frequency": 1}, {"type": "auto_recovery", "frequency": 5}]'::jsonb),

('scenario_cash_flow_stress', 'Cash Flow Stress Test', 'Simulates high withdrawal volume with delayed payments', 'financial', 'complex', 45,
  '{"withdrawal_volume": 500000, "delayed_ar_percent": 0.3, "large_payouts": 10}'::jsonb,
  '[{"type": "withdrawal_request", "frequency": 100}, {"type": "ar_overdue", "frequency": 15}, {"type": "cash_flow_alert", "frequency": 5}, {"type": "payout_scheduled", "frequency": 50}]'::jsonb),

('scenario_agent_orchestration', 'Agent Orchestration Demo', 'Demonstrates all AI agents working together on mixed scenarios', 'demo', 'complex', 60,
  '{"agents_active": 10, "conflict_scenarios": 5, "escalations": 3}'::jsonb,
  '[{"type": "agent_triggered", "frequency": 50}, {"type": "agent_conflict", "frequency": 5}, {"type": "human_escalation", "frequency": 3}, {"type": "auto_action", "frequency": 30}]'::jsonb);

-- Add triggers for updated_at
CREATE TRIGGER update_simulation_scenarios_updated_at
  BEFORE UPDATE ON public.simulation_scenarios
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_simulation_sessions_updated_at
  BEFORE UPDATE ON public.simulation_sessions
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_simulation_settings_updated_at
  BEFORE UPDATE ON public.simulation_settings
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();