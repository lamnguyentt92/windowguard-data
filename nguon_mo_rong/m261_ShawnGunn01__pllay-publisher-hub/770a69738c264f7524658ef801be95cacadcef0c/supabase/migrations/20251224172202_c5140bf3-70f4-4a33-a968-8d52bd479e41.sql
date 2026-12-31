-- Create accounts receivable table
CREATE TABLE public.accounts_receivable (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  invoice_number TEXT NOT NULL UNIQUE,
  publisher_id UUID REFERENCES public.publishers(id),
  publisher_name TEXT NOT NULL,
  invoice_date DATE NOT NULL DEFAULT CURRENT_DATE,
  due_date DATE NOT NULL,
  amount_cents BIGINT NOT NULL,
  paid_amount_cents BIGINT DEFAULT 0,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'partial', 'paid', 'overdue', 'written_off')),
  payment_terms TEXT DEFAULT 'net_30',
  description TEXT,
  last_reminder_sent_at TIMESTAMPTZ,
  reminder_count INTEGER DEFAULT 0,
  collection_status TEXT DEFAULT 'current' CHECK (collection_status IN ('current', 'reminder_1', 'reminder_2', 'reminder_3', 'collections', 'legal')),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create accounts payable table
CREATE TABLE public.accounts_payable (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  payable_number TEXT NOT NULL UNIQUE,
  payee_type TEXT NOT NULL CHECK (payee_type IN ('publisher', 'vendor', 'employee', 'tax', 'other')),
  payee_id UUID,
  payee_name TEXT NOT NULL,
  invoice_date DATE NOT NULL DEFAULT CURRENT_DATE,
  due_date DATE NOT NULL,
  amount_cents BIGINT NOT NULL,
  paid_amount_cents BIGINT DEFAULT 0,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'scheduled', 'approved', 'processing', 'paid', 'cancelled', 'failed')),
  payment_method TEXT DEFAULT 'bank_transfer',
  scheduled_payment_date DATE,
  approval_required BOOLEAN DEFAULT false,
  approved_by UUID,
  approved_at TIMESTAMPTZ,
  category TEXT,
  description TEXT,
  priority TEXT DEFAULT 'normal' CHECK (priority IN ('low', 'normal', 'high', 'urgent')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create payment transactions log
CREATE TABLE public.cash_flow_transactions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  transaction_type TEXT NOT NULL CHECK (transaction_type IN ('inflow', 'outflow')),
  category TEXT NOT NULL,
  reference_type TEXT,
  reference_id UUID,
  amount_cents BIGINT NOT NULL,
  balance_after_cents BIGINT,
  payment_method TEXT,
  status TEXT DEFAULT 'completed',
  description TEXT,
  transaction_date TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create collection actions log
CREATE TABLE public.collection_actions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  receivable_id UUID REFERENCES public.accounts_receivable(id) ON DELETE CASCADE,
  action_type TEXT NOT NULL CHECK (action_type IN ('reminder_email', 'reminder_call', 'payment_plan', 'escalation', 'collections', 'write_off', 'payment_received')),
  action_details JSONB,
  performed_by TEXT DEFAULT 'system',
  outcome TEXT,
  next_action_date DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create cash flow forecasts
CREATE TABLE public.cash_flow_forecasts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  forecast_date DATE NOT NULL,
  forecast_period TEXT NOT NULL CHECK (forecast_period IN ('daily', 'weekly', 'monthly')),
  opening_balance_cents BIGINT NOT NULL,
  projected_inflows_cents BIGINT DEFAULT 0,
  projected_outflows_cents BIGINT DEFAULT 0,
  closing_balance_cents BIGINT NOT NULL,
  confidence_score NUMERIC(3,2) DEFAULT 0.85,
  assumptions JSONB,
  risk_factors JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create cash flow alerts
CREATE TABLE public.cash_flow_alerts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  alert_type TEXT NOT NULL CHECK (alert_type IN ('low_balance', 'overdue_receivable', 'large_payment_due', 'forecast_shortfall', 'collection_escalation', 'payment_failed')),
  severity TEXT DEFAULT 'medium' CHECK (severity IN ('low', 'medium', 'high', 'critical')),
  title TEXT NOT NULL,
  description TEXT,
  reference_type TEXT,
  reference_id UUID,
  amount_cents BIGINT,
  threshold_cents BIGINT,
  status TEXT DEFAULT 'active' CHECK (status IN ('active', 'acknowledged', 'resolved', 'dismissed')),
  acknowledged_by UUID,
  acknowledged_at TIMESTAMPTZ,
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create cash flow agent settings
CREATE TABLE public.cash_flow_agent_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  auto_reminders_enabled BOOLEAN DEFAULT true,
  reminder_cadence_days INTEGER[] DEFAULT ARRAY[7, 14, 30, 45],
  auto_collection_escalation BOOLEAN DEFAULT true,
  escalation_threshold_days INTEGER DEFAULT 60,
  low_balance_threshold_cents BIGINT DEFAULT 10000000,
  large_payment_threshold_cents BIGINT DEFAULT 5000000,
  require_approval_above_cents BIGINT DEFAULT 1000000,
  forecast_horizon_days INTEGER DEFAULT 90,
  auto_schedule_payments BOOLEAN DEFAULT false,
  payment_batch_day INTEGER DEFAULT 15,
  email_notifications BOOLEAN DEFAULT true,
  slack_notifications BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id)
);

