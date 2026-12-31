-- Agent versions table for tracking model versions
CREATE TABLE public.agent_versions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  agent_id TEXT NOT NULL,
  version_number TEXT NOT NULL,
  version_label TEXT,
  release_notes TEXT,
  model_config JSONB DEFAULT '{}',
  is_active BOOLEAN DEFAULT false,
  is_rollback_target BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  activated_at TIMESTAMPTZ,
  deactivated_at TIMESTAMPTZ,
  created_by TEXT,
  UNIQUE(agent_id, version_number)
);

-- Agent learning settings
CREATE TABLE public.agent_learning_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  agent_id TEXT NOT NULL UNIQUE,
  learning_enabled BOOLEAN DEFAULT true,
  feedback_collection_enabled BOOLEAN DEFAULT true,
  auto_retrain_enabled BOOLEAN DEFAULT false,
  min_samples_for_retrain INTEGER DEFAULT 100,
  retrain_frequency_days INTEGER DEFAULT 30,
  drift_detection_enabled BOOLEAN DEFAULT true,
  drift_threshold NUMERIC DEFAULT 0.15,
  last_retrain_at TIMESTAMPTZ,
  next_scheduled_retrain TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Agent performance metrics (daily snapshots)
CREATE TABLE public.agent_performance_metrics (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  agent_id TEXT NOT NULL,
  version_id UUID REFERENCES public.agent_versions(id),
  metric_date DATE NOT NULL,
  
  -- Recommendation metrics
  total_recommendations INTEGER DEFAULT 0,
  recommendations_accepted INTEGER DEFAULT 0,
  recommendations_rejected INTEGER DEFAULT 0,
  recommendations_modified INTEGER DEFAULT 0,
  acceptance_rate NUMERIC GENERATED ALWAYS AS (
    CASE WHEN total_recommendations > 0 
    THEN (recommendations_accepted::NUMERIC / total_recommendations::NUMERIC) * 100 
    ELSE 0 END
  ) STORED,
  
  -- Outcome metrics
  total_outcomes_measured INTEGER DEFAULT 0,
  successful_outcomes INTEGER DEFAULT 0,
  failed_outcomes INTEGER DEFAULT 0,
  outcome_success_rate NUMERIC GENERATED ALWAYS AS (
    CASE WHEN total_outcomes_measured > 0 
    THEN (successful_outcomes::NUMERIC / total_outcomes_measured::NUMERIC) * 100 
    ELSE 0 END
  ) STORED,
  
  -- Accuracy metrics
  true_positives INTEGER DEFAULT 0,
  true_negatives INTEGER DEFAULT 0,
  false_positives INTEGER DEFAULT 0,
  false_negatives INTEGER DEFAULT 0,
  precision_score NUMERIC GENERATED ALWAYS AS (
    CASE WHEN (true_positives + false_positives) > 0 
    THEN (true_positives::NUMERIC / (true_positives + false_positives)::NUMERIC) * 100 
    ELSE 0 END
  ) STORED,
  recall_score NUMERIC GENERATED ALWAYS AS (
    CASE WHEN (true_positives + false_negatives) > 0 
    THEN (true_positives::NUMERIC / (true_positives + false_negatives)::NUMERIC) * 100 
    ELSE 0 END
  ) STORED,
  
  -- Drift indicators
  feature_drift_score NUMERIC DEFAULT 0,
  prediction_drift_score NUMERIC DEFAULT 0,
  is_drift_detected BOOLEAN DEFAULT false,
  
  -- Performance
  avg_processing_time_ms INTEGER,
  p95_processing_time_ms INTEGER,
  
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(agent_id, metric_date)
);

-- Agent feedback log
CREATE TABLE public.agent_feedback_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  agent_id TEXT NOT NULL,
  version_id UUID REFERENCES public.agent_versions(id),
  recommendation_id TEXT,
  feedback_type TEXT NOT NULL CHECK (feedback_type IN ('accepted', 'rejected', 'modified', 'outcome_success', 'outcome_failure')),
  feedback_source TEXT DEFAULT 'user',
  feedback_details JSONB,
  original_recommendation JSONB,
  modified_recommendation JSONB,
  outcome_measured_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_by TEXT
);

-- Enable RLS
ALTER TABLE public.agent_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.agent_learning_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.agent_performance_metrics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.agent_feedback_log ENABLE ROW LEVEL SECURITY;

-- RLS Policies (authenticated users can read, super_admin can modify)
CREATE POLICY "Authenticated users can view agent versions" ON public.agent_versions FOR SELECT TO authenticated USING (true);
CREATE POLICY "Super admins can manage agent versions" ON public.agent_versions FOR ALL USING (
  EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'super_admin')
);

CREATE POLICY "Authenticated users can view learning settings" ON public.agent_learning_settings FOR SELECT TO authenticated USING (true);
CREATE POLICY "Super admins can manage learning settings" ON public.agent_learning_settings FOR ALL USING (
  EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = 'super_admin')
);

