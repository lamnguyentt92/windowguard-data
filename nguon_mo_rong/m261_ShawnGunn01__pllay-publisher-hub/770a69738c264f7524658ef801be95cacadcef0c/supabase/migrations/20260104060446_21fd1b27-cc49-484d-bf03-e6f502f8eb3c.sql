-- =====================================================
-- ENTERPRISE FEATURES: Game Server Integration (P0)
-- Anti-cheat telemetry, server-authoritative results
-- =====================================================

-- Anti-cheat telemetry events from game servers
CREATE TABLE public.anticheat_telemetry (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID REFERENCES public.matches(id) ON DELETE CASCADE,
  player_id UUID NOT NULL,
  publisher_id UUID REFERENCES public.publishers(id),
  event_type TEXT NOT NULL, -- 'heartbeat', 'anomaly', 'violation', 'validation'
  severity TEXT DEFAULT 'info', -- 'info', 'warning', 'critical'
  telemetry_source TEXT NOT NULL, -- 'kernel', 'client', 'server', 'vanguard', 'easyanticheat'
  telemetry_data JSONB DEFAULT '{}',
  client_hash TEXT, -- Game client integrity hash
  hardware_id TEXT, -- Machine fingerprint
  ip_address INET,
  geo_location JSONB, -- {country, region, city, lat, lng}
  session_id TEXT,
  game_version TEXT,
  confidence_score DECIMAL(5,4) DEFAULT 1.0, -- 0.0000 to 1.0000
  flagged BOOLEAN DEFAULT FALSE,
  reviewed_at TIMESTAMPTZ,
  reviewed_by UUID,
  review_notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Server-authoritative match results
CREATE TABLE public.server_authoritative_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID REFERENCES public.matches(id) ON DELETE CASCADE NOT NULL,
  publisher_id UUID REFERENCES public.publishers(id),
  game_server_id TEXT NOT NULL, -- Unique server instance ID
  server_region TEXT,
  result_type TEXT NOT NULL, -- 'final_score', 'knockout', 'timeout', 'disconnect', 'forfeit'
  winner_player_id UUID,
  loser_player_id UUID,
  player_a_score INTEGER,
  player_b_score INTEGER,
  game_data JSONB DEFAULT '{}', -- Game-specific result data (kills, deaths, objectives, etc.)
  replay_url TEXT, -- Link to match replay/demo file
  anticheat_status TEXT DEFAULT 'pending', -- 'pending', 'clean', 'flagged', 'banned'
  anticheat_confidence DECIMAL(5,4),
  validation_passed BOOLEAN DEFAULT FALSE,
  validation_errors JSONB DEFAULT '[]',
  server_timestamp TIMESTAMPTZ NOT NULL, -- When server recorded the result
  received_at TIMESTAMPTZ DEFAULT NOW(),
  processed_at TIMESTAMPTZ,
  processing_status TEXT DEFAULT 'pending', -- 'pending', 'validated', 'disputed', 'settled'
  signature TEXT, -- HMAC signature for result integrity
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(match_id, game_server_id)
);

-- Game server registrations for secure communication
CREATE TABLE public.game_servers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  publisher_id UUID REFERENCES public.publishers(id) ON DELETE CASCADE NOT NULL,
  game_id UUID,
  server_id TEXT NOT NULL, -- Publisher's server identifier
  server_name TEXT,
  server_region TEXT NOT NULL,
  server_type TEXT DEFAULT 'dedicated', -- 'dedicated', 'listen', 'cloud'
  ip_address INET,
  port INTEGER,
  api_key_hash TEXT NOT NULL, -- Hashed server API key for authentication
  anticheat_integration TEXT, -- 'vanguard', 'easyanticheat', 'battleye', 'custom', 'none'
  telemetry_enabled BOOLEAN DEFAULT TRUE,
  max_concurrent_matches INTEGER DEFAULT 100,
  current_load INTEGER DEFAULT 0,
  health_status TEXT DEFAULT 'unknown', -- 'healthy', 'degraded', 'unhealthy', 'unknown'
  last_heartbeat_at TIMESTAMPTZ,
  metadata JSONB DEFAULT '{}',
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(publisher_id, server_id)
);

