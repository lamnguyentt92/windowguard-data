-- ==========================================
-- Batatometro.gg — Migration 007: Discord cron jobs
-- ==========================================

-- Prerequisites
CREATE EXTENSION IF NOT EXISTS pg_net;
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Remove old jobs if they already exist
SELECT cron.unschedule('discord-daily-summary') WHERE EXISTS (
  SELECT 1 FROM cron.job WHERE jobname = 'discord-daily-summary'
);

SELECT cron.unschedule('discord-weekly-ranking') WHERE EXISTS (
  SELECT 1 FROM cron.job WHERE jobname = 'discord-weekly-ranking'
);

SELECT cron.unschedule('discord-weekly-resenha') WHERE EXISTS (
  SELECT 1 FROM cron.job WHERE jobname = 'discord-weekly-resenha'
);

SELECT cron.unschedule('discord-alert-events') WHERE EXISTS (
  SELECT 1 FROM cron.job WHERE jobname = 'discord-alert-events'
);

-- Daily summary at 22:00 UTC
SELECT cron.schedule(
  'discord-daily-summary',
  '0 22 * * *',
  $$
  SELECT net.http_post(
    url := 'https://drftumftwykgqwnzokxg.functions.supabase.co/discord-notifier',
    headers := '{"Content-Type": "application/json", "Authorization": "Bearer <SERVICE_ROLE_OR_FUNCTION_TOKEN>"}'::jsonb,
    body := '{"type":"daily_summary"}'::jsonb
  )
  $$
);

-- Weekly ranking every Monday at 10:00 UTC
SELECT cron.schedule(
  'discord-weekly-ranking',
  '0 10 * * 1',
  $$
  SELECT net.http_post(
    url := 'https://drftumftwykgqwnzokxg.functions.supabase.co/discord-notifier',
    headers := '{"Content-Type": "application/json", "Authorization": "Bearer <SERVICE_ROLE_OR_FUNCTION_TOKEN>"}'::jsonb,
    body := '{"type":"weekly_ranking"}'::jsonb
  )
  $$
);

-- Weekly resenha every Monday at 10:05 UTC
SELECT cron.schedule(
  'discord-weekly-resenha',
  '5 10 * * 1',
  $$
  SELECT net.http_post(
    url := 'https://drftumftwykgqwnzokxg.functions.supabase.co/discord-notifier',
    headers := '{"Content-Type": "application/json", "Authorization": "Bearer <SERVICE_ROLE_OR_FUNCTION_TOKEN>"}'::jsonb,
    body := '{"type":"weekly_resenha"}'::jsonb
  )
  $$
);

-- Conditional alert batch every 30 minutes
SELECT cron.schedule(
  'discord-alert-events',
  '*/30 * * * *',
  $$
  SELECT net.http_post(
    url := 'https://drftumftwykgqwnzokxg.functions.supabase.co/discord-notifier',
    headers := '{"Content-Type": "application/json", "Authorization": "Bearer <SERVICE_ROLE_OR_FUNCTION_TOKEN>"}'::jsonb,
    body := '{"type":"alert_events","lookbackMinutes":30}'::jsonb
  )
  $$
);

-- Inspect jobs
SELECT jobname, schedule, command FROM cron.job WHERE jobname LIKE 'discord-%';
