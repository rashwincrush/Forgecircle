-- RPC gap closure migration
-- Generated automatically


-- V2 helper shims for legacy role-check functions
CREATE OR REPLACE FUNCTION public.app_is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;

CREATE OR REPLACE FUNCTION public.is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;

CREATE OR REPLACE FUNCTION public.fc_is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;

CREATE OR REPLACE FUNCTION "public"."admin_list_profiles_for_approval"("p_status" text DEFAULT NULL::text, "p_role" text DEFAULT NULL::text, "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."profiles"
LANGUAGE "sql"
SECURITY DEFINER
AS $$
  -- Only admins can call this
  select *
  from public.profiles p
  where public.app_is_admin_of(auth.uid())
    and (p_status is null or p.approval_status = p_status)
    and (p_role   is null or p.role            = p_role)
  order by p.created_at desc
  limit p_limit
  offset p_offset;
$$;

CREATE OR REPLACE FUNCTION "public"."advance_recurring_schedule"("p_schedule_id" "uuid") RETURNS "public"."alumni_giving_recurring_schedules"
LANGUAGE "plpgsql"
SECURITY DEFINER
AS $$
DECLARE
  v_schedule alumni_giving_recurring_schedules%ROWTYPE;
  v_next timestamptz;
  v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('alumni_giving_enabled');
  SELECT * INTO v_schedule FROM alumni_giving_recurring_schedules
  WHERE id = p_schedule_id AND contributor_id = auth.uid()
    AND tenant_id = v_tenant
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Recurring schedule not found or not owned by caller';
  END IF;
  IF v_schedule.status NOT IN ('active', 'paused') THEN
    RAISE EXCEPTION 'Cannot advance a schedule that is not active or paused';
  END IF;
  CASE v_schedule.frequency
    WHEN 'weekly'    THEN v_next := COALESCE(v_schedule.next_reminder_date, now()) + interval '7 days';
    WHEN 'monthly'   THEN v_next := COALESCE(v_schedule.next_reminder_date, now()) + interval '1 month';
    WHEN 'quarterly' THEN v_next := COALESCE(v_schedule.next_reminder_date, now()) + interval '3 months';
    WHEN 'yearly'    THEN v_next := COALESCE(v_schedule.next_reminder_date, now()) + interval '1 year';
  END CASE;
  IF (v_schedule.end_date IS NOT NULL AND v_next > v_schedule.end_date)
     OR (v_schedule.reminders_sent + 1 >= v_schedule.max_reminders) THEN
    UPDATE alumni_giving_recurring_schedules
    SET status = 'completed', last_reminder_date = now(),
        reminders_sent = reminders_sent + 1, next_reminder_date = NULL, updated_at = now()
    WHERE id = p_schedule_id AND tenant_id = v_tenant
    RETURNING * INTO v_schedule;
  ELSE
    UPDATE alumni_giving_recurring_schedules
    SET last_reminder_date = now(), reminders_sent = reminders_sent + 1,
        next_reminder_date = v_next, updated_at = now()
    WHERE id = p_schedule_id AND tenant_id = v_tenant
    RETURNING * INTO v_schedule;
  END IF;
  RETURN v_schedule;
END;
$$;

CREATE OR REPLACE FUNCTION "public"."cancel_recurring_schedule"("p_schedule_id" "uuid") RETURNS "public"."alumni_giving_recurring_schedules"
LANGUAGE "plpgsql"
SECURITY DEFINER
AS $$
DECLARE
  v_schedule alumni_giving_recurring_schedules%ROWTYPE;
  v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('alumni_giving_enabled');
  SELECT * INTO v_schedule FROM alumni_giving_recurring_schedules
  WHERE id = p_schedule_id AND contributor_id = auth.uid()
    AND tenant_id = v_tenant;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Recurring schedule not found or not owned by caller';
  END IF;
  UPDATE alumni_giving_recurring_schedules
  SET status = 'cancelled', cancelled_at = now(), updated_at = now(),
      next_reminder_date = NULL
  WHERE id = p_schedule_id AND tenant_id = v_tenant
  RETURNING * INTO v_schedule;
  INSERT INTO alumni_giving_audit_events (
    giving_item_id, actor_id, action_code, action_label, source, tenant_id
  ) VALUES (
    v_schedule.giving_item_id, auth.uid(), 'recurring_schedule_cancelled',
    'Recurring contribution schedule cancelled', 'rpc', v_tenant
  );
  RETURN v_schedule;
END;
$$;

CREATE OR REPLACE FUNCTION "public"."create_recurring_schedule"("p_giving_item_id" "uuid", "p_amount" numeric, "p_currency" "text" DEFAULT 'INR'::"text", "p_frequency" "text" DEFAULT 'monthly'::"text", "p_end_date" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_max_reminders" integer DEFAULT 12) RETURNS "public"."alumni_giving_recurring_schedules"
LANGUAGE "plpgsql"
SECURITY DEFINER
AS $$
DECLARE
  v_schedule alumni_giving_recurring_schedules%ROWTYPE;
  v_freq alumni_giving_recurring_frequency;
  v_next timestamptz;
  v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('alumni_giving_enabled');
  v_freq := p_frequency::alumni_giving_recurring_frequency;
  CASE v_freq
    WHEN 'weekly'    THEN v_next := now() + interval '7 days';
    WHEN 'monthly'   THEN v_next := now() + interval '1 month';
    WHEN 'quarterly' THEN v_next := now() + interval '3 months';
    WHEN 'yearly'    THEN v_next := now() + interval '1 year';
  END CASE;
  INSERT INTO alumni_giving_recurring_schedules (
    giving_item_id, contributor_id, amount, currency, frequency,
    status, start_date, end_date, next_reminder_date, max_reminders, tenant_id
  ) VALUES (
    p_giving_item_id, auth.uid(), p_amount, p_currency, v_freq,
    'active', now(), p_end_date, v_next, p_max_reminders, v_tenant
  )
  RETURNING * INTO v_schedule;
  INSERT INTO alumni_giving_audit_events (
    giving_item_id, actor_id, action_code, action_label, new_values, source, tenant_id
  ) VALUES (
    p_giving_item_id, auth.uid(), 'recurring_schedule_created',
    'Recurring contribution schedule created',
    jsonb_build_object('schedule_id', v_schedule.id, 'amount', p_amount, 'frequency', v_freq),
    'rpc', v_tenant
  );
  RETURN v_schedule;
END;
$$;

CREATE OR REPLACE FUNCTION "public"."get_applicant_profile_for_job"("p_job_id" "uuid", "p_applicant_id" "uuid") RETURNS "public"."directory_profiles_public"
LANGUAGE "plpgsql"
SECURITY DEFINER
AS $$
DECLARE
  v_uid      uuid := auth.uid();
  v_role     text := public.get_user_role(v_uid);
  v_is_owner boolean;
  v_row      public.directory_profiles_public;
BEGIN
  -- 1) Must be authenticated
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  -- 2) Check job ownership (created_by / posted_by / user_id) or admin
  SELECT (v_uid IN (j.created_by, j.posted_by, j.user_id))
  INTO v_is_owner
  FROM public.jobs j
  WHERE j.id = p_job_id;

  IF NOT COALESCE(v_is_owner, false) AND v_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Not authorized to view this applicant profile'
      USING ERRCODE = '42501';
  END IF;

  -- 3) Ensure there is at least one application linking this user to this job
  PERFORM 1
  FROM public.job_applications ja
  WHERE ja.job_id = p_job_id
    AND ja.applicant_id = p_applicant_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No application found for this job and user'
      USING ERRCODE = 'P0001';
  END IF;

  -- 4) Return the directory-safe profile shape
  SELECT dp.*
  INTO v_row
  FROM public.directory_profiles_public dp
  WHERE dp.id = p_applicant_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not available'
      USING ERRCODE = 'P0001';
  END IF;

  RETURN v_row;