-- Create cash flow audit log
CREATE TABLE public.cash_flow_audit_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  action TEXT NOT NULL,
  action_type TEXT,
  entity_type TEXT,
  entity_id UUID,
  actor_id UUID,
  actor_type TEXT DEFAULT 'user',
  old_value JSONB,
  new_value JSONB,
  metadata JSONB,
  ip_address TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.accounts_receivable ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.accounts_payable ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cash_flow_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collection_actions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cash_flow_forecasts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cash_flow_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cash_flow_agent_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cash_flow_audit_log ENABLE ROW LEVEL SECURITY;

-- RLS Policies - Allow authenticated users to manage financial data
CREATE POLICY "Authenticated users can manage accounts_receivable" ON public.accounts_receivable
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can manage accounts_payable" ON public.accounts_payable
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can manage cash_flow_transactions" ON public.cash_flow_transactions
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can manage collection_actions" ON public.collection_actions
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can manage cash_flow_forecasts" ON public.cash_flow_forecasts
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can manage cash_flow_alerts" ON public.cash_flow_alerts
  FOR ALL USING (auth.uid() IS NOT NULL);

CREATE POLICY "Users can manage own cash_flow_agent_settings" ON public.cash_flow_agent_settings
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Authenticated users can view cash_flow_audit_log" ON public.cash_flow_audit_log
  FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "System can insert cash_flow_audit_log" ON public.cash_flow_audit_log
  FOR INSERT WITH CHECK (true);

-- Insert sample data
INSERT INTO public.accounts_receivable (invoice_number, publisher_name, invoice_date, due_date, amount_cents, paid_amount_cents, status, payment_terms, description, collection_status) VALUES
  ('INV-2024-001', 'Epic Games', '2024-11-01', '2024-12-01', 2500000, 2500000, 'paid', 'net_30', 'Platform fees - November 2024', 'current'),
  ('INV-2024-002', 'Activision', '2024-11-15', '2024-12-15', 4500000, 0, 'pending', 'net_30', 'Platform fees - November 2024', 'current'),
  ('INV-2024-003', 'EA Sports', '2024-10-01', '2024-10-31', 3200000, 1600000, 'partial', 'net_30', 'Platform fees - October 2024', 'reminder_1'),
  ('INV-2024-004', 'Ubisoft', '2024-09-15', '2024-10-15', 1800000, 0, 'overdue', 'net_30', 'Platform fees - September 2024', 'reminder_2'),
  ('INV-2024-005', 'Take-Two', '2024-12-01', '2024-12-31', 5200000, 0, 'pending', 'net_30', 'Platform fees - December 2024', 'current'),
  ('INV-2024-006', 'Riot Games', '2024-08-01', '2024-08-31', 2100000, 0, 'overdue', 'net_30', 'Platform fees - August 2024', 'collections');

