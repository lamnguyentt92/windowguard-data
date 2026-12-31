-- Create business functions table
CREATE TABLE public.business_functions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  function_id TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  description TEXT,
  owner TEXT,
  criticality TEXT DEFAULT 'medium' CHECK (criticality IN ('low', 'medium', 'high', 'critical')),
  autonomy_level TEXT DEFAULT 'manual' CHECK (autonomy_level IN ('manual', 'assisted', 'semi_autonomous', 'autonomous')),
  autonomy_score INTEGER DEFAULT 0 CHECK (autonomy_score >= 0 AND autonomy_score <= 100),
  risk_exposure_score INTEGER DEFAULT 50 CHECK (risk_exposure_score >= 0 AND risk_exposure_score <= 100),
  current_agent_id TEXT,
  manual_effort_hours_weekly NUMERIC(6,2) DEFAULT 0,
  error_rate_percent NUMERIC(5,2) DEFAULT 0,
  processing_time_minutes NUMERIC(8,2) DEFAULT 0,
  annual_cost_savings_cents BIGINT DEFAULT 0,
  last_assessed_at TIMESTAMPTZ,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create autonomy assessments history
CREATE TABLE public.autonomy_assessments (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  function_id UUID REFERENCES public.business_functions(id) ON DELETE CASCADE,
  assessment_date DATE NOT NULL DEFAULT CURRENT_DATE,
  previous_level TEXT,
  current_level TEXT NOT NULL,
  previous_score INTEGER,
  current_score INTEGER NOT NULL,
  risk_exposure_score INTEGER,
  assessor_id UUID,
  assessment_type TEXT DEFAULT 'periodic' CHECK (assessment_type IN ('initial', 'periodic', 'upgrade', 'incident')),
  notes TEXT,
  metrics_snapshot JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create autonomy roadmap items
CREATE TABLE public.autonomy_roadmap (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  function_id UUID REFERENCES public.business_functions(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  target_level TEXT NOT NULL CHECK (target_level IN ('assisted', 'semi_autonomous', 'autonomous')),
  target_score INTEGER,
  priority TEXT DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'critical')),
  status TEXT DEFAULT 'planned' CHECK (status IN ('planned', 'in_progress', 'blocked', 'completed', 'deferred')),
  estimated_effort_weeks INTEGER,
  estimated_savings_cents BIGINT,
  estimated_risk_reduction INTEGER,
  dependencies TEXT[],
  blockers TEXT[],
  start_date DATE,
  target_completion_date DATE,
  completed_at TIMESTAMPTZ,
  assigned_to TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create autonomy metrics snapshots for trending
CREATE TABLE public.autonomy_metrics_snapshots (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  snapshot_date DATE NOT NULL DEFAULT CURRENT_DATE,
  total_functions INTEGER NOT NULL,
  manual_count INTEGER DEFAULT 0,
  assisted_count INTEGER DEFAULT 0,
  semi_autonomous_count INTEGER DEFAULT 0,
  autonomous_count INTEGER DEFAULT 0,
  overall_autonomy_score NUMERIC(5,2) DEFAULT 0,
  total_risk_exposure NUMERIC(5,2) DEFAULT 0,
  total_annual_savings_cents BIGINT DEFAULT 0,
  manual_effort_saved_hours NUMERIC(8,2) DEFAULT 0,
  category_breakdown JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.business_functions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.autonomy_assessments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.autonomy_roadmap ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.autonomy_metrics_snapshots ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Authenticated users can view business_functions" ON public.business_functions
  FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can manage business_functions" ON public.business_functions
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view autonomy_assessments" ON public.autonomy_assessments
  FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can manage autonomy_assessments" ON public.autonomy_assessments
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view autonomy_roadmap" ON public.autonomy_roadmap
  FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can manage autonomy_roadmap" ON public.autonomy_roadmap
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view autonomy_metrics_snapshots" ON public.autonomy_metrics_snapshots
  FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "System can insert autonomy_metrics_snapshots" ON public.autonomy_metrics_snapshots
  FOR INSERT WITH CHECK (true);

-- Insert comprehensive business functions
INSERT INTO public.business_functions (function_id, name, category, description, owner, criticality, autonomy_level, autonomy_score, risk_exposure_score, current_agent_id, manual_effort_hours_weekly, error_rate_percent, annual_cost_savings_cents) VALUES
  -- Finance Operations
  ('fin_reconciliation', 'Financial Reconciliation', 'Finance', 'Daily reconciliation of transactions, payouts, and ledger entries', 'CFO', 'critical', 'semi_autonomous', 72, 35, 'financial-reconciliation-agent', 12, 0.8, 4500000),
  ('fin_invoicing', 'Publisher Invoicing', 'Finance', 'Automated invoice generation and delivery to publishers', 'Finance Team', 'high', 'autonomous', 95, 15, 'invoicing-agent', 2, 0.1, 2800000),
  ('fin_payouts', 'Payout Processing', 'Finance', 'Schedule and execute publisher revenue share payouts', 'Treasury', 'critical', 'assisted', 45, 55, null, 18, 2.1, 1200000),
  ('fin_cash_flow', 'Cash Flow Management', 'Finance', 'AR/AP monitoring and cash forecasting', 'CFO', 'critical', 'semi_autonomous', 68, 40, 'cash-flow-agent', 8, 1.2, 3200000),
  ('fin_margin', 'Margin Optimization', 'Finance', 'Analyze and optimize revenue margins across products', 'Revenue Ops', 'high', 'autonomous', 88, 22, 'margin-optimization-agent', 4, 0.5, 5100000),
  
  -- Compliance & Risk
  ('comp_kyc', 'KYC Verification', 'Compliance', 'Player identity verification and document processing', 'Compliance Officer', 'critical', 'semi_autonomous', 75, 45, 'kyc-agent', 25, 1.5, 3800000),
  ('comp_aml', 'AML Monitoring', 'Compliance', 'Anti-money laundering transaction monitoring', 'Compliance Officer', 'critical', 'autonomous', 92, 28, 'aml-agent', 6, 0.3, 4200000),
  ('comp_jurisdiction', 'Jurisdiction Compliance', 'Compliance', 'Real-time geo-compliance and license monitoring', 'Legal', 'critical', 'autonomous', 90, 25, 'compliance-monitoring-agent', 5, 0.2, 2900000),
  ('comp_reporting', 'Regulatory Reporting', 'Compliance', 'Automated generation of compliance reports', 'Compliance Team', 'high', 'assisted', 55, 48, null, 15, 3.2, 1800000),
  ('comp_fraud', 'Fraud Detection', 'Compliance', 'Real-time fraud and collusion detection', 'Security', 'critical', 'autonomous', 94, 18, 'fraud-detection-agent', 3, 0.4, 6500000),
  
  -- Operations
  ('ops_incident', 'Incident Response', 'Operations', 'Automated detection and response to platform incidents', 'Platform Team', 'critical', 'semi_autonomous', 70, 42, 'incident-response-agent', 10, 1.8, 4800000),
  ('ops_health', 'Platform Health Monitoring', 'Operations', 'Continuous platform health and performance monitoring', 'DevOps', 'critical', 'autonomous', 96, 12, 'platform-health-agent', 2, 0.1, 3500000),
  ('ops_webhook', 'Webhook Management', 'Operations', 'Retry failed webhooks and ensure delivery', 'Engineering', 'high', 'autonomous', 91, 20, 'webhook-replay-agent', 3, 0.5, 1900000),
  ('ops_api_monitor', 'API Monitoring', 'Operations', 'Monitor API health, latency, and error rates', 'Engineering', 'high', 'autonomous', 93, 18, 'api-monitoring-agent', 2, 0.3, 2100000),
  
  -- Publisher Management
  ('pub_onboarding', 'Publisher Onboarding', 'Publisher Success', 'Guide new publishers through integration', 'Publisher Success', 'high', 'assisted', 52, 38, null, 20, 4.5, 2400000),
  ('pub_support', 'Publisher Support', 'Publisher Success', 'Handle publisher inquiries and issues', 'Support Team', 'medium', 'assisted', 48, 35, 'ai-customer-support', 30, 5.2, 1800000),
  ('pub_churn', 'Churn Prevention', 'Publisher Success', 'Identify and engage at-risk publishers', 'Customer Success', 'high', 'semi_autonomous', 65, 45, 'publisher-churn-agent', 12, 2.8, 8500000),
  ('pub_expansion', 'Publisher Expansion', 'Publisher Success', 'Identify upsell and cross-sell opportunities', 'Sales', 'medium', 'semi_autonomous', 62, 32, 'publisher-expansion-agent', 8, 2.2, 4200000),
  
  -- Sales & Growth
  ('sales_lead', 'Lead Management', 'Sales', 'Qualify and nurture inbound leads', 'Sales', 'medium', 'assisted', 42, 28, 'sales-nurturing-agent', 25, 6.5, 3200000),
  ('sales_contract', 'Contract Management', 'Sales', 'Track, enforce, and renew publisher contracts', 'Legal', 'high', 'semi_autonomous', 68, 42, 'contract-governance-agent', 10, 1.8, 2800000),
  ('sales_pricing', 'Dynamic Pricing', 'Sales', 'Optimize pricing based on market conditions', 'Revenue Ops', 'medium', 'manual', 15, 55, null, 8, 8.2, 0),
  
  -- Executive & Strategy
  ('exec_briefing', 'Executive Briefing', 'Executive', 'Generate daily/weekly CEO briefings', 'CEO Office', 'medium', 'autonomous', 88, 15, 'ceo-briefing-agent', 5, 0.8, 1500000),
  ('exec_board_report', 'Board Reporting', 'Executive', 'Prepare board meeting materials and KPIs', 'CFO', 'high', 'assisted', 35, 45, null, 20, 5.5, 800000),
  ('exec_strategy', 'Strategic Planning', 'Executive', 'Data-driven strategy recommendations', 'Strategy', 'high', 'manual', 20, 50, null, 15, 10.2, 0);

-- Insert roadmap items
INSERT INTO public.autonomy_roadmap (function_id, title, description, target_level, target_score, priority, status, estimated_effort_weeks, estimated_savings_cents, estimated_risk_reduction, target_completion_date) VALUES
  ((SELECT id FROM public.business_functions WHERE function_id = 'fin_payouts'), 'Automate Payout Scheduling', 'Implement AI-driven payout scheduling with fraud checks', 'semi_autonomous', 75, 'high', 'in_progress', 8, 2500000, 25, '2025-03-01'),
  ((SELECT id FROM public.business_functions WHERE function_id = 'comp_reporting'), 'Automated Report Generation', 'Deploy AI agent for regulatory report drafting', 'autonomous', 85, 'high', 'planned', 12, 3200000, 30, '2025-04-15'),
  ((SELECT id FROM public.business_functions WHERE function_id = 'pub_onboarding'), 'Self-Service Onboarding', 'Build guided self-service onboarding flow', 'semi_autonomous', 70, 'medium', 'in_progress', 10, 1800000, 20, '2025-02-15'),
  ((SELECT id FROM public.business_functions WHERE function_id = 'sales_pricing'), 'Dynamic Pricing Engine', 'Implement ML-based pricing optimization', 'semi_autonomous', 65, 'medium', 'planned', 16, 4500000, 15, '2025-06-01'),
  ((SELECT id FROM public.business_functions WHERE function_id = 'exec_board_report'), 'Automated Board Deck', 'Generate board materials automatically from data', 'semi_autonomous', 60, 'low', 'planned', 8, 1200000, 20, '2025-05-01'),
  ((SELECT id FROM public.business_functions WHERE function_id = 'exec_strategy'), 'AI Strategy Assistant', 'Deploy AI for strategic analysis and recommendations', 'assisted', 45, 'low', 'planned', 20, 2000000, 10, '2025-07-01');

-- Insert historical metrics snapshots
INSERT INTO public.autonomy_metrics_snapshots (snapshot_date, total_functions, manual_count, assisted_count, semi_autonomous_count, autonomous_count, overall_autonomy_score, total_risk_exposure, total_annual_savings_cents, manual_effort_saved_hours) VALUES
  (CURRENT_DATE - interval '90 days', 24, 8, 9, 5, 2, 42.5, 52.3, 28000000, 85),
  (CURRENT_DATE - interval '60 days', 24, 6, 8, 7, 3, 52.8, 45.6, 42000000, 120),
  (CURRENT_DATE - interval '30 days', 24, 4, 7, 8, 5, 62.1, 38.2, 56000000, 165),
  (CURRENT_DATE, 24, 3, 6, 7, 8, 68.4, 33.5, 68200000, 208);