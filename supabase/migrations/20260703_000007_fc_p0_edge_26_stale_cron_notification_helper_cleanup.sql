-- ============================================================================
-- FC-P0-EDGE-2.6: Stale Cron + Broken Notification Helper Cleanup
-- Description: Unschedules the stale process-job-alerts-ai cron job and drops
--              the broken/unused create_group_notification(jsonb) overload.
-- Date: 2026-07-03
-- Scope: Non-production ForgeCircle project (sjksibkuxvduuuvakwqx) only
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Unschedule stale process-job-alerts-ai cron job
--    The referenced Edge Function does not exist in the repo or on the project.
-- ---------------------------------------------------------------------------
SELECT cron.unschedule('process-job-alerts-ai');

-- ---------------------------------------------------------------------------
-- 2. Drop broken create_group_notification(jsonb) overload
--    It references notifications.reference_id which does not exist.
--    No pg_depend references and no callers found.
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.create_group_notification(uuid, text, text, text, uuid, jsonb);

COMMIT;
