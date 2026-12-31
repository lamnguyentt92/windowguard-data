-- Create agent precedence rules table
CREATE TABLE public.agent_precedence_rules (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  agent_id TEXT NOT NULL,
  agent_name TEXT NOT NULL,
  category TEXT NOT NULL,
  precedence_level INTEGER NOT NULL,
  can_block TEXT[] DEFAULT '{}',
  blocked_by TEXT[] DEFAULT '{}',
  is_active BOOLEAN DEFAULT true,
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create agent conflicts table
CREATE TABLE public.agent_conflicts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  conflict_id TEXT NOT NULL UNIQUE,
  agent_a_id TEXT NOT NULL,
  agent_a_name TEXT NOT NULL,
  agent_a_recommendation JSONB NOT NULL,
  agent_b_id TEXT NOT NULL,
  agent_b_name TEXT NOT NULL,
  agent_b_recommendation JSONB NOT NULL,
  conflict_type TEXT NOT NULL,
  conflict_reason TEXT NOT NULL,
  severity TEXT NOT NULL DEFAULT 'medium',
  status TEXT NOT NULL DEFAULT 'pending',
  resolution TEXT,
  resolved_by TEXT,
  resolved_at TIMESTAMP WITH TIME ZONE,
  auto_resolved BOOLEAN DEFAULT false,
  winning_agent TEXT,
  precedence_applied TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create agent orchestration log table
CREATE TABLE public.agent_orchestration_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  orchestration_id TEXT NOT NULL,
  trigger_source TEXT NOT NULL,
  trigger_type TEXT NOT NULL,
  agents_involved TEXT[] NOT NULL,
  execution_order TEXT[] NOT NULL,
  precedence_applied JSONB,
  conflicts_detected INTEGER DEFAULT 0,
  conflicts_resolved INTEGER DEFAULT 0,
  conflicts_escalated INTEGER DEFAULT 0,
  decisions JSONB NOT NULL,
  outcome TEXT NOT NULL,
  duration_ms INTEGER,
  error_message TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create agent execution queue table
CREATE TABLE public.agent_execution_queue (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  queue_id TEXT NOT NULL,
  agent_id TEXT NOT NULL,
  agent_name TEXT NOT NULL,
  priority INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'queued',
  input_data JSONB,
  output_data JSONB,
  blocked_by TEXT[],
  blocking TEXT[],
  started_at TIMESTAMP WITH TIME ZONE,
  completed_at TIMESTAMP WITH TIME ZONE,
  error_message TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.agent_precedence_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.agent_conflicts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.agent_orchestration_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.agent_execution_queue ENABLE ROW LEVEL SECURITY;

-- RLS policies for authenticated users
CREATE POLICY "Authenticated users can view precedence rules" ON public.agent_precedence_rules FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Authenticated users can manage precedence rules" ON public.agent_precedence_rules FOR ALL USING (auth.role() = 'authenticated');

CREATE POLICY "Authenticated users can view conflicts" ON public.agent_conflicts FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Authenticated users can manage conflicts" ON public.agent_conflicts FOR ALL USING (auth.role() = 'authenticated');

CREATE POLICY "Authenticated users can view orchestration log" ON public.agent_orchestration_log FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Authenticated users can insert orchestration log" ON public.agent_orchestration_log FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Authenticated users can view execution queue" ON public.agent_execution_queue FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Authenticated users can manage execution queue" ON public.agent_execution_queue FOR ALL USING (auth.role() = 'authenticated');

-- Insert default precedence rules (Compliance > Finance > Revenue > Growth)
INSERT INTO public.agent_precedence_rules (agent_id, agent_name, category, precedence_level, can_block, blocked_by, description) VALUES
('compliance-monitoring', 'Compliance Monitoring Agent', 'compliance', 1, ARRAY['financial-reconciliation', 'margin-optimization', 'publisher-expansion', 'publisher-churn', 'fraud-detection'], ARRAY[]::TEXT[], 'Highest priority - regulatory requirements override all other concerns'),
('fraud-detection', 'Fraud Detection Agent', 'compliance', 1, ARRAY['financial-reconciliation', 'margin-optimization', 'publisher-expansion', 'publisher-churn'], ARRAY['compliance-monitoring'], 'Critical security - can block financial and growth actions'),
('financial-reconciliation', 'Financial Reconciliation Agent', 'finance', 2, ARRAY['margin-optimization', 'publisher-expansion', 'publisher-churn'], ARRAY['compliance-monitoring', 'fraud-detection'], 'Financial accuracy before optimization'),
('margin-optimization', 'Margin Optimization Agent', 'finance', 3, ARRAY['publisher-expansion', 'publisher-churn'], ARRAY['compliance-monitoring', 'fraud-detection', 'financial-reconciliation'], 'Profitability considerations'),
('publisher-expansion', 'Publisher Expansion Agent', 'growth', 4, ARRAY[]::TEXT[], ARRAY['compliance-monitoring', 'fraud-detection', 'financial-reconciliation', 'margin-optimization'], 'Growth initiatives can be blocked by higher priority concerns'),
('publisher-churn', 'Publisher Churn Agent', 'growth', 4, ARRAY[]::TEXT[], ARRAY['compliance-monitoring', 'fraud-detection', 'financial-reconciliation', 'margin-optimization'], 'Retention initiatives subject to compliance and financial rules'),
('ceo-briefing', 'CEO Briefing Agent', 'executive', 0, ARRAY[]::TEXT[], ARRAY[]::TEXT[], 'Read-only aggregator - no conflicts possible'),
('platform-health', 'Platform Health Agent', 'operations', 2, ARRAY['publisher-expansion'], ARRAY['compliance-monitoring'], 'System stability can block growth when unhealthy'),
('webhook-replay', 'Webhook Replay Agent', 'operations', 3, ARRAY[]::TEXT[], ARRAY['compliance-monitoring', 'platform-health'], 'Operational task subject to system health');

-- Create trigger for updated_at
CREATE TRIGGER update_agent_precedence_rules_updated_at BEFORE UPDATE ON public.agent_precedence_rules FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_agent_conflicts_updated_at BEFORE UPDATE ON public.agent_conflicts FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();