-- Kernel-level anti-cheat integration configs
CREATE TABLE public.anticheat_integrations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  publisher_id UUID REFERENCES public.publishers(id) ON DELETE CASCADE NOT NULL,
  game_id UUID,
  integration_type TEXT NOT NULL, -- 'vanguard', 'easyanticheat', 'battleye', 'custom'
  integration_name TEXT NOT NULL,
  api_endpoint TEXT,
  webhook_secret TEXT, -- For receiving async results
  config JSONB DEFAULT '{}', -- Integration-specific config
  severity_mapping JSONB DEFAULT '{}', -- Map vendor codes to our severity levels
  auto_ban_enabled BOOLEAN DEFAULT FALSE,
  auto_ban_threshold DECIMAL(5,4) DEFAULT 0.95,
  require_kernel_loaded BOOLEAN DEFAULT FALSE,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(publisher_id, integration_type)
);

-- =====================================================
-- WHITE-LABEL SYSTEM
-- Publisher-specific branding and theming
-- =====================================================

-- Publisher branding configuration
CREATE TABLE public.publisher_branding (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  publisher_id UUID REFERENCES public.publishers(id) ON DELETE CASCADE NOT NULL UNIQUE,
  
  -- Basic branding
  display_name TEXT, -- Override for publisher name in UI
  tagline TEXT,
  
  -- Logo assets
  logo_light_url TEXT, -- Logo for light backgrounds
  logo_dark_url TEXT, -- Logo for dark backgrounds
  logo_icon_url TEXT, -- Square icon version
  favicon_url TEXT,
  
  -- Color palette (HSL format for Tailwind compatibility)
  primary_color TEXT DEFAULT '222 47% 11%', -- HSL values
  primary_foreground TEXT DEFAULT '210 40% 98%',
  accent_color TEXT DEFAULT '217 91% 60%',
  accent_foreground TEXT DEFAULT '222 47% 11%',
  background_color TEXT DEFAULT '0 0% 100%',
  foreground_color TEXT DEFAULT '222.2 84% 4.9%',
  muted_color TEXT DEFAULT '210 40% 96.1%',
  muted_foreground TEXT DEFAULT '215.4 16.3% 46.9%',
  
  -- Dark mode overrides
  dark_primary_color TEXT DEFAULT '210 40% 98%',
  dark_primary_foreground TEXT DEFAULT '222.2 47.4% 11.2%',
  dark_background_color TEXT DEFAULT '222.2 84% 4.9%',
  dark_foreground_color TEXT DEFAULT '210 40% 98%',
  
  -- Typography
  font_heading TEXT DEFAULT 'Inter',
  font_body TEXT DEFAULT 'Inter',
  font_mono TEXT DEFAULT 'JetBrains Mono',
  
  -- Custom CSS (advanced)
  custom_css TEXT,
  
  -- Feature flags
  show_powered_by BOOLEAN DEFAULT TRUE, -- "Powered by PLLAY" badge
  custom_domain TEXT, -- Custom domain for white-label
  
  -- Metadata
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- =====================================================
-- MULTI-CURRENCY SUPPORT
-- Regional currency handling with FX
-- =====================================================

-- Supported currencies
CREATE TABLE public.currencies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT NOT NULL UNIQUE, -- ISO 4217 code (USD, EUR, GBP, JPY)
  name TEXT NOT NULL,
  symbol TEXT NOT NULL,
  decimal_places INTEGER DEFAULT 2,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Exchange rates (updated periodically)
CREATE TABLE public.exchange_rates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  from_currency TEXT NOT NULL,
  to_currency TEXT NOT NULL,
  rate DECIMAL(18,8) NOT NULL, -- Exchange rate
  spread_percent DECIMAL(5,4) DEFAULT 0.0100, -- 1% spread
  effective_from TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  effective_to TIMESTAMPTZ,
  source TEXT DEFAULT 'manual', -- 'manual', 'api', 'forex_provider'
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(from_currency, to_currency, effective_from)
);

