-- Create jurisdiction_rules table for managing blocked states/countries
CREATE TABLE public.jurisdiction_rules (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  country_code TEXT NOT NULL,
  state_code TEXT,
  is_blocked BOOLEAN NOT NULL DEFAULT false,
  block_reason TEXT,
  eligibility_criteria JSONB DEFAULT '{}'::jsonb,
  notes TEXT,
  created_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(country_code, state_code)
);

-- Enable Row Level Security
ALTER TABLE public.jurisdiction_rules ENABLE ROW LEVEL SECURITY;

-- Create policies for jurisdiction_rules
CREATE POLICY "Anyone can view jurisdiction rules"
ON public.jurisdiction_rules
FOR SELECT
USING (true);

CREATE POLICY "Admins can insert jurisdiction rules"
ON public.jurisdiction_rules
FOR INSERT
WITH CHECK (has_role(auth.uid(), 'admin'::app_role));

CREATE POLICY "Admins can update jurisdiction rules"
ON public.jurisdiction_rules
FOR UPDATE
USING (has_role(auth.uid(), 'admin'::app_role));

CREATE POLICY "Admins can delete jurisdiction rules"
ON public.jurisdiction_rules
FOR DELETE
USING (has_role(auth.uid(), 'admin'::app_role));

-- Create trigger for automatic timestamp updates
CREATE TRIGGER update_jurisdiction_rules_updated_at
BEFORE UPDATE ON public.jurisdiction_rules
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Insert some example jurisdiction rules
INSERT INTO public.jurisdiction_rules (country_code, state_code, is_blocked, block_reason, notes)
VALUES
  ('US', 'AR', true, 'State gambling regulations prohibit real-money wagering', 'Arkansas state law prohibits real-money gaming'),
  ('US', 'CT', true, 'State gambling regulations prohibit real-money wagering', 'Connecticut state law prohibits real-money gaming'),
  ('US', 'DE', true, 'State gambling regulations prohibit real-money wagering', 'Delaware state law prohibits real-money gaming'),
  ('US', 'LA', true, 'State gambling regulations prohibit real-money wagering', 'Louisiana state law prohibits real-money gaming'),
  ('US', 'SD', true, 'State gambling regulations prohibit real-money wagering', 'South Dakota state law prohibits real-money gaming'),
  ('US', 'CA', false, NULL, 'California allows real-money gaming with proper licensing'),
  ('US', 'TX', false, NULL, 'Texas allows real-money gaming with proper licensing'),
  ('CA', NULL, false, NULL, 'Canada allows real-money gaming with provincial oversight'),
  ('UK', NULL, false, NULL, 'United Kingdom allows real-money gaming with UKGC license'),
  ('MX', NULL, false, NULL, 'Mexico allows real-money gaming with proper licensing');