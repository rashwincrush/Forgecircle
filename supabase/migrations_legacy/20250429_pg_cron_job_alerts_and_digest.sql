-- Enable pg_cron extension
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Enable pg_net extension for HTTP requests (required for calling Edge Functions)
CREATE EXTENSION IF NOT EXISTS pg_net;

-- SECURITY NOTE: Store CRON_SECRET in Supabase Edge Function secrets.
-- The service_role key has been removed from this migration.
-- Edge functions now verify x-cron-secret header or x-supabase-cron header.
-- Set CRON_SECRET in your Supabase project settings before running.

-- Schedule job alerts processing every hour (0 * * * *)
-- Calls the process-job-alerts-ai Edge Function to score and notify on job matches
SELECT cron.schedule(
  'process-job-alerts-hourly',
  '0 * * * *',
  $$
    SELECT net.http_post(
      url := 'https://your-project.supabase.co/functions/v1/process-job-alerts-ai',
      headers := jsonb_build_object(
        'Authorization', 'Bearer SERVICE_ROLE_KEY_PLACEHOLDER',
        'Content-Type', 'application/json',
        'x-cron-secret', 'CRON_SECRET_PLACEHOLDER'
      ),
      body := '{}'::jsonb
    );
  $$
);

-- Schedule weekly digest every Sunday at 9 AM IST (3:30 AM UTC = 30 3 * * 0)
-- IST is UTC+5:30, so 9:00 AM IST = 3:30 AM UTC
-- Calls the send-weekly-digest Edge Function to send personalized job digests
SELECT cron.schedule(
  'send-weekly-digest-sunday',
  '30 3 * * 0',
  $$
    SELECT net.http_post(
      url := 'https://your-project.supabase.co/functions/v1/send-weekly-digest',
      headers := jsonb_build_object(
        'Authorization', 'Bearer SERVICE_ROLE_KEY_PLACEHOLDER',
        'Content-Type', 'application/json',
        'x-cron-secret', 'CRON_SECRET_PLACEHOLDER'
      ),
      body := '{}'::jsonb
    );
  $$
);

-- Add comments for documentation
-- COMMENT ON TABLE cron.job IS 'pg_cron scheduled jobs for job alerts and weekly digests';
-- NOTE: cron.job is owned by the pg_cron extension; skipping comment to avoid ownership error.

-- Verify jobs were created
-- NOTE: cron.job schema differs between Supabase versions; verify only by jobname.
SELECT jobname FROM cron.job WHERE jobname IN ('process-job-alerts-hourly', 'send-weekly-digest-sunday');
