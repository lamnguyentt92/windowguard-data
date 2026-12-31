-- Create investigation cases table
CREATE TABLE public.collusion_investigation_cases (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  case_number TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  description TEXT,
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'investigating', 'pending_review', 'resolved', 'dismissed')),
  priority TEXT NOT NULL DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'critical')),
  ring_ids TEXT[] NOT NULL DEFAULT '{}',
  player_ids TEXT[] NOT NULL DEFAULT '{}',
  assigned_to UUID REFERENCES auth.users(id),
  created_by UUID REFERENCES auth.users(id),
  total_financial_impact INTEGER NOT NULL DEFAULT 0,
  resolution_type TEXT CHECK (resolution_type IN ('accounts_frozen', 'accounts_banned', 'warnings_issued', 'no_action', 'referred_to_legal', 'false_positive')),
  resolution_notes TEXT,
  resolved_by UUID REFERENCES auth.users(id),
  resolved_at TIMESTAMPTZ,
  due_date DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create case notes table
CREATE TABLE public.case_notes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  case_id UUID NOT NULL REFERENCES public.collusion_investigation_cases(id) ON DELETE CASCADE,
  author_id UUID NOT NULL REFERENCES auth.users(id),
  note_type TEXT NOT NULL DEFAULT 'comment' CHECK (note_type IN ('comment', 'status_change', 'evidence_added', 'assignment_change', 'system')),
  content TEXT NOT NULL,
  is_internal BOOLEAN NOT NULL DEFAULT false,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create case evidence table
CREATE TABLE public.case_evidence (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  case_id UUID NOT NULL REFERENCES public.collusion_investigation_cases(id) ON DELETE CASCADE,
  evidence_type TEXT NOT NULL CHECK (evidence_type IN ('screenshot', 'transaction_log', 'match_history', 'player_profile', 'collusion_report', 'external_document', 'other')),
  title TEXT NOT NULL,
  description TEXT,
  file_url TEXT,
  data JSONB DEFAULT '{}',
  source TEXT,
  uploaded_by UUID NOT NULL REFERENCES auth.users(id),
  is_key_evidence BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create case activity log for audit trail
CREATE TABLE public.case_activity_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  case_id UUID NOT NULL REFERENCES public.collusion_investigation_cases(id) ON DELETE CASCADE,
  actor_id UUID REFERENCES auth.users(id),
  action TEXT NOT NULL,
  old_value JSONB,
  new_value JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create indexes
CREATE INDEX idx_investigation_cases_status ON public.collusion_investigation_cases(status);
CREATE INDEX idx_investigation_cases_priority ON public.collusion_investigation_cases(priority);
CREATE INDEX idx_investigation_cases_assigned_to ON public.collusion_investigation_cases(assigned_to);
CREATE INDEX idx_investigation_cases_created_at ON public.collusion_investigation_cases(created_at DESC);
CREATE INDEX idx_case_notes_case_id ON public.case_notes(case_id);
CREATE INDEX idx_case_evidence_case_id ON public.case_evidence(case_id);
CREATE INDEX idx_case_activity_log_case_id ON public.case_activity_log(case_id);

-- Enable RLS
ALTER TABLE public.collusion_investigation_cases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.case_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.case_evidence ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.case_activity_log ENABLE ROW LEVEL SECURITY;

-- RLS policies for investigation cases
CREATE POLICY "Admins can view all investigation cases"
ON public.collusion_investigation_cases
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Admins can insert investigation cases"
ON public.collusion_investigation_cases
FOR INSERT
WITH CHECK (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Admins can update investigation cases"
ON public.collusion_investigation_cases
FOR UPDATE
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

-- RLS policies for case notes
CREATE POLICY "Admins can view case notes"
ON public.case_notes
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Admins can insert case notes"
ON public.case_notes
FOR INSERT
WITH CHECK (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

-- RLS policies for case evidence
CREATE POLICY "Admins can view case evidence"
ON public.case_evidence
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Admins can insert case evidence"
ON public.case_evidence
FOR INSERT
WITH CHECK (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Admins can delete case evidence"
ON public.case_evidence
FOR DELETE
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

-- RLS policies for activity log
CREATE POLICY "Admins can view case activity log"
ON public.case_activity_log
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "System can insert activity log"
ON public.case_activity_log
FOR INSERT
WITH CHECK (true);

-- Add trigger for updated_at
CREATE TRIGGER update_investigation_cases_updated_at
BEFORE UPDATE ON public.collusion_investigation_cases
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Create function to generate case numbers
CREATE OR REPLACE FUNCTION public.generate_case_number()
RETURNS TRIGGER AS $$
BEGIN
  NEW.case_number := 'CASE-' || TO_CHAR(NOW(), 'YYYYMMDD') || '-' || LPAD(FLOOR(RANDOM() * 10000)::TEXT, 4, '0');
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

CREATE TRIGGER set_case_number
BEFORE INSERT ON public.collusion_investigation_cases
FOR EACH ROW
WHEN (NEW.case_number IS NULL OR NEW.case_number = '')
EXECUTE FUNCTION public.generate_case_number();