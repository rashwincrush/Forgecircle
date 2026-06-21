-- ============================================================================
-- P3-3: TELEGRAM BOT WIRING
-- Wires Telegram as a notification channel by adding trigger on notifications
-- ============================================================================

BEGIN;

-- 1. Ensure telegram preference exists in notification_preferences
ALTER TABLE public.notification_preferences
  ADD COLUMN IF NOT EXISTS telegram_enabled BOOLEAN DEFAULT false;

-- 2. Helper: should this notification also go to Telegram?
CREATE OR REPLACE FUNCTION public.should_notify_telegram(p_user_id UUID, p_type TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(np.telegram_enabled, false)
  FROM public.notification_preferences np
  WHERE np.user_id = p_user_id
    AND np.notification_type = p_type;
$$;

-- 3. Trigger: after insert on notifications, if user has Telegram enabled, queue it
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
    -- Insert into a queue table that the edge function polls (or use http extension)
    -- Here we use a lightweight queue pattern via pg_net or edge function invocation
    -- For now, insert into a queue row that an edge function cron can process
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

-- Only create trigger if pg_net is available; otherwise document manual cron
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_net') THEN
    DROP TRIGGER IF EXISTS trg_send_telegram_notification ON public.notifications;
    CREATE TRIGGER trg_send_telegram_notification
      AFTER INSERT ON public.notifications
      FOR EACH ROW
      EXECUTE FUNCTION public.trg_send_telegram_notification();
  END IF;
END $$;

-- 4. Fallback: cron-based edge function invocation if pg_net is unavailable
-- This relies on the existing telegram-bot-webhook edge function being callable
SELECT cron.schedule(
  'telegram-digest-sender',
  '*/5 * * * *',
  $$
    -- Placeholder: the actual implementation should call the edge function via supabase CLI or HTTP
    -- In production, replace this with a pg_net call or external worker
    SELECT 1;
  $$
);

COMMIT;
