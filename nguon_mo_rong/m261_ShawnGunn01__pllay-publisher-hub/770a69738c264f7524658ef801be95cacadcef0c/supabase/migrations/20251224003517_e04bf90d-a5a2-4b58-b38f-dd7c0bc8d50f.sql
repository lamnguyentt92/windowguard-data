-- Create compliance report templates table
CREATE TABLE public.compliance_report_templates (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  report_type TEXT NOT NULL DEFAULT 'monthly',
  sections JSONB NOT NULL DEFAULT '[]'::jsonb,
  include_kyc_summary BOOLEAN NOT NULL DEFAULT true,
  include_jurisdiction_data BOOLEAN NOT NULL DEFAULT true,
  include_transaction_summary BOOLEAN NOT NULL DEFAULT true,
  include_risk_assessment BOOLEAN NOT NULL DEFAULT true,
  include_dispute_summary BOOLEAN NOT NULL DEFAULT false,
  include_audit_log BOOLEAN NOT NULL DEFAULT false,
  custom_filters JSONB DEFAULT '{}'::jsonb,
  created_by UUID,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create generated compliance reports table
CREATE TABLE public.compliance_reports (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  template_id UUID REFERENCES public.compliance_report_templates(id),
  report_name TEXT NOT NULL,
  report_type TEXT NOT NULL,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  report_data JSONB,
  pdf_url TEXT,
  generated_by UUID,
  generated_at TIMESTAMP WITH TIME ZONE,
  scheduled_at TIMESTAMP WITH TIME ZONE,
  error_message TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create scheduled reports table
CREATE TABLE public.scheduled_compliance_reports (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  template_id UUID NOT NULL REFERENCES public.compliance_report_templates(id),
  schedule_type TEXT NOT NULL DEFAULT 'monthly',
  day_of_month INTEGER DEFAULT 1,
  day_of_week INTEGER DEFAULT 1,
  hour_of_day INTEGER NOT NULL DEFAULT 9,
  recipient_emails TEXT[] NOT NULL DEFAULT '{}',
  is_active BOOLEAN NOT NULL DEFAULT true,
  last_run_at TIMESTAMP WITH TIME ZONE,
  next_run_at TIMESTAMP WITH TIME ZONE,
  created_by UUID,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.compliance_report_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.compliance_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.scheduled_compliance_reports ENABLE ROW LEVEL SECURITY;

-- RLS policies for compliance_report_templates
CREATE POLICY "Admins and moderators can view templates"
ON public.compliance_report_templates
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

CREATE POLICY "Admins can manage templates"
ON public.compliance_report_templates
FOR ALL
USING (has_role(auth.uid(), 'admin'::app_role));

-- RLS policies for compliance_reports
CREATE POLICY "Admins and moderators can view reports"
ON public.compliance_reports
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

CREATE POLICY "Admins and moderators can manage reports"
ON public.compliance_reports
FOR ALL
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

-- RLS policies for scheduled_compliance_reports
CREATE POLICY "Admins can view scheduled reports"
ON public.scheduled_compliance_reports
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role));

CREATE POLICY "Admins can manage scheduled reports"
ON public.scheduled_compliance_reports
FOR ALL
USING (has_role(auth.uid(), 'admin'::app_role));

-- Create triggers for updated_at
CREATE TRIGGER update_compliance_report_templates_updated_at
BEFORE UPDATE ON public.compliance_report_templates
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_compliance_reports_updated_at
BEFORE UPDATE ON public.compliance_reports
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_scheduled_compliance_reports_updated_at
BEFORE UPDATE ON public.scheduled_compliance_reports
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();