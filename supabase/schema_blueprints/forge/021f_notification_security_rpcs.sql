-- 021f_notification_security_rpcs.sql
-- Canonical notification/security RPCs for the forge schema.

SET search_path = forge, public;

-- ------------------------------------------------------------------------------
-- should_send_via_channel_v2
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.should_send_via_channel_v2(
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text,
  p_severity text DEFAULT 'P2_medium'
)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_pref record;
  v_now time;
BEGIN
  IF p_severity IN ('P0_critical', 'P1_high') THEN
    RETURN true;
  END IF;

  IF p_severity = 'P4_bulk' AND p_channel = 'email' THEN
    RETURN false;
  END IF;

  SELECT * INTO v_pref
  FROM forge.notification_preferences
  WHERE user_id = p_recipient_id
    AND channel = p_channel::forge.notification_channel_enum
    AND notification_type = p_notification_type
  LIMIT 1;

  IF FOUND AND v_pref.is_enabled = false THEN
    RETURN false;
  END IF;

  -- Quiet hours check (default IST if preference not set)
  v_now := (now() AT TIME ZONE 'Asia/Kolkata')::time;
  IF v_pref.quiet_hours_start IS NOT NULL AND v_pref.quiet_hours_end IS NOT NULL THEN
    IF v_pref.quiet_hours_start < v_pref.quiet_hours_end THEN
      IF v_now >= v_pref.quiet_hours_start AND v_now < v_pref.quiet_hours_end THEN
        RETURN false;
      END IF;
    ELSE
      IF v_now >= v_pref.quiet_hours_start OR v_now < v_pref.quiet_hours_end THEN
        RETURN false;
      END IF;
    END IF;
  END IF;

  RETURN true;
END;
$$;

REVOKE ALL ON FUNCTION forge.should_send_via_channel_v2(uuid, text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.should_send_via_channel_v2(uuid, text, text, text) TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- check_notification_rate_limit_v2
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.check_notification_rate_limit_v2(
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text,
  p_severity text DEFAULT 'P2_medium',
  p_max_per_hour integer DEFAULT 10,
  p_max_per_day integer DEFAULT 50
)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_hourly_count integer;
  v_daily_count integer;
BEGIN
  IF p_severity IN ('P0_critical', 'P1_high') THEN
    RETURN true;
  END IF;

  SELECT COUNT(*) INTO v_hourly_count
  FROM forge.notification_delivery_log ndl
  JOIN forge.notifications n ON n.id = ndl.notification_id
  WHERE n.user_id = p_recipient_id
    AND n.notification_type = p_notification_type
    AND ndl.channel = p_channel::forge.notification_channel_enum
    AND ndl.created_at >= now() - interval '1 hour';

  IF v_hourly_count >= p_max_per_hour THEN
    RETURN false;
  END IF;

  SELECT COUNT(*) INTO v_daily_count
  FROM forge.notification_delivery_log ndl
  JOIN forge.notifications n ON n.id = ndl.notification_id
  WHERE n.user_id = p_recipient_id
    AND n.notification_type = p_notification_type
    AND ndl.channel = p_channel::forge.notification_channel_enum
    AND ndl.created_at >= now() - interval '1 day';

  RETURN v_daily_count < p_max_per_day;
END;
$$;

REVOKE ALL ON FUNCTION forge.check_notification_rate_limit_v2(uuid, text, text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.check_notification_rate_limit_v2(uuid, text, text, text, integer, integer) TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- check_notification_rate_limit (v1, integer remaining count)
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.check_notification_rate_limit(
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text,
  p_max_per_hour integer DEFAULT 10
)
RETURNS integer
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_count integer;
BEGIN
  SELECT COUNT(*) INTO v_count
  FROM forge.notification_delivery_log ndl
  JOIN forge.notifications n ON n.id = ndl.notification_id
  WHERE n.user_id = p_recipient_id
    AND n.notification_type = p_notification_type
    AND ndl.channel = p_channel::forge.notification_channel_enum
    AND ndl.created_at >= now() - interval '1 hour';

  RETURN GREATEST(0, p_max_per_hour - v_count);
END;
$$;

REVOKE ALL ON FUNCTION forge.check_notification_rate_limit(uuid, text, text, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.check_notification_rate_limit(uuid, text, text, integer) TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- log_notification_delivery
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.log_notification_delivery(
  p_notification_id uuid,
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text,
  p_status text,
  p_idempotency_key text DEFAULT NULL,
  p_error_message text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_status forge.notification_status_enum;
BEGIN
  v_status := CASE p_status
    WHEN 'mock_sent' THEN 'sent'::forge.notification_status_enum
    WHEN 'sent' THEN 'sent'::forge.notification_status_enum
    WHEN 'delivered' THEN 'delivered'::forge.notification_status_enum
    WHEN 'failed' THEN 'failed'::forge.notification_status_enum
    WHEN 'read' THEN 'read'::forge.notification_status_enum
    ELSE 'sent'::forge.notification_status_enum
  END;

  INSERT INTO forge.notification_delivery_log (
    notification_id, channel, provider, status, provider_response, error_message,
    sent_at, delivered_at, failed_at
  ) VALUES (
    p_notification_id,
    p_channel::forge.notification_channel_enum,
    'whatsapp',
    v_status,
    jsonb_build_object(
      'recipient_id', p_recipient_id,
      'notification_type', p_notification_type,
      'idempotency_key', p_idempotency_key,
      'original_status', p_status
    ),
    p_error_message,
    CASE WHEN v_status IN ('sent','delivered','read') THEN now() ELSE NULL END,
    CASE WHEN v_status IN ('delivered','read') THEN now() ELSE NULL END,
    CASE WHEN v_status = 'failed' THEN now() ELSE NULL END
  );
END;
$$;

REVOKE ALL ON FUNCTION forge.log_notification_delivery(uuid, uuid, text, text, text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.log_notification_delivery(uuid, uuid, text, text, text, text, text) TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- detect_security_anomalies (stub; returns empty set)
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.detect_security_anomalies()
RETURNS TABLE(user_id uuid, score numeric, anomaly_type text, details jsonb)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT NULL::uuid, 0::numeric, NULL::text, NULL::jsonb WHERE false;
$$;

REVOKE ALL ON FUNCTION forge.detect_security_anomalies() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.detect_security_anomalies() TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- toggle_maintenance_mode (stub no-op)
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.toggle_maintenance_mode(
  p_enabled boolean,
  p_message text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  -- Placeholder: real implementation would flip a global maintenance flag.
  NULL;
END;
$$;

REVOKE ALL ON FUNCTION forge.toggle_maintenance_mode(boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.toggle_maintenance_mode(boolean, text) TO authenticated, service_role;