END;
$$;

CREATE OR REPLACE FUNCTION "public"."get_mentors_for_current_mentee"("p_limit" integer DEFAULT 20, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."v_mentors_public"
LANGUAGE "sql"
SECURITY DEFINER
AS $$
  SELECT *
  FROM public.v_mentors_public
  WHERE user_id <> auth.uid()    -- exclude current user
  ORDER BY created_at DESC
  LIMIT p_limit OFFSET p_offset;
$$;

CREATE OR REPLACE FUNCTION "public"."get_my_recurring_schedules"() RETURNS TABLE("id" "uuid", "giving_item_id" "uuid", "item_title" "text", "amount" numeric, "currency" "text", "frequency" "public"."alumni_giving_recurring_frequency", "status" "public"."alumni_giving_recurring_status", "start_date" timestamp with time zone, "end_date" timestamp with time zone, "next_reminder_date" timestamp with time zone, "last_reminder_date" timestamp with time zone, "reminders_sent" integer, "max_reminders" integer, "cancelled_at" timestamp with time zone, "created_at" timestamp with time zone)
LANGUAGE "plpgsql"
SECURITY DEFINER
AS $$
BEGIN
  PERFORM require_feature_flag('alumni_giving_enabled');
  RETURN QUERY
  SELECT s.id, s.giving_item_id, i.title, s.amount, s.currency,
         s.frequency, s.status, s.start_date, s.end_date,
         s.next_reminder_date, s.last_reminder_date, s.reminders_sent, s.max_reminders,
         s.cancelled_at, s.created_at
  FROM alumni_giving_recurring_schedules s
  JOIN alumni_giving_items i ON i.id = s.giving_item_id
  WHERE s.contributor_id = auth.uid()
  ORDER BY s.created_at DESC;
END;
$$;

CREATE OR REPLACE FUNCTION "public"."get_profile_view_stats"("p_profile_id" "uuid") RETURNS TABLE("total_views" bigint, "unique_viewers" bigint, "views_this_week" bigint, "views_this_month" bigint, "top_sources" "jsonb")
LANGUAGE "sql"
SECURITY DEFINER
AS $$
  WITH totals AS (
    SELECT
      COUNT(*)::bigint AS total_views,
      COUNT(DISTINCT viewer_id)::bigint AS unique_viewers,
      COUNT(*) FILTER (WHERE created_at >= now() - interval '7 days')::bigint AS views_this_week,
      COUNT(*) FILTER (WHERE created_at >= now() - interval '30 days')::bigint AS views_this_month
    FROM public.profile_views
    WHERE viewed_id = p_profile_id
  ),
  sources AS (
    SELECT jsonb_object_agg(source, cnt) AS top_sources
    FROM (
      SELECT source, COUNT(*) AS cnt
      FROM public.profile_views
      WHERE viewed_id = p_profile_id
      GROUP BY source
    ) sub
  )
  SELECT t.total_views, t.unique_viewers, t.views_this_week, t.views_this_month, COALESCE(s.top_sources, '{}'::jsonb)
  FROM totals t, sources s;
$$;

CREATE OR REPLACE FUNCTION "public"."get_rsvp_rate"() RETURNS numeric
LANGUAGE "sql"
STABLE
SECURITY DEFINER
AS $$
  SELECT COALESCE(ROUND(
    (COUNT(ea.id)::numeric / NULLIF(SUM(e.max_attendees), 0)) * 100, 1
  ), 0)
  FROM public.events e
  LEFT JOIN public.event_attendees ea ON ea.event_id = e.id
    AND ea.attendance_status IN ('going', 'attended')
  WHERE e.is_published = true;
$$;

CREATE OR REPLACE FUNCTION "public"."get_signed_avatar_urls"("p_user_ids" "uuid"[]) RETURNS TABLE("user_id" "uuid", "avatar_url" "text")
LANGUAGE "sql"
SECURITY DEFINER
AS $$
  select p.id as user_id, p.avatar_url
  from public.profiles p
  where p.id = any (p_user_ids)
    and public.can_view_profile_avatar(p.id);
$$;

CREATE OR REPLACE FUNCTION "public"."get_tenant_second_locale"("p_tenant_id" "uuid") RETURNS "text"
LANGUAGE "sql"
SECURITY DEFINER
AS $$
  SELECT NULLIF(settings->>'second_locale', '') FROM tenants WHERE id = p_tenant_id;
$$;

CREATE OR REPLACE FUNCTION "public"."is_session_revoked"("p_session_id" "uuid") RETURNS boolean
LANGUAGE "sql"
SECURITY DEFINER
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.revoked_sessions WHERE session_id = p_session_id::text
  );