-- Publisher currency settings
CREATE TABLE public.publisher_currency_settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  publisher_id UUID REFERENCES public.publishers(id) ON DELETE CASCADE NOT NULL,
  default_currency TEXT NOT NULL DEFAULT 'USD',
  supported_currencies TEXT[] DEFAULT ARRAY['USD'],
  auto_convert BOOLEAN DEFAULT FALSE,
  display_local_currency BOOLEAN DEFAULT TRUE,
  settlement_currency TEXT DEFAULT 'USD',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(publisher_id)
);

-- =====================================================
-- COMPREHENSIVE ANALYTICS
-- Revenue, LTV, Retention, Fraud trends
-- =====================================================

-- Revenue analytics snapshots (daily aggregation)
CREATE TABLE public.revenue_analytics (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  snapshot_date DATE NOT NULL,
  publisher_id UUID REFERENCES public.publishers(id),
  game_id UUID,
  
  -- Revenue metrics (in cents)
  gross_wagered_cents BIGINT DEFAULT 0,
  net_revenue_cents BIGINT DEFAULT 0,
  platform_fee_cents BIGINT DEFAULT 0,
  publisher_payout_cents BIGINT DEFAULT 0,
  refunds_cents BIGINT DEFAULT 0,
  chargebacks_cents BIGINT DEFAULT 0,
  
  -- Transaction counts
  total_wagers INTEGER DEFAULT 0,
  unique_players INTEGER DEFAULT 0,
  new_players INTEGER DEFAULT 0,
  returning_players INTEGER DEFAULT 0,
  
  -- Wager breakdown
  avg_wager_cents INTEGER DEFAULT 0,
  median_wager_cents INTEGER DEFAULT 0,
  max_wager_cents INTEGER DEFAULT 0,
  
  -- Currency breakdown (JSONB for multi-currency)
  revenue_by_currency JSONB DEFAULT '{}',
  
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(snapshot_date, publisher_id, game_id)
);

-- Player LTV calculations
CREATE TABLE public.player_ltv (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id UUID NOT NULL,
  publisher_id UUID REFERENCES public.publishers(id),
  
  -- Lifetime metrics
  lifetime_wagered_cents BIGINT DEFAULT 0,
  lifetime_won_cents BIGINT DEFAULT 0,
  lifetime_deposited_cents BIGINT DEFAULT 0,
  lifetime_withdrawn_cents BIGINT DEFAULT 0,
  net_gaming_revenue_cents BIGINT DEFAULT 0,
  
  -- Activity metrics
  total_matches INTEGER DEFAULT 0,
  win_rate DECIMAL(5,4) DEFAULT 0,
  avg_session_duration_minutes INTEGER DEFAULT 0,
  
  -- Engagement
  first_wager_at TIMESTAMPTZ,
  last_wager_at TIMESTAMPTZ,
  days_active INTEGER DEFAULT 0,
  
  -- Calculated LTV
  predicted_ltv_cents BIGINT DEFAULT 0,
  ltv_segment TEXT DEFAULT 'new', -- 'new', 'low', 'medium', 'high', 'whale'
  
  -- Churn prediction
  churn_risk_score DECIMAL(5,4) DEFAULT 0,
  predicted_churn_date DATE,
  
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(player_id)
);

