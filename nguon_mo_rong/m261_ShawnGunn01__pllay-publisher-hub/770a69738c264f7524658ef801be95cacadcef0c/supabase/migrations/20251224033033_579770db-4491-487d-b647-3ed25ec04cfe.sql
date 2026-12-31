-- Create table for AI-proposed actions requiring admin approval
CREATE TABLE public.ai_proposed_actions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  action_type TEXT NOT NULL, -- 'freeze_wallet', 'pause_payouts', 'flag_review', 'send_alert', etc.
  target_type TEXT NOT NULL, -- 'player', 'publisher', 'game', 'match'
  target_id TEXT NOT NULL,
  target_name TEXT,
  reason TEXT NOT NULL,
  risk_score INTEGER,
  risk_tier TEXT,
  context JSONB, -- Additional context data
  status TEXT NOT NULL DEFAULT 'pending', -- 'pending', 'approved', 'rejected', 'expired'
  proposed_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT (now() + interval '24 hours'),
  reviewed_by UUID REFERENCES auth.users(id),
  reviewed_at TIMESTAMP WITH TIME ZONE,
  review_notes TEXT,
  executed_at TIMESTAMP WITH TIME ZONE,
  execution_result JSONB,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.ai_proposed_actions ENABLE ROW LEVEL SECURITY;

-- Policies for admin access
CREATE POLICY "Admins can view all proposed actions"
  ON public.ai_proposed_actions
  FOR SELECT
  USING (
    has_role(auth.uid(), 'admin'::app_role) OR
    has_role(auth.uid(), 'super_admin'::app_role)
  );

CREATE POLICY "Admins can update proposed actions"
  ON public.ai_proposed_actions
  FOR UPDATE
  USING (
    has_role(auth.uid(), 'admin'::app_role) OR
    has_role(auth.uid(), 'super_admin'::app_role)
  );

CREATE POLICY "System can insert proposed actions"
  ON public.ai_proposed_actions
  FOR INSERT
  WITH CHECK (true);

-- Index for faster queries
CREATE INDEX idx_ai_proposed_actions_status ON public.ai_proposed_actions(status);
CREATE INDEX idx_ai_proposed_actions_proposed_at ON public.ai_proposed_actions(proposed_at DESC);

-- Trigger for updated_at
CREATE TRIGGER update_ai_proposed_actions_updated_at
  BEFORE UPDATE ON public.ai_proposed_actions
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();