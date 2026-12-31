-- Schedule push notification cron job to run every minute
-- It checks notification_settings for users whose reminder_times match the current time
SELECT cron.schedule(
  'send-push-notifications',
  '* * * * *',
  $$
  SELECT net.http_post(
    url:='https://szputyngpjdoswfhqnik.supabase.co/functions/v1/send-push-notification',
    headers:='{"Content-Type": "application/json", "Authorization": "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN6cHV0eW5ncGpkb3N3ZmhxbmlrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU4NDUyNDIsImV4cCI6MjA4MTQyMTI0Mn0.dMmNuxx2hha_B7FfN9qsahTVRONqsKgBwRtDIBAGNV8"}'::jsonb,
    body:='{}'::jsonb
  ) as request_id;
  $$
);