-- Create incidents table
CREATE TABLE public.incidents (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  incident_number TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  description TEXT,
  severity TEXT DEFAULT 'medium' CHECK (severity IN ('low', 'medium', 'high', 'critical')),
  category TEXT NOT NULL CHECK (category IN ('platform_health', 'financial_anomaly', 'compliance_breach', 'security', 'integration', 'performance', 'data_integrity')),
  status TEXT DEFAULT 'detected' CHECK (status IN ('detected', 'investigating', 'mitigating', 'resolved', 'post_mortem', 'closed')),
  source TEXT DEFAULT 'system' CHECK (source IN ('system', 'agent', 'manual', 'external')),
  source_agent TEXT,
  affected_services TEXT[] DEFAULT '{}',
  affected_publishers TEXT[] DEFAULT '{}',
  affected_players_count INTEGER DEFAULT 0,
  financial_impact_cents BIGINT DEFAULT 0,
  root_cause_hypothesis TEXT,
  root_cause_confidence NUMERIC DEFAULT 0,
  resolution_summary TEXT,
  detected_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  acknowledged_at TIMESTAMPTZ,
  acknowledged_by TEXT,
  mitigated_at TIMESTAMPTZ,
  resolved_at TIMESTAMPTZ,
  resolved_by TEXT,
  mttr_seconds INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create incident actions table
CREATE TABLE public.incident_actions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  incident_id UUID REFERENCES public.incidents(id) ON DELETE CASCADE,
  action_type TEXT NOT NULL CHECK (action_type IN ('isolate_service', 'pause_payouts', 'pause_wagers', 'rate_limit', 'failover', 'rollback', 'notify_stakeholders', 'freeze_accounts', 'block_ips', 'escalate', 'manual_intervention', 'restore_service')),
  description TEXT NOT NULL,
  target_service TEXT,
  target_entities TEXT[] DEFAULT '{}',
  auto_executed BOOLEAN DEFAULT false,
  requires_approval BOOLEAN DEFAULT true,
  approval_threshold TEXT DEFAULT 'high' CHECK (approval_threshold IN ('low', 'medium', 'high', 'critical')),
  approved_by TEXT,
  approved_at TIMESTAMPTZ,
  executed_at TIMESTAMPTZ,
  execution_result JSONB DEFAULT '{}',
  rollback_action_id UUID,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'executing', 'executed', 'failed', 'rolled_back', 'cancelled')),
  ai_reasoning TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create incident timeline table
