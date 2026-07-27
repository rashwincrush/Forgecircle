-- Migration: unschedule_dead_and_redundant_cron_jobs
-- Date: 2026-07-27
-- Purpose: After the SSOT schema cutover, several cron jobs still reference
--   functions that were dropped because they depended on missing public objects,
--   or are redundant legacy wrappers. Unschedule them so cron stops failing.
-- Affected jobs:
--   - auto-create-incidents-from-anomalies -> public.auto_create_incidents_from_anomalies() (dead)
--   - enforce-data-retention-daily -> public.enforce_data_retention() (dead)
--   - process-notification-digests-legacy (redundant duplicate of process-notification-digests)

DO $$
BEGIN
  -- These are safe to remove: they reference functions that no longer exist.
  PERFORM cron.unschedule(49);  -- auto-create-incidents-from-anomalies
  PERFORM cron.unschedule(51);  -- enforce-data-retention-daily

  -- Redundant legacy wrapper; the canonical job runs every 5 minutes.
  PERFORM cron.unschedule(29);  -- process-notification-digests-legacy
END $$;
