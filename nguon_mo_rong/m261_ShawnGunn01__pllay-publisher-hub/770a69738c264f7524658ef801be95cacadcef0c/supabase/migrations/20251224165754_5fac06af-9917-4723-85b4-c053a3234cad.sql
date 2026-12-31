-- Create sales leads table
CREATE TABLE public.sales_leads (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  lead_id TEXT NOT NULL UNIQUE,
  company_name TEXT NOT NULL,
  contact_name TEXT,
  contact_email TEXT,
  contact_phone TEXT,
  company_size TEXT,
  industry TEXT,
  source TEXT DEFAULT 'inbound',
  status TEXT DEFAULT 'new' CHECK (status IN ('new', 'contacted', 'qualified', 'proposal_sent', 'negotiating', 'won', 'lost', 'nurturing')),
  engagement_score NUMERIC DEFAULT 0,
  estimated_arr NUMERIC DEFAULT 0,
  estimated_close_probability NUMERIC DEFAULT 0,
  last_contact_at TIMESTAMPTZ,
  next_follow_up_at TIMESTAMPTZ,
  assigned_to TEXT,
  notes TEXT,
  tags TEXT[] DEFAULT '{}',
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create sales email drafts table
CREATE TABLE public.sales_email_drafts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  lead_id UUID REFERENCES public.sales_leads(id) ON DELETE CASCADE,
  email_type TEXT NOT NULL CHECK (email_type IN ('introduction', 'follow_up', 'proposal', 'negotiation', 'contract', 'nurture')),
  subject TEXT NOT NULL,
  body TEXT NOT NULL,
  tone TEXT DEFAULT 'professional',
  personalization_score NUMERIC DEFAULT 0,
  ai_confidence NUMERIC DEFAULT 0,
  status TEXT DEFAULT 'draft' CHECK (status IN ('draft', 'approved', 'sent', 'failed', 'cancelled')),
  scheduled_at TIMESTAMPTZ,
  sent_at TIMESTAMPTZ,
  opened_at TIMESTAMPTZ,
  clicked_at TIMESTAMPTZ,
  replied_at TIMESTAMPTZ,
  approved_by TEXT,
  approved_at TIMESTAMPTZ,
  ai_reasoning TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create sales proposals table
CREATE TABLE public.sales_proposals (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  lead_id UUID REFERENCES public.sales_leads(id) ON DELETE CASCADE,
  proposal_number TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  executive_summary TEXT,
  proposed_package TEXT,
  proposed_addons TEXT[] DEFAULT '{}',
  base_price_cents BIGINT DEFAULT 0,
  addon_price_cents BIGINT DEFAULT 0,
  total_price_cents BIGINT DEFAULT 0,
  discount_percent NUMERIC DEFAULT 0,
  contract_term_months INTEGER DEFAULT 12,
  payment_terms TEXT DEFAULT 'annual',
  custom_terms TEXT,
  ai_pricing_rationale TEXT,
  ai_confidence NUMERIC DEFAULT 0,
  status TEXT DEFAULT 'draft' CHECK (status IN ('draft', 'pending_approval', 'approved', 'sent', 'viewed', 'accepted', 'rejected', 'expired')),
  approved_by TEXT,
  approved_at TIMESTAMPTZ,
  sent_at TIMESTAMPTZ,
  viewed_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ,
  accepted_at TIMESTAMPTZ,
  rejected_at TIMESTAMPTZ,
  rejection_reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create sales engagement log
CREATE TABLE public.sales_engagement_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  lead_id UUID REFERENCES public.sales_leads(id) ON DELETE CASCADE,
  engagement_type TEXT NOT NULL CHECK (engagement_type IN ('email_open', 'email_click', 'email_reply', 'website_visit', 'demo_request', 'proposal_view', 'contract_sign', 'call', 'meeting', 'other')),
  source TEXT,
  details JSONB DEFAULT '{}',
  engagement_score_delta NUMERIC DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create sales agent settings
CREATE TABLE public.sales_agent_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE,
  auto_send_enabled BOOLEAN DEFAULT false,
  auto_send_low_risk_only BOOLEAN DEFAULT true,
  default_tone TEXT DEFAULT 'professional' CHECK (default_tone IN ('formal', 'professional', 'friendly', 'casual')),
  follow_up_cadence_days INTEGER DEFAULT 3,
  max_follow_ups INTEGER DEFAULT 5,
  working_hours_start INTEGER DEFAULT 9,
  working_hours_end INTEGER DEFAULT 17,
  timezone TEXT DEFAULT 'America/New_York',
  email_signature TEXT,
  proposal_validity_days INTEGER DEFAULT 30,
  require_approval_above_cents BIGINT DEFAULT 10000000,
  crm_sync_enabled BOOLEAN DEFAULT false,
  crm_provider TEXT,
  crm_api_key_encrypted TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create sales audit log
CREATE TABLE public.sales_audit_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  lead_id UUID REFERENCES public.sales_leads(id) ON DELETE SET NULL,
  action TEXT NOT NULL,
  action_type TEXT CHECK (action_type IN ('lead_created', 'lead_updated', 'email_drafted', 'email_approved', 'email_sent', 'proposal_created', 'proposal_approved', 'proposal_sent', 'status_changed', 'ai_action', 'manual_action')),
  actor_id TEXT,
  actor_type TEXT DEFAULT 'user' CHECK (actor_type IN ('user', 'ai', 'system')),
  old_value JSONB,
  new_value JSONB,
  ai_reasoning TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.sales_leads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_email_drafts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_proposals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_engagement_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_agent_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_audit_log ENABLE ROW LEVEL SECURITY;

-- Create policies for authenticated users
CREATE POLICY "Authenticated users can view sales leads" ON public.sales_leads FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert sales leads" ON public.sales_leads FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update sales leads" ON public.sales_leads FOR UPDATE TO authenticated USING (true);
CREATE POLICY "Authenticated users can delete sales leads" ON public.sales_leads FOR DELETE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view email drafts" ON public.sales_email_drafts FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert email drafts" ON public.sales_email_drafts FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update email drafts" ON public.sales_email_drafts FOR UPDATE TO authenticated USING (true);
CREATE POLICY "Authenticated users can delete email drafts" ON public.sales_email_drafts FOR DELETE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view proposals" ON public.sales_proposals FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert proposals" ON public.sales_proposals FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update proposals" ON public.sales_proposals FOR UPDATE TO authenticated USING (true);
CREATE POLICY "Authenticated users can delete proposals" ON public.sales_proposals FOR DELETE TO authenticated USING (true);

CREATE POLICY "Authenticated users can view engagement log" ON public.sales_engagement_log FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert engagement log" ON public.sales_engagement_log FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Users can manage their own settings" ON public.sales_agent_settings FOR ALL TO authenticated USING (auth.uid() = user_id);

CREATE POLICY "Authenticated users can view audit log" ON public.sales_audit_log FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert audit log" ON public.sales_audit_log FOR INSERT TO authenticated WITH CHECK (true);

-- Create indexes
CREATE INDEX idx_sales_leads_status ON public.sales_leads(status);
CREATE INDEX idx_sales_leads_engagement_score ON public.sales_leads(engagement_score DESC);
CREATE INDEX idx_sales_leads_next_follow_up ON public.sales_leads(next_follow_up_at);
CREATE INDEX idx_sales_email_drafts_lead ON public.sales_email_drafts(lead_id);
CREATE INDEX idx_sales_email_drafts_status ON public.sales_email_drafts(status);
CREATE INDEX idx_sales_proposals_lead ON public.sales_proposals(lead_id);
CREATE INDEX idx_sales_proposals_status ON public.sales_proposals(status);
CREATE INDEX idx_sales_engagement_lead ON public.sales_engagement_log(lead_id);
CREATE INDEX idx_sales_audit_lead ON public.sales_audit_log(lead_id);

-- Insert sample leads
INSERT INTO public.sales_leads (lead_id, company_name, contact_name, contact_email, company_size, industry, source, status, engagement_score, estimated_arr, estimated_close_probability, last_contact_at, next_follow_up_at)
VALUES
  ('LEAD-001', 'GameForge Studios', 'Michael Chen', 'michael@gameforge.io', '50-200', 'Gaming', 'website', 'qualified', 85, 150000, 75, now() - interval '2 days', now() + interval '1 day'),
  ('LEAD-002', 'PixelPush Games', 'Sarah Johnson', 'sarah@pixelpush.com', '10-50', 'Mobile Gaming', 'referral', 'proposal_sent', 92, 75000, 85, now() - interval '1 day', now() + interval '2 days'),
  ('LEAD-003', 'Nexus Interactive', 'David Park', 'david@nexusint.com', '200-500', 'AAA Gaming', 'trade_show', 'contacted', 45, 500000, 35, now() - interval '5 days', now()),
  ('LEAD-004', 'IndieWave', 'Emma Wilson', 'emma@indiewave.io', '1-10', 'Indie Games', 'inbound', 'new', 25, 25000, 20, NULL, now() + interval '1 day'),
  ('LEAD-005', 'CloudPlay Entertainment', 'James Lee', 'james@cloudplay.gg', '50-200', 'Cloud Gaming', 'outbound', 'negotiating', 95, 200000, 90, now() - interval '1 day', now() + interval '3 days');