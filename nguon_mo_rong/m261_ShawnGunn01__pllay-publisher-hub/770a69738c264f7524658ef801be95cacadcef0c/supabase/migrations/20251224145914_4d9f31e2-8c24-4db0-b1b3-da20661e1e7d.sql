-- Create policies table
CREATE TABLE public.policies (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  policy_id TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL DEFAULT 'general',
  policy_type TEXT NOT NULL DEFAULT 'threshold',
  status TEXT NOT NULL DEFAULT 'draft',
  priority INTEGER NOT NULL DEFAULT 100,
  effective_from TIMESTAMP WITH TIME ZONE,
  effective_until TIMESTAMP WITH TIME ZONE,
  requires_approval BOOLEAN NOT NULL DEFAULT false,
  approval_level TEXT DEFAULT 'manager',
  created_by TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  current_version INTEGER NOT NULL DEFAULT 1
);

-- Create policy_conditions table (the IF part)
CREATE TABLE public.policy_conditions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  policy_id UUID NOT NULL REFERENCES public.policies(id) ON DELETE CASCADE,
  condition_order INTEGER NOT NULL DEFAULT 0,
  field TEXT NOT NULL,
  operator TEXT NOT NULL,
  value TEXT NOT NULL,
  value_type TEXT NOT NULL DEFAULT 'string',
  logic_operator TEXT DEFAULT 'AND',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create policy_actions table (the THEN part)
CREATE TABLE public.policy_actions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  policy_id UUID NOT NULL REFERENCES public.policies(id) ON DELETE CASCADE,
  action_order INTEGER NOT NULL DEFAULT 0,
  action_type TEXT NOT NULL,
  action_params JSONB,
  notification_channels TEXT[],
  escalation_target TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create policy_versions table for history
CREATE TABLE public.policy_versions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  policy_id UUID NOT NULL REFERENCES public.policies(id) ON DELETE CASCADE,
  version_number INTEGER NOT NULL,
  snapshot JSONB NOT NULL,
  change_summary TEXT,
  changed_by TEXT,
  change_reason TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create policy_impact_log for tracking what policies affect
CREATE TABLE public.policy_impact_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  policy_id UUID NOT NULL REFERENCES public.policies(id) ON DELETE CASCADE,
  triggered_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  trigger_context JSONB,
  action_taken TEXT,
  affected_entity_type TEXT,
  affected_entity_id TEXT,
  outcome TEXT,
  blocked BOOLEAN DEFAULT false
);

-- Enable RLS
ALTER TABLE public.policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.policy_conditions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.policy_actions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.policy_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.policy_impact_log ENABLE ROW LEVEL SECURITY;

-- RLS policies for authenticated users
CREATE POLICY "Authenticated users can view policies" ON public.policies FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage policies" ON public.policies FOR ALL TO authenticated USING (true) WITH CHECK (true);

CREATE POLICY "Authenticated users can view policy_conditions" ON public.policy_conditions FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage policy_conditions" ON public.policy_conditions FOR ALL TO authenticated USING (true) WITH CHECK (true);

CREATE POLICY "Authenticated users can view policy_actions" ON public.policy_actions FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage policy_actions" ON public.policy_actions FOR ALL TO authenticated USING (true) WITH CHECK (true);

CREATE POLICY "Authenticated users can view policy_versions" ON public.policy_versions FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage policy_versions" ON public.policy_versions FOR ALL TO authenticated USING (true) WITH CHECK (true);

CREATE POLICY "Authenticated users can view policy_impact_log" ON public.policy_impact_log FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage policy_impact_log" ON public.policy_impact_log FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- Create indexes for performance
CREATE INDEX idx_policies_status ON public.policies(status);
CREATE INDEX idx_policies_category ON public.policies(category);
CREATE INDEX idx_policy_conditions_policy_id ON public.policy_conditions(policy_id);
CREATE INDEX idx_policy_actions_policy_id ON public.policy_actions(policy_id);
CREATE INDEX idx_policy_versions_policy_id ON public.policy_versions(policy_id);
CREATE INDEX idx_policy_impact_log_policy_id ON public.policy_impact_log(policy_id);

