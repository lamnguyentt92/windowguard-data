-- System state snapshots for time travel
CREATE TABLE public.system_state_snapshots (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  snapshot_id TEXT NOT NULL UNIQUE,
  snapshot_timestamp TIMESTAMPTZ NOT NULL,
  snapshot_type TEXT NOT NULL CHECK (snapshot_type IN ('hourly', 'daily', 'weekly', 'manual', 'event')),
  
  -- Business metrics at this point in time
  total_wagers_count INTEGER,
  total_wagers_value_cents BIGINT,
  active_players_count INTEGER,
  active_publishers_count INTEGER,
  total_revenue_cents BIGINT,
  platform_margin_percent NUMERIC(5,4),
  
  -- Escrow state
  escrow_balance_cents BIGINT,
  pending_payouts_cents BIGINT,
  
  -- Risk metrics
  high_risk_players_count INTEGER,
  active_fraud_alerts INTEGER,
  compliance_violations INTEGER,
  
  -- Agent activity
  agents_active_count INTEGER,
  pending_agent_actions INTEGER,
  
  -- Full state data (JSON blob for detailed reconstruction)
  dashboard_metrics JSONB DEFAULT '{}',
  agent_states JSONB DEFAULT '{}',
  active_policies JSONB DEFAULT '{}',
  risk_summary JSONB DEFAULT '{}',
  
  -- Metadata
  triggered_by TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Agent execution snapshots for replay
CREATE TABLE public.agent_execution_snapshots (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  snapshot_id TEXT REFERENCES public.system_state_snapshots(snapshot_id) ON DELETE CASCADE,
  agent_id TEXT NOT NULL,
  agent_name TEXT NOT NULL,
  execution_timestamp TIMESTAMPTZ NOT NULL,
  
  -- Execution details
  trigger_type TEXT,
  trigger_reason TEXT,
  input_data JSONB,
  output_data JSONB,
  recommendations JSONB,
  actions_taken JSONB,
  
  -- Metrics at execution
  confidence_score NUMERIC(5,2),
  processing_time_ms INTEGER,
  records_analyzed INTEGER,
  
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Policy state snapshots
CREATE TABLE public.policy_state_snapshots (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  snapshot_id TEXT REFERENCES public.system_state_snapshots(snapshot_id) ON DELETE CASCADE,
  policy_id UUID,
  policy_name TEXT NOT NULL,
  policy_status TEXT NOT NULL,
  policy_version INTEGER,
  policy_config JSONB,
  effective_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.system_state_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.agent_execution_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.policy_state_snapshots ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Authenticated users can view snapshots" ON public.system_state_snapshots FOR SELECT TO authenticated USING (true);
CREATE POLICY "System can insert snapshots" ON public.system_state_snapshots FOR INSERT WITH CHECK (true);

CREATE POLICY "Authenticated users can view agent snapshots" ON public.agent_execution_snapshots FOR SELECT TO authenticated USING (true);
CREATE POLICY "System can insert agent snapshots" ON public.agent_execution_snapshots FOR INSERT WITH CHECK (true);

CREATE POLICY "Authenticated users can view policy snapshots" ON public.policy_state_snapshots FOR SELECT TO authenticated USING (true);
CREATE POLICY "System can insert policy snapshots" ON public.policy_state_snapshots FOR INSERT WITH CHECK (true);

-- Insert sample historical snapshots
INSERT INTO public.system_state_snapshots (
  snapshot_id, snapshot_timestamp, snapshot_type,
  total_wagers_count, total_wagers_value_cents, active_players_count, active_publishers_count,
  total_revenue_cents, platform_margin_percent, escrow_balance_cents, pending_payouts_cents,
  high_risk_players_count, active_fraud_alerts, compliance_violations,
  agents_active_count, pending_agent_actions, triggered_by,
  dashboard_metrics, agent_states, active_policies, risk_summary
) VALUES
-- Today's hourly snapshots
('SNAP-20251224-0800', NOW() - INTERVAL '16 hours', 'hourly', 45230, 892340000, 12450, 28, 44617000, 0.0500, 156780000, 23450000, 12, 3, 1, 8, 5, 'automated', 
  '{"mrr": 287000000, "arr": 3444000000, "churn_rate": 2.3}'::jsonb,
  '{"fraud-detection": {"status": "healthy", "last_run": "2h ago"}, "ceo-briefing": {"status": "healthy"}}'::jsonb,
  '{"active_count": 12, "policies": ["risk-threshold-v2", "compliance-us-v1"]}'::jsonb,
  '{"overall_risk": "low", "high_risk_percentage": 0.09}'::jsonb),
  
('SNAP-20251224-1200', NOW() - INTERVAL '12 hours', 'hourly', 46890, 923450000, 12890, 28, 46172500, 0.0500, 161230000, 25670000, 14, 4, 1, 8, 7, 'automated',
  '{"mrr": 287500000, "arr": 3450000000, "churn_rate": 2.2}'::jsonb,
  '{"fraud-detection": {"status": "warning", "last_run": "1h ago", "alerts": 4}}'::jsonb,
  '{"active_count": 12}'::jsonb,
  '{"overall_risk": "medium", "high_risk_percentage": 0.11}'::jsonb),

('SNAP-20251224-1600', NOW() - INTERVAL '8 hours', 'hourly', 48120, 956780000, 13240, 28, 47839000, 0.0500, 164560000, 27890000, 16, 5, 2, 8, 9, 'automated',
  '{"mrr": 288000000, "arr": 3456000000, "churn_rate": 2.1}'::jsonb,
  '{"fraud-detection": {"status": "critical", "last_run": "30m ago", "alerts": 5}}'::jsonb,
  '{"active_count": 13}'::jsonb,
  '{"overall_risk": "elevated", "high_risk_percentage": 0.12}'::jsonb),

('SNAP-20251224-2000', NOW() - INTERVAL '4 hours', 'hourly', 49560, 989230000, 13580, 28, 49461500, 0.0500, 167890000, 29340000, 18, 6, 2, 8, 11, 'automated',
  '{"mrr": 288500000, "arr": 3462000000, "churn_rate": 2.0}'::jsonb,
  '{"fraud-detection": {"status": "warning", "last_run": "2h ago"}}'::jsonb,
  '{"active_count": 13}'::jsonb,
  '{"overall_risk": "medium", "high_risk_percentage": 0.13}'::jsonb),

-- Yesterday daily snapshot
('SNAP-20251223-EOD', NOW() - INTERVAL '1 day', 'daily', 44890, 878560000, 12100, 27, 43928000, 0.0500, 152340000, 21890000, 10, 2, 0, 8, 3, 'automated',
  '{"mrr": 285000000, "arr": 3420000000, "churn_rate": 2.4}'::jsonb,
  '{"fraud-detection": {"status": "healthy"}}'::jsonb,
  '{"active_count": 11}'::jsonb,
  '{"overall_risk": "low", "high_risk_percentage": 0.08}'::jsonb),

-- Last week daily snapshots
('SNAP-20251217-EOD', NOW() - INTERVAL '7 days', 'daily', 42340, 834560000, 11450, 26, 41728000, 0.0500, 143560000, 18760000, 8, 1, 0, 7, 2, 'automated',
  '{"mrr": 278000000, "arr": 3336000000, "churn_rate": 2.8}'::jsonb,
  '{"fraud-detection": {"status": "healthy"}}'::jsonb,
  '{"active_count": 10}'::jsonb,
  '{"overall_risk": "low"}'::jsonb),

('SNAP-20251210-EOD', NOW() - INTERVAL '14 days', 'daily', 39870, 789340000, 10890, 25, 39467000, 0.0500, 134780000, 16450000, 6, 1, 0, 7, 1, 'automated',
  '{"mrr": 270000000, "arr": 3240000000, "churn_rate": 3.1}'::jsonb,
  '{"fraud-detection": {"status": "healthy"}}'::jsonb,
  '{"active_count": 9}'::jsonb,
  '{"overall_risk": "low"}'::jsonb),

-- Monthly snapshots
('SNAP-20251130-EOM', NOW() - INTERVAL '24 days', 'weekly', 36450, 723450000, 9870, 24, 36172500, 0.0500, 125670000, 14230000, 5, 0, 0, 6, 0, 'automated',
  '{"mrr": 260000000, "arr": 3120000000, "churn_rate": 3.5}'::jsonb,
  '{"fraud-detection": {"status": "healthy"}}'::jsonb,
  '{"active_count": 8}'::jsonb,
  '{"overall_risk": "low"}'::jsonb);

-- Insert sample agent execution snapshots
INSERT INTO public.agent_execution_snapshots (
  snapshot_id, agent_id, agent_name, execution_timestamp,
  trigger_type, trigger_reason, input_data, output_data, recommendations,
  confidence_score, processing_time_ms, records_analyzed
) VALUES
('SNAP-20251224-1600', 'fraud-detection', 'Fraud Detection Agent', NOW() - INTERVAL '8 hours',
  'scheduled', 'Hourly risk scan', '{"players_scanned": 1240}'::jsonb, 
  '{"high_risk": 5, "medium_risk": 12, "alerts_generated": 5}'::jsonb,
  '[{"action": "freeze_wallet", "target": "PLY-8847", "confidence": 92}]'::jsonb,
  92.5, 2340, 1240),
  
('SNAP-20251224-1200', 'compliance-monitoring', 'Compliance Monitoring Agent', NOW() - INTERVAL '12 hours',
  'scheduled', 'Jurisdiction check', '{"jurisdictions_checked": 50}'::jsonb,
  '{"violations_found": 1, "warnings": 3}'::jsonb,
  '[{"action": "review_required", "jurisdiction": "TX", "reason": "age_verification"}]'::jsonb,
  88.0, 1560, 50),

('SNAP-20251224-0800', 'ceo-briefing', 'CEO Briefing Agent', NOW() - INTERVAL '16 hours',
  'scheduled', 'Morning briefing generation', '{"metrics_analyzed": 45}'::jsonb,
  '{"summary_generated": true, "key_insights": 5}'::jsonb,
  '[]'::jsonb,
  95.0, 4500, 45);

-- Insert sample policy snapshots
INSERT INTO public.policy_state_snapshots (
  snapshot_id, policy_id, policy_name, policy_status, policy_version, policy_config, effective_at
) VALUES
('SNAP-20251224-1600', NULL, 'High Risk Player Threshold', 'active', 2, 
  '{"threshold": 85, "auto_freeze": true, "requires_approval": true}'::jsonb, NOW() - INTERVAL '30 days'),
('SNAP-20251224-1600', NULL, 'US Compliance Rules', 'active', 1,
  '{"blocked_states": ["WA", "ID"], "age_requirement": 18}'::jsonb, NOW() - INTERVAL '60 days'),
('SNAP-20251224-1600', NULL, 'Revenue Guardrails', 'active', 3,
  '{"max_payout_daily": 50000000, "margin_floor": 0.03}'::jsonb, NOW() - INTERVAL '14 days');

-- Create indexes
CREATE INDEX idx_snapshots_timestamp ON public.system_state_snapshots(snapshot_timestamp DESC);
CREATE INDEX idx_snapshots_type ON public.system_state_snapshots(snapshot_type);
CREATE INDEX idx_agent_snapshots_snapshot ON public.agent_execution_snapshots(snapshot_id);
CREATE INDEX idx_agent_snapshots_agent ON public.agent_execution_snapshots(agent_id);
CREATE INDEX idx_policy_snapshots_snapshot ON public.policy_state_snapshots(snapshot_id);