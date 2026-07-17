-- ============================================================================
-- FC-P0-EDGE-2: DB RPC/Cron Notification Guard Migration
-- Description: Adds DB-side feature-flag guards to notification-related
--              RPC/cron paths that can be bypassed by direct calls or that
--              lack module-level guards entirely.
-- Date: 2026-07-03
-- Scope: Non-production ForgeCircle project (sjksibkuxvduuuvakwqx) only
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. send_event_reminders — direct RPC bypass of Edge flag guard
--    Requires: events_enabled, event_rsvps_enabled, notifications_enabled
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.send_event_reminders()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
declare
  v_event record;
  v_rsvp record;
begin
  -- FC-P0-EDGE-2: guard event reminders by feature flags
  PERFORM public.require_feature_flag('events_enabled');
  PERFORM public.require_feature_flag('event_rsvps_enabled');
  PERFORM public.require_feature_flag('notifications_enabled');

  -- 24 hour reminders
  for v_event in 
    select e.id, e.title, e.start_date as event_date
    from public.events e
    where e.start_date > now() and e.start_date <= now() + interval '25 hours'
      and e.start_date > now() + interval '23 hours'
      and e.is_published = true
      and not exists (
        select 1 from public.notifications n
        where n.metadata->>'entity_id' = e.id::text
          and n.metadata->>'reminder_type' = '24h'
      )
  loop
    for v_rsvp in
      select r.user_id from public.event_rsvps r
      where r.event_id = v_event.id and r.status in ('going', 'maybe')
    loop
      insert into public.notifications (title, message, type, module, recipient_id, metadata)
      values ('Event Reminder: ' || v_event.title, 'Your event is starting in 24 hours. Don''t forget to attend!',
        'event_reminder', 'events', v_rsvp.user_id,
        jsonb_build_object('entity_id', v_event.id::text, 'entity_type', 'event', 'reminder_type', '24h'));
    end loop;
  end loop;
  
  -- 1 hour reminders
  for v_event in 
    select e.id, e.title, e.start_date as event_date
    from public.events e
    where e.start_date > now() and e.start_date <= now() + interval '2 hours'
      and e.start_date > now() + interval '30 minutes'
      and e.is_published = true
      and not exists (
        select 1 from public.notifications n
        where n.metadata->>'entity_id' = e.id::text
          and n.metadata->>'reminder_type' = '1h'
      )
  loop
    for v_rsvp in
      select r.user_id from public.event_rsvps r
      where r.event_id = v_event.id and r.status in ('going', 'maybe')
    loop
      insert into public.notifications (title, message, type, module, recipient_id, metadata)
      values ('Event Starting Soon: ' || v_event.title, 'Your event is starting in about 1 hour. Get ready!',
        'event_reminder', 'events', v_rsvp.user_id,
        jsonb_build_object('entity_id', v_event.id::text, 'entity_type', 'event', 'reminder_type', '1h'));
    end loop;
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- 2. process_notification_digests (no-arg) — cron lacks notifications guard
--    Requires: notifications_enabled
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.process_notification_digests()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_row record;
  v_count integer := 0;
  v_profile record;
BEGIN
  -- FC-P0-EDGE-2: guard digest processing by notifications flag
  PERFORM public.require_feature_flag('notifications_enabled');

  FOR v_row IN
    SELECT id, recipient_id, category, item_count, severity
    FROM public.notification_digest_queue
    WHERE digest_sent = false AND window_expires_at <= now()
    ORDER BY window_expires_at
    LIMIT 1000
  LOOP
    SELECT email, full_name INTO v_profile
    FROM public.profiles
    WHERE id = v_row.recipient_id;

    IF v_profile.email IS NOT NULL THEN
      INSERT INTO public.email_queue (
        to_email, template_key, template_data, category, status, recipient_user_id
      ) VALUES (
        v_profile.email,
        'admin_digest_summary',
        jsonb_build_object(
          'recipient_name', COALESCE(v_profile.full_name, 'Admin'),
          'category', v_row.category,
          'item_count', v_row.item_count,
          'severity', v_row.severity,
          'worklist_link', '/admin/worklist?category=' || v_row.category
        ),
        'admin_digest',
        'pending',
        v_row.recipient_id
      );
    END IF;

    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, created_at
    ) VALUES (
      v_row.recipient_id,
      'system',
      'Pending approvals summary',
      format('You have %s %s items awaiting review.', v_row.item_count, v_row.category),
      '/admin/worklist?category=' || v_row.category,
      jsonb_build_object('digest_id', v_row.id, 'item_count', v_row.item_count, 'category', v_row.category),
      now()
    );

    UPDATE public.notification_digest_queue
    SET digest_sent = true
    WHERE id = v_row.id;

    v_count := v_count + 1;
  END LOOP;

  RETURN v_count;