-- Insert sample policies
INSERT INTO public.policies (policy_id, name, description, category, policy_type, status, priority, requires_approval, approval_level) VALUES
('POL-001', 'High-Value Payout Approval', 'Require human approval for payouts exceeding threshold in regulated jurisdictions', 'compliance', 'threshold', 'active', 10, true, 'senior_manager'),
('POL-002', 'Risk Score Escalation', 'Escalate players with critical risk scores for immediate review', 'risk', 'threshold', 'active', 5, true, 'compliance_officer'),
('POL-003', 'Jurisdiction Blocking', 'Block wagering from prohibited jurisdictions', 'compliance', 'blocking', 'active', 1, false, NULL),
('POL-004', 'Revenue Protection', 'Pause automated actions when daily revenue drops significantly', 'revenue', 'guardrail', 'active', 20, true, 'cfo'),
('POL-005', 'Collusion Auto-Freeze', 'Automatically freeze wallets when collusion confidence exceeds threshold', 'risk', 'automation', 'draft', 15, true, 'manager');

-- Insert sample conditions
INSERT INTO public.policy_conditions (policy_id, condition_order, field, operator, value, value_type, logic_operator) VALUES
((SELECT id FROM public.policies WHERE policy_id = 'POL-001'), 0, 'payout_amount', 'greater_than', '10000', 'number', 'AND'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-001'), 1, 'jurisdiction', 'in', 'US,UK,DE', 'array', 'AND'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-001'), 2, 'risk_score', 'greater_than', '60', 'number', NULL),
((SELECT id FROM public.policies WHERE policy_id = 'POL-002'), 0, 'risk_score', 'greater_than', '85', 'number', 'AND'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-002'), 1, 'risk_tier', 'equals', 'critical', 'string', NULL),
((SELECT id FROM public.policies WHERE policy_id = 'POL-003'), 0, 'jurisdiction', 'in', 'KP,IR,SY,CU', 'array', NULL),
((SELECT id FROM public.policies WHERE policy_id = 'POL-004'), 0, 'daily_revenue_change', 'less_than', '-20', 'number', 'AND'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-004'), 1, 'time_period', 'equals', '24h', 'string', NULL),
((SELECT id FROM public.policies WHERE policy_id = 'POL-005'), 0, 'collusion_confidence', 'greater_than', '90', 'number', 'AND'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-005'), 1, 'financial_exposure', 'greater_than', '5000', 'number', NULL);

-- Insert sample actions
INSERT INTO public.policy_actions (policy_id, action_order, action_type, action_params, notification_channels, escalation_target) VALUES
((SELECT id FROM public.policies WHERE policy_id = 'POL-001'), 0, 'require_approval', '{"approval_timeout_hours": 24}', ARRAY['email', 'slack'], 'senior_manager'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-001'), 1, 'notify', '{"urgency": "high"}', ARRAY['email'], NULL),
((SELECT id FROM public.policies WHERE policy_id = 'POL-002'), 0, 'escalate', '{"priority": "critical"}', ARRAY['email', 'slack', 'sms'], 'compliance_officer'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-002'), 1, 'pause_payouts', '{"duration_hours": 48}', ARRAY['email'], NULL),
((SELECT id FROM public.policies WHERE policy_id = 'POL-003'), 0, 'block', '{"block_type": "hard"}', NULL, NULL),
((SELECT id FROM public.policies WHERE policy_id = 'POL-004'), 0, 'pause_automation', '{"scope": "revenue_impacting"}', ARRAY['email', 'slack'], 'cfo'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-005'), 0, 'freeze_wallet', '{"freeze_type": "full"}', ARRAY['email'], 'manager'),
((SELECT id FROM public.policies WHERE policy_id = 'POL-005'), 1, 'create_investigation', '{"auto_assign": true}', ARRAY['email'], NULL);

-- Create trigger for updated_at
CREATE TRIGGER update_policies_updated_at
  BEFORE UPDATE ON public.policies
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();