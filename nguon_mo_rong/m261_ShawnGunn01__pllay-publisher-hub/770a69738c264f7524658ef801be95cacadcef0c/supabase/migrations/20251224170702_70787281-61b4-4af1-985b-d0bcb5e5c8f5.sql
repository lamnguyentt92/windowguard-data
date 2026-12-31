-- Create contracts table
CREATE TABLE public.contracts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  contract_number TEXT NOT NULL UNIQUE,
  publisher_id UUID REFERENCES public.publishers(id) ON DELETE SET NULL,
  publisher_name TEXT NOT NULL,
  contract_type TEXT DEFAULT 'standard' CHECK (contract_type IN ('standard', 'enterprise', 'custom', 'pilot', 'partnership')),
  status TEXT DEFAULT 'active' CHECK (status IN ('draft', 'pending_signature', 'active', 'expired', 'terminated', 'renewed', 'suspended')),
  package_tier TEXT,
  base_fee_cents BIGINT DEFAULT 0,
  mau_cap INTEGER,
  api_rate_limit INTEGER,
  revenue_share_percent NUMERIC DEFAULT 0,
  overage_rate_cents BIGINT DEFAULT 0,
  custom_terms JSONB DEFAULT '{}',
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  renewal_type TEXT DEFAULT 'manual' CHECK (renewal_type IN ('auto', 'manual', 'negotiated')),
  renewal_notice_days INTEGER DEFAULT 60,
  auto_renewal_terms JSONB DEFAULT '{}',
  signed_at TIMESTAMPTZ,
  signed_by TEXT,
  document_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create contract violations table
CREATE TABLE public.contract_violations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  contract_id UUID REFERENCES public.contracts(id) ON DELETE CASCADE,
  violation_type TEXT NOT NULL CHECK (violation_type IN ('mau_overage', 'api_overage', 'payment_late', 'compliance_breach', 'usage_abuse', 'other')),
  severity TEXT DEFAULT 'warning' CHECK (severity IN ('info', 'warning', 'critical', 'breach')),
  description TEXT NOT NULL,
  current_value NUMERIC,
  threshold_value NUMERIC,
  overage_amount NUMERIC,
  financial_impact_cents BIGINT DEFAULT 0,
  detected_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  acknowledged_at TIMESTAMPTZ,
  acknowledged_by TEXT,
  resolved_at TIMESTAMPTZ,
  resolved_by TEXT,
  resolution_notes TEXT,
  enforcement_action_id UUID,
  status TEXT DEFAULT 'open' CHECK (status IN ('open', 'acknowledged', 'resolved', 'escalated', 'waived')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create contract renewals table
CREATE TABLE public.contract_renewals (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  contract_id UUID REFERENCES public.contracts(id) ON DELETE CASCADE,
  renewal_number TEXT NOT NULL,
  current_end_date DATE NOT NULL,
  proposed_end_date DATE NOT NULL,
  current_terms JSONB DEFAULT '{}',
  proposed_terms JSONB DEFAULT '{}',
  price_change_percent NUMERIC DEFAULT 0,
  new_base_fee_cents BIGINT,
  negotiation_notes TEXT,
  ai_recommendation TEXT,
  ai_confidence NUMERIC DEFAULT 0,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'notified', 'negotiating', 'approved', 'signed', 'declined', 'expired')),
  notification_sent_at TIMESTAMPTZ,
  response_due_date DATE,
  approved_by TEXT,
  approved_at TIMESTAMPTZ,
  signed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create enforcement actions table
CREATE TABLE public.contract_enforcement_actions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  contract_id UUID REFERENCES public.contracts(id) ON DELETE CASCADE,
  violation_id UUID REFERENCES public.contract_violations(id) ON DELETE SET NULL,
  action_type TEXT NOT NULL CHECK (action_type IN ('warning_sent', 'overage_charged', 'rate_limited', 'service_suspended', 'contract_terminated', 'upgrade_required', 'payment_demanded', 'legal_notice')),
  description TEXT NOT NULL,
  financial_amount_cents BIGINT DEFAULT 0,
  auto_executed BOOLEAN DEFAULT false,
  requires_approval BOOLEAN DEFAULT true,
  approved_by TEXT,
  approved_at TIMESTAMPTZ,
  executed_at TIMESTAMPTZ,
  execution_result JSONB DEFAULT '{}',
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'executed', 'failed', 'cancelled', 'reversed')),
  ai_reasoning TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create contract audit log
CREATE TABLE public.contract_audit_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  contract_id UUID REFERENCES public.contracts(id) ON DELETE SET NULL,
  action TEXT NOT NULL,
  action_type TEXT CHECK (action_type IN ('created', 'updated', 'signed', 'renewed', 'terminated', 'violation_detected', 'enforcement_action', 'payment_received', 'terms_changed', 'status_changed')),
  actor_id TEXT,
  actor_type TEXT DEFAULT 'user' CHECK (actor_type IN ('user', 'system', 'ai')),
  old_value JSONB,
  new_value JSONB,
  metadata JSONB DEFAULT '{}',
  ip_address TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create contract metrics (for tracking usage)
CREATE TABLE public.contract_usage_metrics (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  contract_id UUID REFERENCES public.contracts(id) ON DELETE CASCADE,
  metric_date DATE NOT NULL,
  mau_count INTEGER DEFAULT 0,
  api_calls INTEGER DEFAULT 0,
  wager_volume_cents BIGINT DEFAULT 0,
  revenue_generated_cents BIGINT DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(contract_id, metric_date)
);

