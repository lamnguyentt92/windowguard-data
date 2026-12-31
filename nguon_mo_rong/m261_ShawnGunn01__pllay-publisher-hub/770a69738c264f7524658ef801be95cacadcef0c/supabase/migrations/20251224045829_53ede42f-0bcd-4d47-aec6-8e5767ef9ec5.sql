-- Create table for agent configurations
CREATE TABLE public.agent_configurations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  agent_id TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  purpose TEXT NOT NULL,
  inputs TEXT[] NOT NULL DEFAULT '{}',
  outputs TEXT[] NOT NULL DEFAULT '{}',
  status TEXT NOT NULL DEFAULT 'paused' CHECK (status IN ('active', 'paused', 'needs_review')),
  is_enabled BOOLEAN NOT NULL DEFAULT false,
  requires_approval BOOLEAN NOT NULL DEFAULT true,
  alert_threshold INTEGER NOT NULL DEFAULT 70 CHECK (alert_threshold >= 0 AND alert_threshold <= 100),
  confidence_score INTEGER DEFAULT NULL CHECK (confidence_score IS NULL OR (confidence_score >= 0 AND confidence_score <= 100)),
  last_run_at TIMESTAMP WITH TIME ZONE DEFAULT NULL,
  run_count INTEGER NOT NULL DEFAULT 0,
  recommendations TEXT[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.agent_configurations ENABLE ROW LEVEL SECURITY;

-- Admins and super_admins can view all agent configurations
CREATE POLICY "Admins can view agent configurations"
ON public.agent_configurations
FOR SELECT
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

-- Admins and super_admins can update agent configurations
CREATE POLICY "Admins can update agent configurations"
ON public.agent_configurations
FOR UPDATE
USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

-- Admins and super_admins can insert agent configurations
CREATE POLICY "Admins can insert agent configurations"
ON public.agent_configurations
FOR INSERT
WITH CHECK (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'super_admin'::app_role));

-- Create trigger for updated_at
CREATE TRIGGER update_agent_configurations_updated_at
BEFORE UPDATE ON public.agent_configurations
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Insert default agent configurations
INSERT INTO public.agent_configurations (agent_id, name, category, purpose, inputs, outputs, status, is_enabled, requires_approval, alert_threshold, confidence_score, recommendations) VALUES
('risk-scoring', 'Player Risk Scoring', 'Risk Management', 'Analyzes player behavior patterns to calculate real-time risk scores and flag potential fraud or problem gambling indicators.', ARRAY['Transaction history', 'Login patterns', 'Wager frequency', 'Withdrawal requests'], ARRAY['Risk score (0-100)', 'Risk tier classification', 'Alert notifications'], 'active', true, true, 70, 94, ARRAY['Review 3 players flagged as high-risk in last 24h', 'Consider lowering threshold for crypto withdrawals']),
('anomaly-detection', 'Transaction Anomaly Detection', 'Risk Management', 'Monitors transaction patterns using ML models to identify unusual activity that may indicate fraud, collusion, or money laundering.', ARRAY['All transactions', 'Player wallet balances', 'Historical patterns'], ARRAY['Anomaly alerts', 'Suspicious activity reports', 'Auto-freeze triggers'], 'active', true, true, 85, 87, ARRAY['12 anomalies detected this week', 'Pattern suggests coordinated activity from 2 IPs']),
('payout-optimizer', 'Payout Optimization', 'Financial Operations', 'Optimizes payout timing and batching to minimize transaction fees while maintaining player satisfaction with withdrawal speeds.', ARRAY['Pending withdrawals', 'Payment processor fees', 'Player tier data'], ARRAY['Optimized payout batches', 'Fee savings reports', 'Processing schedules'], 'active', true, false, 50, 91, ARRAY['Saved $2,340 in fees this month', 'Consider enabling weekend batch processing']),
('kyc-verification', 'KYC Auto-Verification', 'Compliance', 'Automates initial KYC document verification using OCR and identity matching, escalating uncertain cases for human review.', ARRAY['Uploaded documents', 'Player profile data', 'Third-party verification APIs'], ARRAY['Verification decisions', 'Confidence scores', 'Escalation queue'], 'needs_review', true, true, 90, 78, ARRAY['23 documents pending review', 'OCR accuracy dropped 3% - investigate']),
('jurisdiction-monitor', 'Jurisdiction Compliance Monitor', 'Compliance', 'Continuously monitors player locations and regulatory changes to ensure compliance with jurisdiction-specific requirements.', ARRAY['Player IP addresses', 'Geolocation data', 'Regulatory databases'], ARRAY['Compliance alerts', 'Auto-block actions', 'Regulatory reports'], 'active', true, true, 80, 96, ARRAY['New regulations detected for 2 states', 'Consider blocking VPN-detected sessions']),
('churn-predictor', 'Player Churn Prediction', 'Growth & Retention', 'Predicts which players are at risk of churning based on engagement patterns, enabling proactive retention campaigns.', ARRAY['Player activity logs', 'Deposit/withdrawal patterns', 'Game preferences'], ARRAY['Churn risk scores', 'Retention recommendations', 'Campaign triggers'], 'paused', false, false, 60, NULL, ARRAY['Model retraining scheduled', 'Last prediction accuracy: 82%']),
('publisher-health', 'Publisher Health Monitor', 'Operations', 'Monitors publisher integration health, API usage patterns, and SDK versions to proactively identify and resolve issues.', ARRAY['API request logs', 'Error rates', 'SDK telemetry', 'Webhook delivery status'], ARRAY['Health scores', 'Degradation alerts', 'Recommended actions'], 'active', true, false, 75, 89, ARRAY['2 publishers showing elevated error rates', 'SDK v2.3 adoption at 67%']),
('dispute-resolver', 'Dispute Auto-Resolution', 'Operations', 'Analyzes match data and player reports to automatically resolve clear-cut disputes and prioritize complex cases for review.', ARRAY['Match results', 'Player reports', 'Game telemetry', 'Historical disputes'], ARRAY['Resolution decisions', 'Confidence scores', 'Escalation queue'], 'active', true, true, 85, 82, ARRAY['Auto-resolved 45 disputes this week', '8 disputes require manual review']);