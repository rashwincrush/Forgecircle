-- CIRCLE-250: P1 — RPC/edge-function authorization hardening

BEGIN;

-- 1. Helper: allow only admin-like users or service-role JWTs.
CREATE OR REPLACE FUNCTION public.require_admin_or_service_role()
RETURNS void
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_jwt_role text := COALESCE(current_setting('request.jwt.claims', true)::jsonb->>'role', '');
BEGIN
  IF v_jwt_role IN ('service_role', 'supabase_admin') OR public.is_admin_like(auth.uid()) THEN
    RETURN;
  END IF;
  RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
END;
$$;

-- 2. Add admin/service guard to admin-only RPCs that lack caller checks.
DO $$
DECLARE
  r RECORD;
  v_sql text;
BEGIN
  FOR r IN
    SELECT p.oid
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN (
        'hard_delete_user',
        'purge_user_data',
        'update_placement_drive_status',
        'update_event_published_status',
        'delete_email_template',
        'get_email_templates',
        'get_pending_admin_actions',
        'get_placement_outcome_summary',
        'get_mentorship_effectiveness_report'
      )
  LOOP
    SELECT pg_get_functiondef(r.oid) INTO v_sql;
    v_sql := regexp_replace(v_sql, '^begin$', 'begin' || chr(10) || '  PERFORM public.require_admin_or_service_role();', 1, 1, 'im');
    EXECUTE v_sql;
  END LOOP;
END $$;

-- 3. Scope the public directory role-counts function to the caller's tenant.
DO $$
DECLARE
  v_sql text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_sql
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'get_directory_role_counts'
    AND pg_get_function_identity_arguments(p.oid) = '';

  v_sql := regexp_replace(v_sql, 'FROM public\\.profiles p;', 'FROM public.profiles p' || chr(10) || '  WHERE public.fc_tenant_visible(p.tenant_id);');
  EXECUTE v_sql;
END $$;

-- 4. Restrict notification-spoofing / admin-only / cron RPCs to service_role only.
--    Internal SECURITY DEFINER callers (triggers, other RPCs) still execute as the
--    function owner and are unaffected by these grant changes.
REVOKE ALL ON FUNCTION public.create_notification(uuid, text, text, text)                 FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.create_notification(uuid, text, text, text, text)           FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.create_notification(uuid, uuid, uuid, text, text)           FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.create_notification(uuid, text, text, text, text, jsonb)    FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.create_controlled_notification(uuid, text, text, text, text, jsonb, public.notification_severity) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify(uuid, text, text, text, text, jsonb)                 FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb)            FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_validated(uuid, text, text, text, text, jsonb)       FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_admin(text, text, text, text, text, text, uuid, boolean, jsonb, boolean) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_chat_message(uuid, uuid, text)                       FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_connection_request(uuid, uuid, uuid)                 FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_event_approved_broadcast(uuid)                       FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_event_reminders_24h(uuid)                            FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_job_application()                                    FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_new_message()                                        FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_on_request_update()                                  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_referral_conversion()                                FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.create_group_notification(uuid, text, text, text, uuid, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.create_group_notification_once(text, uuid, uuid, uuid, text, text, text, integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.enqueue_notification_event(public.notification_type_enum, public.notification_module, uuid, text, uuid, jsonb, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.enqueue_notification_event(uuid, text, text, text, text, jsonb, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.send_external_notification(uuid, text, public.notification_severity, text[], text, jsonb, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.process_email_action(text, uuid)                            FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.process_email_queue(uuid)                                   FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.process_test_emails()                                       FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.process_notification_digests()                              FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.process_notification_digests(integer)                       FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.process_notification_event_mentorship_v1(uuid)              FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.queue_email(text, text, jsonb, text, text, text)            FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.send_event_reminders()                                      FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.send_cron_failure_alert(text, text, text)                   FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.send_archive_expiry_warnings()                              FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.purge_expired_job_data()                                    FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.purge_expired_job_data_monitored()                          FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.purge_notifications_admin(uuid)                             FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.create_notification(uuid, text, text, text)                 TO service_role;
GRANT EXECUTE ON FUNCTION public.create_notification(uuid, text, text, text, text)           TO service_role;
GRANT EXECUTE ON FUNCTION public.create_notification(uuid, uuid, uuid, text, text)           TO service_role;
GRANT EXECUTE ON FUNCTION public.create_notification(uuid, text, text, text, text, jsonb)    TO service_role;
GRANT EXECUTE ON FUNCTION public.create_controlled_notification(uuid, text, text, text, text, jsonb, public.notification_severity) TO service_role;
GRANT EXECUTE ON FUNCTION public.notify(uuid, text, text, text, text, jsonb)                 TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb)            TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_validated(uuid, text, text, text, text, jsonb)       TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_admin(text, text, text, text, text, text, uuid, boolean, jsonb, boolean) TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_chat_message(uuid, uuid, text)                       TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_connection_request(uuid, uuid, uuid)                 TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_event_approved_broadcast(uuid)                       TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_event_reminders_24h(uuid)                            TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_job_application()                                    TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_new_message()                                        TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_on_request_update()                                  TO service_role;
GRANT EXECUTE ON FUNCTION public.notify_referral_conversion()                                TO service_role;
GRANT EXECUTE ON FUNCTION public.create_group_notification(uuid, text, text, text, uuid, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.create_group_notification_once(text, uuid, uuid, uuid, text, text, text, integer) TO service_role;
GRANT EXECUTE ON FUNCTION public.enqueue_notification_event(public.notification_type_enum, public.notification_module, uuid, text, uuid, jsonb, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.enqueue_notification_event(uuid, text, text, text, text, jsonb, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.send_external_notification(uuid, text, public.notification_severity, text[], text, jsonb, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.process_email_action(text, uuid)                            TO service_role;
GRANT EXECUTE ON FUNCTION public.process_email_queue(uuid)                                   TO service_role;
GRANT EXECUTE ON FUNCTION public.process_test_emails()                                       TO service_role;
GRANT EXECUTE ON FUNCTION public.process_notification_digests()                              TO service_role;
GRANT EXECUTE ON FUNCTION public.process_notification_digests(integer)                       TO service_role;
GRANT EXECUTE ON FUNCTION public.process_notification_event_mentorship_v1(uuid)              TO service_role;
GRANT EXECUTE ON FUNCTION public.queue_email(text, text, jsonb, text, text, text)            TO service_role;
GRANT EXECUTE ON FUNCTION public.send_event_reminders()                                      TO service_role;
GRANT EXECUTE ON FUNCTION public.send_cron_failure_alert(text, text, text)                   TO service_role;
GRANT EXECUTE ON FUNCTION public.send_archive_expiry_warnings()                              TO service_role;
GRANT EXECUTE ON FUNCTION public.purge_expired_job_data()                                    TO service_role;
GRANT EXECUTE ON FUNCTION public.purge_expired_job_data_monitored()                          TO service_role;
GRANT EXECUTE ON FUNCTION public.purge_notifications_admin(uuid)                             TO service_role;

COMMIT;