-- Retention cohort data
CREATE TABLE public.retention_cohorts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cohort_date DATE NOT NULL, -- First activity date
  publisher_id UUID REFERENCES public.publishers(id),
  cohort_size INTEGER DEFAULT 0,
  
  -- Retention by day (percentage)
  d1_retention DECIMAL(5,4) DEFAULT 0,
  d7_retention DECIMAL(5,4) DEFAULT 0,
  d14_retention DECIMAL(5,4) DEFAULT 0,
  d30_retention DECIMAL(5,4) DEFAULT 0,
  d60_retention DECIMAL(5,4) DEFAULT 0,
  d90_retention DECIMAL(5,4) DEFAULT 0,
  
  -- Revenue by cohort day (cents)
  d1_revenue_cents BIGINT DEFAULT 0,
  d7_revenue_cents BIGINT DEFAULT 0,
  d30_revenue_cents BIGINT DEFAULT 0,
  d90_revenue_cents BIGINT DEFAULT 0,
  
  -- Engagement metrics
  avg_matches_d1 DECIMAL(8,2) DEFAULT 0,
  avg_matches_d7 DECIMAL(8,2) DEFAULT 0,
  avg_matches_d30 DECIMAL(8,2) DEFAULT 0,
  
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(cohort_date, publisher_id)
);

-- Fraud detection trends
CREATE TABLE public.fraud_analytics (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  snapshot_date DATE NOT NULL,
  publisher_id UUID REFERENCES public.publishers(id),
  
  -- Detection counts
  total_players_scanned INTEGER DEFAULT 0,
  flagged_players INTEGER DEFAULT 0,
  confirmed_fraud_cases INTEGER DEFAULT 0,
  false_positives INTEGER DEFAULT 0,
  
  -- Risk distribution
  high_risk_count INTEGER DEFAULT 0,
  medium_risk_count INTEGER DEFAULT 0,
  low_risk_count INTEGER DEFAULT 0,
  
  -- Collusion metrics
  collusion_rings_detected INTEGER DEFAULT 0,
  players_in_rings INTEGER DEFAULT 0,
  financial_exposure_cents BIGINT DEFAULT 0,
  
  -- Actions taken
  wallets_frozen INTEGER DEFAULT 0,
  payouts_blocked INTEGER DEFAULT 0,
  accounts_banned INTEGER DEFAULT 0,
  
  -- Resolution
  cases_resolved INTEGER DEFAULT 0,
  avg_resolution_time_hours DECIMAL(8,2) DEFAULT 0,
  
  -- Trends
  detection_accuracy DECIMAL(5,4) DEFAULT 0,
  
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(snapshot_date, publisher_id)
);

-- Insert default currencies
INSERT INTO public.currencies (code, name, symbol, decimal_places) VALUES
  ('USD', 'US Dollar', '$', 2),
  ('EUR', 'Euro', '€', 2),
  ('GBP', 'British Pound', '£', 2),
  ('JPY', 'Japanese Yen', '¥', 0),
  ('CAD', 'Canadian Dollar', 'CA$', 2),
  ('AUD', 'Australian Dollar', 'A$', 2),
  ('CHF', 'Swiss Franc', 'CHF', 2),
  ('KRW', 'South Korean Won', '₩', 0),
  ('MXN', 'Mexican Peso', 'MX$', 2),
  ('BRL', 'Brazilian Real', 'R$', 2);

-- Insert default exchange rates (USD base)
INSERT INTO public.exchange_rates (from_currency, to_currency, rate) VALUES
  ('USD', 'EUR', 0.92),
  ('USD', 'GBP', 0.79),
  ('USD', 'JPY', 149.50),
  ('USD', 'CAD', 1.36),
  ('USD', 'AUD', 1.53),
  ('EUR', 'USD', 1.09),
  ('GBP', 'USD', 1.27),
  ('JPY', 'USD', 0.0067);

-- Enable RLS
ALTER TABLE public.anticheat_telemetry ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.server_authoritative_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.game_servers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.anticheat_integrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_branding ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.currencies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exchange_rates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publisher_currency_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.revenue_analytics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.player_ltv ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.retention_cohorts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fraud_analytics ENABLE ROW LEVEL SECURITY;

-- RLS Policies for anti-cheat (admin/super_admin only)
CREATE POLICY "Admin access to anticheat telemetry" ON public.anticheat_telemetry
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    has_role(auth.uid(), 'admin'::app_role)
  );

