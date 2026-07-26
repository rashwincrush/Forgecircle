-- 021d_send_event_reminders.sql
-- Forge-compatible event reminder RPC using forge.events, forge.event_rsvps,
-- and forge.notifications canonical schema.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.send_event_reminders()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_event record;
  v_rsvp record;
BEGIN
  PERFORM forge.require_feature_flag('events_enabled');
  PERFORM forge.require_feature_flag('event_rsvps_enabled');
  PERFORM forge.require_feature_flag('notifications_enabled');

  -- 24 hour reminders
  FOR v_event IN
    SELECT e.id, e.tenant_id, e.title, e.start_date AS event_date
    FROM forge.events e
    WHERE e.start_date > now()
      AND e.start_date <= now() + interval '25 hours'
      AND e.start_date > now() + interval '23 hours'
      AND e.is_published = true
      AND NOT EXISTS (
        SELECT 1 FROM forge.notifications n
        WHERE n.payload->>'entity_id' = e.id::text
          AND n.payload->>'reminder_type' = '24h'
      )
  LOOP
    FOR v_rsvp IN
      SELECT r.user_id
      FROM forge.event_rsvps r
      WHERE r.event_id = v_event.id
        AND r.attendance_status NOT IN ('not_going','declined','cancelled')
    LOOP
      INSERT INTO forge.notifications (
        tenant_id, user_id, channel, notification_type, title, body, payload, status
      ) VALUES (
        v_event.tenant_id,
        v_rsvp.user_id,
        'in_app'::forge.notification_channel_enum,
        'event_reminder',
        'Event Reminder: ' || v_event.title,
        'Your event is starting in 24 hours. Don''t forget to attend!',
        jsonb_build_object('entity_id', v_event.id::text, 'entity_type', 'event', 'reminder_type', '24h'),
        'pending'::forge.notification_status_enum
      );
    END LOOP;
  END LOOP;

  -- 1 hour reminders
  FOR v_event IN
    SELECT e.id, e.tenant_id, e.title, e.start_date AS event_date
    FROM forge.events e
    WHERE e.start_date > now()
      AND e.start_date <= now() + interval '2 hours'
      AND e.start_date > now() + interval '30 minutes'
      AND e.is_published = true
      AND NOT EXISTS (
        SELECT 1 FROM forge.notifications n
        WHERE n.payload->>'entity_id' = e.id::text
          AND n.payload->>'reminder_type' = '1h'
      )
  LOOP
    FOR v_rsvp IN
      SELECT r.user_id
      FROM forge.event_rsvps r
      WHERE r.event_id = v_event.id
        AND r.attendance_status NOT IN ('not_going','declined','cancelled')
    LOOP
      INSERT INTO forge.notifications (
        tenant_id, user_id, channel, notification_type, title, body, payload, status
      ) VALUES (
        v_event.tenant_id,
        v_rsvp.user_id,
        'in_app'::forge.notification_channel_enum,
        'event_reminder',
        'Event Starting Soon: ' || v_event.title,
        'Your event is starting in about 1 hour. Get ready!',
        jsonb_build_object('entity_id', v_event.id::text, 'entity_type', 'event', 'reminder_type', '1h'),
        'pending'::forge.notification_status_enum
      );
    END LOOP;
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION forge.send_event_reminders() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.send_event_reminders() TO authenticated, service_role;
