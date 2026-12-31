-- Human workflow tasks generated from agent outputs
CREATE TABLE public.workflow_tasks (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  task_number TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  description TEXT,
  
  -- Origin tracking
  source_agent_id TEXT NOT NULL,
  source_agent_name TEXT NOT NULL,
  source_recommendation_id TEXT,
  source_context JSONB DEFAULT '{}',
  
  -- Classification
  task_type TEXT NOT NULL CHECK (task_type IN ('review', 'action', 'investigation', 'approval', 'escalation')),
  priority TEXT NOT NULL DEFAULT 'medium' CHECK (priority IN ('critical', 'high', 'medium', 'low')),
  category TEXT,
  
  -- Assignment
  assigned_role TEXT NOT NULL,
  assigned_to UUID,
  assigned_at TIMESTAMPTZ,
  assigned_by TEXT,
  
  -- SLA & Deadlines
  sla_hours INTEGER NOT NULL DEFAULT 24,
  deadline TIMESTAMPTZ NOT NULL,
  escalation_level INTEGER DEFAULT 0,
  last_escalation_at TIMESTAMPTZ,
  
  -- Status tracking
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'assigned', 'in_progress', 'blocked', 'completed', 'cancelled')),
  resolution_type TEXT CHECK (resolution_type IN ('approved', 'rejected', 'deferred', 'implemented', 'dismissed', 'escalated')),
  resolution_notes TEXT,
  
  -- Timestamps
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  started_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Task activity log for audit trail
CREATE TABLE public.workflow_task_activity (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  task_id UUID NOT NULL REFERENCES public.workflow_tasks(id) ON DELETE CASCADE,
  action TEXT NOT NULL,
  actor_id UUID,
  actor_name TEXT,
  actor_role TEXT,
  details JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Task comments and notes
CREATE TABLE public.workflow_task_comments (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  task_id UUID NOT NULL REFERENCES public.workflow_tasks(id) ON DELETE CASCADE,
  author_id UUID NOT NULL,
  author_name TEXT,
  author_role TEXT,
  content TEXT NOT NULL,
  is_internal BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Escalation rules configuration
CREATE TABLE public.workflow_escalation_rules (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  source_agent_id TEXT,
  task_type TEXT,
  priority TEXT,
  level_1_hours INTEGER DEFAULT 4,
  level_1_target_role TEXT DEFAULT 'moderator',
  level_2_hours INTEGER DEFAULT 8,
  level_2_target_role TEXT DEFAULT 'admin',
  level_3_hours INTEGER DEFAULT 24,
  level_3_target_role TEXT DEFAULT 'super_admin',
  notify_on_escalation BOOLEAN DEFAULT true,
  notification_channels TEXT[] DEFAULT ARRAY['in_app'],
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Workflow SLA configurations per task type/priority
CREATE TABLE public.workflow_sla_config (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  task_type TEXT NOT NULL,
  priority TEXT NOT NULL,
  sla_hours INTEGER NOT NULL,
  warning_threshold_percent INTEGER DEFAULT 75,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(task_type, priority)
);

-- Enable RLS
ALTER TABLE public.workflow_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workflow_task_activity ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workflow_task_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workflow_escalation_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workflow_sla_config ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Authenticated users can view tasks" ON public.workflow_tasks FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can update tasks" ON public.workflow_tasks FOR UPDATE USING (true);
CREATE POLICY "System can insert tasks" ON public.workflow_tasks FOR INSERT WITH CHECK (true);

CREATE POLICY "Authenticated users can view task activity" ON public.workflow_task_activity FOR SELECT TO authenticated USING (true);
CREATE POLICY "System can insert task activity" ON public.workflow_task_activity FOR INSERT WITH CHECK (true);

CREATE POLICY "Authenticated users can view comments" ON public.workflow_task_comments FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert comments" ON public.workflow_task_comments FOR INSERT WITH CHECK (true);

CREATE POLICY "Admins can manage escalation rules" ON public.workflow_escalation_rules FOR ALL USING (
  EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role IN ('super_admin', 'admin'))
);
CREATE POLICY "Authenticated users can view escalation rules" ON public.workflow_escalation_rules FOR SELECT TO authenticated USING (true);

CREATE POLICY "Admins can manage SLA config" ON public.workflow_sla_config FOR ALL USING (
  EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role IN ('super_admin', 'admin'))
);
CREATE POLICY "Authenticated users can view SLA config" ON public.workflow_sla_config FOR SELECT TO authenticated USING (true);

-- Insert default SLA configurations
INSERT INTO public.workflow_sla_config (task_type, priority, sla_hours) VALUES
('review', 'critical', 2), ('review', 'high', 4), ('review', 'medium', 8), ('review', 'low', 24),
('action', 'critical', 1), ('action', 'high', 2), ('action', 'medium', 4), ('action', 'low', 12),
('investigation', 'critical', 4), ('investigation', 'high', 8), ('investigation', 'medium', 24), ('investigation', 'low', 48),
('approval', 'critical', 1), ('approval', 'high', 2), ('approval', 'medium', 4), ('approval', 'low', 8),
('escalation', 'critical', 1), ('escalation', 'high', 2), ('escalation', 'medium', 4), ('escalation', 'low', 8);

-- Insert default escalation rules
INSERT INTO public.workflow_escalation_rules (name, description, task_type, priority, level_1_hours, level_2_hours, level_3_hours) VALUES
('Critical Task Escalation', 'Fast escalation for critical priority tasks', NULL, 'critical', 1, 2, 4),
('High Priority Escalation', 'Standard escalation for high priority tasks', NULL, 'high', 2, 4, 8),
('Fraud Investigation Escalation', 'Escalation rules for fraud detection tasks', 'investigation', NULL, 2, 6, 12),
('Approval Escalation', 'Escalation for pending approvals', 'approval', NULL, 2, 4, 8);

-- Generate task number sequence
CREATE SEQUENCE IF NOT EXISTS workflow_task_seq START 1;

CREATE OR REPLACE FUNCTION generate_task_number()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.task_number IS NULL OR NEW.task_number = '' THEN
    NEW.task_number := 'WF-' || TO_CHAR(NOW(), 'YYYYMMDD') || '-' || LPAD(NEXTVAL('workflow_task_seq')::TEXT, 5, '0');
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER set_task_number
  BEFORE INSERT ON public.workflow_tasks
  FOR EACH ROW
  EXECUTE FUNCTION generate_task_number();

-- Insert sample workflow tasks
INSERT INTO public.workflow_tasks (task_number, title, description, source_agent_id, source_agent_name, task_type, priority, assigned_role, sla_hours, deadline, status, category) VALUES
('WF-20251224-00001', 'Review high-risk player flagged for collusion', 'Player PLY-8847 detected with 92% collusion probability. Requires manual investigation before wallet freeze.', 'fraud-detection', 'Fraud Detection Agent', 'investigation', 'critical', 'moderator', 4, NOW() + INTERVAL '2 hours', 'pending', 'Fraud'),
('WF-20251224-00002', 'Approve wallet freeze for suspicious account', 'Automated risk assessment recommends freezing wallet for player PLY-9923 with $12,450 balance.', 'fraud-detection', 'Fraud Detection Agent', 'approval', 'high', 'admin', 2, NOW() + INTERVAL '1 hour', 'assigned', 'Risk'),
('WF-20251224-00003', 'Verify publisher KYC documentation', 'Publisher "GameStudio Pro" submitted updated business documentation requiring manual verification.', 'compliance-monitoring', 'Compliance Monitoring Agent', 'review', 'medium', 'moderator', 8, NOW() + INTERVAL '6 hours', 'in_progress', 'Compliance'),
('WF-20251224-00004', 'Investigate $45K discrepancy in daily reconciliation', 'Financial reconciliation found unexplained variance between escrow and ledger totals.', 'financial-reconciliation', 'Financial Reconciliation Agent', 'investigation', 'high', 'admin', 4, NOW() + INTERVAL '3 hours', 'pending', 'Finance'),
('WF-20251224-00005', 'Review margin optimization recommendation', 'Agent suggests reducing house edge by 0.5% for low-volume games to increase player retention.', 'margin-optimization', 'Margin Optimization Agent', 'review', 'low', 'super_admin', 24, NOW() + INTERVAL '20 hours', 'pending', 'Strategy'),
('WF-20251224-00006', 'Action: Contact at-risk publisher', 'Publisher "MobileGames Inc" showing 45% engagement decline. Churn agent recommends immediate outreach.', 'publisher-churn', 'Publisher Churn Agent', 'action', 'high', 'admin', 4, NOW() - INTERVAL '2 hours', 'pending', 'Retention'),
('WF-20251224-00007', 'Escalated: Unresolved compliance violation', 'Jurisdiction violation in Texas not addressed within SLA. Auto-escalated from moderator level.', 'compliance-monitoring', 'Compliance Monitoring Agent', 'escalation', 'critical', 'super_admin', 2, NOW() + INTERVAL '30 minutes', 'assigned', 'Compliance'),
('WF-20251224-00008', 'Review failed webhook batch', 'Webhook replay agent identified 147 failed webhooks for publisher integration requiring manual review.', 'webhook-replay', 'Webhook Replay Agent', 'review', 'medium', 'moderator', 8, NOW() + INTERVAL '5 hours', 'pending', 'Technical');

-- Insert sample activity for tasks
INSERT INTO public.workflow_task_activity (task_id, action, actor_name, actor_role, details) 
SELECT id, 'created', 'System', 'system', '{"source": "agent_automation"}'::jsonb
FROM public.workflow_tasks;

-- Create indexes for performance
CREATE INDEX idx_workflow_tasks_status ON public.workflow_tasks(status);
CREATE INDEX idx_workflow_tasks_assigned_role ON public.workflow_tasks(assigned_role);
CREATE INDEX idx_workflow_tasks_deadline ON public.workflow_tasks(deadline);
CREATE INDEX idx_workflow_tasks_source_agent ON public.workflow_tasks(source_agent_id);
CREATE INDEX idx_workflow_tasks_priority ON public.workflow_tasks(priority);
CREATE INDEX idx_workflow_task_activity_task ON public.workflow_task_activity(task_id);
CREATE INDEX idx_workflow_task_comments_task ON public.workflow_task_comments(task_id);