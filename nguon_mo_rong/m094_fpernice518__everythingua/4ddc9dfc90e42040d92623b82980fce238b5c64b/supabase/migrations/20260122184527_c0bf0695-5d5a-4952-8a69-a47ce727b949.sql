-- Schedule daily sobriety check at midnight UTC
SELECT cron.schedule(
  'daily-sobriety-check',
  '0 0 * * *',
  $$
  SELECT net.http_post(
    url:='https://szputyngpjdoswfhqnik.supabase.co/functions/v1/check-sobriety',
    headers:='{"Content-Type": "application/json", "Authorization": "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN6cHV0eW5ncGpkb3N3ZmhxbmlrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU4NDUyNDIsImV4cCI6MjA4MTQyMTI0Mn0.dMmNuxx2hha_B7FfN9qsahTVRONqsKgBwRtDIBAGNV8"}'::jsonb,
    body:='{}'::jsonb
  ) AS request_id;
  $$
);