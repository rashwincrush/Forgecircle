-- 020_email_trigger_helpers.sql
-- Compatibility trigger helpers and platform admin check for email/audit tables.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.update_timestamp()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION forge.trigger_send_email()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  -- Edge Functions poll email_queue; the trigger simply passes the row through.
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION forge.auto_suppress_hard_bounce()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF NEW.bounced_at IS NOT NULL THEN
    INSERT INTO forge.email_suppression (email, user_id, reason, source, details)
    VALUES (
      NEW.recipient_email,
      NEW.recipient_user_id,
      'hard_bounce',
      'webhook',
      jsonb_build_object(
        'bounce_code', NEW.bounce_code,
        'bounce_reason', NEW.bounce_reason,
        'provider_message_id', NEW.provider_message_id
      )
    )
    ON CONFLICT (email) DO UPDATE SET
      reason = 'hard_bounce',
      details = jsonb_build_object(
        'bounce_code', NEW.bounce_code,
        'bounce_reason', NEW.bounce_reason,
        'provider_message_id', NEW.provider_message_id,
        'updated_at', now()
      ),
      updated_at = now();
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION forge.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
SET row_security = off
AS $$
  SELECT forge.has_platform_permission('platform.tenants.manage');
$$;

REVOKE ALL ON FUNCTION forge.update_timestamp() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION forge.trigger_send_email() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION forge.auto_suppress_hard_bounce() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION forge.is_platform_admin(uuid) FROM PUBLIC, anon;