CREATE POLICY "Admin access to server results" ON public.server_authoritative_results
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    has_role(auth.uid(), 'admin'::app_role)
  );

CREATE POLICY "Admin access to game servers" ON public.game_servers
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
  );

CREATE POLICY "Admin access to anticheat integrations" ON public.anticheat_integrations
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
  );

-- RLS for branding (publisher-scoped)
CREATE POLICY "Admin access to publisher branding" ON public.publisher_branding
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
  );

-- RLS for currencies (read-only for authenticated)
CREATE POLICY "Anyone can read currencies" ON public.currencies
  FOR SELECT TO authenticated USING (true);

CREATE POLICY "Super admin manages currencies" ON public.currencies
  FOR ALL USING (has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Anyone can read exchange rates" ON public.exchange_rates
  FOR SELECT TO authenticated USING (true);

CREATE POLICY "Super admin manages exchange rates" ON public.exchange_rates
  FOR ALL USING (has_role(auth.uid(), 'super_admin'::app_role));

-- RLS for publisher currency settings
CREATE POLICY "Admin access to currency settings" ON public.publisher_currency_settings
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
  );

-- RLS for analytics (read for admin+)
CREATE POLICY "Admin access to revenue analytics" ON public.revenue_analytics
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    (has_role(auth.uid(), 'admin'::app_role) AND (publisher_id IS NULL OR has_publisher_access(auth.uid(), publisher_id)))
  );

CREATE POLICY "Admin access to player ltv" ON public.player_ltv
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    (has_role(auth.uid(), 'admin'::app_role) AND (publisher_id IS NULL OR has_publisher_access(auth.uid(), publisher_id)))
  );

CREATE POLICY "Admin access to retention cohorts" ON public.retention_cohorts
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    (has_role(auth.uid(), 'admin'::app_role) AND (publisher_id IS NULL OR has_publisher_access(auth.uid(), publisher_id)))
  );

CREATE POLICY "Admin access to fraud analytics" ON public.fraud_analytics
  FOR ALL USING (
    has_role(auth.uid(), 'super_admin'::app_role) OR 
    (has_role(auth.uid(), 'admin'::app_role) AND (publisher_id IS NULL OR has_publisher_access(auth.uid(), publisher_id)))
  );

-- Create indexes for performance
CREATE INDEX idx_anticheat_telemetry_match ON public.anticheat_telemetry(match_id);
CREATE INDEX idx_anticheat_telemetry_player ON public.anticheat_telemetry(player_id);
CREATE INDEX idx_anticheat_telemetry_flagged ON public.anticheat_telemetry(flagged) WHERE flagged = TRUE;
CREATE INDEX idx_server_results_match ON public.server_authoritative_results(match_id);
CREATE INDEX idx_server_results_status ON public.server_authoritative_results(processing_status);
CREATE INDEX idx_game_servers_publisher ON public.game_servers(publisher_id);
CREATE INDEX idx_revenue_analytics_date ON public.revenue_analytics(snapshot_date);
CREATE INDEX idx_player_ltv_segment ON public.player_ltv(ltv_segment);
CREATE INDEX idx_retention_cohorts_date ON public.retention_cohorts(cohort_date);
CREATE INDEX idx_fraud_analytics_date ON public.fraud_analytics(snapshot_date);

-- Add triggers for updated_at
CREATE TRIGGER update_game_servers_updated_at BEFORE UPDATE ON public.game_servers
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_anticheat_integrations_updated_at BEFORE UPDATE ON public.anticheat_integrations
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_publisher_branding_updated_at BEFORE UPDATE ON public.publisher_branding
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_publisher_currency_updated_at BEFORE UPDATE ON public.publisher_currency_settings
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_player_ltv_updated_at BEFORE UPDATE ON public.player_ltv
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_retention_cohorts_updated_at BEFORE UPDATE ON public.retention_cohorts
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();