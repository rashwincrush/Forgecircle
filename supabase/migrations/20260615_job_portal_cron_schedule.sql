/**
 * @fileoverview Job Portal pg_cron scheduling
 * Enables pg_cron (if not already enabled) and schedules weekly data retention cleanup.
 * Date: 2026-06-15
 * Deploy: supabase-mcp-server apply_migration (project_id: sjksibkuxvduuuvakwqx)
 */

-- Enable pg_cron extension (idempotent)
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA extensions;

-- Unschedule existing job if any (idempotent)
SELECT cron.unschedule('purge-expired-job-data');

-- Schedule weekly cleanup: every Sunday at 00:00 UTC
SELECT cron.schedule(
  'purge-expired-job-data',
  '0 0 * * 0',
  'SELECT public.purge_expired_job_data()'
);

-- Verify schedule was created
SELECT * FROM cron.job WHERE jobname = 'purge-expired-job-data';
