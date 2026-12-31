-- ==========================================
-- Batatômetro.gg — Configuração pg_cron (sync automático 2x ao dia)
-- Cole este SQL no SQL Editor do Supabase e clique em Run
-- ==========================================

-- Habilitar extensão pg_net (necessária para HTTP calls)
CREATE EXTENSION IF NOT EXISTS pg_net;

-- Habilitar extensão pg_cron (schedules automáticos)
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- ==========================================
-- Remover jobs antigos (caso já existam)
-- ==========================================
SELECT cron.unschedule('sync-morning') WHERE EXISTS (
  SELECT 1 FROM cron.job WHERE jobname = 'sync-morning'
);
SELECT cron.unschedule('sync-evening') WHERE EXISTS (
  SELECT 1 FROM cron.job WHERE jobname = 'sync-evening'
);

-- ==========================================
-- Sync às 08:00 BRT (11:00 UTC)
-- ==========================================
SELECT cron.schedule(
  'sync-morning',
  '0 11 * * *',
  $$
  SELECT net.http_post(
    url := 'https://drftumftwykgqwnzokxg.functions.supabase.co/daily-sync',
    headers := '{"Content-Type": "application/json", "Authorization": "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRyZnR1bWZ0d3lrZ3F3bnpva3hnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQyODY1OTMsImV4cCI6MjA4OTg2MjU5M30.yN0tezPsI6j3B-cZEz_51tWMQboBxzEb9QrlI8Vxx88"}'::jsonb,
    body := '{}'::jsonb
  )
  $$
);

-- ==========================================
-- Sync às 21:00 BRT (00:00 UTC dia seguinte)
-- ==========================================
SELECT cron.schedule(
  'sync-evening',
  '0 0 * * *',
  $$
  SELECT net.http_post(
    url := 'https://drftumftwykgqwnzokxg.functions.supabase.co/daily-sync',
    headers := '{"Content-Type": "application/json", "Authorization": "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRyZnR1bWZ0d3lrZ3F3bnpva3hnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQyODY1OTMsImV4cCI6MjA4OTg2MjU5M30.yN0tezPsI6j3B-cZEz_51tWMQboBxzEb9QrlI8Vxx88"}'::jsonb,
    body := '{}'::jsonb
  )
  $$
);

-- Verificar se os jobs foram criados
SELECT jobname, schedule, command FROM cron.job;
