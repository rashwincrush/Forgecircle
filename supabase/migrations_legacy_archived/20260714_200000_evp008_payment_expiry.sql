-- EVP-008: Payment Expiry — Auto-cancel stale pending payments
-- Branch: fix/events-payments-lifecycle
-- Scope: Adds expire_stale_event_payments() RPC + pg_cron schedule
--
-- NOTE: This migration file is created but NOT pushed to Supabase.
-- It must be applied via the MCP apply_migration tool after Ashwin approves.
-- After push, archive to migrations_legacy_archived/ and log to applied_migrations_log.sql.
--
-- Rules:
--   - Only cancels payments in 'pending_payment' or 'payment_submitted' status
--   - Only cancels payments older than 7 days since created_at
--   - Sets status to 'cancelled' with verification_notes explaining auto-expiry
--   - Audits to activity_events
--   - Safe to re-run (idempotent)

BEGIN;

-- ============================================
-- expire_stale_event_payments
-- Auto-cancels payment records that have been pending/submitted for > 7 days.
-- SECURITY DEFINER — callable by service_role or pg_cron only.
-- ============================================
CREATE OR REPLACE FUNCTION public.expire_stale_event_payments(
  p_max_age_days integer DEFAULT 7
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_expired_count integer := 0;
  v_record RECORD;
BEGIN
  FOR v_record IN
    SELECT id, event_id, user_id, status, created_at
    FROM public.event_payment_records
    WHERE status IN ('pending_payment', 'payment_submitted')
      AND created_at < now() - (p_max_age_days || ' days')::interval
  LOOP
    UPDATE public.event_payment_records
    SET status = 'cancelled',
        verification_notes = 'Auto-expired: payment pending for > ' || p_max_age_days || ' days',
        updated_at = now()
    WHERE id = v_record.id;

    INSERT INTO public.activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, old_values, new_values, source, metadata
    ) VALUES (
      NULL, 'system', 'permission',
      'event_payment_auto_expired', 'Event payment auto-expired (stale)',
      'rsvp', v_record.id,
      jsonb_build_object('status', v_record.status),
      jsonb_build_object('status', 'cancelled'),
      'cron',
      jsonb_build_object('payment_id', v_record.id, 'event_id', v_record.event_id,
                         'user_id', v_record.user_id, 'age_days', p_max_age_days)
    );

    v_expired_count := v_expired_count + 1;
  END LOOP;

  RETURN v_expired_count;
END;
$$;

GRANT EXECUTE ON FUNCTION public.expire_stale_event_payments(integer) TO service_role;
REVOKE EXECUTE ON FUNCTION public.expire_stale_event_payments(integer) FROM anon, authenticated, PUBLIC;

COMMENT ON FUNCTION public.expire_stale_event_payments(integer) IS
'Auto-cancels event payment records pending for more than N days. Service-role only. Called by pg_cron.';

-- ============================================
-- pg_cron schedule (weekly cleanup)
-- Requires pg_cron extension. If not enabled, this will silently fail.
-- ============================================
DO $$
BEGIN
  -- Try to schedule; ignore error if pg_cron is not available
  BEGIN
    PERFORM cron.schedule(
      'expire-stale-event-payments',
      '0 3 * * 0',  -- Every Sunday at 3 AM
      $$SELECT public.expire_stale_event_payments(7);$$
    );
  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'pg_cron not available, skipping schedule. Run manually.';
  END;
END $$;

COMMIT;
