-- Enable pg_cron and pg_net extensions for scheduled jobs
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;

-- Grant usage on cron schema
GRANT USAGE ON SCHEMA cron TO postgres;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA cron TO postgres;

-- Schedule daily onboarding progress check at 9:00 AM UTC
SELECT cron.schedule(
  'daily-onboarding-progress-check',
  '0 9 * * *',
  $$
  SELECT
    net.http_post(
      url := 'https://cfzzbvemvedkuoytnboq.supabase.co/functions/v1/onboarding-progress-check',
      headers := '{"Content-Type": "application/json", "Authorization": "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNmenpidmVtdmVka3VveXRuYm9xIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQyOTQ0MzYsImV4cCI6MjA3OTg3MDQzNn0.jUefmlm5m0KBVEL8muvxWW19JEfaTIjsm9IlRv-njmg"}'::jsonb,
      body := concat('{"timestamp": "', now(), '"}')::jsonb
    ) AS request_id;
  $$
);