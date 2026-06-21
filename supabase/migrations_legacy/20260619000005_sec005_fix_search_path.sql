-- ============================================================================
-- SECURITY FIX: SEC-005 — Set search_path on SECURITY DEFINER functions
-- Date: 2026-06-19
-- Risk: MEDIUM — Functions without a fixed search_path can be affected by
--       session search_path manipulation.
-- ============================================================================

BEGIN;

-- Trigger function that prevents audit-log mutation
ALTER FUNCTION public.prevent_activity_logs_mutation()
  SET search_path = public, pg_temp;

-- RPC that updates job application status
ALTER FUNCTION public.update_application_status(uuid, text, text, text, timestamp with time zone, text)
  SET search_path = public, pg_temp;

COMMIT;
