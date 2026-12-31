-- Publisher portal access tokens for time-bounded access
CREATE TABLE public.publisher_portal_tokens (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  token TEXT NOT NULL UNIQUE,
  created_by UUID,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
  last_accessed_at TIMESTAMP WITH TIME ZONE,
  access_count INTEGER DEFAULT 0,
  is_revoked BOOLEAN DEFAULT false,
  revoked_at TIMESTAMP WITH TIME ZONE,
  revoked_by UUID,
  allowed_views TEXT[] DEFAULT ARRAY['financial', 'compliance', 'integrity']
);

-- Publisher financial summaries (aggregated, read-only view)
CREATE TABLE public.publisher_financial_summaries (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  gross_wagered_volume NUMERIC(15,2) DEFAULT 0,
  net_revenue NUMERIC(15,2) DEFAULT 0,
  revenue_share_percentage NUMERIC(5,2) DEFAULT 0,
  revenue_share_amount NUMERIC(15,2) DEFAULT 0,
  accrued_payout NUMERIC(15,2) DEFAULT 0,
  paid_payout NUMERIC(15,2) DEFAULT 0,
  pending_payout NUMERIC(15,2) DEFAULT 0,
  settlement_date DATE,
  settlement_status TEXT DEFAULT 'pending',
  total_matches INTEGER DEFAULT 0,
  total_players INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(publisher_id, period_start, period_end)
);

-- Publisher compliance summaries
CREATE TABLE public.publisher_compliance_summaries (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  summary_date DATE NOT NULL,
  total_players INTEGER DEFAULT 0,
  kyc_verified_players INTEGER DEFAULT 0,
  kyc_pending_players INTEGER DEFAULT 0,
  kyc_failed_players INTEGER DEFAULT 0,
  kyc_coverage_percentage NUMERIC(5,2) DEFAULT 0,
  jurisdictions_active TEXT[] DEFAULT ARRAY[]::TEXT[],
  jurisdictions_compliant TEXT[] DEFAULT ARRAY[]::TEXT[],
  jurisdictions_blocked TEXT[] DEFAULT ARRAY[]::TEXT[],
  compliance_score NUMERIC(5,2) DEFAULT 100,
  last_audit_date DATE,
  next_audit_date DATE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(publisher_id, summary_date)
);

-- Publisher platform incidents (scoped to publisher)
CREATE TABLE public.publisher_platform_incidents (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  incident_id TEXT NOT NULL,
  incident_type TEXT NOT NULL,
  severity TEXT DEFAULT 'low',
  title TEXT NOT NULL,
  description TEXT,
  started_at TIMESTAMP WITH TIME ZONE NOT NULL,
  resolved_at TIMESTAMP WITH TIME ZONE,
  duration_minutes INTEGER,
  affected_services TEXT[] DEFAULT ARRAY[]::TEXT[],
  root_cause TEXT,
  resolution_summary TEXT,
  impact_summary TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Publisher API uptime metrics
CREATE TABLE public.publisher_api_metrics (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  metric_date DATE NOT NULL,
  total_requests INTEGER DEFAULT 0,
  successful_requests INTEGER DEFAULT 0,
  failed_requests INTEGER DEFAULT 0,
  uptime_percentage NUMERIC(5,2) DEFAULT 100,
  avg_response_time_ms INTEGER DEFAULT 0,
  p95_response_time_ms INTEGER DEFAULT 0,
  settlement_success_rate NUMERIC(5,2) DEFAULT 100,
  webhook_delivery_rate NUMERIC(5,2) DEFAULT 100,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(publisher_id, metric_date)
);

-- Publisher portal access log
CREATE TABLE public.publisher_portal_access_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  token_id UUID REFERENCES public.publisher_portal_tokens(id) ON DELETE SET NULL,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  accessed_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  ip_address TEXT,
  user_agent TEXT,
  view_accessed TEXT,
  action TEXT DEFAULT 'view'
);

-- Enable RLS on all tables
ALTER TABLE public.publisher_portal_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_financial_summaries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_compliance_summaries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_platform_incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_api_metrics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_portal_access_log ENABLE ROW LEVEL SECURITY;

-- RLS Policies for portal tokens (admin only)
CREATE POLICY "Super admins can manage portal tokens"
ON public.publisher_portal_tokens FOR ALL
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users with publisher access can view tokens"
ON public.publisher_portal_tokens FOR SELECT
USING (public.has_publisher_access(auth.uid(), publisher_id));

-- RLS Policies for financial summaries
CREATE POLICY "Super admins can manage financial summaries"
ON public.publisher_financial_summaries FOR ALL
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users with publisher access can view financial summaries"
ON public.publisher_financial_summaries FOR SELECT
USING (public.has_publisher_access(auth.uid(), publisher_id));

-- RLS Policies for compliance summaries
CREATE POLICY "Super admins can manage compliance summaries"
ON public.publisher_compliance_summaries FOR ALL
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users with publisher access can view compliance summaries"
ON public.publisher_compliance_summaries FOR SELECT
USING (public.has_publisher_access(auth.uid(), publisher_id));