END;
$$;

-- ---------------------------------------------------------------------------
-- 3. process_notification_digests (integer) — overloaded variant lacks guard
--    Requires: notifications_enabled
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.process_notification_digests(p_max_batch_size integer DEFAULT 100)
RETURNS TABLE(digests_processed integer, emails_sent integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_digests_processed INTEGER := 0;
  v_emails_sent INTEGER := 0;
  v_digest RECORD;
BEGIN
  -- FC-P0-EDGE-2: guard digest processing by notifications flag
  PERFORM public.require_feature_flag('notifications_enabled');

  FOR v_digest IN
    SELECT id, recipient_id, digest_type, payload, item_count
    FROM public.notification_digests
    WHERE status = 'pending'
      AND scheduled_at <= now()
    ORDER BY scheduled_at
    LIMIT p_max_batch_size
    FOR UPDATE SKIP LOCKED
  LOOP
    -- Insert a single consolidated notification for the digest
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, module, is_read
    ) VALUES (
      v_digest.recipient_id,
      'system',
      CASE v_digest.digest_type
        WHEN 'admin_user_approvals' THEN v_digest.item_count || ' user approval(s) pending'
        WHEN 'job_approvals' THEN v_digest.item_count || ' job approval(s) pending'
        WHEN 'event_approvals' THEN v_digest.item_count || ' event approval(s) pending'
        ELSE v_digest.item_count || ' system alert(s)'
      END,
      'Batch digest: ' || v_digest.item_count || ' items',
      '/admin/worklist',
      'system',
      false
    );

    -- Mark digest as sent
    UPDATE public.notification_digests
    SET status = 'sent',
        updated_at = now()
    WHERE id = v_digest.id;

    v_digests_processed := v_digests_processed + 1;
    v_emails_sent := v_emails_sent + 1;
  END LOOP;

  RETURN QUERY SELECT v_digests_processed, v_emails_sent;
END;
$$;

-- ---------------------------------------------------------------------------
-- 4. send_archive_expiry_warnings — cron lacks groups/notifications guard
--    Requires: groups_enabled, notifications_enabled
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.send_archive_expiry_warnings()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_group      record;
  v_admin      record;
  v_days_left  integer;
  v_delete_on  date;
BEGIN
  -- FC-P0-EDGE-2: guard archive expiry warnings by groups and notifications flags
  PERFORM public.require_feature_flag('groups_enabled');
  PERFORM public.require_feature_flag('notifications_enabled');

  FOR v_group IN
    SELECT id, name, created_by, archived_at, archive_ttl_days
    FROM public.groups
    WHERE is_archived = true AND archived_at IS NOT NULL
  LOOP
    v_days_left := GREATEST(0,
      COALESCE(v_group.archive_ttl_days, 30) -
      EXTRACT(DAY FROM (now() - v_group.archived_at))::integer
    );
    v_delete_on := (v_group.archived_at + (COALESCE(v_group.archive_ttl_days, 30) * interval '1 day'))::date;

    -- Send warning at 23 days left and 7 days left
    IF v_days_left IN (23, 7, 1) THEN
      FOR v_admin IN
        SELECT gm.user_id FROM public.group_members gm
        WHERE gm.group_id = v_group.id AND gm.role = 'admin' AND gm.status = 'active'
      LOOP
        BEGIN
          PERFORM public.create_group_notification_once(
            'group', v_admin.user_id, v_group.id, v_group.created_by,
            v_days_left || ' day(s) left — your archived group "' || v_group.name || '" will be permanently deleted on ' || v_delete_on::text || '. Unarchive it to keep it.',
            'Group deletion warning: ' || v_days_left::text || ' days left',
            '/groups/' || v_group.id::text || '/manage',
            86400
          );
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
      END LOOP;
    END IF;
  END LOOP;