CREATE TABLE public.incident_timeline (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  incident_id UUID REFERENCES public.incidents(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL CHECK (event_type IN ('detection', 'acknowledgment', 'investigation', 'action_proposed', 'action_approved', 'action_executed', 'action_failed', 'escalation', 'mitigation', 'resolution', 'communication', 'note', 'metric_change')),
  title TEXT NOT NULL,
  description TEXT,
  actor_id TEXT,
  actor_type TEXT DEFAULT 'system' CHECK (actor_type IN ('system', 'ai', 'user')),
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create incident metrics snapshot table
CREATE TABLE public.incident_metrics_snapshots (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  incident_id UUID REFERENCES public.incidents(id) ON DELETE CASCADE,
  metric_name TEXT NOT NULL,
  metric_value NUMERIC NOT NULL,
  threshold_value NUMERIC,
  is_anomaly BOOLEAN DEFAULT false,
  captured_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create incident response settings
CREATE TABLE public.incident_response_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE,
  auto_response_enabled BOOLEAN DEFAULT true,
  auto_isolate_on_critical BOOLEAN DEFAULT true,
  auto_pause_payouts_on_financial BOOLEAN DEFAULT true,
  auto_notify_stakeholders BOOLEAN DEFAULT true,
  require_approval_for_actions BOOLEAN DEFAULT true,
  critical_incident_threshold NUMERIC DEFAULT 90,
  high_incident_threshold NUMERIC DEFAULT 70,
  notification_channels TEXT[] DEFAULT '{email, in_app}',
  escalation_timeout_minutes INTEGER DEFAULT 15,
  stakeholder_emails TEXT[] DEFAULT '{}',
  slack_webhook_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create incident audit log
CREATE TABLE public.incident_audit_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  incident_id UUID REFERENCES public.incidents(id) ON DELETE SET NULL,
  action TEXT NOT NULL,
  action_type TEXT CHECK (action_type IN ('created', 'status_changed', 'action_taken', 'escalated', 'resolved', 'setting_changed', 'manual_override')),
  actor_id TEXT,
  actor_type TEXT DEFAULT 'system' CHECK (actor_type IN ('system', 'ai', 'user')),
  old_value JSONB,
  new_value JSONB,
  ip_address TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.incident_actions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.incident_timeline ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.incident_metrics_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.incident_response_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.incident_audit_log ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY "Authenticated users can view incidents" ON public.incidents FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert incidents" ON public.incidents FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update incidents" ON public.incidents FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view actions" ON public.incident_actions FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert actions" ON public.incident_actions FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update actions" ON public.incident_actions FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view timeline" ON public.incident_timeline FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert timeline" ON public.incident_timeline FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Authenticated users can view metrics" ON public.incident_metrics_snapshots FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert metrics" ON public.incident_metrics_snapshots FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Users can manage their own settings" ON public.incident_response_settings FOR ALL TO authenticated USING (auth.uid() = user_id);

CREATE POLICY "Authenticated users can view audit log" ON public.incident_audit_log FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert audit log" ON public.incident_audit_log FOR INSERT TO authenticated WITH CHECK (true);

-- Create indexes
CREATE INDEX idx_incidents_status ON public.incidents(status);
CREATE INDEX idx_incidents_severity ON public.incidents(severity);
CREATE INDEX idx_incidents_detected_at ON public.incidents(detected_at DESC);
CREATE INDEX idx_incident_actions_incident ON public.incident_actions(incident_id);
CREATE INDEX idx_incident_actions_status ON public.incident_actions(status);
CREATE INDEX idx_incident_timeline_incident ON public.incident_timeline(incident_id);
CREATE INDEX idx_incident_timeline_created ON public.incident_timeline(created_at DESC);
CREATE INDEX idx_incident_audit_incident ON public.incident_audit_log(incident_id);

-- Insert sample incidents
INSERT INTO public.incidents (incident_number, title, description, severity, category, status, source, affected_services, root_cause_hypothesis, root_cause_confidence, detected_at)
VALUES
  ('INC-20241224-001', 'API Response Time Degradation', 'API response times exceeded 2000ms threshold across multiple endpoints', 'high', 'platform_health', 'investigating', 'system', ARRAY['api-gateway', 'match-service'], 'Database connection pool exhaustion due to long-running queries from reconciliation batch job', 75, now() - interval '2 hours'),
  ('INC-20241224-002', 'Unusual Withdrawal Pattern Detected', 'Multiple high-value withdrawal requests from related accounts within 15 minutes', 'critical', 'financial_anomaly', 'mitigating', 'agent', ARRAY['payout-service', 'wallet-service'], 'Coordinated withdrawal attempt from suspected collusion ring. Account linkage detected via shared IP and device fingerprints.', 88, now() - interval '45 minutes'),
  ('INC-20241223-003', 'KYC Provider Integration Timeout', 'KYC verification requests failing with timeout errors', 'medium', 'integration', 'resolved', 'system', ARRAY['kyc-service'], 'Third-party KYC provider experienced outage. Failover to backup provider triggered.', 95, now() - interval '1 day');

-- Insert timeline for sample incidents
INSERT INTO public.incident_timeline (incident_id, event_type, title, description, actor_type)
SELECT id, 'detection', 'Incident Detected', 'Automated monitoring detected anomaly', 'system'
FROM public.incidents WHERE incident_number = 'INC-20241224-001';

INSERT INTO public.incident_timeline (incident_id, event_type, title, description, actor_type)
SELECT id, 'investigation', 'Investigation Started', 'Analyzing root cause and affected services', 'ai'
FROM public.incidents WHERE incident_number = 'INC-20241224-001';

INSERT INTO public.incident_timeline (incident_id, event_type, title, description, actor_type, metadata)
SELECT id, 'action_proposed', 'Action Proposed: Pause Payouts', 'AI recommends pausing payouts for affected accounts pending investigation', 'ai', '{"action_type": "pause_payouts", "confidence": 88}'::jsonb
FROM public.incidents WHERE incident_number = 'INC-20241224-002';

-- Insert sample actions
INSERT INTO public.incident_actions (incident_id, action_type, description, target_service, auto_executed, requires_approval, status, ai_reasoning)
SELECT id, 'pause_payouts', 'Pause payouts for flagged accounts', 'payout-service', false, true, 'pending', 'High-confidence financial anomaly detected. Pausing payouts prevents potential loss while investigation continues.'
FROM public.incidents WHERE incident_number = 'INC-20241224-002';

INSERT INTO public.incident_actions (incident_id, action_type, description, target_service, auto_executed, requires_approval, status, ai_reasoning)
SELECT id, 'rate_limit', 'Apply rate limiting to affected endpoints', 'api-gateway', true, false, 'executed', 'Proactive rate limiting reduces load while root cause is addressed.'
FROM public.incidents WHERE incident_number = 'INC-20241224-001';