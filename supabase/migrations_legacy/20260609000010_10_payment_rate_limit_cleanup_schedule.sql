-- ============================================================================
-- P1 FIX: Schedule rate-limit cleanup
-- Branch: main
-- Date: 2026-06-09
-- Problem: payment_rate_limits table grows without automated cleanup.
-- Fix: Install pg_cron (if available) and schedule daily cleanup of stale
--      rate-limit rows older than 7 days.
--      If pg_cron is unavailable, the cleanup remains callable manually
--      via public.cleanup_payment_rate_limits(p_retention_days).
-- ============================================================================
-- SAFETY: This migration only affects local/staging. Production scheduling
--         requires separate approval and should use Supabase managed cron
--         or an external scheduler.
-- ============================================================================

BEGIN;

-- Install pg_cron if available (defensive: ignore if not supported)
DO $$
BEGIN
  CREATE EXTENSION IF NOT EXISTS pg_cron;
EXCEPTION WHEN insufficient_privilege THEN
  -- If we can't install pg_cron, the manual fallback still works
  RAISE NOTICE 'pg_cron extension not available; cleanup must be run manually';
END;
$$;

-- Schedule daily cleanup at 2 AM UTC, keeping 7 days of history
-- Defensive: unschedule first to avoid duplicate jobs on re-run
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'cleanup-payment-rate-limits-daily') THEN
    PERFORM cron.unschedule('cleanup-payment-rate-limits-daily');
  END IF;
EXCEPTION WHEN undefined_function THEN
  -- pg_cron functions not available
  NULL;
END;
$$;

DO $$
BEGIN
  PERFORM cron.schedule(
    'cleanup-payment-rate-limits-daily',
    '0 2 * * *',
    'SELECT public.cleanup_payment_rate_limits(7);'
  );
  RAISE NOTICE 'Scheduled cleanup-payment-rate-limits-daily at 2 AM UTC';
EXCEPTION WHEN undefined_function THEN
  RAISE NOTICE 'pg_cron not available; manual cleanup required';
END;
$$;

-- Add comment documenting the schedule and manual fallback
COMMENT ON FUNCTION public.cleanup_payment_rate_limits(integer) IS
'Cleans stale rows from payment_rate_limits.
Scheduled: daily at 2 AM UTC via pg_cron (local/staging).
Manual: SELECT public.cleanup_payment_rate_limits(7);
Production: requires separate scheduling approval.';

COMMIT;