END;
$$;

-- ---------------------------------------------------------------------------
-- 5. create_group_notification helpers — direct RPC bypass of group flag
--    Requires: groups_enabled
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_group_notification(
  p_recipient_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_group_id uuid DEFAULT NULL::uuid,
  p_link text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_id uuid;
BEGIN
  -- FC-P0-EDGE-2: guard group notifications by groups flag
  PERFORM public.require_feature_flag('groups_enabled');

  INSERT INTO public.notifications (
    id,
    recipient_id,
    sender_id,
    type,
    title,
    message,
    link,
    is_read,
    created_at
  )
  VALUES (
    gen_random_uuid(),
    p_recipient_id,
    auth.uid(),
    p_type,
    p_title,
    p_message,
    COALESCE(p_link, '/groups/' || p_group_id::text),
    false,
    now()
  )
  RETURNING id INTO v_id;

  RETURN v_id;
EXCEPTION WHEN OTHERS THEN
  -- Do not fail main flow because of notification issues
  RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION public.create_group_notification(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_group_id uuid DEFAULT NULL::uuid,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_notification_id UUID;
BEGIN
  -- FC-P0-EDGE-2: guard group notifications by groups flag
  PERFORM public.require_feature_flag('groups_enabled');

  INSERT INTO public.notifications (
    user_id,
    type,
    title,
    message,
    module,
    reference_id,
    metadata,
    is_read
  ) VALUES (
    p_user_id,
    p_type,
    p_title,
    p_message,
    'groups',
    p_group_id,
    p_metadata,
    false
  )
  RETURNING id INTO v_notification_id;

  RETURN v_notification_id;
EXCEPTION WHEN OTHERS THEN
  -- Don't fail the main operation if notification fails
  RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION public.create_group_notification_once(
  p_type text,
  p_target_profile_id uuid,
  p_group_id uuid,
  p_subject_user_id uuid,
  p_message text,
  p_title text,
  p_link text,
  p_dedupe_seconds integer DEFAULT NULL::integer
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_now timestamptz := now();
  v_recent_exists boolean := false;
BEGIN
  -- FC-P0-EDGE-2: guard group notifications by groups flag
  PERFORM public.require_feature_flag('groups_enabled');

  IF p_dedupe_seconds IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
      FROM public.notifications n
      WHERE n.type = p_type
        AND n.profile_id = p_target_profile_id
        AND n.group_id = p_group_id
        AND COALESCE(n.subject_user_id, '00000000-0000-0000-0000-000000000000')
            = COALESCE(p_subject_user_id, '00000000-0000-0000-0000-000000000000')
        AND n.created_at >= v_now - (p_dedupe_seconds || ' seconds')::interval
    )
    INTO v_recent_exists;

    IF v_recent_exists THEN
      RETURN;
    END IF;
  END IF;

  INSERT INTO public.notifications (
    profile_id,
    recipient_id,
    type,
    group_id,
    subject_user_id,
    message,
    title,
    link,
    created_at
  )
  VALUES (
    p_target_profile_id,
    p_target_profile_id,  -- Also set recipient_id for RLS policies
    p_type,
    p_group_id,
    p_subject_user_id,
    p_message,
    p_title,
    p_link,
    v_now
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 6. Fix cron job ambiguity for process_notification_digests
--    The no-arg and integer overloads are ambiguous for a bare call, so the
--    cron jobs must use the explicit integer overload.  This also ensures the
--    cron path is covered by the notifications_enabled guard added above.
-- ---------------------------------------------------------------------------
SELECT cron.unschedule('process-notification-digests');
SELECT cron.schedule(
  'process-notification-digests',
  '*/5 * * * *',
  'SELECT public.process_notification_digests(100)'
);

SELECT cron.unschedule('process-notification-digests-legacy');
SELECT cron.schedule(
  'process-notification-digests-legacy',
  '*/15 * * * *',
  'SELECT public.process_notification_digests(100)'
);

COMMIT;