CREATE POLICY "Authenticated users can view performance metrics" ON public.agent_performance_metrics FOR SELECT TO authenticated USING (true);
CREATE POLICY "System can insert performance metrics" ON public.agent_performance_metrics FOR INSERT WITH CHECK (true);

CREATE POLICY "Authenticated users can view feedback log" ON public.agent_feedback_log FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can insert feedback" ON public.agent_feedback_log FOR INSERT WITH CHECK (true);

-- Insert sample data for agent versions
INSERT INTO public.agent_versions (agent_id, version_number, version_label, release_notes, is_active, activated_at, model_config) VALUES
('fraud-detection', '3.2.1', 'Current Production', 'Enhanced collusion detection, improved false positive rate', true, now() - interval '14 days', '{"model_type": "ensemble", "threshold": 0.75}'),
('fraud-detection', '3.2.0', 'Previous Stable', 'Added network analysis features', false, now() - interval '45 days', '{"model_type": "ensemble", "threshold": 0.72}'),
('fraud-detection', '3.1.0', 'Legacy', 'Initial ensemble approach', false, now() - interval '90 days', '{"model_type": "ensemble", "threshold": 0.70}'),
('ceo-briefing', '2.1.0', 'Current Production', 'Improved insight generation with confidence scoring', true, now() - interval '7 days', '{"summary_length": "detailed"}'),
('ceo-briefing', '2.0.0', 'Previous', 'Added executive summary format', false, now() - interval '30 days', '{"summary_length": "standard"}'),
('publisher-churn', '1.3.0', 'Current Production', 'Enhanced early warning indicators', true, now() - interval '21 days', '{"prediction_window_days": 30}'),
('publisher-churn', '1.2.0', 'Previous', 'Added engagement metrics', false, now() - interval '60 days', '{"prediction_window_days": 14}'),
('financial-reconciliation', '2.0.0', 'Current Production', 'Automated discrepancy detection', true, now() - interval '10 days', '{"tolerance_percent": 0.01}'),
('margin-optimization', '1.5.0', 'Current Production', 'Dynamic pricing recommendations', true, now() - interval '5 days', '{"optimization_target": "revenue"}'),
('compliance-monitoring', '2.2.0', 'Current Production', 'Multi-jurisdiction support', true, now() - interval '3 days', '{"jurisdictions": ["US", "EU", "UK"]}');

-- Insert sample learning settings
INSERT INTO public.agent_learning_settings (agent_id, learning_enabled, feedback_collection_enabled, auto_retrain_enabled, drift_detection_enabled) VALUES
('fraud-detection', true, true, true, true),
('ceo-briefing', true, true, false, true),
('publisher-churn', true, true, true, true),
('financial-reconciliation', true, true, false, true),
('margin-optimization', true, true, true, true),
('compliance-monitoring', true, true, false, true);

-- Insert sample performance metrics (last 30 days)
INSERT INTO public.agent_performance_metrics (agent_id, metric_date, total_recommendations, recommendations_accepted, recommendations_rejected, recommendations_modified, total_outcomes_measured, successful_outcomes, failed_outcomes, true_positives, true_negatives, false_positives, false_negatives, feature_drift_score, prediction_drift_score, is_drift_detected, avg_processing_time_ms)
SELECT 
  agent_id,
  (now() - (n || ' days')::interval)::date as metric_date,
  50 + floor(random() * 50)::int as total_recommendations,
  35 + floor(random() * 25)::int as recommendations_accepted,
  5 + floor(random() * 10)::int as recommendations_rejected,
  2 + floor(random() * 5)::int as recommendations_modified,
  40 + floor(random() * 40)::int as total_outcomes_measured,
  30 + floor(random() * 35)::int as successful_outcomes,
  3 + floor(random() * 8)::int as failed_outcomes,
  25 + floor(random() * 30)::int as true_positives,
  100 + floor(random() * 100)::int as true_negatives,
  2 + floor(random() * 5)::int as false_positives,
  1 + floor(random() * 4)::int as false_negatives,
  (random() * 0.2)::numeric(4,3) as feature_drift_score,
  (random() * 0.15)::numeric(4,3) as prediction_drift_score,
  random() < 0.1 as is_drift_detected,
  200 + floor(random() * 300)::int as avg_processing_time_ms
FROM 
  (VALUES ('fraud-detection'), ('ceo-briefing'), ('publisher-churn'), ('financial-reconciliation'), ('margin-optimization'), ('compliance-monitoring')) as agents(agent_id),
  generate_series(0, 29) as n;

-- Create indexes for performance
CREATE INDEX idx_agent_versions_agent_id ON public.agent_versions(agent_id);
CREATE INDEX idx_agent_versions_active ON public.agent_versions(agent_id, is_active) WHERE is_active = true;
CREATE INDEX idx_agent_performance_metrics_agent_date ON public.agent_performance_metrics(agent_id, metric_date DESC);
CREATE INDEX idx_agent_feedback_log_agent ON public.agent_feedback_log(agent_id, created_at DESC);