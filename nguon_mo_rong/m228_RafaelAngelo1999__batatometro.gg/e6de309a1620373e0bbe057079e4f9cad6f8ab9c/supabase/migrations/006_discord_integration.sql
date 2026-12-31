-- ==========================================
-- Batatometro.gg — Migration 006: Discord integration
-- ==========================================

-- Config flags for webhook delivery and command behavior
CREATE TABLE IF NOT EXISTS discord_notification_settings (
  id INTEGER PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  enabled BOOLEAN NOT NULL DEFAULT true,
  daily_summary_enabled BOOLEAN NOT NULL DEFAULT true,
  weekly_ranking_enabled BOOLEAN NOT NULL DEFAULT true,
  weekly_resenha_enabled BOOLEAN NOT NULL DEFAULT true,
  tilt_alert_enabled BOOLEAN NOT NULL DEFAULT true,
  rating_drop_alert_enabled BOOLEAN NOT NULL DEFAULT true,
  achievement_alert_enabled BOOLEAN NOT NULL DEFAULT true,
  ai_roast_enabled BOOLEAN NOT NULL DEFAULT false,
  commands_enabled BOOLEAN NOT NULL DEFAULT true,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO discord_notification_settings (id)
VALUES (1)
ON CONFLICT (id) DO NOTHING;

-- Delivery/audit log for Discord posts
CREATE TABLE IF NOT EXISTS discord_delivery_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  message_type TEXT NOT NULL,
  status TEXT NOT NULL,
  destination TEXT,
  response_status INTEGER,
  response_body TEXT,
  payload JSONB,
  error_message TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_discord_delivery_created
  ON discord_delivery_logs(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_discord_delivery_type
  ON discord_delivery_logs(message_type);
