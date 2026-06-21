-- ============================================================================
-- SAFETY FIX: Remove fake Telegram fallback cron
-- Date: 2026-06-18
--
-- Problem:
--   The 'telegram-digest-sender' cron job runs every 5 minutes but executes
--   'SELECT 1;' — a pure placeholder. This gives false confidence that Telegram
--   notifications have a fallback path when pg_net is unavailable.
--
--   In reality, Telegram delivery depends entirely on the pg_net extension:
--   - If pg_net IS installed: the AFTER INSERT trigger calls the edge function
--     directly via net.http_post.
--   - If pg_net is NOT installed: NO trigger exists and this cron was the only
--     supposed fallback, but it does nothing.
--
-- Fix:
--   1. Unschedule the fake placeholder cron.
--   2. Add clear documentation that Telegram is pg_net-dependent.
--   3. No schema changes; no existing data affected.
-- ============================================================================

BEGIN;

-- 1. Remove the fake placeholder cron
SELECT cron.unschedule('telegram-digest-sender');

-- 2. Update the trigger function with clearer documentation
CREATE OR REPLACE FUNCTION public.trg_send_telegram_notification()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_telegram_enabled BOOLEAN;
BEGIN
  -- Respect quiet hours and user preferences
  SELECT public.should_notify_telegram(NEW.user_id, NEW.type) INTO v_telegram_enabled;

  IF v_telegram_enabled THEN
    -- REQUIREMENT: pg_net extension must be installed.
    -- If pg_net is unavailable, Telegram notifications will NOT be delivered.
    -- To enable Telegram, install pg_net: https://supabase.com/docs/guides/database/extensions/pgnet
    PERFORM
      net.http_post(
        url := current_setting('app.edge_function_base_url', true) || '/functions/v1/send-telegram-notification',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'Authorization', 'Bearer ' || current_setting('app.anon_key', true)
        ),
        body := jsonb_build_object(
          'user_id', NEW.user_id,
          'title', NEW.title,
          'body', NEW.body,
          'link', NEW.link
        )
      );
  END IF;

  RETURN NEW;
END;
$$;

COMMIT;