INSERT INTO public.accounts_payable (payable_number, payee_type, payee_name, invoice_date, due_date, amount_cents, status, payment_method, category, description, priority, approval_required) VALUES
  ('AP-2024-001', 'publisher', 'Epic Games', '2024-12-01', '2024-12-15', 1250000, 'scheduled', 'bank_transfer', 'revenue_share', 'Revenue share payout - November', 'normal', false),
  ('AP-2024-002', 'vendor', 'AWS', '2024-12-01', '2024-12-20', 450000, 'pending', 'bank_transfer', 'infrastructure', 'Cloud hosting - December', 'high', false),
  ('AP-2024-003', 'vendor', 'Stripe', '2024-12-05', '2024-12-25', 125000, 'pending', 'bank_transfer', 'payment_processing', 'Payment processing fees', 'normal', false),
  ('AP-2024-004', 'publisher', 'Activision', '2024-12-10', '2024-12-25', 2250000, 'approved', 'bank_transfer', 'revenue_share', 'Revenue share payout - November', 'normal', true),
  ('AP-2024-005', 'vendor', 'Legal Firm LLC', '2024-12-01', '2024-12-31', 75000, 'pending', 'bank_transfer', 'legal', 'Legal retainer - Q4', 'low', false),
  ('AP-2024-006', 'tax', 'IRS', '2024-12-15', '2025-01-15', 850000, 'pending', 'bank_transfer', 'taxes', 'Quarterly tax payment', 'urgent', true);

INSERT INTO public.cash_flow_transactions (transaction_type, category, amount_cents, balance_after_cents, payment_method, description, transaction_date) VALUES
  ('inflow', 'platform_fees', 2500000, 15000000, 'bank_transfer', 'Epic Games - INV-2024-001', now() - interval '15 days'),
  ('outflow', 'revenue_share', 1100000, 13900000, 'bank_transfer', 'Publisher payout batch', now() - interval '10 days'),
  ('inflow', 'platform_fees', 1600000, 15500000, 'bank_transfer', 'EA Sports partial - INV-2024-003', now() - interval '5 days'),
  ('outflow', 'infrastructure', 420000, 15080000, 'bank_transfer', 'AWS November', now() - interval '3 days'),
  ('inflow', 'wager_fees', 850000, 15930000, 'payment_processor', 'Daily wager revenue', now() - interval '1 day');

INSERT INTO public.cash_flow_forecasts (forecast_date, forecast_period, opening_balance_cents, projected_inflows_cents, projected_outflows_cents, closing_balance_cents, confidence_score, assumptions) VALUES
  (CURRENT_DATE, 'weekly', 15930000, 4200000, 2800000, 17330000, 0.92, '{"expected_collections": 2, "scheduled_payouts": 3}'),
  (CURRENT_DATE + interval '7 days', 'weekly', 17330000, 3800000, 3200000, 17930000, 0.88, '{"expected_collections": 1, "scheduled_payouts": 2}'),
  (CURRENT_DATE + interval '14 days', 'weekly', 17930000, 5500000, 4100000, 19330000, 0.82, '{"expected_collections": 3, "large_payment_due": true}'),
  (CURRENT_DATE + interval '21 days', 'weekly', 19330000, 3200000, 2500000, 20030000, 0.75, '{"expected_collections": 1, "scheduled_payouts": 2}');

INSERT INTO public.cash_flow_alerts (alert_type, severity, title, description, amount_cents, threshold_cents, status) VALUES
  ('overdue_receivable', 'high', 'Overdue Invoice: Ubisoft', 'Invoice INV-2024-004 is 70 days overdue', 1800000, 0, 'active'),
  ('collection_escalation', 'critical', 'Collection Required: Riot Games', 'Invoice INV-2024-006 moved to collections after 115 days', 2100000, 0, 'active'),
  ('large_payment_due', 'medium', 'Large Payment Upcoming', 'Tax payment of $8,500 due January 15', 850000, 500000, 'active'),
  ('forecast_shortfall', 'low', 'Potential Q1 Shortfall', 'Projected cash runway below threshold in 45 days if collections not improved', 0, 10000000, 'acknowledged');