-- RLS Policies for platform incidents
CREATE POLICY "Super admins can manage platform incidents"
ON public.publisher_platform_incidents FOR ALL
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users with publisher access can view platform incidents"
ON public.publisher_platform_incidents FOR SELECT
USING (public.has_publisher_access(auth.uid(), publisher_id));

-- RLS Policies for API metrics
CREATE POLICY "Super admins can manage API metrics"
ON public.publisher_api_metrics FOR ALL
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users with publisher access can view API metrics"
ON public.publisher_api_metrics FOR SELECT
USING (public.has_publisher_access(auth.uid(), publisher_id));

-- RLS Policies for access log
CREATE POLICY "Super admins can view access log"
ON public.publisher_portal_access_log FOR ALL
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Users with publisher access can view their access log"
ON public.publisher_portal_access_log FOR SELECT
USING (public.has_publisher_access(auth.uid(), publisher_id));

-- Triggers for updated_at
CREATE TRIGGER update_publisher_financial_summaries_updated_at
BEFORE UPDATE ON public.publisher_financial_summaries
FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- Insert sample data for testing
INSERT INTO public.publisher_financial_summaries (publisher_id, period_start, period_end, gross_wagered_volume, net_revenue, revenue_share_percentage, revenue_share_amount, accrued_payout, paid_payout, pending_payout, settlement_status, total_matches, total_players)
SELECT 
  p.id,
  date_trunc('month', now() - (n || ' months')::interval)::date,
  (date_trunc('month', now() - (n || ' months')::interval) + interval '1 month' - interval '1 day')::date,
  round((random() * 500000 + 100000)::numeric, 2),
  round((random() * 50000 + 10000)::numeric, 2),
  15.00,
  round((random() * 7500 + 1500)::numeric, 2),
  round((random() * 7500 + 1500)::numeric, 2),
  round((random() * 6000 + 1000)::numeric, 2),
  round((random() * 1500 + 500)::numeric, 2),
  CASE WHEN n > 0 THEN 'settled' ELSE 'pending' END,
  (random() * 5000 + 1000)::integer,
  (random() * 500 + 100)::integer
FROM public.publishers p
CROSS JOIN generate_series(0, 5) as n;

INSERT INTO public.publisher_compliance_summaries (publisher_id, summary_date, total_players, kyc_verified_players, kyc_pending_players, kyc_failed_players, kyc_coverage_percentage, jurisdictions_active, jurisdictions_compliant, compliance_score)
SELECT 
  p.id,
  (now() - (n || ' days')::interval)::date,
  (random() * 1000 + 500)::integer as total,
  (random() * 800 + 400)::integer,
  (random() * 50 + 10)::integer,
  (random() * 20 + 5)::integer,
  round((random() * 15 + 80)::numeric, 2),
  ARRAY['US-NJ', 'US-PA', 'US-MI', 'CA-ON'],
  ARRAY['US-NJ', 'US-PA', 'US-MI'],
  round((random() * 10 + 88)::numeric, 2)
FROM public.publishers p
CROSS JOIN generate_series(0, 29) as n;

INSERT INTO public.publisher_api_metrics (publisher_id, metric_date, total_requests, successful_requests, failed_requests, uptime_percentage, avg_response_time_ms, p95_response_time_ms, settlement_success_rate, webhook_delivery_rate)
SELECT 
  p.id,
  (now() - (n || ' days')::interval)::date,
  (random() * 50000 + 10000)::integer as total,
  (random() * 49500 + 9900)::integer,
  (random() * 100 + 10)::integer,
  round((random() * 0.5 + 99.5)::numeric, 2),
  (random() * 50 + 80)::integer,
  (random() * 100 + 150)::integer,
  round((random() * 1 + 99)::numeric, 2),
  round((random() * 0.5 + 99.5)::numeric, 2)
FROM public.publishers p
CROSS JOIN generate_series(0, 29) as n;

INSERT INTO public.publisher_platform_incidents (publisher_id, incident_id, incident_type, severity, title, description, started_at, resolved_at, duration_minutes, affected_services, root_cause, resolution_summary, impact_summary)
SELECT 
  p.id,
  'INC-' || to_char(now() - (n * 15 || ' days')::interval, 'YYYYMMDD') || '-' || lpad((random() * 100)::integer::text, 3, '0'),
  (ARRAY['api_degradation', 'maintenance', 'third_party', 'infrastructure'])[floor(random() * 4 + 1)],
  (ARRAY['low', 'medium', 'low', 'low'])[floor(random() * 4 + 1)],
  (ARRAY['Scheduled maintenance window', 'Minor API latency increase', 'Third-party payment provider delay', 'Database optimization'])[floor(random() * 4 + 1)],
  'Routine operational event with minimal impact to services.',
  now() - (n * 15 || ' days')::interval,
  now() - (n * 15 || ' days')::interval + ((random() * 60 + 15)::integer || ' minutes')::interval,
  (random() * 60 + 15)::integer,
  ARRAY['API', 'Webhooks'],
  'Planned activity or minor infrastructure adjustment',
  'Issue resolved with standard procedures',
  'Minimal to no player impact'
FROM public.publishers p
CROSS JOIN generate_series(0, 5) as n;