-- ============================================================================
-- ROLLBACK: Unschedule rate-limit cleanup
-- ============================================================================

BEGIN;

DO $$
BEGIN
  PERFORM cron.unschedule('cleanup-payment-rate-limits-daily');
  RAISE NOTICE 'Unscheduled cleanup-payment-rate-limits-daily';
EXCEPTION WHEN undefined_function THEN
  RAISE NOTICE 'pg_cron not available; nothing to unschedule';
END;
$$;

COMMENT ON FUNCTION public.cleanup_payment_rate_limits(integer) IS NULL;

COMMIT;
