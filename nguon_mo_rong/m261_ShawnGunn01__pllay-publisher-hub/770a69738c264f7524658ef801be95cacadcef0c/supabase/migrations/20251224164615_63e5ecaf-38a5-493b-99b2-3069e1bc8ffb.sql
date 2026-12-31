-- Support tickets table
CREATE TABLE public.support_tickets (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  ticket_id TEXT NOT NULL UNIQUE,
  source TEXT NOT NULL CHECK (source IN ('email', 'chat', 'web_form', 'api')),
  category TEXT CHECK (category IN ('wallet', 'payouts', 'kyc', 'gameplay', 'api', 'account', 'other')),
  priority TEXT NOT NULL DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'critical')),
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'pending_ai', 'pending_human', 'resolved', 'escalated', 'closed')),
  subject TEXT NOT NULL,
  description TEXT NOT NULL,
  customer_email TEXT,
  customer_id TEXT,
  player_id TEXT,
  publisher_id UUID REFERENCES public.publishers(id),
  
  -- AI classification
  ai_category TEXT,
  ai_confidence NUMERIC CHECK (ai_confidence >= 0 AND ai_confidence <= 1),
  ai_risk_level TEXT CHECK (ai_risk_level IN ('low', 'medium', 'high', 'critical')),
  ai_sentiment TEXT CHECK (ai_sentiment IN ('positive', 'neutral', 'negative', 'angry')),
  
  -- SLA tracking
  sla_deadline TIMESTAMP WITH TIME ZONE,
  sla_breached BOOLEAN DEFAULT false,
  first_response_at TIMESTAMP WITH TIME ZONE,
  resolved_at TIMESTAMP WITH TIME ZONE,
  
  -- Assignment
  assigned_to UUID,
  escalated_to UUID,
  escalation_reason TEXT,
  
  -- Metadata
  metadata JSONB DEFAULT '{}',
  tags TEXT[] DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- AI-generated responses
CREATE TABLE public.ticket_ai_responses (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  ticket_id UUID NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
  response_text TEXT NOT NULL,
  confidence_score NUMERIC NOT NULL CHECK (confidence_score >= 0 AND confidence_score <= 1),
  reasoning TEXT,
  data_sources JSONB DEFAULT '[]',
  suggested_actions JSONB DEFAULT '[]',
  requires_approval BOOLEAN NOT NULL DEFAULT true,
  risk_assessment TEXT,
  
  -- Status
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'modified', 'rejected', 'sent')),
  reviewed_by UUID,
  reviewed_at TIMESTAMP WITH TIME ZONE,
  review_notes TEXT,
  
  -- Final response (if modified)
  final_response TEXT,
  sent_at TIMESTAMP WITH TIME ZONE,
  
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Escalation records
CREATE TABLE public.ticket_escalations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  ticket_id UUID NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
  escalation_type TEXT NOT NULL CHECK (escalation_type IN ('auto', 'manual', 'sla_breach', 'customer_request')),
  escalation_reason TEXT NOT NULL,
  risk_factors JSONB DEFAULT '[]',
  escalated_from UUID,
  escalated_to UUID,
  priority_before TEXT,
  priority_after TEXT,
  resolved_at TIMESTAMP WITH TIME ZONE,
  resolution_notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Full audit trail
CREATE TABLE public.ticket_audit_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  ticket_id UUID NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
  action TEXT NOT NULL,
  actor_type TEXT NOT NULL CHECK (actor_type IN ('ai', 'human', 'system')),
  actor_id TEXT,
  old_value JSONB,
  new_value JSONB,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Support agent settings
CREATE TABLE public.support_agent_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE,
  auto_resolve_enabled BOOLEAN DEFAULT true,
  auto_resolve_confidence_threshold NUMERIC DEFAULT 0.85,
  auto_resolve_categories TEXT[] DEFAULT ARRAY['gameplay', 'account'],
  require_approval_categories TEXT[] DEFAULT ARRAY['wallet', 'payouts', 'kyc'],
  sla_hours_low INTEGER DEFAULT 48,
  sla_hours_medium INTEGER DEFAULT 24,
  sla_hours_high INTEGER DEFAULT 8,
  sla_hours_critical INTEGER DEFAULT 2,
  notification_on_escalation BOOLEAN DEFAULT true,
  notification_on_sla_breach BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.support_tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ticket_ai_responses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ticket_escalations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ticket_audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_agent_settings ENABLE ROW LEVEL SECURITY;

-- RLS Policies (authenticated users can manage support)
CREATE POLICY "Authenticated users can view tickets" ON public.support_tickets FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage tickets" ON public.support_tickets FOR ALL TO authenticated USING (true) WITH CHECK (true);

CREATE POLICY "Authenticated users can view AI responses" ON public.ticket_ai_responses FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage AI responses" ON public.ticket_ai_responses FOR ALL TO authenticated USING (true) WITH CHECK (true);

CREATE POLICY "Authenticated users can view escalations" ON public.ticket_escalations FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage escalations" ON public.ticket_escalations FOR ALL TO authenticated USING (true) WITH CHECK (true);

CREATE POLICY "Authenticated users can view audit log" ON public.ticket_audit_log FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert audit log" ON public.ticket_audit_log FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Users can manage their support settings" ON public.support_agent_settings FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Indexes for performance
CREATE INDEX idx_support_tickets_status ON public.support_tickets(status);
CREATE INDEX idx_support_tickets_priority ON public.support_tickets(priority);
CREATE INDEX idx_support_tickets_category ON public.support_tickets(category);
CREATE INDEX idx_support_tickets_sla_deadline ON public.support_tickets(sla_deadline);
CREATE INDEX idx_support_tickets_created_at ON public.support_tickets(created_at DESC);
CREATE INDEX idx_ticket_ai_responses_ticket ON public.ticket_ai_responses(ticket_id);
CREATE INDEX idx_ticket_escalations_ticket ON public.ticket_escalations(ticket_id);
CREATE INDEX idx_ticket_audit_log_ticket ON public.ticket_audit_log(ticket_id);

-- Enable realtime
ALTER PUBLICATION supabase_realtime ADD TABLE public.support_tickets;
ALTER PUBLICATION supabase_realtime ADD TABLE public.ticket_ai_responses;
ALTER PUBLICATION supabase_realtime ADD TABLE public.ticket_escalations;