$$;

CREATE OR REPLACE FUNCTION "public"."mentorship_request_respond_v2"("p_request_id" "uuid", "p_action" "public"."mentorship_request_status", "p_reason" "text" DEFAULT NULL::"text") RETURNS "uuid"
LANGUAGE "plpgsql"
SECURITY DEFINER
AS $$
DECLARE
  v_current_user_id uuid := auth.uid();
  v_req             public.mentorship_requests%ROWTYPE;
  v_relationship_id uuid;
  v_mentor_id       uuid;
  v_mentee_id       uuid;
BEGIN
  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT *
  INTO v_req
  FROM public.mentorship_requests r
  WHERE r.id = p_request_id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found' USING ERRCODE = '22003';
  END IF;

  v_mentor_id := v_req.mentor_id;
  v_mentee_id := v_req.mentee_id;

  -- Authorization check
  IF p_action = 'accepted' THEN
    IF v_current_user_id != v_mentor_id THEN
      RAISE EXCEPTION 'Only the mentor can accept requests' USING ERRCODE = '42501';
    END IF;
  ELSIF p_action = 'cancelled_by_user' THEN
    IF v_current_user_id != v_mentee_id THEN
      RAISE EXCEPTION 'Only the mentee can cancel requests' USING ERRCODE = '42501';
    END IF;
  END IF;

  -- Update request status WITH rejection_reason on reject
  UPDATE public.mentorship_requests
  SET status = p_action,
      responded_at = now(),
      updated_at = now(),
      rejection_reason = CASE
        WHEN p_action = 'rejected' THEN p_reason
        ELSE rejection_reason
      END
  WHERE id = p_request_id;

  -- Audit log
  PERFORM public.log_mentorship_audit(
    v_current_user_id,
    CASE WHEN v_current_user_id = v_mentor_id THEN 'mentor'
         WHEN v_current_user_id = v_mentee_id THEN 'mentee'
         ELSE 'admin' END,
    'mentorship_request',
    p_request_id,
    p_action::text,
    v_req.status::text,
    p_action::text,
    p_reason,
    jsonb_build_object('mentor_id', v_mentor_id, 'mentee_id', v_mentee_id)
  );

  -- If accepted: create relationship + guarantee connection atomically
  IF p_action = 'accepted' THEN
    SELECT id INTO v_relationship_id
    FROM public.mentorship_relationships
    WHERE mentor_id = v_mentor_id
      AND mentee_id = v_mentee_id
      AND status = 'active'
    LIMIT 1;

    IF v_relationship_id IS NULL THEN
      INSERT INTO public.mentorship_relationships (
        mentor_id, mentee_id, status, start_date, mentorship_request_id
      ) VALUES (
        v_mentor_id, v_mentee_id, 'active', now(), p_request_id
      ) RETURNING id INTO v_relationship_id;
    END IF;

    INSERT INTO public.connections (requester_id, recipient_id, status, updated_at)
    VALUES (v_mentee_id, v_mentor_id, 'accepted', now())
    ON CONFLICT (requester_id, recipient_id)
    DO UPDATE SET status = 'accepted', updated_at = now()
    WHERE public.connections.status != 'accepted';

    INSERT INTO public.connections (requester_id, recipient_id, status, updated_at)
    VALUES (v_mentor_id, v_mentee_id, 'accepted', now())
    ON CONFLICT (requester_id, recipient_id)
    DO UPDATE SET status = 'accepted', updated_at = now()
    WHERE public.connections.status != 'accepted';
  END IF;

  RETURN v_relationship_id;
END;
$$;


-- Remaining errors:

-- get_applications_for_job_v2: column a.rejection_reason does not exist LINE 27:       a.rejection_reason,                ^ 

-- get_mentorship_session_history: column s.ended_at does not exist LINE 10:     s.ended_at,              ^ 