-- Create contract governance settings
CREATE TABLE public.contract_governance_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE,
  auto_renewal_notifications BOOLEAN DEFAULT true,
  auto_overage_detection BOOLEAN DEFAULT true,
  auto_enforcement_enabled BOOLEAN DEFAULT false,
  overage_threshold_percent NUMERIC DEFAULT 10,
  renewal_reminder_days INTEGER[] DEFAULT '{90, 60, 30, 14, 7}',
  require_approval_above_cents BIGINT DEFAULT 10000000,
  email_notifications BOOLEAN DEFAULT true,
  slack_notifications BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.contracts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contract_violations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contract_renewals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contract_enforcement_actions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contract_audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contract_usage_metrics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contract_governance_settings ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY "Authenticated users can view contracts" ON public.contracts FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert contracts" ON public.contracts FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update contracts" ON public.contracts FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view violations" ON public.contract_violations FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert violations" ON public.contract_violations FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update violations" ON public.contract_violations FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view renewals" ON public.contract_renewals FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert renewals" ON public.contract_renewals FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update renewals" ON public.contract_renewals FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view enforcement actions" ON public.contract_enforcement_actions FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert enforcement actions" ON public.contract_enforcement_actions FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update enforcement actions" ON public.contract_enforcement_actions FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view audit log" ON public.contract_audit_log FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert audit log" ON public.contract_audit_log FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Authenticated users can view usage metrics" ON public.contract_usage_metrics FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert usage metrics" ON public.contract_usage_metrics FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Users can manage their own settings" ON public.contract_governance_settings FOR ALL TO authenticated USING (auth.uid() = user_id);

-- Create indexes
CREATE INDEX idx_contracts_publisher ON public.contracts(publisher_id);
CREATE INDEX idx_contracts_status ON public.contracts(status);
CREATE INDEX idx_contracts_end_date ON public.contracts(end_date);
CREATE INDEX idx_violations_contract ON public.contract_violations(contract_id);
CREATE INDEX idx_violations_status ON public.contract_violations(status);
CREATE INDEX idx_renewals_contract ON public.contract_renewals(contract_id);
CREATE INDEX idx_renewals_status ON public.contract_renewals(status);
CREATE INDEX idx_enforcement_contract ON public.contract_enforcement_actions(contract_id);
CREATE INDEX idx_audit_contract ON public.contract_audit_log(contract_id);
CREATE INDEX idx_usage_contract_date ON public.contract_usage_metrics(contract_id, metric_date);

-- Insert sample contracts
INSERT INTO public.contracts (contract_number, publisher_name, contract_type, status, package_tier, base_fee_cents, mau_cap, api_rate_limit, revenue_share_percent, start_date, end_date, renewal_type, renewal_notice_days)
VALUES
  ('CTR-2024-001', 'GameForge Studios', 'enterprise', 'active', 'enterprise', 15000000, 500000, 10000, 15, '2024-01-01', '2025-01-01', 'auto', 60),
  ('CTR-2024-002', 'PixelPush Games', 'standard', 'active', 'growth', 5000000, 100000, 5000, 20, '2024-03-01', '2025-03-01', 'manual', 30),
  ('CTR-2024-003', 'Nexus Interactive', 'custom', 'active', 'enterprise', 25000000, 1000000, 25000, 12, '2024-06-01', '2025-06-01', 'negotiated', 90),
  ('CTR-2024-004', 'IndieWave', 'pilot', 'active', 'starter', 1000000, 25000, 1000, 25, '2024-09-01', '2025-03-01', 'manual', 30),
  ('CTR-2024-005', 'CloudPlay Entertainment', 'partnership', 'active', 'professional', 10000000, 250000, 7500, 18, '2024-04-01', '2025-04-01', 'auto', 45);

-- Insert sample violations
INSERT INTO public.contract_violations (contract_id, violation_type, severity, description, current_value, threshold_value, overage_amount, financial_impact_cents, status)
SELECT 
  c.id,
  'mau_overage',
  'warning',
  'Monthly Active Users exceeded cap by 15%',
  115000,
  100000,
  15000,
  750000,
  'open'
FROM public.contracts c WHERE c.contract_number = 'CTR-2024-002';

INSERT INTO public.contract_violations (contract_id, violation_type, severity, description, current_value, threshold_value, overage_amount, financial_impact_cents, status)
SELECT 
  c.id,
  'api_overage',
  'info',
  'API calls approaching rate limit (85% utilized)',
  8500,
  10000,
  0,
  0,
  'acknowledged'
FROM public.contracts c WHERE c.contract_number = 'CTR-2024-001';

-- Insert sample renewals
INSERT INTO public.contract_renewals (contract_id, renewal_number, current_end_date, proposed_end_date, price_change_percent, new_base_fee_cents, ai_recommendation, ai_confidence, status)
SELECT 
  c.id,
  'RNW-2025-001',
  '2025-01-01',
  '2026-01-01',
  5,
  15750000,
  'Recommend 5% price increase based on usage growth and market conditions. Publisher engagement score is high (92%), suggesting strong renewal probability.',
  88,
  'pending'
FROM public.contracts c WHERE c.contract_number = 'CTR-2024-001';