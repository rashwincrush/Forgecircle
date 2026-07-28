-- ============================================================================
-- Module RPCs consolidation
-- Date: 2026-07-29
-- Purpose: Port 271 frontend-referenced RPCs that are missing from the active
--          migration chain but already defined in legacy / canonical dumps.
-- Source:  apps/reports/2026-07-29_missing_rpc_source_map.json
-- ============================================================================

-- The functions below are created as idempotent CREATE OR REPLACE.
-- search_path is normalized to the db_health_check-accepted pattern.

CREATE OR REPLACE FUNCTION "public"."accept_transition_suggestion"("p_suggestion_id" "uuid", "p_user_id" "uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_suggestion RECORD;
  v_caller_id uuid := auth.uid();
BEGIN
  -- Validate authentication
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  -- Ensure caller can only accept their own suggestions
  IF v_caller_id != p_user_id THEN
    RAISE EXCEPTION 'Unauthorized: can only accept your own suggestions' USING ERRCODE = '42501';
  END IF;

  -- Get the suggestion
  SELECT * INTO v_suggestion
  FROM alert_transition_suggestions
  WHERE id = p_suggestion_id 
    AND user_id = p_user_id 
    AND status = 'pending';
  
  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;
  
  -- Update the job alert with suggested values
  UPDATE job_alerts
  SET 
    keywords = v_suggestion.suggested_keywords,
    experience_level = v_suggestion.suggested_experience_level,
    min_salary = v_suggestion.suggested_min_salary,
    max_salary = v_suggestion.suggested_max_salary,
    updated_at = NOW()
  WHERE id = v_suggestion.alert_id
    AND user_id = p_user_id;
  
  -- Mark suggestion as accepted
  UPDATE alert_transition_suggestions
  SET 
    status = 'accepted',
    responded_at = NOW()
  WHERE id = p_suggestion_id;
  
  RETURN TRUE;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."add_company_team_member"("p_company_id" "uuid", "p_user_email" "text", "p_role" "text" DEFAULT 'member'::"text", "p_permissions" "jsonb" DEFAULT '{"edit_jobs": false, "view_jobs": true, "view_applications": true, "manage_applications": false}'::"jsonb") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_role TEXT;
  v_target_user_id UUID;
  v_company_id UUID;
  v_result JSONB;
BEGIN
  -- Validate role
  IF p_role NOT IN ('owner', 'admin', 'member', 'viewer') THEN
    RAISE EXCEPTION 'Invalid role: %', p_role;
  END IF;

  -- Get caller's company and role
  SELECT ctm.company_id, ctm.role INTO v_company_id, v_caller_role
  FROM public.company_team_members ctm
  WHERE ctm.user_id = v_caller_id
    AND ctm.is_active = true
  LIMIT 1;

  IF v_company_id IS NULL THEN
    RAISE EXCEPTION 'You are not a member of any company team';
  END IF;

  -- Check if caller is admin/owner
  IF v_caller_role NOT IN ('owner', 'admin') THEN
    RAISE EXCEPTION 'Only company owners and admins can add team members';
  END IF;

  -- If company_id provided, verify it matches caller's company
  IF p_company_id IS NOT NULL AND p_company_id != v_company_id THEN
    RAISE EXCEPTION 'You can only add members to your own company';
  END IF;

  -- Find target user by email
  SELECT id INTO v_target_user_id
  FROM public.profiles
  WHERE email = lower(p_user_email);

  IF v_target_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'User not found with that email');
  END IF;

  -- Check if user is already a team member
  IF EXISTS (
    SELECT 1 FROM public.company_team_members
    WHERE company_id = v_company_id AND user_id = v_target_user_id
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'User is already a team member');
  END IF;

  -- Add team member
  INSERT INTO public.company_team_members (
    company_id, user_id, role, permissions, invited_by, joined_at
  ) VALUES (
    v_company_id, v_target_user_id, p_role, p_permissions, v_caller_id, now()
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Team member added successfully',
    'user_id', v_target_user_id
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."add_support_ticket_message"("p_ticket_id" "uuid", "p_body" "text", "p_attachment_paths" "text"[] DEFAULT '{}'::"text"[], "p_is_internal" boolean DEFAULT false) RETURNS "public"."support_ticket_messages"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_ticket_user uuid;
  v_msg public.support_ticket_messages;
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF coalesce(trim(p_body), '') = '' THEN
    RAISE EXCEPTION 'body_required' USING ERRCODE = '22023';
  END IF;

  v_is_admin := public.app_is_admin();

  -- Load ticket owner
  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  -- Authorization
  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  -- Only admins can send internal messages
  IF p_is_internal AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can send internal messages' USING ERRCODE = '42501';
  END IF;

  -- Rate limit: max 10 messages per 10 minutes per user
  SELECT count(*) INTO v_recent_count
  FROM public.support_ticket_messages
  WHERE sender_id = v_user_id AND created_at > now() - interval '10 minutes';

  IF v_recent_count >= 10 THEN
    RAISE EXCEPTION 'rate_limit: max 10 messages per 10 minutes' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal, attachment_paths
  ) VALUES (
    p_ticket_id, v_user_id,
    CASE WHEN v_is_admin THEN 'admin' ELSE 'user' END,
    p_body, p_is_internal, coalesce(p_attachment_paths, '{}')
  )
  RETURNING * INTO v_msg;

  -- Bump ticket updated_at
  UPDATE public.support_tickets
  SET updated_at = now()
  WHERE id = p_ticket_id;

  RETURN v_msg;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."add_tenant_member"("p_tenant_id" "uuid", "p_user_id" "uuid", "p_role" "text" DEFAULT 'member'::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_is_super_admin boolean;
BEGIN
  SELECT COALESCE(role = 'super_admin', false) INTO v_is_super_admin
  FROM public.profiles WHERE id = auth.uid();
  
  IF NOT v_is_super_admin THEN
    RAISE EXCEPTION 'Only super_admin can add tenant members';
  END IF;
  
  IF p_role NOT IN ('member', 'admin') THEN
    RAISE EXCEPTION 'Invalid role: %. Must be member or admin', p_role;
  END IF;
  
  INSERT INTO public.tenant_memberships (tenant_id, user_id, role)
  VALUES (p_tenant_id, p_user_id, p_role)
  ON CONFLICT (tenant_id, user_id) DO UPDATE
    SET role = EXCLUDED.role;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_approve_event"("p_event_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
BEGIN
  -- Must be authenticated
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Only admin or super_admin can approve events
  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can approve events'
      USING ERRCODE = '42501';
  END IF;

  -- Verify event exists and is pending
  SELECT id, title, created_by, approval_status INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_event.approval_status = 'approved' THEN
    RAISE EXCEPTION 'Event is already approved'
      USING ERRCODE = '23514';
  END IF;

  -- Update event approval status
  UPDATE public.events
  SET
    approval_status = 'approved',
    reviewed_by = v_caller_id,
    reviewed_at = now()
  WHERE id = p_event_id;

  -- Audit log
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  ) VALUES (
    v_caller_id,
    'approve_event',
    'event',
    p_event_id,
    'Admin approved event',
    jsonb_build_object(
      'event_title', v_event.title,
      'created_by', v_event.created_by,
      'previous_status', v_event.approval_status
    )
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_assign_support_ticket"("p_ticket_id" "uuid", "p_assigned_to" "uuid" DEFAULT NULL::"uuid") RETURNS "public"."support_tickets"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_admin boolean;
  v_ticket public.support_tickets;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can assign tickets' USING ERRCODE = '42501';
  END IF;

  -- If assigning, verify target is an admin/super_admin
  IF p_assigned_to IS NOT NULL AND NOT public.app_is_admin_of(p_assigned_to) THEN
    RAISE EXCEPTION 'invalid_assignment: assigned user must be an admin' USING ERRCODE = '22023';
  END IF;

  UPDATE public.support_tickets
  SET assigned_to = p_assigned_to,
      updated_at = now()
  WHERE id = p_ticket_id
  RETURNING * INTO v_ticket;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_ticket;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_block_user"("target_user_id" "uuid", "reason" "text" DEFAULT 'Policy violation'::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$ DECLARE withdrawn_count int := 0; cancelled_mentorship_count int := 0; removed_organizer_count int := 0; cancelled_connections_count int := 0; v_super_admin_count integer; result jsonb; BEGIN IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true) THEN RAISE EXCEPTION 'Unauthorized' USING ERRCODE='42501'; END IF; IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = target_user_id) THEN RAISE EXCEPTION 'User not found' USING ERRCODE='P0002'; END IF; IF EXISTS (SELECT 1 FROM profiles WHERE id = target_user_id AND is_active = false) THEN RAISE EXCEPTION 'User is already blocked' USING ERRCODE='23505'; END IF; IF EXISTS (SELECT 1 FROM public.profiles WHERE id = target_user_id AND role = 'super_admin') THEN SELECT COUNT(*) INTO v_super_admin_count FROM public.profiles WHERE role = 'super_admin' AND COALESCE(is_deleted, false) = false AND COALESCE(is_active, true) = true AND approval_status = 'approved'::public.profile_approval_status; IF v_super_admin_count = 1 THEN RAISE EXCEPTION 'Cannot block the last active approved super_admin' USING ERRCODE = 'P0001'; END IF; END IF; UPDATE profiles SET is_active = false, blocked_at = now(), blocked_reason = reason WHERE id = target_user_id; WITH withdrawn AS (UPDATE job_applications SET status = 'withdrawn', updated_at = now() WHERE applicant_id = target_user_id AND status IN ('pending', 'under_review', 'shortlisted', 'interview') RETURNING *) SELECT count(*) INTO withdrawn_count FROM withdrawn; WITH cancelled AS (UPDATE mentorship_relationships SET status = 'ended', ended_at = now() WHERE (mentor_id = target_user_id OR mentee_id = target_user_id) AND status = 'active' RETURNING *) SELECT count(*) INTO cancelled_mentorship_count FROM cancelled; WITH removed_organizer AS (UPDATE events SET organizer_id = NULL, updated_at = now() WHERE organizer_id = target_user_id RETURNING *) SELECT count(*) INTO removed_organizer_count FROM removed_organizer; WITH cancelled_conn AS (UPDATE connections SET status = 'cancelled', updated_at = now() WHERE requester_id = target_user_id AND status = 'pending' RETURNING *) SELECT count(*) INTO cancelled_connections_count FROM cancelled_conn; result := jsonb_build_object('user_id', target_user_id, 'blocked_at', now(), 'blocked_by', auth.uid(), 'reason', reason, 'actions', jsonb_build_object('applications_withdrawn', withdrawn_count, 'mentorship_relationships_cancelled', cancelled_mentorship_count, 'removed_as_organizer', removed_organizer_count, 'connections_cancelled', cancelled_connections_count)); INSERT INTO blocked_user_actions_log (user_id, action_type, performed_by, actions_taken) VALUES (target_user_id, 'block', auth.uid(), result->'actions'); INSERT INTO activity_events (actor_id, category, action_code, action_label, entity_type, entity_id, metadata) VALUES (auth.uid(), 'admin', 'user_blocked', 'User blocked by admin', 'profile', target_user_id, result); RETURN result; END; $$;


CREATE OR REPLACE FUNCTION "public"."admin_count_profiles_for_approval"("p_status" "text" DEFAULT NULL::"text", "p_role" "text" DEFAULT NULL::"text", "p_search" "text" DEFAULT NULL::"text") RETURNS bigint
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select count(*)
  from public.profiles p
  where
    -- Do NOT filter out deleted; keep in sync with admin_list_profiles_for_approval
    (
      p_status is null
      or p.approval_status::text = p_status
    )
    and (
      p_role is null
      or (
        p_role = 'admin'
        and p.role in ('admin'::app_role_enum, 'super_admin'::app_role_enum)
      )
      or (
        p_role <> 'admin'
        and p.role::text = p_role
      )
    )
    and (
      p_search is null
      or p.first_name ilike '%' || p_search || '%'
      or p.last_name  ilike '%' || p_search || '%'
      or (p.first_name || ' ' || p.last_name) ilike '%' || p_search || '%'
      or p.email      ilike '%' || p_search || '%'
    )
    -- SECURITY: Only allow admins to see counts
    and exists (
      select 1 from public.profiles 
      where id = auth.uid() 
      and role in ('admin', 'super_admin')
    );
$$;


CREATE OR REPLACE FUNCTION "public"."admin_create_invitation"("p_email" "text", "p_role" "public"."app_role_enum", "p_first_name" "text" DEFAULT NULL::"text", "p_last_name" "text" DEFAULT NULL::"text", "p_department_id" "uuid" DEFAULT NULL::"uuid", "p_metadata" "jsonb" DEFAULT '{}'::"jsonb", "p_expires_days" integer DEFAULT 7) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation public.user_invitations;
  v_token text;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can create invitations' USING ERRCODE = '42501';
  END IF;

  -- Check for existing pending invitation
  SELECT * INTO v_invitation FROM public.user_invitations
  WHERE email = lower(trim(p_email)) AND status = 'pending'
  LIMIT 1;

  IF FOUND THEN
    RAISE EXCEPTION 'A pending invitation already exists for %', p_email
      USING ERRCODE = 'P0001';
  END IF;

  v_token := encode(gen_random_bytes(32), 'hex');

  INSERT INTO public.user_invitations (
    email, role, inviter_id, token, status,
    first_name, last_name, department_id, metadata, expires_at
  ) VALUES (
    lower(trim(p_email)), p_role, v_admin_id, v_token, 'pending',
    p_first_name, p_last_name, p_department_id, p_metadata,
    now() + (p_expires_days || ' days')::interval
  ) RETURNING * INTO v_invitation;

  -- Log activity
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, entity_name, metadata, source
  )
  SELECT
    v_admin_id,
    p_role::text,
    'permission'::public.activity_category,
    'invitation_created',
    'Admin invited ' || v_invitation.email,
    'profile'::public.activity_entity_type,
    v_invitation.id,
    v_invitation.email,
    jsonb_build_object(
      'invitee_email', v_invitation.email,
      'invited_role', v_invitation.role::text
    ),
    'backend'
  FROM public.profiles p
  WHERE p.id = v_admin_id;

  RETURN jsonb_build_object(
    'id', v_invitation.id,
    'email', v_invitation.email,
    'role', v_invitation.role::text,
    'token', v_invitation.token,
    'status', v_invitation.status,
    'expires_at', v_invitation.expires_at
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_delete_event"("p_event_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
begin
  if v_caller_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  select role into v_caller_role from public.profiles where id = v_caller_id;
  if v_caller_role is distinct from 'super_admin' and v_caller_role is distinct from 'admin' then
    raise exception 'Only admins can delete events' using errcode = '42501';
  end if;

  select id, title, created_by into v_event from public.events where id = p_event_id;
  if v_event.id is null then
    raise exception 'Event not found' using errcode = 'P0002';
  end if;

  insert into public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) values (
    v_caller_id, 'delete_event', 'event', p_event_id,
    'Admin permanently deleted event',
    jsonb_build_object('event_title', v_event.title, 'created_by', v_event.created_by)
  );

  -- Best-effort cleanup of dependent tables (tolerate missing tables)
  begin delete from public.event_rsvps where event_id = p_event_id; exception when undefined_table then null; end;
  begin delete from public.event_groups where event_id = p_event_id; exception when undefined_table then null; end;
  begin delete from public.event_feedback where event_id = p_event_id; exception when undefined_table then null; end;
  begin delete from public.event_comments where event_id = p_event_id; exception when undefined_table then null; end;

  delete from public.events where id = p_event_id;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_delete_job"("p_job_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_job record;
begin
  if v_caller_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  select role into v_caller_role from public.profiles where id = v_caller_id;
  if v_caller_role is distinct from 'super_admin' and v_caller_role is distinct from 'admin' then
    raise exception 'Only admins can delete jobs' using errcode = '42501';
  end if;

  select id, title, created_by into v_job from public.jobs where id = p_job_id;
  if v_job.id is null then
    raise exception 'Job not found' using errcode = 'P0002';
  end if;

  insert into public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) values (
    v_caller_id, 'delete_job', 'job', p_job_id,
    'Admin permanently deleted job',
    jsonb_build_object('job_title', v_job.title, 'created_by', v_job.created_by)
  );

  -- Best-effort cleanup of dependent tables (tolerate missing tables)
  begin delete from public.job_applications where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_bookmarks where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_views where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_skills where job_id = p_job_id; exception when undefined_table then null; end;

  delete from public.jobs where id = p_job_id;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_force_mentor_unavailable"("p_user_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_current_user_id UUID := auth.uid();
  v_role TEXT;
BEGIN
  -- Get current user role from JWT app_metadata
  SELECT COALESCE(
    auth.jwt()->'app_metadata'->>'role',
    auth.jwt()->>'role'
  ) INTO v_role;

  -- Admin guard
  IF v_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Forbidden: admin role required'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Update availability flag
  UPDATE public.profiles
  SET is_available_for_mentorship = false,
      updated_at = NOW()
  WHERE id = p_user_id;

  -- Audit log
  INSERT INTO public.mentorship_audit_log (
    actor_id,
    actor_role,
    entity_type,
    entity_id,
    action,
    old_status,
    new_status,
    reason,
    metadata
  ) VALUES (
    v_current_user_id,
    v_role,
    'mentor_profile',
    p_user_id,
    'availability_changed',
    'available',
    'unavailable',
    'Admin emergency override via admin_force_mentor_unavailable RPC',
    jsonb_build_object('forced_by_admin', v_current_user_id)
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_get_avatar"("p_user_id" "uuid") RETURNS "text"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_is_admin boolean;
BEGIN
  -- Check caller is admin or super_admin
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role IN ('admin', 'super_admin')
  )
  INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only admins can access this function'
      USING ERRCODE = '42501';
  END IF;

  -- Delegate to your existing function
  RETURN public.get_signed_avatar_url(p_user_id);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_get_event_feedback_csv"("p_event_id" "uuid") RETURNS "text"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_ok boolean;
  v_csv text;
BEGIN
  v_ok := is_admin_or_event_owner(p_event_id);
  IF NOT v_ok THEN
    RAISE EXCEPTION 'Forbidden: You must be an admin or event organizer' USING ERRCODE = '42501';
  END IF;

  WITH rows AS (
    SELECT
      ef.id,
      ef.created_at,
      p.full_name,
      p.email,
      coalesce(ef.rsvp_status,'') AS rsvp_status,
      coalesce(ef.overall_rating,0) AS overall_rating,
      coalesce(ef.content_rating,0) AS content_rating,
      coalesce(ef.speakers_rating,0) AS speakers_rating,
      coalesce(ef.logistics_rating,0) AS logistics_rating,
      coalesce(ef.venue_rating,0) AS venue_rating,
      coalesce(ef.communication_rating,0) AS communication_rating,
      coalesce(ef.worked_well,'') AS worked_well,
      coalesce(ef.could_improve,'') AS could_improve,
      coalesce(ef.future_suggestions,'') AS future_suggestions,
      coalesce(ef.interest_level::text,'') AS interest_level
    FROM public.event_feedback ef
    JOIN public.profiles p ON p.id = ef.user_id
    WHERE ef.event_id = p_event_id
    ORDER BY ef.created_at DESC
  )
  SELECT
    '"id","submitted_at","full_name","email","rsvp_status","overall","content","speakers","logistics","venue","communication","worked_well","could_improve","future_suggestions","interest_level"' || E'\n' ||
    string_agg(
      format('%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s',
        '"' || replace(replace(replace(coalesce(id::text,''), '"', '""'), E'\n', ' '), E'\r', ' ') || '"',
        '"' || replace(replace(replace(to_char(created_at, 'YYYY-MM-DD"T"HH24:MI:SSOF'), '"', '""'), E'\n', ' '), E'\r', ' ') || '"',
        '"' || replace(replace(replace(coalesce(full_name,''), '"', '""'), E'\n', ' '), E'\r', ' ') || '"',
        '"' || replace(replace(replace(coalesce(email,''), '"', '""'), E'\n', ' '), E'\r', ' ') || '"',
        '"' || replace(replace(replace(coalesce(rsvp_status,''), '"', '""'), E'\n', ' '), E'\r', ' ') || '"',
        '"' || coalesce(overall_rating::text,'') || '"',
        '"' || coalesce(content_rating::text,'') || '"',
        '"' || coalesce(speakers_rating::text,'') || '"',
        '"' || coalesce(logistics_rating::text,'') || '"',
        '"' || coalesce(venue_rating::text,'') || '"',
        '"' || coalesce(communication_rating::text,'') || '"',
        '"' || replace(replace(replace(worked_well, '"', '""'), E'\n', ' '), E'\r', ' ') || '"',
        '"' || replace(replace(replace(could_improve, '"', '""'), E'\n', ' '), E'\r', ' ') || '"',
        '"' || replace(replace(replace(future_suggestions, '"', '""'), E'\n', ' '), E'\r', ' ') || '"',
        '"' || replace(replace(replace(interest_level, '"', '""'), E'\n', ' '), E'\r', ' ') || '"'
      ),
      E'\n'
    )
  INTO v_csv
  FROM rows;

  RETURN coalesce(v_csv, '"id","submitted_at","full_name","email","rsvp_status","overall","content","speakers","logistics","venue","communication","worked_well","could_improve","future_suggestions","interest_level"');
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_get_event_volunteers"("p_event_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  if not is_admin_or_event_owner(p_event_id) then
    raise exception 'Forbidden: You must be an admin or event organizer' using errcode = '42501';
  end if;

  return (
    select coalesce(jsonb_agg(
      jsonb_build_object(
        'full_name', p.full_name,
        'email', p.email,
        'phone', coalesce(nullif(p.phone_number, ''), nullif(p.phone, ''), ''),
        'rsvp_status', r.attendance_status,
        'rsvp_created_at', r.created_at
      ) order by r.created_at
    ), '[]'::jsonb)
    from public.event_rsvps r
    join public.profiles p on p.id = r.user_id
    where r.event_id = p_event_id
      and r.wants_to_volunteer = true
  );
end;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_get_profile_approval_audit"("p_profile_id" "uuid", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."profile_approval_audit"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select *
  from public.profile_approval_audit a
  where public.app_is_admin()   -- only admins
    and a.profile_id = p_profile_id
  order by a.created_at desc
  limit p_limit
  offset p_offset;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_get_validation_runs"("p_limit" integer DEFAULT 10) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
BEGIN
  SELECT COALESCE(is_admin, false) INTO v_is_admin
  FROM public.profiles WHERE id = v_user_id;
  
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Forbidden: Admin access required' USING ERRCODE = '42501';
  END IF;
  
  RETURN (
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'id', dvr.id,
        'run_by_name', p.full_name,
        'scope', dvr.scope,
        'status', dvr.status,
        'started_at', dvr.started_at,
        'finished_at', dvr.finished_at,
        'summary', dvr.summary,
        'error_message', dvr.error_message
      ) ORDER BY dvr.started_at DESC
    ), '[]'::jsonb)
    FROM public.data_validation_runs dvr
    LEFT JOIN public.profiles p ON p.id = dvr.run_by
    LIMIT p_limit
  );
END;
$$;


CREATE OR REPLACE FUNCTION public.admin_hard_delete_user(p_target uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_profile_exists boolean;
  v_result jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_target IS NULL THEN
    RAISE EXCEPTION 'Target user is required'
      USING ERRCODE = '23502';
  END IF;

  IF p_target = v_actor THEN
    RAISE EXCEPTION 'Admins cannot hard-delete their own account'
      USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = p_target) THEN
    RAISE EXCEPTION 'User not found'
      USING ERRCODE = 'P0002';
  END IF;

  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_target) INTO v_profile_exists;

  IF v_profile_exists THEN
    UPDATE public.profiles
    SET
      is_deleted        = true,
      lifecycle_status  = 'deleted',
      email             = 'deleted-' || p_target::text || '@deleted.local',
      full_name         = 'Deleted User',
      first_name        = 'Deleted',
      last_name         = 'User',
      phone             = NULL,
      phone_number      = NULL,
      avatar_url        = NULL,
      searchable_in_directory = false,
      show_in_directory = false,
      updated_at        = now()
    WHERE id = p_target;

    UPDATE public.tenant_memberships
    SET is_active = false, is_default = false, revoked_at = now(), revoked_by = v_actor
    WHERE user_id = p_target;

    UPDATE public.platform_memberships
    SET is_active = false, revoked_at = now(), revoked_by = v_actor
    WHERE user_id = p_target;
  END IF;

  DELETE FROM auth.users WHERE id = p_target;

  v_result := jsonb_build_object(
    'success', true,
    'deleted_user_id', p_target,
    'profile_deleted', v_profile_exists
  );

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_list_invitations"("p_status" "text" DEFAULT NULL::"text", "p_role" "text" DEFAULT NULL::"text", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_result jsonb;
  v_total integer;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can list invitations' USING ERRCODE = '42501';
  END IF;

  -- Get total count
  SELECT count(*) INTO v_total
  FROM public.user_invitations
  WHERE (p_status IS NULL OR status = p_status)
    AND (p_role IS NULL OR role::text = p_role);

  -- Get paginated results (use subquery to avoid aggregate ORDER BY issue)
  SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) INTO v_result
  FROM (
    SELECT
      i.id,
      i.email,
      i.role::text as role,
      i.status,
      i.first_name,
      i.last_name,
      i.inviter_id,
      p.full_name as inviter_name,
      i.token,
      i.expires_at,
      i.accepted_at,
      i.revoked_at,
      i.created_at,
      i.updated_at
    FROM public.user_invitations i
    LEFT JOIN public.profiles p ON p.id = i.inviter_id
    WHERE (p_status IS NULL OR i.status = p_status)
      AND (p_role IS NULL OR i.role::text = p_role)
    ORDER BY i.created_at DESC
    LIMIT p_limit OFFSET p_offset
  ) t;

  RETURN jsonb_build_object(
    'data', v_result,
    'total', v_total,
    'limit', p_limit,
    'offset', p_offset
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_list_profiles_for_approval"("p_status" "public"."profile_approval_status" DEFAULT NULL::"public"."profile_approval_status", "p_role" "public"."app_role_enum" DEFAULT NULL::"public"."app_role_enum", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."profiles"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  -- Only admins can call this
  select *
  from public.profiles p
  where public.app_is_admin()
    and (p_status is null or p.approval_status = p_status)
    and (p_role   is null or p.role            = p_role)
  order by p.created_at desc
  limit p_limit
  offset p_offset;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_list_profiles_for_approval"("p_status" "text" DEFAULT NULL::"text", "p_role" "text" DEFAULT NULL::"text", "p_search" "text" DEFAULT NULL::"text", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."profiles"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select p.*
  from public.profiles p
  where
    -- SECURITY: Only admins can call this
    exists (
      select 1 from public.profiles 
      where id = auth.uid() 
      and role in ('admin', 'super_admin')
    )
    -- Do NOT filter out deleted here; the admin UI derives account status
    -- (including "deleted") on the client side from flags like is_deleted
    -- and is_active, and needs to see deleted rows when the filter is set.
    and (
      p_status is null
      or p.approval_status::text = p_status
    )
    and (
      p_role is null
      or (
        p_role = 'admin'
        and p.role in ('admin'::app_role_enum, 'super_admin'::app_role_enum)
      )
      or (
        p_role <> 'admin'
        and p.role::text = p_role
      )
    )
    and (
      p_search is null
      or p.first_name ilike '%' || p_search || '%'
      or p.last_name  ilike '%' || p_search || '%'
      or (p.first_name || ' ' || p.last_name) ilike '%' || p_search || '%'
      or p.email      ilike '%' || p_search || '%'
    )
  order by p.created_at desc
  limit greatest(coalesce(p_limit, 50), 0)
  offset greatest(coalesce(p_offset, 0), 0);
$$;


CREATE OR REPLACE FUNCTION "public"."admin_list_reports"("p_status" "text" DEFAULT NULL::"text", "p_source" "text" DEFAULT NULL::"text", "p_group_id" "uuid" DEFAULT NULL::"uuid", "p_target_user_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS TABLE("id" "uuid", "reporter_id" "uuid", "target_user_id" "uuid", "reporter_name" "text", "target_name" "text", "dm_message_id" "uuid", "group_post_id" "uuid", "source" "text", "group_id" "uuid", "group_name" "text", "reason" "text", "details" "text", "status" "text", "resolution" "text", "resolved_by" "uuid", "resolution_notes" "text", "resolved_at" timestamp with time zone, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
BEGIN
  IF NOT public.is_feature_enabled('content_reports_enabled') THEN
    RAISE EXCEPTION 'Content reporting is currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  v_is_platform_admin := public.is_platform_admin(v_admin_id);

  RETURN QUERY
  SELECT
    r.id, r.reporter_id, r.target_user_id,
    rp.full_name AS reporter_name,
    tp.full_name AS target_name,
    r.dm_message_id, r.group_post_id,
    r.source, r.group_id,
    g.name AS group_name,
    r.reason, r.details, r.status, r.resolution,
    r.resolved_by, r.resolution_notes, r.resolved_at,
    r.created_at
  FROM public.reports r
  LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
  LEFT JOIN public.profiles tp ON tp.id = r.target_user_id
  LEFT JOIN public.groups g ON g.id = r.group_id
  WHERE
    (v_is_platform_admin OR (r.group_id IS NOT NULL AND public.can_manage_group(r.group_id, v_admin_id)))
    AND (p_status IS NULL OR r.status = p_status)
    AND (p_source IS NULL OR r.source = p_source)
    AND (p_group_id IS NULL OR r.group_id = p_group_id)
    AND (p_target_user_id IS NULL OR r.target_user_id = p_target_user_id)
  ORDER BY r.created_at DESC
  LIMIT LEAST(p_limit, 200) OFFSET p_offset;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_list_support_tickets"("p_status" "text" DEFAULT NULL::"text", "p_module" "text" DEFAULT NULL::"text", "p_severity" "text" DEFAULT NULL::"text", "p_assigned_to" "uuid" DEFAULT NULL::"uuid", "p_search" "text" DEFAULT NULL::"text", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."support_tickets"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_is_admin boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: admin only' USING ERRCODE = '42501';
  END IF;

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE (p_status IS NULL OR t.status = p_status)
      AND (p_module IS NULL OR t.module = p_module)
      AND (p_severity IS NULL OR t.severity = p_severity)
      AND (p_assigned_to IS NULL OR t.assigned_to = p_assigned_to)
      AND (p_search IS NULL OR
           t.ticket_number ILIKE '%' || p_search || '%' OR
           t.subject ILIKE '%' || p_search || '%' OR
           t.description ILIKE '%' || p_search || '%' OR
           t.page ILIKE '%' || p_search || '%' OR
           t.module ILIKE '%' || p_search || '%')
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_list_users_with_last_login"("p_search" "text" DEFAULT NULL::"text", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS TABLE("id" "uuid", "email" "text", "full_name" "text", "role" "text", "last_sign_in_at" timestamp with time zone, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND (p.is_admin = true OR p.role IN ('admin','super_admin'))
  ) THEN
    RAISE EXCEPTION 'not authorized' USING ERRCODE='42501';
  END IF;

  RETURN QUERY
  WITH base AS (
    SELECT
      p.id,
      p.email,
      p.full_name,
      COALESCE((p.role)::text, CASE WHEN p.is_admin THEN 'admin' ELSE 'alumni' END) AS role,
      u.last_sign_in_at,
      u.created_at
    FROM public.profiles p
    JOIN auth.users u ON u.id = p.id
    WHERE
      p_search IS NULL
      OR p.email ILIKE '%' || p_search || '%'
      OR p.full_name ILIKE '%' || p_search || '%'
  )
  SELECT *
  FROM base
  ORDER BY COALESCE(base.last_sign_in_at, base.created_at) DESC
  LIMIT p_limit OFFSET p_offset;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_pending_counts"() RETURNS "jsonb"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select jsonb_build_object(
    'jobs',    (select count(*) from public.jobs   where coalesce(is_rejected,false)=false and coalesce(is_approved,false)=false and fc_is_admin()),
    'events',  (select count(*) from public.events where approval_status = 'pending' and fc_is_admin()),
    'groups',  (select count(*) from public.groups where coalesce(is_rejected,false)=false and coalesce(is_approved,false)=false and fc_is_admin()),
    'content', (select count(*) from public.content_approvals where status = 'pending' and fc_is_admin())
  );
$$;


CREATE OR REPLACE FUNCTION "public"."admin_purge_user_data"("target" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  caller      uuid := auth.uid();
  target_role public.app_role_enum;
BEGIN
  -- Must be logged in
  IF caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Only super_admins can purge
  IF NOT public.is_super_admin(caller) THEN
    RAISE EXCEPTION 'forbidden'
      USING ERRCODE = '42501';
  END IF;

  -- No self-purge
  IF target = caller THEN
    RAISE EXCEPTION 'cannot_purge_self'
      USING ERRCODE = 'P0001';
  END IF;

  -- Target must exist
  SELECT role INTO target_role
  FROM public.profiles
  WHERE id = target;

  IF target_role IS NULL THEN
    RAISE EXCEPTION 'user_not_found'
      USING ERRCODE = 'P0002';
  END IF;

  -- Do the actual purge
  PERFORM public.purge_user_data(target);

  -- Mark profile as purged
  UPDATE public.profiles
  SET is_data_purged = true
  WHERE id = target;

  -- Audit in admin_actions (use metadata, not details)
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  )
  VALUES (
    caller,
    'purge_user_data',
    'user',
    target,
    'Admin purged user-owned data',
    jsonb_build_object('target_role', target_role)
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_reject_event"("p_event_id" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
BEGIN
  -- Must be authenticated
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Only admin or super_admin can reject events
  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can reject events'
      USING ERRCODE = '42501';
  END IF;

  -- Verify event exists and is not already rejected
  SELECT id, title, created_by, approval_status INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_event.approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Event is already rejected'
      USING ERRCODE = '23514';
  END IF;

  -- Update event rejection status
  UPDATE public.events
  SET
    approval_status = 'rejected',
    rejection_reason = p_reason,
    reviewed_by = v_caller_id,
    reviewed_at = now()
  WHERE id = p_event_id;

  -- Audit log
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  ) VALUES (
    v_caller_id,
    'reject_event',
    'event',
    p_event_id,
    'Admin rejected event',
    jsonb_build_object(
      'event_title', v_event.title,
      'created_by', v_event.created_by,
      'previous_status', v_event.approval_status,
      'rejection_reason', p_reason
    )
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_resend_invitation"("p_invitation_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation public.user_invitations;
  v_new_token text;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can resend invitations' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invitation FROM public.user_invitations WHERE id = p_invitation_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_invitation.status NOT IN ('pending', 'expired') THEN
    RAISE EXCEPTION 'Only pending or expired invitations can be resent (current: %)', v_invitation.status
      USING ERRCODE = 'P0001';
  END IF;

  -- Generate new token and reset expiry
  v_new_token := encode(gen_random_bytes(32), 'hex');

  UPDATE public.user_invitations
  SET token = v_new_token,
      status = 'pending',
      expires_at = now() + interval '7 days',
      updated_at = now()
  WHERE id = p_invitation_id
  RETURNING * INTO v_invitation;

  -- Log activity
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, entity_name, metadata, source
  )
  SELECT
    v_admin_id,
    p.role::text,
    'permission'::public.activity_category,
    'invitation_resent',
    'Admin resent invitation for ' || v_invitation.email,
    'profile'::public.activity_entity_type,
    v_invitation.id,
    v_invitation.email,
    jsonb_build_object(
      'invitee_email', v_invitation.email,
      'invited_role', v_invitation.role::text,
      'new_token', v_new_token
    ),
    'backend'
  FROM public.profiles p
  WHERE p.id = v_admin_id;

  RETURN jsonb_build_object(
    'id', v_invitation.id,
    'email', v_invitation.email,
    'role', v_invitation.role::text,
    'token', v_invitation.token,
    'status', v_invitation.status,
    'expires_at', v_invitation.expires_at
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_resolve_report"("p_report_id" "uuid", "p_resolution" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
  v_report RECORD;
  v_can_resolve BOOLEAN := false;
BEGIN
  IF NOT public.is_feature_enabled('content_reports_enabled') THEN
    RAISE EXCEPTION 'Content reporting is currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  IF p_resolution NOT IN ('warning', 'blocked', 'dismissed') THEN RAISE EXCEPTION 'Invalid resolution. Must be: warning, blocked, or dismissed'; END IF;

  SELECT * INTO v_report FROM public.reports WHERE id = p_report_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Report not found'; END IF;

  v_is_platform_admin := public.is_platform_admin(v_admin_id);
  IF v_is_platform_admin THEN
    v_can_resolve := true;
  ELSIF v_report.group_id IS NOT NULL THEN
    v_can_resolve := public.can_manage_group(v_report.group_id, v_admin_id);
  END IF;

  IF NOT v_can_resolve THEN RAISE EXCEPTION 'You do not have permission to resolve this report' USING ERRCODE = '42501'; END IF;

  UPDATE public.reports
  SET status = CASE WHEN p_resolution = 'dismissed' THEN 'dismissed' ELSE 'actioned' END,
      resolution = p_resolution, resolved_by = v_admin_id, resolution_notes = p_notes, resolved_at = NOW(), updated_at = NOW()
  WHERE id = p_report_id;

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (v_admin_id, 'resolve_report', 'report', p_report_id, 'Resolved report as: ' || p_resolution,
    jsonb_build_object('report_id', p_report_id, 'resolution', p_resolution, 'notes', p_notes));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_restore_user"("target" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "public"."profiles"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  caller_id uuid := auth.uid();
  caller_is_admin boolean := public.app_is_admin();
  caller_is_super boolean := public.is_super_admin();
  v_old public.profiles;
  v_new public.profiles;
begin
  -- Auth check (preserved from hardening)
  if caller_id is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  if not caller_is_admin then
    raise exception 'Only admins can restore users' using errcode = '42501';
  end if;

  perform set_config('row_security', 'off', true);

  select * into v_old
  from public.profiles
  where id = target;

  if not found then
    raise exception 'Profile % not found', target using errcode = 'P0002';
  end if;

  if v_old.role = 'super_admin' and not caller_is_super then
    raise exception 'Only super_admin may restore a super_admin' using errcode = '42501';
  end if;

  if coalesce(v_old.is_deleted, false) = false then
    raise exception 'User is not deleted' using errcode = 'P0001';
  end if;

  update public.profiles p
  set
    is_deleted = false,
    is_active = true
  where p.id = target
  returning * into v_new;

  if v_new.is_active then
    insert into public.activity_log(
      description,
      activity_type,
      user_id,
      metadata
    )
    values (
      'Admin restored user',
      'admin_restore_user',
      caller_id,
      jsonb_build_object(
        'target_user_id', target,
        'old_is_deleted', v_old.is_deleted,
        'old_is_active', v_old.is_active,
        'new_is_deleted', v_new.is_deleted,
        'new_is_active', v_new.is_active,
        'reason', p_reason
      )
    );
  end if;

  insert into public.admin_actions(
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  )
  values (
    caller_id,
    'restore_user',
    'profile',
    target,
    'Admin restored soft-deleted user',
    jsonb_build_object(
      'old', to_jsonb(v_old),
      'new', to_jsonb(v_new),
      'reason', p_reason
    )
  );

  return v_new;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_revoke_invitation"("p_invitation_id" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation public.user_invitations;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can revoke invitations' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invitation FROM public.user_invitations WHERE id = p_invitation_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_invitation.status != 'pending' THEN
    RAISE EXCEPTION 'Only pending invitations can be revoked (current: %)', v_invitation.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.user_invitations
  SET status = 'revoked', revoked_at = now(), revoked_by = v_admin_id,
      metadata = metadata || jsonb_build_object('revoke_reason', p_reason)
  WHERE id = p_invitation_id
  RETURNING * INTO v_invitation;

  -- Log activity
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, entity_name, metadata, source
  )
  SELECT
    v_admin_id,
    p.role::text,
    'permission'::public.activity_category,
    'invitation_revoked',
    'Admin revoked invitation for ' || v_invitation.email,
    'profile'::public.activity_entity_type,
    v_invitation.id,
    v_invitation.email,
    jsonb_build_object(
      'invitee_email', v_invitation.email,
      'invited_role', v_invitation.role::text,
      'reason', p_reason
    ),
    'backend'
  FROM public.profiles p
  WHERE p.id = v_admin_id;

  RETURN jsonb_build_object('id', v_invitation.id, 'status', v_invitation.status);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_run_validation"("p_scope" "text" DEFAULT 'all'::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_run_id uuid;
  v_summary jsonb := '{}'::jsonb;
  v_orphan_rsvps int;
  v_orphan_applications int;
  v_orphan_group_members int;
  v_profiles_missing_email int;
  v_jobs_missing_title int;
  v_events_missing_title int;
BEGIN
  -- Check admin
  SELECT COALESCE(is_admin, false) INTO v_is_admin
  FROM public.profiles WHERE id = v_user_id;
  
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Forbidden: Admin access required' USING ERRCODE = '42501';
  END IF;
  
  -- Create run record
  INSERT INTO public.data_validation_runs (run_by, scope, status)
  VALUES (v_user_id, p_scope, 'running')
  RETURNING id INTO v_run_id;
  
  BEGIN
    -- Check for orphan event_rsvps
    SELECT COUNT(*) INTO v_orphan_rsvps
    FROM public.event_rsvps r
    LEFT JOIN public.events e ON e.id = r.event_id
    WHERE e.id IS NULL;
    
    -- Check for orphan job_applications
    SELECT COUNT(*) INTO v_orphan_applications
    FROM public.job_applications ja
    LEFT JOIN public.jobs j ON j.id = ja.job_id
    WHERE j.id IS NULL;
    
    -- Check for orphan group_members
    SELECT COUNT(*) INTO v_orphan_group_members
    FROM public.group_members gm
    LEFT JOIN public.groups g ON g.id = gm.group_id
    WHERE g.id IS NULL;
    
    -- Check for profiles missing email
    SELECT COUNT(*) INTO v_profiles_missing_email
    FROM public.profiles
    WHERE email IS NULL OR trim(email) = '';
    
    -- Check for jobs missing title
    SELECT COUNT(*) INTO v_jobs_missing_title
    FROM public.jobs
    WHERE title IS NULL OR trim(title) = '';
    
    -- Check for events missing title
    SELECT COUNT(*) INTO v_events_missing_title
    FROM public.events
    WHERE title IS NULL OR trim(title) = '';
    
    -- Build summary
    v_summary := jsonb_build_object(
      'orphan_event_rsvps', v_orphan_rsvps,
      'orphan_job_applications', v_orphan_applications,
      'orphan_group_members', v_orphan_group_members,
      'profiles_missing_email', v_profiles_missing_email,
      'jobs_missing_title', v_jobs_missing_title,
      'events_missing_title', v_events_missing_title,
      'total_issues', v_orphan_rsvps + v_orphan_applications + v_orphan_group_members + v_profiles_missing_email + v_jobs_missing_title + v_events_missing_title
    );
    
    -- Update run record
    UPDATE public.data_validation_runs
    SET status = 'completed',
        finished_at = now(),
        summary = v_summary
    WHERE id = v_run_id;
    
  EXCEPTION WHEN OTHERS THEN
    UPDATE public.data_validation_runs
    SET status = 'failed',
        finished_at = now(),
        error_message = SQLERRM
    WHERE id = v_run_id;
    
    RAISE;
  END;
  
  RETURN jsonb_build_object(
    'success', true,
    'run_id', v_run_id,
    'summary', v_summary
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_soft_delete_user"("target" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$ DECLARE caller_id uuid := auth.uid(); caller_is_admin boolean := public.app_is_admin(); caller_is_super boolean := public.is_super_admin(); v_old public.profiles; v_super_admin_count integer; BEGIN IF NOT caller_is_admin THEN RAISE EXCEPTION 'Only admins can soft-delete users' USING ERRCODE = '42501'; END IF; IF caller_id = target THEN RAISE EXCEPTION 'You cannot soft-delete your own account' USING ERRCODE = 'P0001'; END IF; SELECT * INTO v_old FROM public.profiles WHERE id = target; IF NOT FOUND THEN RAISE EXCEPTION 'Profile % not found', target USING ERRCODE = 'P0002'; END IF; IF v_old.role = 'super_admin' THEN IF NOT caller_is_super THEN RAISE EXCEPTION 'Only super_admin may soft-delete a super_admin' USING ERRCODE = '42501'; END IF; SELECT COUNT(*) INTO v_super_admin_count FROM public.profiles WHERE role = 'super_admin' AND COALESCE(is_deleted, false) = false AND COALESCE(is_active, true) = true AND approval_status = 'approved'::public.profile_approval_status; IF v_super_admin_count = 1 THEN RAISE EXCEPTION 'Cannot soft-delete the last active approved super_admin' USING ERRCODE = 'P0001'; END IF; END IF; UPDATE public.profiles SET is_deleted = true, is_active = false WHERE id = target; INSERT INTO public.activity_log(description, activity_type, user_id, metadata) VALUES ('Admin soft-deleted user', 'admin_soft_delete_user', caller_id, jsonb_build_object('target_user_id', target, 'old_role', v_old.role, 'reason', p_reason)); END; $$;


CREATE OR REPLACE FUNCTION "public"."admin_toggle_active"("p_user_id" "uuid", "p_is_active" boolean, "p_reason" "text" DEFAULT NULL::"text") RETURNS "public"."profiles"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$ DECLARE v_admin_id uuid := auth.uid(); v_old public.profiles; v_new public.profiles; v_super_admin_count integer; BEGIN IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Only admins can toggle user activity' USING ERRCODE = '42501'; END IF; SELECT * INTO v_old FROM public.profiles WHERE id = p_user_id; IF NOT FOUND THEN RAISE EXCEPTION 'Profile % not found', p_user_id USING ERRCODE = 'P0002'; END IF; IF v_old.role = 'super_admin' AND p_is_active = false THEN SELECT COUNT(*) INTO v_super_admin_count FROM public.profiles WHERE role = 'super_admin' AND COALESCE(is_deleted, false) = false AND COALESCE(is_active, true) = true AND approval_status = 'approved'::public.profile_approval_status; IF v_super_admin_count = 1 THEN RAISE EXCEPTION 'Cannot deactivate the last active approved super_admin' USING ERRCODE = 'P0001'; END IF; END IF; IF v_admin_id = p_user_id AND p_is_active = false THEN RAISE EXCEPTION 'You cannot deactivate your own account' USING ERRCODE = 'P0001'; END IF; UPDATE public.profiles p SET is_active = p_is_active WHERE p.id = p_user_id RETURNING * INTO v_new; INSERT INTO public.activity_log(description, activity_type, user_id, metadata) VALUES ('Admin toggled user active status', 'admin_toggle_active', v_admin_id, jsonb_build_object('target_user_id', p_user_id, 'old_is_active', v_old.is_active, 'new_is_active', v_new.is_active, 'reason', p_reason)); RETURN v_new; END; $$;


CREATE OR REPLACE FUNCTION "public"."admin_update_mentee_status"("p_user_id" "uuid", "p_status" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_role text := lower(coalesce(
    nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
    nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
    ''
  ));
  v_old_mentee_status text;
  v_admin_id uuid := auth.uid();
begin
  if p_user_id is null then
    raise exception 'p_user_id is required';
  end if;

  if p_status is null or p_status = '' then
    raise exception 'p_status is required';
  end if;

  if v_role not in ('admin', 'super_admin') then
    raise exception 'not_authorized';
  end if;

  -- Capture old mentee_status
  select lower(coalesce(mentee_status, ''))
  into v_old_mentee_status
  from public.profiles
  where id = p_user_id;

  update public.profiles
     set mentee_status = lower(p_status),
         updated_at = now()
   where id = p_user_id;

  if not found then
    raise exception 'profile_not_found';
  end if;

  -- Audit log to unified mentorship_audit_log
  PERFORM public.log_mentorship_audit(
    v_admin_id,
    v_role,
    'mentee_profile',
    p_user_id,
    CASE lower(p_status)
      WHEN 'approved'  THEN 'mentee_approved'
      WHEN 'rejected'  THEN 'mentee_rejected'
      ELSE 'mentee_status_changed'
    END,
    v_old_mentee_status,
    lower(p_status),
    NULL,
    jsonb_build_object('target_user_id', p_user_id)
  );
end;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_update_mentor_status"("p_user_id" "uuid", "p_status" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_current_user_id uuid := auth.uid();
  v_current_user_role text;
  v_target_role text;
  v_old_mentor_status text;
begin
  if p_user_id is null then
    raise exception 'p_user_id is required';
  end if;

  if p_status is null or p_status = '' then
    raise exception 'p_status is required';
  end if;

  if v_current_user_id is null then
    raise exception 'not_authenticated';
  end if;

  -- Get current user's role from profiles table
  select lower(role::text) into v_current_user_role
  from public.profiles
  where id = v_current_user_id;

  if v_current_user_role is null then
    raise exception 'profile_not_found';
  end if;

  -- Check if current user is admin or super_admin
  if v_current_user_role not in ('admin', 'super_admin') then
    raise exception 'not_authorized';
  end if;

  -- Get target user's role and old mentor_status
  select lower(role::text), lower(coalesce(mentor_status, ''))
  into v_target_role, v_old_mentor_status
  from public.profiles
  where id = p_user_id;

  if v_target_role is null then
    raise exception 'profile_not_found';
  end if;

  if v_target_role = 'student' then
    raise exception 'students_cannot_be_mentors';
  end if;

  -- Update profiles.mentor_status
  update public.profiles
     set mentor_status = lower(p_status),
         updated_at = now()
   where id = p_user_id;

  if not found then
    raise exception 'profile_not_found';
  end if;

  -- Also update mentors.status if the user has a mentors record
  update public.mentors
     set status = lower(p_status),
         updated_at = now()
   where user_id = p_user_id;

  -- Audit log to unified mentorship_audit_log
  PERFORM public.log_mentorship_audit(
    v_current_user_id,
    v_current_user_role,
    'mentor_profile',
    p_user_id,
    CASE lower(p_status)
      WHEN 'approved'  THEN 'mentor_approved'
      WHEN 'rejected'  THEN 'mentor_rejected'
      ELSE 'mentor_status_changed'
    END,
    v_old_mentor_status,
    lower(p_status),
    NULL,
    jsonb_build_object('target_user_id', p_user_id, 'target_role', v_target_role)
  );
end;
$$;


CREATE OR REPLACE FUNCTION public.admin_update_mentor_status_bulk(
  p_user_ids UUID[],
  p_status TEXT,
  p_reason TEXT DEFAULT NULL
)
RETURNS TABLE(user_id UUID, success BOOLEAN, message TEXT)
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_current_user_id UUID := auth.uid();
  v_current_user_role TEXT;
  v_uid UUID;
  v_old_status TEXT;
  v_target_role TEXT;
  v_count INT := 0;
BEGIN
  IF p_user_ids IS NULL OR array_length(p_user_ids, 1) IS NULL THEN
    RETURN;
  END IF;

  IF p_status IS NULL OR p_status = '' THEN
    RETURN;
  END IF;

  IF v_current_user_id IS NULL THEN
    RETURN QUERY SELECT NULL::UUID, FALSE, 'not_authenticated'::TEXT;
    RETURN;
  END IF;

  SELECT lower(role::text) INTO v_current_user_role
  FROM public.profiles
  WHERE id = v_current_user_id;

  IF v_current_user_role NOT IN ('admin', 'super_admin') THEN
    RETURN QUERY SELECT NULL::UUID, FALSE, 'not_authorized'::TEXT;
    RETURN;
  END IF;

  FOREACH v_uid IN ARRAY p_user_ids
  LOOP
    BEGIN
      SELECT lower(role::text), lower(coalesce(mentor_status, ''))
      INTO v_target_role, v_old_status
      FROM public.profiles
      WHERE id = v_uid;

      IF v_target_role IS NULL THEN
        RETURN QUERY SELECT v_uid, FALSE, 'profile_not_found'::TEXT;
        CONTINUE;
      END IF;

      IF v_target_role = 'student' THEN
        RETURN QUERY SELECT v_uid, FALSE, 'students_cannot_be_mentors'::TEXT;
        CONTINUE;
      END IF;

      UPDATE public.profiles
         SET mentor_status = lower(p_status),
             updated_at = now()
       WHERE id = v_uid;

      UPDATE public.mentors
         SET status = lower(p_status),
             updated_at = now()
       WHERE user_id = v_uid;

      -- Audit log (defensive)
      BEGIN
        PERFORM public.log_mentorship_audit(
          v_current_user_id,
          v_current_user_role,
          'mentor_profile',
          v_uid,
          CASE lower(p_status)
            WHEN 'approved'  THEN 'mentor_approved'
            WHEN 'rejected'  THEN 'mentor_rejected'
            ELSE 'mentor_status_changed'
          END,
          v_old_status,
          lower(p_status),
          p_reason,
          jsonb_build_object('target_user_id', v_uid, 'target_role', v_target_role, 'bulk_operation', true, 'admin_reason', p_reason)
        );
      EXCEPTION WHEN OTHERS THEN
        NULL;
      END;

      RETURN QUERY SELECT v_uid, TRUE, 'updated'::TEXT;
      v_count := v_count + 1;
    EXCEPTION WHEN OTHERS THEN
      RETURN QUERY SELECT v_uid, FALSE, SQLERRM::TEXT;
    END;
  END LOOP;

  RETURN;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."admin_update_profile_approval"("p_profile_id" "uuid", "p_decision" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "public"."profiles"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$ DECLARE v_admin_id uuid := auth.uid(); v_old public.profiles; v_new public.profiles; v_new_approval_status public.profile_approval_status; v_new_alumni_status text; BEGIN IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Only admins can update profile approval status' USING errcode = '42501'; END IF; SELECT * INTO v_old FROM public.profiles WHERE id = p_profile_id; IF NOT FOUND THEN RAISE EXCEPTION 'Profile % not found', p_profile_id USING errcode = 'P0002'; END IF; IF p_decision = 'approve' THEN v_new_approval_status := 'approved'; v_new_alumni_status := 'approved'; ELSIF p_decision = 'reject' THEN v_new_approval_status := 'rejected'; v_new_alumni_status := 'rejected'; ELSIF p_decision IN ('block','deactivate') THEN v_new_approval_status := v_old.approval_status; v_new_alumni_status := v_old.alumni_verification_status; ELSIF p_decision IN ('unblock','reactivate') THEN v_new_approval_status := v_old.approval_status; v_new_alumni_status := v_old.alumni_verification_status; ELSE RAISE EXCEPTION 'Invalid decision: %, expected approve/reject/block/unblock/reactivate', p_decision USING errcode = '22023'; END IF; UPDATE public.profiles p SET approval_status = v_new_approval_status, is_approved = (v_new_approval_status = 'approved'), alumni_verification_status = COALESCE(v_new_alumni_status, p.alumni_verification_status), is_active = CASE WHEN p_decision IN ('block','deactivate') THEN false WHEN p_decision IN ('unblock','reactivate') THEN true ELSE p.is_active END, approval_reason = CASE WHEN p_decision = 'reject' THEN p_notes ELSE p.approval_reason END, rejection_reason = CASE WHEN p_decision = 'reject' THEN p_notes ELSE p.rejection_reason END, rejected_by = CASE WHEN p_decision = 'reject' THEN v_admin_id ELSE p.rejected_by END, rejection_date = CASE WHEN p_decision = 'reject' THEN now() ELSE p.rejection_date END, verification_notes = COALESCE(p_notes, p.verification_notes), verification_reviewed_by = v_admin_id, verification_reviewed_at = now() WHERE p.id = p_profile_id RETURNING * INTO v_new; RETURN v_new; END; $$;


CREATE OR REPLACE FUNCTION "public"."admin_update_support_ticket_status"("p_ticket_id" "uuid", "p_new_status" "text", "p_reason" "text" DEFAULT NULL::"text") RETURNS "public"."support_tickets"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_admin boolean;
  v_old_status text;
  v_ticket public.support_tickets;
  v_allowed text[] := ARRAY['open','in_progress','waiting_user','resolved','closed','spam'];
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can update ticket status' USING ERRCODE = '42501';
  END IF;

  IF p_new_status IS NULL OR NOT (p_new_status = ANY(v_allowed)) THEN
    RAISE EXCEPTION 'invalid_status' USING ERRCODE = '22023';
  END IF;

  SELECT status INTO v_old_status
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_old_status IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  UPDATE public.support_tickets
  SET status = p_new_status,
      resolved_at = CASE
        WHEN p_new_status IN ('resolved','closed') AND v_old_status NOT IN ('resolved','closed')
        THEN now()
        ELSE resolved_at
      END
  WHERE id = p_ticket_id
  RETURNING * INTO v_ticket;

  -- Explicit audit history (trigger is defense-in-depth)
  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    p_ticket_id, v_caller, v_old_status, p_new_status, p_reason
  );

  RETURN v_ticket;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."advance_recurring_schedule"("p_schedule_id" "uuid") RETURNS "public"."alumni_giving_recurring_schedules"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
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


CREATE OR REPLACE FUNCTION public.apply_to_placement_drive_secure(p_drive_id uuid, p_job_id uuid, p_applicant_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_drive RECORD;
  v_job RECORD;
  v_existing_id uuid;
  v_application_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_drive_id IS NULL OR p_job_id IS NULL OR p_applicant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Drive ID, Job ID, and Applicant ID are required');
  END IF;

  IF v_user_id != p_applicant_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'You can only apply as yourself');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = p_applicant_id AND tenant_id = public.current_tenant_id()
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Profile not in current tenant');
  END IF;

  SELECT id, status, open_at, close_at, is_deleted
  INTO v_drive
  FROM public.placement_drives
  WHERE id = p_drive_id
    AND tenant_id = public.current_tenant_id();

  IF v_drive.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive not found');
  END IF;

  IF COALESCE(v_drive.is_deleted, false) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive has been removed');
  END IF;

  IF v_drive.status != 'open' THEN
    RETURN jsonb_build_object('success', false, 'error', 'This placement drive is not accepting applications (status: ' || v_drive.status || ')');
  END IF;

  IF v_drive.close_at IS NOT NULL AND now() > v_drive.close_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'The application deadline for this drive has passed');
  END IF;

  IF v_drive.open_at IS NOT NULL AND now() < v_drive.open_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'This drive is not yet open for applications');
  END IF;

  SELECT id, placement_drive_id, placement_visibility, is_active
  INTO v_job
  FROM public.jobs
  WHERE id = p_job_id
    AND tenant_id = public.current_tenant_id();

  IF v_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  IF v_job.placement_drive_id IS NULL OR v_job.placement_drive_id != p_drive_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is not linked to the specified placement drive');
  END IF;

  IF COALESCE(v_job.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is no longer active');
  END IF;

  SELECT id INTO v_existing_id
  FROM public.job_applications
  WHERE job_id = p_job_id
    AND applicant_id = p_applicant_id
    AND placement_drive_id = p_drive_id
    AND placement_status NOT IN ('withdrawn')
    AND tenant_id = public.current_tenant_id();

  IF v_existing_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'You have already applied to this job', 'existing_application_id', v_existing_id);
  END IF;

  INSERT INTO public.job_applications (
    applicant_id, placement_drive_id, job_id,
    placement_status, status, created_at, updated_at, tenant_id
  ) VALUES (
    p_applicant_id, p_drive_id, p_job_id,
    'applied', 'submitted', now(), now(), public.current_tenant_id()
  ) RETURNING id INTO v_application_id;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, new_values, metadata, tenant_id
  )
  SELECT
    'placement_application_submitted',
    'Student applied to placement drive',
    v_user_id,
    p.role::text,
    'placement',
    'job_application',
    v_application_id,
    jsonb_build_object('placement_status', 'applied', 'drive_id', p_drive_id, 'job_id', p_job_id),
    jsonb_build_object('application_id', v_application_id),
    public.current_tenant_id()
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'application_id', v_application_id);
END $function$;


CREATE OR REPLACE FUNCTION public.approve_super_admin_change(
  p_request_id uuid,
  p_rejection_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_request public.super_admin_role_changes%ROWTYPE;
  v_default_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_request_id IS NULL THEN
    RAISE EXCEPTION 'request_id is required'
      USING ERRCODE = '23502';
  END IF;

  SELECT * INTO v_request
  FROM public.super_admin_role_changes
  WHERE id = p_request_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_request.status != 'pending' THEN
    RAISE EXCEPTION 'Request is not pending'
      USING ERRCODE = '23503';
  END IF;

  IF v_request.requested_by = v_actor THEN
    RAISE EXCEPTION 'Cannot approve your own request'
      USING ERRCODE = '42501';
  END IF;

  IF v_request.expires_at < now() THEN
    RAISE EXCEPTION 'Request has expired'
      USING ERRCODE = '23503';
  END IF;

  IF p_rejection_reason IS NOT NULL AND p_rejection_reason <> '' THEN
    UPDATE public.super_admin_role_changes
    SET
      status     = 'rejected',
      reason     = p_rejection_reason,
      updated_at = now()
    WHERE id = p_request_id
    RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_result;

    RETURN v_result;
  END IF;

  SELECT default_tenant_id INTO v_default_tenant_id
  FROM public.profiles
  WHERE id = v_request.target_user_id;

  IF v_request.new_role = 'super_admin' THEN
    UPDATE public.platform_memberships
    SET is_active = false
    WHERE user_id = v_request.target_user_id;

    INSERT INTO public.platform_memberships (
      user_id,
      platform_role,
      is_active,
      granted_by
    )
    VALUES (
      v_request.target_user_id,
      'platform_owner',
      true,
      v_actor
    )
    ON CONFLICT (user_id, platform_role) DO UPDATE
    SET is_active = true,
        granted_by = v_actor;

    IF v_default_tenant_id IS NOT NULL THEN
      UPDATE public.tenant_memberships
      SET tenant_role = 'admin',
          is_active   = true
      WHERE user_id = v_request.target_user_id
        AND tenant_id = v_default_tenant_id;
    END IF;

  ELSIF v_request.new_role = 'admin' THEN
    UPDATE public.platform_memberships
    SET is_active = false
    WHERE user_id = v_request.target_user_id;

    IF v_default_tenant_id IS NOT NULL THEN
      UPDATE public.tenant_memberships
      SET tenant_role = 'tenant_admin',
          is_active   = true
      WHERE user_id = v_request.target_user_id
        AND tenant_id = v_default_tenant_id;
    END IF;
  END IF;

  UPDATE public.super_admin_role_changes
  SET
    status     = 'approved',
    updated_at = now()
  WHERE id = p_request_id
  RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_result;

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."are_users_connected"("p_user1_id" "uuid", "p_user2_id" "uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  return exists (
    select 1 from public.connections
    where status = 'accepted'
      and (
        (requester_id = p_user1_id and recipient_id = p_user2_id)
        or (requester_id = p_user2_id and recipient_id = p_user1_id)
      )
  );
end;
$$;


CREATE OR REPLACE FUNCTION "public"."assign_tenant_entitlement"("p_tenant_id" "uuid", "p_package_key" "text", "p_billing_cycle" "text" DEFAULT 'monthly'::"text", "p_is_addon" boolean DEFAULT false, "p_period_start" timestamp with time zone DEFAULT "now"(), "p_period_end" timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_package_id uuid;
  v_entitlement_id uuid;
BEGIN
  PERFORM public.require_super_admin();

  -- Look up package
  SELECT id INTO v_package_id FROM public.packages WHERE package_key = p_package_key;
  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Package not found: %', p_package_key
      USING ERRCODE = 'P0002';
  END IF;

  -- Check for existing active entitlement (avoid duplicates)
  SELECT id INTO v_entitlement_id
  FROM public.tenant_entitlements
  WHERE tenant_id = p_tenant_id
    AND package_id = v_package_id
    AND status = 'active'
  LIMIT 1;

  IF v_entitlement_id IS NOT NULL THEN
    -- Already exists, return existing
    RETURN v_entitlement_id;
  END IF;

  -- Create new entitlement
  INSERT INTO public.tenant_entitlements (
    tenant_id, package_id, status, billing_cycle, is_addon,
    current_period_start, current_period_end
  )
  VALUES (
    p_tenant_id, v_package_id, 'active', p_billing_cycle, p_is_addon,
    p_period_start, p_period_end
  )
  RETURNING id INTO v_entitlement_id;

  RETURN v_entitlement_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."backfill_legacy_event_payments"("dry_run" boolean DEFAULT true) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_settings public.event_payment_settings%ROWTYPE;
  v_event public.events%ROWTYPE;
  v_record public.event_payment_records%ROWTYPE;
  v_hub_item public.alumni_giving_items%ROWTYPE;
  v_hub_item_id uuid;
  v_items_created int := 0;
  v_items_updated int := 0;
  v_links_created int := 0;
  v_contributions_created int := 0;
  v_contributions_skipped int := 0;
  v_errors text[] := ARRAY[]::text[];
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR v_settings IN
    SELECT * FROM public.event_payment_settings
    ORDER BY created_at
  LOOP
    BEGIN
      SELECT * INTO v_event FROM public.events WHERE id = v_settings.event_id;
      IF NOT FOUND THEN
        v_errors := array_append(v_errors, 'Event not found for payment setting ' || v_settings.event_id::text);
        CONTINUE;
      END IF;

      SELECT * INTO v_hub_item
      FROM public.alumni_giving_items
      WHERE legacy_source_type = 'event_payment_settings'
        AND legacy_source_id = v_settings.event_id;

      IF FOUND THEN
        v_hub_item_id := v_hub_item.id;
        IF NOT dry_run THEN
          UPDATE public.alumni_giving_items
          SET title = COALESCE(v_event.title, v_hub_item.title) || ' — Contribution',
              description = COALESCE(v_event.description, v_event.short_description, v_hub_item.description),
              purpose_type = 'event_fee',
              goal_amount = COALESCE(v_settings.amount, v_hub_item.goal_amount),
              currency = COALESCE(v_settings.currency, v_hub_item.currency, 'INR'),
              payment_mode = COALESCE(
                CASE 
                  WHEN v_settings.payment_mode::text = 'provider' THEN 'manual'::public.alumni_giving_payment_mode
                  ELSE v_settings.payment_mode::text::public.alumni_giving_payment_mode
                END,
                v_hub_item.payment_mode, 'manual'
              ),
              manual_instructions = COALESCE(v_settings.manual_instructions, v_hub_item.manual_instructions),
              reference_label = COALESCE(v_settings.reference_label, v_hub_item.reference_label, 'Transaction Reference / UTR'),
              requires_proof = COALESCE(v_settings.requires_proof, v_hub_item.requires_proof, true),
              is_refundable = COALESCE(v_settings.is_refundable, v_hub_item.is_refundable, false),
              refund_policy = COALESCE(v_settings.refund_policy, v_hub_item.refund_policy),
              compliance_disclaimer = COALESCE(v_hub_item.compliance_disclaimer, v_default_disclaimer),
              status = CASE
                WHEN v_event.status = 'cancelled' THEN 'cancelled'::public.alumni_giving_item_status
                WHEN v_event.status = 'draft' THEN 'draft'::public.alumni_giving_item_status
                WHEN v_settings.payment_mode = 'none' THEN 'draft'::public.alumni_giving_item_status
                ELSE 'active'::public.alumni_giving_item_status
              END,
              starts_at = v_event.start_date,
              ends_at = v_event.end_date,
              updated_at = now()
          WHERE id = v_hub_item.id
          RETURNING * INTO v_hub_item;
          v_items_updated := v_items_updated + 1;
        END IF;
      ELSE
        IF dry_run THEN
          v_items_created := v_items_created + 1;
          v_hub_item_id := NULL;
        ELSE
          INSERT INTO public.alumni_giving_items (
            title, description, purpose_type, goal_amount, currency, payment_mode,
            manual_instructions, reference_label, requires_proof, is_refundable, refund_policy,
            compliance_disclaimer, status, starts_at, ends_at, created_by,
            legacy_source_type, legacy_source_id
          ) VALUES (
            COALESCE(v_event.title, 'Event') || ' — Contribution',
            COALESCE(v_event.description, v_event.short_description),
            'event_fee',
            v_settings.amount,
            COALESCE(v_settings.currency, 'INR'),
            COALESCE(
              CASE 
                WHEN v_settings.payment_mode::text = 'provider' THEN 'manual'::public.alumni_giving_payment_mode
                ELSE v_settings.payment_mode::text::public.alumni_giving_payment_mode
              END,
              'manual'
            ),
            v_settings.manual_instructions,
            COALESCE(v_settings.reference_label, 'Transaction Reference / UTR'),
            COALESCE(v_settings.requires_proof, true),
            COALESCE(v_settings.is_refundable, false),
            v_settings.refund_policy,
            v_default_disclaimer,
            CASE
              WHEN v_event.status = 'cancelled' THEN 'cancelled'::public.alumni_giving_item_status
              WHEN v_event.status = 'draft' THEN 'draft'::public.alumni_giving_item_status
              WHEN v_settings.payment_mode = 'none' THEN 'draft'::public.alumni_giving_item_status
              ELSE 'active'::public.alumni_giving_item_status
            END,
            v_event.start_date,
            v_event.end_date,
            auth.uid(),
            'event_payment_settings',
            v_settings.event_id
          )
          RETURNING * INTO v_hub_item;
          v_hub_item_id := v_hub_item.id;
          v_items_created := v_items_created + 1;
        END IF;
      END IF;

      IF dry_run THEN
        IF NOT EXISTS (
          SELECT 1 FROM public.alumni_giving_item_links l
          JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
          WHERE i.legacy_source_type = 'event_payment_settings'
            AND i.legacy_source_id = v_settings.event_id
            AND l.link_type = 'event'
            AND l.linked_entity_id = v_settings.event_id
        ) THEN
          v_links_created := v_links_created + 1;
        END IF;
      ELSE
        INSERT INTO public.alumni_giving_item_links (
          giving_item_id, link_type, linked_entity_id, is_primary, display_context
        ) VALUES (
          v_hub_item_id, 'event', v_settings.event_id, true, 'full'
        )
        ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;
        IF FOUND THEN
          v_links_created := v_links_created + 1;
        END IF;
      END IF;

      FOR v_record IN
        SELECT * FROM public.event_payment_records
        WHERE event_id = v_settings.event_id
        ORDER BY created_at
      LOOP
        IF EXISTS (
          SELECT 1 FROM public.alumni_giving_contributions
          WHERE legacy_source_type = 'event_payment_record'
            AND legacy_source_id = v_record.id
        ) THEN
          v_contributions_skipped := v_contributions_skipped + 1;
          CONTINUE;
        END IF;

        IF dry_run THEN
          v_contributions_created := v_contributions_created + 1;
        ELSE
          BEGIN
            INSERT INTO public.alumni_giving_contributions (
              giving_item_id, contributor_id, amount, currency, status,
              is_anonymous, proof_reference, proof_upload_url,
              submitted_at, verified_by, verified_at, verification_notes,
              legacy_source_type, legacy_source_id
            ) VALUES (
              v_hub_item_id,
              v_record.user_id,
              v_record.amount,
              v_record.currency,
              CASE v_record.status
                WHEN 'not_required' THEN 'not_required'::public.alumni_giving_contribution_status
                WHEN 'pending_payment' THEN 'pending'::public.alumni_giving_contribution_status
                WHEN 'payment_submitted' THEN 'payment_submitted'::public.alumni_giving_contribution_status
                WHEN 'admin_verified' THEN 'admin_verified'::public.alumni_giving_contribution_status
                WHEN 'confirmed' THEN 'confirmed'::public.alumni_giving_contribution_status
                WHEN 'failed' THEN 'failed'::public.alumni_giving_contribution_status
                WHEN 'cancelled' THEN 'cancelled'::public.alumni_giving_contribution_status
                WHEN 'refunded' THEN 'refunded'::public.alumni_giving_contribution_status
                ELSE 'pending'::public.alumni_giving_contribution_status
              END,
              false,
              v_record.proof_reference,
              v_record.proof_upload_url,
              v_record.submitted_at,
              v_record.verified_by,
              v_record.verified_at,
              v_record.verification_notes,
              'event_payment_record',
              v_record.id
            );
            v_contributions_created := v_contributions_created + 1;
          EXCEPTION WHEN OTHERS THEN
            v_errors := array_append(v_errors, 'Record ' || v_record.id::text || ': ' || SQLERRM);
          END;
        END IF;
      END LOOP;
    EXCEPTION WHEN OTHERS THEN
      v_errors := array_append(v_errors, 'Setting ' || v_settings.event_id::text || ': ' || SQLERRM);
    END;
  END LOOP;

  IF NOT dry_run THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, actor_id, actor_role, action_code, action_label,
      new_values, source
    ) VALUES (
      NULL, auth.uid(), public.get_user_role(auth.uid()),
      'backfill_event_payments', 'Backfilled legacy event payments into hub',
      jsonb_build_object(
        'items_created', v_items_created,
        'items_updated', v_items_updated,
        'links_created', v_links_created,
        'contributions_created', v_contributions_created,
        'contributions_skipped', v_contributions_skipped,
        'errors', v_errors
      ),
      'historical_backfill'
    );
  END IF;

  RETURN jsonb_build_object(
    'dry_run', dry_run,
    'items_created', v_items_created,
    'items_updated', v_items_updated,
    'links_created', v_links_created,
    'contributions_created', v_contributions_created,
    'contributions_skipped', v_contributions_skipped,
    'errors', v_errors,
    'timestamp', now()
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."backfill_legacy_group_campaigns"("dry_run" boolean DEFAULT true) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_group public.groups%ROWTYPE;
  v_contribution public.campaign_contributions%ROWTYPE;
  v_hub_item public.alumni_giving_items%ROWTYPE;
  v_hub_item_id uuid;
  v_items_created int := 0;
  v_items_updated int := 0;
  v_links_created int := 0;
  v_contributions_created int := 0;
  v_contributions_skipped int := 0;
  v_errors text[] := ARRAY[]::text[];
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR v_campaign IN
    SELECT * FROM public.group_campaigns
    ORDER BY created_at
  LOOP
    BEGIN
      SELECT * INTO v_group FROM public.groups WHERE id = v_campaign.group_id;
      IF NOT FOUND THEN
        v_errors := array_append(v_errors, 'Group not found for campaign ' || v_campaign.id::text);
        CONTINUE;
      END IF;

      SELECT * INTO v_hub_item
      FROM public.alumni_giving_items
      WHERE legacy_source_type = 'group_campaign'
        AND legacy_source_id = v_campaign.id;

      IF FOUND THEN
        v_hub_item_id := v_hub_item.id;
        IF NOT dry_run THEN
          UPDATE public.alumni_giving_items
          SET title = COALESCE(v_campaign.title, v_hub_item.title),
              description = COALESCE(v_campaign.description, v_hub_item.description),
              purpose_type = 'group_campaign',
              goal_amount = COALESCE(v_campaign.goal_amount, v_hub_item.goal_amount),
              currency = COALESCE(v_campaign.currency, v_hub_item.currency, 'INR'),
              payment_mode = 'manual',
              compliance_disclaimer = COALESCE(v_campaign.compliance_disclaimer, v_hub_item.compliance_disclaimer, v_default_disclaimer),
              allow_anonymous = COALESCE(v_campaign.allow_anonymous, v_hub_item.allow_anonymous, false),
              status = COALESCE(v_campaign.status::text, v_hub_item.status::text)::public.alumni_giving_item_status,
              starts_at = v_campaign.starts_at,
              ends_at = v_campaign.ends_at,
              updated_at = now()
          WHERE id = v_hub_item.id
          RETURNING * INTO v_hub_item;
          v_items_updated := v_items_updated + 1;
        END IF;
      ELSE
        IF dry_run THEN
          v_items_created := v_items_created + 1;
          v_hub_item_id := NULL;
        ELSE
          INSERT INTO public.alumni_giving_items (
            title, description, purpose_type, goal_amount, currency, payment_mode,
            compliance_disclaimer, allow_anonymous, status, starts_at, ends_at, created_by,
            legacy_source_type, legacy_source_id
          ) VALUES (
            v_campaign.title,
            v_campaign.description,
            'group_campaign',
            v_campaign.goal_amount,
            COALESCE(v_campaign.currency, 'INR'),
            'manual',
            COALESCE(v_campaign.compliance_disclaimer, v_default_disclaimer),
            COALESCE(v_campaign.allow_anonymous, false),
            COALESCE(v_campaign.status::text, 'draft')::public.alumni_giving_item_status,
            v_campaign.starts_at,
            v_campaign.ends_at,
            auth.uid(),
            'group_campaign',
            v_campaign.id
          )
          RETURNING * INTO v_hub_item;
          v_hub_item_id := v_hub_item.id;
          v_items_created := v_items_created + 1;
        END IF;
      END IF;

      IF dry_run THEN
        IF NOT EXISTS (
          SELECT 1 FROM public.alumni_giving_item_links l
          JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
          WHERE i.legacy_source_type = 'group_campaign'
            AND i.legacy_source_id = v_campaign.id
            AND l.link_type = 'group'
            AND l.linked_entity_id = v_campaign.group_id
        ) THEN
          v_links_created := v_links_created + 1;
        END IF;
      ELSE
        INSERT INTO public.alumni_giving_item_links (
          giving_item_id, link_type, linked_entity_id, is_primary, display_context
        ) VALUES (
          v_hub_item_id, 'group', v_campaign.group_id, true, 'full'
        )
        ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;
        IF FOUND THEN
          v_links_created := v_links_created + 1;
        END IF;
      END IF;

      FOR v_contribution IN
        SELECT * FROM public.campaign_contributions
        WHERE campaign_id = v_campaign.id
        ORDER BY created_at
      LOOP
        IF EXISTS (
          SELECT 1 FROM public.alumni_giving_contributions
          WHERE legacy_source_type = 'campaign_contribution'
            AND legacy_source_id = v_contribution.id
        ) THEN
          v_contributions_skipped := v_contributions_skipped + 1;
          CONTINUE;
        END IF;

        IF dry_run THEN
          v_contributions_created := v_contributions_created + 1;
        ELSE
          BEGIN
            INSERT INTO public.alumni_giving_contributions (
              giving_item_id, contributor_id, amount, currency, status,
              is_anonymous, contributor_note, proof_reference, proof_upload_url,
              submitted_at, verified_by, verified_at, verification_notes,
              legacy_source_type, legacy_source_id
            ) VALUES (
              v_hub_item_id,
              v_contribution.contributor_id,
              v_contribution.amount,
              v_contribution.currency,
              COALESCE(v_contribution.status::text, 'pending')::public.alumni_giving_contribution_status,
              COALESCE(v_contribution.is_anonymous, false),
              v_contribution.donor_note,
              v_contribution.proof_reference,
              v_contribution.proof_upload_url,
              v_contribution.submitted_at,
              v_contribution.verified_by,
              v_contribution.verified_at,
              v_contribution.verification_notes,
              'campaign_contribution',
              v_contribution.id
            );
            v_contributions_created := v_contributions_created + 1;
          EXCEPTION WHEN OTHERS THEN
            v_errors := array_append(v_errors, 'Contribution ' || v_contribution.id::text || ': ' || SQLERRM);
            v_contributions_skipped := v_contributions_skipped + 1;
          END;
        END IF;
      END LOOP;

    EXCEPTION WHEN OTHERS THEN
      v_errors := array_append(v_errors, 'Campaign ' || v_campaign.id::text || ': ' || SQLERRM);
    END;
  END LOOP;

  IF NOT dry_run THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, actor_id, actor_role, action_code, action_label,
      new_values, source
    ) VALUES (
      NULL, auth.uid(), public.get_user_role(auth.uid()),
      'backfill_group_campaigns', 'Backfilled legacy group campaigns into hub',
      jsonb_build_object(
        'items_created', v_items_created,
        'items_updated', v_items_updated,
        'links_created', v_links_created,
        'contributions_created', v_contributions_created,
        'contributions_skipped', v_contributions_skipped,
        'errors', v_errors
      ),
      'historical_backfill'
    );
  END IF;

  RETURN jsonb_build_object(
    'dry_run', dry_run,
    'items_created', v_items_created,
    'items_updated', v_items_updated,
    'links_created', v_links_created,
    'contributions_created', v_contributions_created,
    'contributions_skipped', v_contributions_skipped,
    'errors', v_errors,
    'timestamp', now()
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."bulk_set_application_status"("p_application_ids" "uuid"[], "p_status" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_app_id UUID;
    v_job_id UUID;
    v_succeeded_ids UUID[] := '{}';
    v_failed_ids UUID[] := '{}';
    v_failed_errors TEXT[] := '{}';
    v_success_count INT := 0;
    v_fail_count INT := 0;
BEGIN
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated', 'succeeded_count', 0, 'failed_count', 0);
    END IF;
    IF p_status NOT IN ('submitted', 'under_review', 'shortlisted', 'interviewing', 'offered', 'hired', 'rejected', 'withdrawn') THEN
        RETURN jsonb_build_object('success', false, 'error', 'Invalid status value', 'succeeded_count', 0, 'failed_count', COALESCE(array_length(p_application_ids, 1),0));
    END IF;
    IF array_length(p_application_ids, 1) IS NULL OR array_length(p_application_ids, 1) = 0 THEN
        RETURN jsonb_build_object('success', true, 'message', 'No applications to update', 'succeeded_count', 0, 'failed_count', 0, 'succeeded_ids', v_succeeded_ids, 'failed_ids', v_failed_ids);
    END IF;

    FOREACH v_app_id IN ARRAY p_application_ids LOOP
      BEGIN
        SELECT ja.job_id INTO v_job_id FROM public.job_applications ja WHERE ja.id = v_app_id;
        IF v_job_id IS NULL THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id); v_failed_errors := array_append(v_failed_errors, 'Application not found'); v_fail_count := v_fail_count + 1; CONTINUE;
        END IF;
        IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id); v_failed_errors := array_append(v_failed_errors, 'Not authorized to update this application'); v_fail_count := v_fail_count + 1; CONTINUE;
        END IF;
        UPDATE public.job_applications SET status = p_status, updated_at = now(), last_status_changed_at = now(), status_changed_by = v_user_id WHERE id = v_app_id;
        v_succeeded_ids := array_append(v_succeeded_ids, v_app_id); v_success_count := v_success_count + 1;
      EXCEPTION WHEN OTHERS THEN
        v_failed_ids := array_append(v_failed_ids, v_app_id); v_failed_errors := array_append(v_failed_errors, SQLERRM); v_fail_count := v_fail_count + 1;
      END;
    END LOOP;

    RETURN jsonb_build_object('success', v_fail_count = 0, 'message', CASE WHEN v_fail_count = 0 THEN format('Updated %s applications to %s', v_success_count, p_status) WHEN v_success_count = 0 THEN format('Failed to update all %s applications', v_fail_count) ELSE format('%s updated, %s failed', v_success_count, v_fail_count) END, 'succeeded_count', v_success_count, 'failed_count', v_fail_count, 'succeeded_ids', v_succeeded_ids, 'failed_ids', v_failed_ids, 'failed_errors', v_failed_errors, 'status', p_status);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."calculate_profile_completeness_score"("p_user_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
    v_profile record;
    v_score integer := 0;
    v_filled text[] := '{}';
    v_missing text[] := '{}';
    v_suggestions jsonb := '[]'::jsonb;
    v_skills_count integer := 0;
BEGIN
    IF p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
      RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
    END IF;
    -- Fetch the profile
    SELECT * INTO v_profile
    FROM public.profiles
    WHERE id = p_user_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'score', 0,
            'filled_fields', '[]'::text[],
            'missing_fields', '[]'::text[],
            'suggestions', '[]'::jsonb
        );
    END IF;

    -- ============================================================
    -- Weighted scoring (total = 100 points)
    -- ============================================================
    -- Core identity (35 points):
    --   first_name + last_name: 5 pts
    --   avatar_url: 5 pts
    --   graduation_year: 5 pts
    --   department: 5 pts
    --   degree_program: 5 pts
    --   headline: 5 pts
    --   bio: 5 pts
    --
    -- Career (25 points):
    --   current_job_title: 5 pts
    --   company_name: 5 pts
    --   industry: 5 pts
    --   location: 5 pts
    --   years_experience: 5 pts
    --
    -- Skills (15 points):
    --   skills (array): 15 pts (if >= 3 skills), 5 pts (if 1-2), 0 (if empty)
    --
    -- Contact & Links (15 points):
    --   phone: 5 pts
    --   linkedin_url: 5 pts
    --   resume_url: 5 pts
    --
    -- Social (10 points):
    --   linkedin_url already counted above
    --   twitter_url: 3 pts
    --   website_url: 3 pts
    --   (remaining 4 pts from linkedin quality)
    -- ============================================================

    -- Core identity (35 points)
    IF v_profile.first_name IS NOT NULL AND v_profile.first_name != '' AND
       v_profile.last_name IS NOT NULL AND v_profile.last_name != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'name');
    ELSE
        v_missing := array_append(v_missing, 'name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'name', 'label', 'Add your name', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.avatar_url IS NOT NULL AND v_profile.avatar_url != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'avatar');
    ELSE
        v_missing := array_append(v_missing, 'avatar');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'avatar', 'label', 'Add a profile photo', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.graduation_year IS NOT NULL THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'graduation_year');
    ELSE
        v_missing := array_append(v_missing, 'graduation_year');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'graduation_year', 'label', 'Set your graduation year', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.department IS NOT NULL AND v_profile.department != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'department');
    ELSE
        v_missing := array_append(v_missing, 'department');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'department', 'label', 'Select your department', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.degree_program IS NOT NULL AND v_profile.degree_program != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'degree_program');
    ELSE
        v_missing := array_append(v_missing, 'degree_program');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'degree_program', 'label', 'Add your degree program', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.headline IS NOT NULL AND v_profile.headline != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'headline');
    ELSE
        v_missing := array_append(v_missing, 'headline');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'headline', 'label', 'Add a professional headline', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.bio IS NOT NULL AND v_profile.bio != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'bio');
    ELSE
        v_missing := array_append(v_missing, 'bio');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'bio', 'label', 'Write a short bio', 'points', 5, 'action', 'profile');
    END IF;

    -- Career (25 points)
    IF v_profile.current_job_title IS NOT NULL AND v_profile.current_job_title != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'current_job_title');
    ELSE
        v_missing := array_append(v_missing, 'current_job_title');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'current_job_title', 'label', 'Add your current job title', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.company_name IS NOT NULL AND v_profile.company_name != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'company_name');
    ELSE
        v_missing := array_append(v_missing, 'company_name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'company_name', 'label', 'Add your company name', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.industry IS NOT NULL AND v_profile.industry != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'industry');
    ELSE
        v_missing := array_append(v_missing, 'industry');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'industry', 'label', 'Select your industry', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.location IS NOT NULL AND v_profile.location != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'location');
    ELSE
        v_missing := array_append(v_missing, 'location');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'location', 'label', 'Add your location', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.years_experience IS NOT NULL THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'years_experience');
    ELSE
        v_missing := array_append(v_missing, 'years_experience');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'years_experience', 'label', 'Add years of experience', 'points', 5, 'action', 'profile');
    END IF;

    -- Skills (15 points)
    v_skills_count := COALESCE(
        CASE
            WHEN jsonb_typeof(v_profile.skills) = 'array' THEN
                jsonb_array_length(v_profile.skills)
            ELSE 0
        END, 0);

    IF v_skills_count >= 3 THEN
        v_score := v_score + 15;
        v_filled := array_append(v_filled, 'skills');
    ELSIF v_skills_count >= 1 THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'skills_partial');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'skills', 'label', 'Add ' || (3 - v_skills_count) || ' more skills to reach 15 points', 'points', 10, 'action', 'skills');
    ELSE
        v_missing := array_append(v_missing, 'skills');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'skills', 'label', 'Add at least 3 skills', 'points', 15, 'action', 'skills');
    END IF;

    -- Contact & Links (15 points)
    IF v_profile.phone IS NOT NULL AND v_profile.phone != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'phone');
    ELSE
        v_missing := array_append(v_missing, 'phone');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'phone', 'label', 'Add your phone number', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.linkedin_url IS NOT NULL AND v_profile.linkedin_url != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'linkedin');
    ELSE
        v_missing := array_append(v_missing, 'linkedin');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'linkedin', 'label', 'Connect your LinkedIn', 'points', 5, 'action', 'linkedin');
    END IF;

    IF v_profile.resume_url IS NOT NULL AND v_profile.resume_url != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'resume');
    ELSE
        v_missing := array_append(v_missing, 'resume');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'resume', 'label', 'Upload your resume', 'points', 5, 'action', 'resume');
    END IF;

    -- Social (10 points: remaining from 100 total)
    IF v_profile.twitter_url IS NOT NULL AND v_profile.twitter_url != '' THEN
        v_score := v_score + 3;
        v_filled := array_append(v_filled, 'twitter');
    END IF;

    IF v_profile.website_url IS NOT NULL AND v_profile.website_url != '' THEN
        v_score := v_score + 3;
        v_filled := array_append(v_filled, 'website');
    END IF;

    -- Cap at 100
    IF v_score > 100 THEN
        v_score := 100;
    END IF;

    -- Sort suggestions by points descending (show highest-impact first)
    v_suggestions := (
        SELECT jsonb_agg(elem ORDER BY (elem->>'points')::int DESC)
        FROM jsonb_array_elements(v_suggestions) AS elem
    );

    RETURN jsonb_build_object(
        'score', v_score,
        'filled_fields', to_jsonb(v_filled),
        'missing_fields', to_jsonb(v_missing),
        'suggestions', COALESCE(v_suggestions, '[]'::jsonb),
        'skills_count', v_skills_count
    );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."cancel_mentorship_session"("p_request_id" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_req RECORD;
  v_result JSONB;
  v_other_party_id UUID;
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_is_admin boolean;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT mr.* INTO v_req FROM public.mentorship_requests mr WHERE mr.id = p_request_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'mentorship_request_not_found';
  END IF;

  v_is_mentor := (v_user_id = v_req.mentor_id);
  v_is_mentee := (v_user_id = v_req.mentee_id);
  v_is_admin  := public.is_site_admin();

  IF NOT (v_is_mentor OR v_is_mentee OR v_is_admin) THEN
    RAISE EXCEPTION 'not_authorized' USING ERRCODE = '42501', MESSAGE = 'You are not a participant in this mentorship request.';
  END IF;

  IF v_req.is_video_session_scheduled IS NOT TRUE THEN
    RAISE EXCEPTION 'session_not_scheduled' USING ERRCODE = 'P0001', MESSAGE = 'This session is not currently scheduled.';
  END IF;

  IF p_reason IS NULL OR length(trim(p_reason)) < 10 THEN
    RAISE EXCEPTION 'reason_required' USING ERRCODE = 'P0001', MESSAGE = 'Please provide a detailed reason (minimum 10 characters).';
  END IF;

  UPDATE public.mentorship_requests
     SET is_video_session_scheduled = false, updated_at = now()
   WHERE id = p_request_id;

  PERFORM public.log_mentorship_audit(
    v_user_id,
    CASE WHEN v_is_mentor THEN 'mentor' WHEN v_is_mentee THEN 'mentee' ELSE 'admin' END,
    'mentorship_session', p_request_id, 'session_cancelled',
    NULL, NULL, p_reason,
    jsonb_build_object(
      'old_scheduled_start_time', v_req.scheduled_start_time,
      'old_scheduled_end_time', v_req.scheduled_end_time,
      'old_meeting_url', v_req.meeting_url,
      'other_party_id', CASE WHEN v_is_mentor THEN v_req.mentee_id WHEN v_is_mentee THEN v_req.mentor_id ELSE NULL END
    )
  );

  BEGIN
    v_other_party_id := CASE WHEN v_is_mentor THEN v_req.mentee_id WHEN v_is_mentee THEN v_req.mentor_id ELSE NULL END;
    IF v_other_party_id IS NOT NULL THEN
      PERFORM public.create_notification(
        v_other_party_id, 'mentorship_session_cancelled',
        'Mentorship Session Cancelled',
        COALESCE('Your scheduled mentorship session has been cancelled. Reason: ' || p_reason, 'Your scheduled mentorship session has been cancelled.'),
        '/mentorship',
        jsonb_build_object('request_id', p_request_id, 'cancelled_by', v_user_id, 'reason', p_reason)
      );
    END IF;
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  SELECT jsonb_build_object('success', true, 'mentorship_request_id', p_request_id, 'message', 'Session cancelled successfully', 'reason', p_reason) INTO v_result;
  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."cancel_recurring_schedule"("p_schedule_id" "uuid") RETURNS "public"."alumni_giving_recurring_schedules"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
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


CREATE OR REPLACE FUNCTION "public"."check_account_lockout"("p_email" "text") RETURNS TABLE("is_locked" boolean, "remaining_seconds" integer, "failed_count" bigint)
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT
    COALESCE(locked_until > now(), false) AS is_locked,
    GREATEST(0, EXTRACT(EPOCH FROM (COALESCE(locked_until, now()) - now()))::integer) AS remaining_seconds,
    COALESCE(attempt_count, 0)::bigint AS failed_count
  FROM failed_login_attempts
  WHERE email = lower(p_email)
  LIMIT 1;
$$;


CREATE OR REPLACE FUNCTION "public"."check_job_posting_rate_limit"() RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_count integer;
  v_max_per_day integer := 10; -- Max jobs per day per user
BEGIN
  SELECT count(*) INTO v_count
  FROM jobs
  WHERE (posted_by = auth.uid() OR created_by = auth.uid())
    AND created_at > now() - interval '24 hours';
  
  RETURN v_count < v_max_per_day;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."check_password_history"("p_password_hash" "text", "p_history_count" integer DEFAULT 5) RETURNS boolean
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT NOT EXISTS(
    SELECT 1 FROM password_history
    WHERE user_id = auth.uid()
      AND password_hash = p_password_hash
    ORDER BY created_at DESC
    LIMIT p_history_count
  );
$$;


CREATE OR REPLACE FUNCTION public.check_phone_taken(p_phone text, p_exclude_user_id uuid DEFAULT NULL::uuid)
 RETURNS boolean
 LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS(
    SELECT 1 FROM public.profiles p
    WHERE p.phone = p_phone
      AND (p_exclude_user_id IS NULL OR p.id != p_exclude_user_id)
      AND p.is_deleted = false
      AND p.tenant_id = public.current_tenant_id()
  );
$function$;


CREATE OR REPLACE FUNCTION "public"."check_student_eligibility"("p_placement_drive_id" "uuid" DEFAULT NULL::"uuid", "p_job_id" "uuid" DEFAULT NULL::"uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_profile public.student_placement_profiles%ROWTYPE;
    v_rule public.placement_eligibility_rules%ROWTYPE;
    v_user_role text;
    v_user_status text;
    v_profile_id uuid;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN false;
    END IF;

    SELECT id, role::text, approval_status
    INTO v_profile_id, v_user_role, v_user_status
    FROM public.profiles
    WHERE id = auth.uid();

    IF COALESCE(v_user_role, '') NOT IN ('student', 'alumni') OR v_user_status != 'approved'::profile_approval_status THEN
        RETURN false;
    END IF;

    SELECT *
    INTO v_profile
    FROM public.student_placement_profiles
    WHERE profile_id = v_profile_id;

    IF NOT EXISTS (
        SELECT 1 FROM public.placement_eligibility_rules r
        WHERE r.is_active = true
          AND (p_placement_drive_id IS NULL OR r.placement_drive_id = p_placement_drive_id)
          AND (p_job_id IS NULL OR r.job_id = p_job_id)
    ) THEN
        RETURN true;
    END IF;

    FOR v_rule IN
        SELECT *
        FROM public.placement_eligibility_rules r
        WHERE r.is_active = true
          AND (p_placement_drive_id IS NULL OR r.placement_drive_id = p_placement_drive_id)
          AND (p_job_id IS NULL OR r.job_id = p_job_id)
    LOOP
        IF v_rule.min_cgpa IS NOT NULL AND (v_profile.cgpa IS NULL OR v_profile.cgpa < v_rule.min_cgpa) THEN
            RETURN false;
        END IF;
        IF v_rule.max_backlogs IS NOT NULL THEN
            IF v_profile.backlog_status = 'active' AND v_rule.max_backlogs < 1 THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_departments <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = v_profile_id
                  AND p.department = ANY (v_rule.eligible_departments)
            ) THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_batches <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = v_profile_id
                  AND p.batch = ANY (v_rule.eligible_batches)
            ) THEN
                RETURN false;
            END IF;
        END IF;
    END LOOP;

    RETURN true;
END $$;


CREATE OR REPLACE FUNCTION "public"."clear_failed_logins"("p_email" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
BEGIN
  DELETE FROM failed_login_attempts WHERE email = lower(trim(p_email));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."confirm_alumni_giving_contribution"("p_contribution_id" "uuid") RETURNS "public"."alumni_giving_contributions"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_old_status public.alumni_giving_contribution_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_contribution FROM public.alumni_giving_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  IF v_contribution.contributor_id = auth.uid() THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, contribution_id, actor_id, actor_role,
      action_code, action_label, metadata, source
    ) VALUES (
      v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
      'self_confirmation_attempt_blocked', 'Self-confirmation attempt blocked',
      jsonb_build_object('reason', 'Confirmer cannot confirm their own contribution'),
      'rpc'
    );
    RETURN NULL;
  END IF;

  IF v_contribution.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm contributions with status admin_verified. Current: %', v_contribution.status;
  END IF;

  v_old_status := v_contribution.status;

  UPDATE public.alumni_giving_contributions
  SET status = 'confirmed',
      verified_by = auth.uid(),
      verified_at = now(),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role,
    action_code, action_label, old_values, new_values, source
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_confirmed', 'Contribution confirmed by admin',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', 'confirmed', 'verified_by', auth.uid()),
    'rpc'
  );

  RETURN v_contribution;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."confirm_event_payment"("p_payment_id" "uuid") RETURNS "public"."event_payment_records"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_record FROM public.event_payment_records WHERE id = p_payment_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment record not found';
  END IF;
  IF v_record.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm admin_verified payments. Current: %', v_record.status;
  END IF;

  -- SELF-VERIFICATION BLOCK — must happen before any writes
  IF auth.uid() = v_record.user_id THEN
    RAISE EXCEPTION 'You cannot confirm your own payment';
  END IF;

  v_old_status := v_record.status;

  UPDATE public.event_payment_records
  SET status = 'confirmed', updated_at = now()
  WHERE id = p_payment_id
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_confirmed', 'Event payment confirmed',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', 'confirmed'), 'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id)
  );

  RETURN v_record;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."connection_accept"("p_connection_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_me   uuid := auth.uid();
  v_conn public.connections%ROWTYPE;
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_conn
  FROM public.connections
  WHERE id = p_connection_id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Connection request not found' USING ERRCODE = '22003';
  END IF;

  -- Only the recipient can accept
  IF v_conn.recipient_id != v_me THEN
    RAISE EXCEPTION 'Only the recipient can accept a connection request' USING ERRCODE = '42501';
  END IF;

  IF v_conn.status != 'pending' THEN
    RAISE EXCEPTION 'Connection request is not pending (current status: %)', v_conn.status
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.connections
  SET status = 'accepted', updated_at = now()
  WHERE id = p_connection_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."create_alumni_giving_item"("p_title" "text", "p_description" "text" DEFAULT NULL::"text", "p_purpose_type" "text" DEFAULT 'institution_general'::"text", "p_goal_amount" numeric DEFAULT NULL::numeric, "p_currency" "text" DEFAULT 'INR'::"text", "p_payment_mode" "text" DEFAULT 'manual'::"text", "p_manual_instructions" "text" DEFAULT NULL::"text", "p_reference_label" "text" DEFAULT 'Transaction Reference / UTR'::"text", "p_requires_proof" boolean DEFAULT true, "p_is_refundable" boolean DEFAULT false, "p_refund_policy" "text" DEFAULT NULL::"text", "p_allow_anonymous" boolean DEFAULT false, "p_allow_students" boolean DEFAULT false, "p_allow_employers" boolean DEFAULT false, "p_compliance_disclaimer" "text" DEFAULT NULL::"text", "p_starts_at" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_ends_at" timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS "public"."alumni_giving_items"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required to create giving items';
  END IF;
  INSERT INTO public.alumni_giving_items (
    title, description, purpose_type, goal_amount, currency, payment_mode,
    manual_instructions, reference_label, requires_proof, is_refundable, refund_policy,
    allow_anonymous, allow_students, allow_employers,
    compliance_disclaimer, status, starts_at, ends_at, created_by
  ) VALUES (
    p_title, p_description, p_purpose_type::public.alumni_giving_item_purpose_type,
    p_goal_amount, p_currency, p_payment_mode::public.alumni_giving_payment_mode,
    p_manual_instructions, COALESCE(p_reference_label, 'Transaction Reference / UTR'),
    COALESCE(p_requires_proof, true), COALESCE(p_is_refundable, false), p_refund_policy,
    COALESCE(p_allow_anonymous, false), COALESCE(p_allow_students, false), COALESCE(p_allow_employers, false),
    COALESCE(p_compliance_disclaimer, v_default_disclaimer), 'draft', p_starts_at, p_ends_at, auth.uid()
  )
  RETURNING * INTO v_item;
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label, new_values, source
  ) VALUES (
    v_item.id, auth.uid(), public.get_user_role(auth.uid()),
    'item_created', 'Alumni giving item created',
    jsonb_build_object('title', v_item.title, 'purpose_type', v_item.purpose_type, 'status', v_item.status),
    'rpc'
  );
  RETURN v_item;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."create_event_safe"("p_event_data" "jsonb") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_new_id      uuid;
  v_now         timestamptz := now();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role FROM public.profiles WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can create events' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.events (
    title, description, long_description, category, event_type,
    start_date, end_date, registration_deadline, venue, address, virtual_link,
    max_attendees, cost, price, has_cost, sponsor_info, tags, agenda,
    requirements, amenities, is_published, is_public, approval_status,
    organizer_id, creator_id, created_by, user_id,
    organizer_name, organizer_email, organizer_phone,
    allow_volunteering, allow_waitlist, featured_image_url, featured_image_path,
    created_at, updated_at
  ) VALUES (
    COALESCE(p_event_data->>'title', ''),
    COALESCE(p_event_data->>'description', ''),
    COALESCE(p_event_data->>'long_description', p_event_data->>'longDescription', null),
    COALESCE(p_event_data->>'category', 'networking'),
    COALESCE(p_event_data->>'event_type', p_event_data->>'type', 'in-person'),
    COALESCE((p_event_data->>'start_date')::timestamptz, v_now),
    COALESCE((p_event_data->>'end_date')::timestamptz, v_now),
    NULLIF((p_event_data->>'registration_deadline')::timestamptz, NULL),
    COALESCE(p_event_data->>'venue', ''),
    COALESCE(p_event_data->>'address', ''),
    COALESCE(p_event_data->>'virtual_link', p_event_data->>'virtualLink', null),
    NULLIF((p_event_data->>'max_attendees')::int, NULL),
    COALESCE(p_event_data->>'cost', '0'),
    NULLIF((p_event_data->>'price')::numeric, NULL),
    COALESCE((p_event_data->>'has_cost')::boolean, false),
    COALESCE(p_event_data->>'sponsor_info', p_event_data->>'sponsorInfo', null),
    CASE WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags')) WHEN p_event_data->>'tags' IS NOT NULL THEN string_to_array(p_event_data->>'tags', ',') ELSE NULL END,
    CASE WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda' WHEN p_event_data->>'agenda' IS NOT NULL THEN p_event_data->'agenda' ELSE NULL END,
    CASE WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements')) ELSE NULL END,
    CASE WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities')) ELSE NULL END,
    COALESCE((p_event_data->>'is_published')::boolean, true),
    COALESCE((p_event_data->>'is_public')::boolean, true),
    COALESCE((p_event_data->>'approval_status')::approval_status, 'pending'::approval_status),
    COALESCE(NULLIF((p_event_data->>'organizer_id')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'creator_id')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'created_by')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'user_id')::uuid, NULL), v_caller_id),
    COALESCE(p_event_data->>'organizer_name', ''),
    COALESCE(p_event_data->>'organizer_email', ''),
    COALESCE(p_event_data->>'organizer_phone', ''),
    COALESCE((p_event_data->>'allow_volunteering')::boolean, false),
    COALESCE((p_event_data->>'allow_waitlist')::boolean, false),
    NULLIF(p_event_data->>'featured_image_url', ''),
    NULLIF(p_event_data->>'featured_image_path', ''),
    v_now, v_now
  )
  RETURNING id INTO v_new_id;

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (
    v_caller_id, 'create_event', 'event', v_new_id,
    'Admin created event via RPC',
    jsonb_build_object('title', p_event_data->>'title', 'created_by_role', v_caller_role)
  );

  RETURN jsonb_build_object('id', v_new_id);
END;
$$;


CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_slug text;
  v_existing uuid;
  v_profile_exists boolean;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Caller must have a profile row (standard signup creates one)
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_user_id) INTO v_profile_exists;
  IF NOT v_profile_exists THEN
    RAISE EXCEPTION 'User profile not found. Complete signup before creating an institution.' USING ERRCODE = '23503';
  END IF;

  -- Normalize and validate slug
  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  v_tenant_id := gen_random_uuid();

  INSERT INTO public.tenants (
    id,
    name,
    slug,
    domain,
    plan,
    status,
    primary_color,
    logo_url,
    settings
  ) VALUES (
    v_tenant_id,
    p_name,
    v_slug,
    p_domain,
    'starter',
    'active',
    p_primary_color,
    p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now())
  );

  -- Seed default tenant customizations for the setup wizard to mutate
  INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
  VALUES
    (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color)),
    (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', '#111b2e')),
    (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
  ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
    value = EXCLUDED.value,
    updated_at = now();

  -- Switch user's default membership to the new institution. First, demote any
  -- existing default memberships.
  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_default, is_active)
  VALUES (v_tenant_id, v_user_id, 'admin', true, true)
  ON CONFLICT (tenant_id, user_id) DO UPDATE SET
    role = 'admin',
    is_default = true,
    is_active = true,
    updated_at = now();

  -- Align profiles.tenant_id with the new current tenant so RLS remains consistent
  UPDATE public.profiles
  SET tenant_id = v_tenant_id,
      updated_at = now()
  WHERE id = v_user_id;

  RETURN v_tenant_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."create_job_alert"("p_alert_name" "text", "p_keywords" "text"[], "p_location" "text" DEFAULT NULL::"text", "p_job_type" "text" DEFAULT NULL::"text", "p_experience_level" "text" DEFAULT NULL::"text", "p_min_salary" integer DEFAULT NULL::integer, "p_max_salary" integer DEFAULT NULL::integer, "p_frequency" "text" DEFAULT 'weekly'::"text", "p_is_active" boolean DEFAULT true) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$ DECLARE v_user_id UUID := auth.uid(); v_result UUID; BEGIN IF NOT public.require_plan_tier(v_user_id, ARRAY['plus', 'enterprise']) THEN RETURN jsonb_build_object('success', false, 'error', 'Upgrade to Plus plan required to create job alerts'); END IF; IF (SELECT COUNT(*) FROM public.job_alerts WHERE user_id = v_user_id) >= 10 THEN RETURN jsonb_build_object('success', false, 'error', 'Maximum 10 job alerts allowed. Delete an existing alert first.'); END IF; INSERT INTO public.job_alerts (user_id, alert_name, keywords, location, job_type, experience_level, min_salary, max_salary, frequency, is_active) VALUES (v_user_id, p_alert_name, p_keywords, p_location, p_job_type, p_experience_level, p_min_salary, p_max_salary, p_frequency, p_is_active) RETURNING id INTO v_result; RETURN jsonb_build_object('success', true, 'alert_id', v_result); END; $$;


CREATE OR REPLACE FUNCTION "public"."create_job_validated"("p_job_data" "jsonb") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $_$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_is_employer_approved boolean;
  v_job_id uuid;
  v_title text;
  v_company_name text;
  v_location text;
  v_job_type text;
  v_description text;
  v_requirements text;
  v_salary_range text;
  v_salary_min bigint;
  v_salary_max bigint;
  v_application_url text;
  v_deadline timestamptz;
  v_skills text[];
  v_contact_name text;
  v_contact_email text;
  v_contact_phone text;
  v_logo_url text;
BEGIN
  -- Get current user
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;
  
  -- Check if user is blocked
  IF is_user_blocked(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked');
  END IF;
  
  -- Check admin or approved employer
  v_is_admin := fc_is_admin();
  v_is_employer_approved := fc_is_employer_approved(v_user_id);
  
  IF NOT v_is_admin AND NOT v_is_employer_approved THEN
    RETURN jsonb_build_object('success', false, 'error', 'You must be an approved employer to post jobs');
  END IF;
  
  -- Check rate limit
  IF NOT check_job_posting_rate_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Maximum 10 jobs per day.');
  END IF;
  
  -- Extract and validate fields
  v_title := trim(p_job_data->>'title');
  IF v_title IS NULL OR v_title = '' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job title is required');
  END IF;
  IF length(v_title) > 200 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job title must be 200 characters or less');
  END IF;
  
  v_company_name := trim(p_job_data->>'company_name');
  IF v_company_name IS NOT NULL AND length(v_company_name) > 100 THEN
    v_company_name := left(v_company_name, 100);
  END IF;
  
  v_location := trim(p_job_data->>'location');
  v_job_type := lower(trim(p_job_data->>'job_type'));
  v_description := trim(p_job_data->>'description');
  v_requirements := trim(p_job_data->>'requirements');
  v_salary_range := trim(p_job_data->>'salary_range');
  
  -- Parse salary min/max
  v_salary_min := (p_job_data->>'salary_min')::bigint;
  v_salary_max := (p_job_data->>'salary_max')::bigint;
  
  -- Validate salary range
  IF v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary');
  END IF;
  
  -- Validate and sanitize application URL
  v_application_url := trim(p_job_data->>'application_url');
  IF v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT is_safe_url(v_application_url) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:');
    END IF;
  END IF;
  
  -- Parse deadline
  BEGIN
    v_deadline := (p_job_data->>'deadline')::timestamptz;
  EXCEPTION WHEN OTHERS THEN
    v_deadline := NULL;
  END;
  
  -- Parse skills array
  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"'))
    INTO v_skills
    FROM jsonb_array_elements_text(p_job_data->'skills') elem
    WHERE trim(elem) != '';
  END IF;
  
  -- Contact info
  v_contact_name := trim(p_job_data->>'contact_name');
  v_contact_email := trim(p_job_data->>'contact_email');
  v_contact_phone := trim(p_job_data->>'contact_phone');
  v_logo_url := trim(p_job_data->>'logo_url');
  
  -- Validate contact email format if provided
  IF v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format');
    END IF;
  END IF;
  
  -- Insert the job
  INSERT INTO jobs (
    title,
    company_name,
    location,
    job_type,
    description,
    requirements,
    salary_range,
    salary_min,
    salary_max,
    application_url,
    deadline,
    application_deadline,
    skills,
    contact_name,
    contact_email,
    contact_phone,
    logo_url,
    posted_by,
    created_by,
    is_active,
    is_approved,
    status
  ) VALUES (
    v_title,
    v_company_name,
    v_location,
    v_job_type,
    v_description,
    v_requirements,
    v_salary_range,
    v_salary_min,
    v_salary_max,
    v_application_url,
    v_deadline,
    v_deadline,
    v_skills,
    v_contact_name,
    v_contact_email,
    v_contact_phone,
    v_logo_url,
    v_user_id,
    v_user_id,
    true,
    CASE WHEN v_is_admin THEN true ELSE false END,
    CASE WHEN v_is_admin THEN 'active' ELSE 'draft' END
  )
  RETURNING id INTO v_job_id;
  
  RETURN jsonb_build_object(
    'success', true,
    'job_id', v_job_id,
    'message', CASE WHEN v_is_admin THEN 'Job published successfully' ELSE 'Job submitted for approval' END
  );
  
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$_$;


CREATE OR REPLACE FUNCTION "public"."create_placement_offer"("p_application_id" "uuid", "p_file_path" "text" DEFAULT NULL::"text", "p_file_name" "text" DEFAULT NULL::"text", "p_notes" "text" DEFAULT NULL::"text", "p_ctc" numeric DEFAULT NULL::numeric, "p_role" "text" DEFAULT NULL::"text", "p_location" "text" DEFAULT NULL::"text", "p_joining_date" "date" DEFAULT NULL::"date", "p_expires_at" timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS "jsonb"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_job_id UUID;
  v_applicant_id UUID;
  v_drive_id UUID;
  v_employer_id UUID;
  v_offer_id UUID;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = v_user_id
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT ja.job_id, ja.applicant_id, ja.placement_drive_id
  INTO v_job_id, v_applicant_id, v_drive_id
  FROM public.job_applications ja
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  IF v_drive_id IS NULL THEN
    SELECT j.placement_drive_id INTO v_drive_id
    FROM public.jobs j WHERE j.id = v_job_id;
  END IF;

  IF v_drive_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application is not linked to a placement drive');
  END IF;

  SELECT COALESCE(j.posted_by, j.created_by) INTO v_employer_id
  FROM public.jobs j WHERE j.id = v_job_id;

  INSERT INTO public.offer_letters (
    job_id, application_id, employer_id, applicant_id, file_path, file_name, notes, status, sent_at, expires_at, offer_source, ctc, role, location, joining_date
  ) VALUES (
    v_job_id, p_application_id, v_employer_id, v_applicant_id, COALESCE(p_file_path, ''), COALESCE(p_file_name, 'Placement Offer'), p_notes, 'sent', now(), p_expires_at, 'placement_admin', p_ctc, p_role, p_location, p_joining_date
  ) RETURNING id INTO v_offer_id;

  UPDATE public.job_applications SET placement_status = 'offered', offered_at = now(), updated_at = now() WHERE id = p_application_id;

  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, new_values, metadata)
  SELECT 'placement_offer_created', 'Created placement offer', v_user_id, p.role::text, 'placement', 'job_application', p_application_id, jsonb_build_object('offer_id', v_offer_id, 'status', 'sent'), jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'drive_id', v_drive_id, 'ctc', p_ctc, 'role', p_role)
  FROM public.profiles p WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'offer_id', v_offer_id);
END $$;


CREATE OR REPLACE FUNCTION "public"."create_recurring_schedule"("p_giving_item_id" "uuid", "p_amount" numeric, "p_currency" "text" DEFAULT 'INR'::"text", "p_frequency" "text" DEFAULT 'monthly'::"text", "p_end_date" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_max_reminders" integer DEFAULT 12) RETURNS "public"."alumni_giving_recurring_schedules"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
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


CREATE OR REPLACE FUNCTION public.create_report(
  p_source text,
  p_target_user_id uuid,
  p_reason text,
  p_details text DEFAULT NULL::text,
  p_dm_message_id uuid DEFAULT NULL::uuid,
  p_group_post_id uuid DEFAULT NULL::uuid,
  p_group_id uuid DEFAULT NULL::uuid,
  p_screenshot_path text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_reporter_id UUID := auth.uid();
  v_report_id UUID;
  v_msg_sender UUID;
  v_post_author UUID;
  v_thread_id UUID;
  v_group_admin RECORD;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  IF NOT public.is_feature_enabled('content_reports_enabled') THEN
    RAISE EXCEPTION 'Content reporting is currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_reporter_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.fc_is_fully_approved(v_reporter_id) THEN RAISE EXCEPTION 'Your account must be approved before you can report content.'; END IF;
  IF public.is_user_blocked(v_reporter_id) THEN RAISE EXCEPTION 'Your account is blocked and cannot report content.'; END IF;
  IF public.is_user_warned(v_reporter_id) THEN RAISE EXCEPTION 'Your account is currently warned and cannot report content.'; END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'Reason is required'; END IF;
  IF p_target_user_id = v_reporter_id THEN RAISE EXCEPTION 'You cannot report yourself'; END IF;

  IF p_source = 'dm' THEN
    IF p_dm_message_id IS NULL THEN RAISE EXCEPTION 'dm_message_id is required for dm reports'; END IF;
    SELECT m.sender_id, m.thread_id INTO v_msg_sender, v_thread_id
    FROM public.dm_messages m
    JOIN public.dm_threads t ON t.id = m.thread_id
    WHERE m.id = p_dm_message_id
      AND t.tenant_id = v_tenant_id;
    IF v_thread_id IS NULL THEN RAISE EXCEPTION 'Message not found'; END IF;
    IF NOT EXISTS (
      SELECT 1 FROM public.dm_threads
      WHERE id = v_thread_id
        AND (user_a = v_reporter_id OR user_b = v_reporter_id)
        AND tenant_id = v_tenant_id
    ) THEN
      RAISE EXCEPTION 'You can only report messages in conversations you participate in';
    END IF;
    IF p_target_user_id <> v_msg_sender THEN RAISE EXCEPTION 'Target user must be the message sender'; END IF;
  ELSIF p_source = 'group_post' THEN
    IF p_group_post_id IS NULL THEN RAISE EXCEPTION 'group_post_id is required for group_post reports'; END IF;
    IF p_group_id IS NULL THEN RAISE EXCEPTION 'group_id is required for group_post reports'; END IF;
    SELECT user_id INTO v_post_author
    FROM public.group_posts
    WHERE id = p_group_post_id
      AND tenant_id = v_tenant_id;
    IF v_post_author IS NULL THEN RAISE EXCEPTION 'Post not found'; END IF;
    IF NOT public.is_member_of_group(p_group_id, v_reporter_id) THEN RAISE EXCEPTION 'You can only report posts in groups you belong to'; END IF;
    IF p_target_user_id <> v_post_author THEN RAISE EXCEPTION 'Target user must be the post author'; END IF;
  ELSIF p_source = 'profile' THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = p_target_user_id
        AND tenant_id = v_tenant_id
    ) THEN RAISE EXCEPTION 'Target user not found'; END IF;
    IF p_dm_message_id IS NOT NULL OR p_group_post_id IS NOT NULL THEN RAISE EXCEPTION 'Profile reports should not include content IDs'; END IF;
  ELSE
    RAISE EXCEPTION 'Invalid source. Must be one of: dm, group_post, profile';
  END IF;

  IF p_source = 'dm' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE dm_message_id = p_dm_message_id
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this message';
  END IF;
  IF p_source = 'group_post' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE group_post_id = p_group_post_id
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this post';
  END IF;
  IF p_source = 'profile' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE target_user_id = p_target_user_id
      AND source = 'profile'
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this user';
  END IF;

  INSERT INTO public.reports (reporter_id, target_user_id, dm_message_id, group_post_id, source, group_id, reason, details, screenshot_path, tenant_id)
  VALUES (v_reporter_id, p_target_user_id, p_dm_message_id, p_group_post_id, p_source, p_group_id, p_reason, p_details, p_screenshot_path, v_tenant_id)
  RETURNING id INTO v_report_id;

  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
  SELECT p.id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
    'New content report', 'A ' || p_source || ' was reported for: ' || p_reason, 'A ' || p_source || ' was reported for: ' || p_reason,
    jsonb_build_object('report_id', v_report_id, 'source', p_source, 'reason', p_reason),
    v_tenant_id
  FROM public.profiles p
  WHERE p.role IN ('admin', 'super_admin')
    AND p.is_active = true
    AND COALESCE(p.is_deleted, false) = false
    AND p.tenant_id = v_tenant_id;

  IF p_source = 'group_post' AND p_group_id IS NOT NULL THEN
    FOR v_group_admin IN
      SELECT gm.user_id
      FROM public.group_members gm
      WHERE gm.group_id = p_group_id
        AND gm.role IN ('admin', 'moderator')
        AND (gm.status = 'active' OR gm.status IS NULL)
        AND gm.tenant_id = v_tenant_id
    LOOP
      IF NOT EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = v_group_admin.user_id
          AND role IN ('admin', 'super_admin')
          AND tenant_id = v_tenant_id
      ) THEN
        INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
        VALUES (v_group_admin.user_id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
          'Report in your group', 'A post in your group was reported for: ' || p_reason, 'A post in your group was reported for: ' || p_reason,
          jsonb_build_object('report_id', v_report_id, 'source', p_source, 'group_id', p_group_id, 'reason', p_reason),
          v_tenant_id);
      END IF;
    END LOOP;
  END IF;

  RETURN v_report_id;
END;
$function$;


CREATE OR REPLACE FUNCTION "public"."create_session_history_from_request"("p_mentorship_request_id" "uuid", "p_session_status" "text" DEFAULT 'completed'::"text", "p_completion_reason" "text" DEFAULT NULL::"text", "p_actual_start_time" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_actual_end_time" timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_request RECORD;
  v_session_history_id UUID;
BEGIN
  -- Get the mentorship request details
  SELECT * INTO v_request
  FROM public.mentorship_requests
  WHERE id = p_mentorship_request_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'mentorship_request_not_found';
  END IF;
  
  -- Validate that the request is approved and scheduled
  IF v_request.status != 'accepted' THEN
    RAISE EXCEPTION 'mentorship_request_must_be_accepted';
  END IF;
  
  IF NOT v_request.is_video_session_scheduled THEN
    RAISE EXCEPTION 'mentorship_request_must_be_scheduled';
  END IF;
  
  -- Create the session history record
  INSERT INTO public.sessions_history (
    mentorship_request_id,
    mentor_id,
    mentee_id,
    scheduled_start_time,
    scheduled_end_time,
    actual_start_time,
    actual_end_time,
    duration_minutes,
    meeting_url,
    session_notes,
    session_status,
    completion_reason,
    completed_by
  ) VALUES (
    p_mentorship_request_id,
    v_request.mentor_id,
    v_request.mentee_id,
    v_request.scheduled_start_time,
    v_request.scheduled_end_time,
    COALESCE(p_actual_start_time, v_request.scheduled_start_time),
    COALESCE(p_actual_end_time, v_request.scheduled_end_time),
    COALESCE(v_request.duration_minutes, 30),
    v_request.meeting_url,
    v_request.session_notes,
    p_session_status,
    p_completion_reason,
    auth.uid()
  ) RETURNING id INTO v_session_history_id;
  
  RETURN v_session_history_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."create_support_ticket"("p_ticket_type" "text", "p_subject" "text", "p_description" "text", "p_page" "text" DEFAULT '/'::"text", "p_module" "text" DEFAULT NULL::"text", "p_severity" "text" DEFAULT 'medium'::"text", "p_screenshot_path" "text" DEFAULT NULL::"text", "p_diagnostics" "jsonb" DEFAULT '{}'::"jsonb") RETURNS "public"."support_tickets"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_ticket public.support_tickets;
  v_allowed_types text[] := ARRAY['bug','feature','improvement','question','access_issue','payment_issue','data_issue','other'];
  v_allowed_sev  text[] := ARRAY['low','medium','high','critical'];
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.fc_is_fully_approved() THEN
    RAISE EXCEPTION 'forbidden: user not fully approved' USING ERRCODE = '42501';
  END IF;

  IF public.app_profile_is_deleted_or_inactive() OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'forbidden: account inactive or rejected' USING ERRCODE = '42501';
  END IF;

  IF p_ticket_type IS NULL OR NOT (p_ticket_type = ANY(v_allowed_types)) THEN
    RAISE EXCEPTION 'invalid_ticket_type' USING ERRCODE = '22023';
  END IF;

  IF p_severity IS NULL OR NOT (p_severity = ANY(v_allowed_sev)) THEN
    RAISE EXCEPTION 'invalid_severity' USING ERRCODE = '22023';
  END IF;

  IF coalesce(trim(p_subject), '') = '' THEN
    RAISE EXCEPTION 'subject_required' USING ERRCODE = '22023';
  END IF;

  IF coalesce(trim(p_description), '') = '' THEN
    RAISE EXCEPTION 'description_required' USING ERRCODE = '22023';
  END IF;

  -- Rate limit: max 5 tickets per hour per user
  SELECT count(*) INTO v_recent_count
  FROM public.support_tickets
  WHERE user_id = v_user_id AND created_at > now() - interval '1 hour';

  IF v_recent_count >= 5 THEN
    RAISE EXCEPTION 'rate_limit: max 5 tickets per hour' USING ERRCODE = 'P0001';
  END IF;

  -- Snapshot user's current role
  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id;

  INSERT INTO public.support_tickets (
    ticket_number, user_id, role_at_creation, page, module,
    ticket_type, severity, subject, description, screenshot_path,
    diagnostics, status, assigned_to, admin_notes, resolution_reason,
    created_at, updated_at
  ) VALUES (
    public.generate_support_ticket_number(), v_user_id, coalesce(v_role, 'alumni'),
    coalesce(p_page, '/'), p_module, p_ticket_type, p_severity,
    p_subject, p_description, p_screenshot_path, p_diagnostics,
    'open', NULL, NULL, NULL, now(), now()
  )
  RETURNING * INTO v_ticket;

  -- Insert initial message
  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal
  ) VALUES (
    v_ticket.id, v_user_id, 'user', p_description, false
  );

  -- Insert initial status history
  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    v_ticket.id, v_user_id, NULL, 'open', 'Ticket created'
  );

  RETURN v_ticket;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."create_tenant"("p_slug" "text", "p_name" "text", "p_plan" "text" DEFAULT 'starter'::"text", "p_primary_color" "text" DEFAULT '#2563EB'::"text", "p_domain" "text" DEFAULT NULL::"text", "p_logo_url" "text" DEFAULT NULL::"text", "p_settings" "jsonb" DEFAULT '{}'::"jsonb") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_tenant_id uuid;
  v_is_super_admin boolean;
BEGIN
  -- Check super_admin
  SELECT COALESCE(role = 'super_admin', false) INTO v_is_super_admin
  FROM public.profiles WHERE id = auth.uid();
  
  IF NOT v_is_super_admin THEN
    RAISE EXCEPTION 'Only super_admin can create tenants';
  END IF;
  
  -- Validate plan
  IF p_plan NOT IN ('starter', 'growth', 'enterprise') THEN
    RAISE EXCEPTION 'Invalid plan: %. Must be starter, growth, or enterprise', p_plan;
  END IF;
  
  -- Create tenant
  INSERT INTO public.tenants (slug, name, plan, primary_color, domain, logo_url, settings)
  VALUES (p_slug, p_name, p_plan, p_primary_color, p_domain, p_logo_url, p_settings)
  RETURNING id INTO v_tenant_id;
  
  RETURN v_tenant_id;
END;
$$;


CREATE OR REPLACE FUNCTION public.create_tenant_invitation(
  p_tenant_id uuid,
  p_email text,
  p_role text DEFAULT 'member'
)
RETURNS public.tenant_invitations
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_invitation public.tenant_invitations%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = p_tenant_id
      AND is_active = true
      AND role IN ('admin', 'super_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can invite members' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.tenant_invitations (tenant_id, email, role, invited_by)
  VALUES (p_tenant_id, lower(trim(p_email)), p_role, v_user_id)
  RETURNING * INTO v_invitation;

  RETURN v_invitation;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."delete_event_safe"("p_event_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
BEGIN
  -- Must be authenticated
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Get caller role
  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  -- Get event with organizer_id
  SELECT id, title, created_by, organizer_id INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  -- Authorize: admin, super_admin, or organizer
  IF v_caller_role NOT IN ('admin', 'super_admin')
     AND v_event.organizer_id IS DISTINCT FROM v_caller_id
  THEN
    RAISE EXCEPTION 'Only admins or the event organizer can delete this event'
      USING ERRCODE = '42501';
  END IF;

  -- Log the deletion in admin_actions before deleting
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  ) VALUES (
    v_caller_id,
    'delete_event',
    'event',
    p_event_id,
    'Event deleted by organizer or admin',
    jsonb_build_object(
      'event_title', v_event.title,
      'created_by', v_event.created_by,
      'organizer_id', v_event.organizer_id,
      'deleted_by_role', v_caller_role
    )
  );

  -- Delete related data (cascade should handle most, but be explicit)
  DELETE FROM public.event_rsvps WHERE event_id = p_event_id;
  DELETE FROM public.event_attendees WHERE event_id = p_event_id;
  DELETE FROM public.event_groups WHERE event_id = p_event_id;

  BEGIN
    DELETE FROM public.event_feedback WHERE event_id = p_event_id;
  EXCEPTION WHEN undefined_table THEN
    NULL;
  END;

  BEGIN
    DELETE FROM public.event_comments WHERE event_id = p_event_id;
  EXCEPTION WHEN undefined_table THEN
    NULL;
  END;

  -- Delete payment records if table exists
  BEGIN
    DELETE FROM public.event_payment_records WHERE event_id = p_event_id;
  EXCEPTION WHEN undefined_table THEN
    NULL;
  END;

  -- Delete payment settings if table exists
  BEGIN
    DELETE FROM public.event_payment_settings WHERE event_id = p_event_id;
  EXCEPTION WHEN undefined_table THEN
    NULL;
  END;

  -- Finally delete the event itself
  DELETE FROM public.events WHERE id = p_event_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."delete_job_alert"("p_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public'
    AS $$
BEGIN
  DELETE FROM job_alerts WHERE id = p_id AND user_id = auth.uid();
END;
$$;


CREATE OR REPLACE FUNCTION "public"."delete_my_achievement"("p_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := auth.uid();
  v_deleted_count int;
BEGIN
  DELETE FROM public.profile_achievements
  WHERE id = p_id AND profile_id = v_profile_id;
  
  GET DIAGNOSTICS v_deleted_count = ROW_COUNT;
  
  IF v_deleted_count = 0 THEN
    RAISE EXCEPTION 'Achievement not found or not owned by you' USING ERRCODE = '42501';
  END IF;
  
  RETURN jsonb_build_object('success', true);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."delete_my_degree"("p_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := auth.uid();
  v_deleted_count int;
BEGIN
  DELETE FROM public.profile_degrees
  WHERE id = p_id AND profile_id = v_profile_id;
  
  GET DIAGNOSTICS v_deleted_count = ROW_COUNT;
  
  IF v_deleted_count = 0 THEN
    RAISE EXCEPTION 'Degree not found or not owned by you' USING ERRCODE = '42501';
  END IF;
  
  RETURN jsonb_build_object('success', true);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."delete_user_avatar"() RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'Unauthenticated'
      using errcode = '28000';
  end if;

  update public.profiles
  set
    avatar_url            = null,
    avatar_source         = null,
    avatar_storage_bucket = null,
    updated_at            = now()
  where id = v_user_id;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."disable_job_secure"("p_job_id" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$ DECLARE v_owner UUID; BEGIN SELECT COALESCE(posted_by, created_by) INTO v_owner FROM public.jobs WHERE id = p_job_id;
  IF v_owner IS NULL THEN RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0001'; END IF;
  IF v_owner <> auth.uid() AND NOT public.app_is_admin_of(auth.uid()) THEN RAISE EXCEPTION 'Not authorized to disable this job' USING ERRCODE = '42501'; END IF;
  UPDATE public.jobs SET status = 'closed', updated_at = NOW(), disable_reason = p_reason WHERE id = p_job_id;
END; $$;


CREATE OR REPLACE FUNCTION "public"."dm_export_user_data"("p_user_id" "uuid" DEFAULT NULL::"uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := COALESCE(p_user_id, auth.uid());
  v_requester UUID := auth.uid();
  v_result JSONB;
BEGIN
  IF v_requester IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  -- Users can only export their own data; admins can export any user's data
  IF v_user_id <> v_requester THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = v_requester AND role IN ('admin', 'super_admin')
    ) THEN
      RAISE EXCEPTION 'You can only export your own data';
    END IF;
  END IF;

  SELECT jsonb_build_object(
    'user_id', v_user_id,
    'exported_at', NOW(),
    'threads', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'thread_id', t.id,
        'user_a', t.user_a,
        'user_b', t.user_b,
        'created_at', t.created_at,
        'updated_at', t.updated_at
      ))
      FROM public.dm_threads t
      WHERE t.user_a = v_user_id OR t.user_b = v_user_id
    ), '[]'::jsonb),
    'messages', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'message_id', m.id,
        'thread_id', m.thread_id,
        'sender_id', m.sender_id,
        'body', m.body,
        'created_at', m.created_at,
        'read_at', m.read_at,
        'metadata', m.metadata
      ))
      FROM public.dm_messages m
      JOIN public.dm_threads t ON t.id = m.thread_id
      WHERE (t.user_a = v_user_id OR t.user_b = v_user_id)
        AND m.deleted_at IS NULL
    ), '[]'::jsonb),
    'reports_sent', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'report_id', r.id,
        'message_id', r.message_id,
        'reason', r.reason,
        'status', r.status,
        'created_at', r.created_at
      ))
      FROM public.reported_messages r
      WHERE r.reporter_id = v_user_id
    ), '[]'::jsonb),
    'reports_received', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'report_id', r.id,
        'message_id', r.message_id,
        'reason', r.reason,
        'status', r.status,
        'created_at', r.created_at
      ))
      FROM public.reported_messages r
      JOIN public.dm_messages m ON m.id = r.message_id
      WHERE m.sender_id = v_user_id
    ), '[]'::jsonb)
  ) INTO v_result;

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."dm_get_or_create_thread"("u1" "uuid", "u2" "uuid") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare a uuid; b uuid; tid uuid;
begin
  if u1 is null or u2 is null then
    raise exception 'Both participants required';
  end if;
  if u1 = u2 then
    raise exception 'Cannot start a thread with yourself';
  end if;

  a := least(u1,u2);
  b := greatest(u1,u2);

  select id into tid
  from public.dm_threads
  where user_a = a and user_b = b
  limit 1;

  if tid is null then
    insert into public.dm_threads (user_a, user_b) values (a, b)
    returning id into tid;
  end if;

  -- Ensure membership rows (required by send_dm_message)
  insert into public.dm_participants(thread_id, user_id)
  values (tid, a), (tid, b)
  on conflict (thread_id, user_id) do nothing;

  return tid;
end$$;


CREATE OR REPLACE FUNCTION "public"."dm_mark_thread_read"("p_thread_id" "uuid", "p_user_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_me uuid := auth.uid();
  v_is_participant boolean;
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  IF p_thread_id IS NULL THEN
    RAISE EXCEPTION 'Thread id required'
      USING ERRCODE = '22023';
  END IF;

  -- Ensure the caller is a participant in this thread
  SELECT EXISTS (
    SELECT 1 FROM public.dm_participants p
    WHERE p.thread_id = p_thread_id
      AND p.user_id = v_me
  ) INTO v_is_participant;

  IF NOT v_is_participant THEN
    RAISE EXCEPTION 'Not a participant in this thread'
      USING ERRCODE = '42501';
  END IF;

  -- Mark all messages from the *other* user as read for this thread
  UPDATE public.dm_messages m
     SET read_at = now()
   WHERE m.thread_id = p_thread_id
     AND m.sender_id <> v_me
     AND m.read_at IS NULL;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."end_impersonation"("p_session_token" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_session_id uuid;
  v_target_user_id uuid;
BEGIN
  UPDATE public.admin_impersonation_sessions
     SET ended_at = now()
   WHERE session_token = p_session_token
     AND admin_id = v_admin_id
     AND ended_at IS NULL
  RETURNING id, target_user_id INTO v_session_id, v_target_user_id;

  IF v_session_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Session not found or already ended');
  END IF;

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_admin_id, 'impersonation_ended', 'admin_impersonation_session', v_session_id::text, jsonb_build_object('target_user_id', v_target_user_id), now());

  RETURN jsonb_build_object('success', true, 'message', 'Impersonation session ended');
END;
$$;


CREATE OR REPLACE FUNCTION "public"."ensure_alumni_giving_item_for_event_payment"("p_event_id" "uuid") RETURNS "public"."alumni_giving_items"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_event public.events%ROWTYPE;
  v_settings public.event_payment_settings%ROWTYPE;
  v_item public.alumni_giving_items%ROWTYPE;
  v_title text;
  v_status public.alumni_giving_item_status;
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  SELECT * INTO v_event FROM public.events WHERE id = p_event_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Event not found'; END IF;
  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Event payment settings not found. Create payment settings first.'; END IF;
  SELECT * INTO v_item FROM public.alumni_giving_items
  WHERE legacy_source_type = 'event_payment_settings' AND legacy_source_id = p_event_id;
  v_title := COALESCE(v_event.title, 'Event') || ' — Contribution';
  CASE v_event.status
    WHEN 'cancelled' THEN v_status := 'cancelled';
    WHEN 'draft' THEN v_status := 'draft';
    ELSE
      IF v_settings.payment_mode = 'none' THEN v_status := 'draft'; ELSE v_status := 'active'; END IF;
  END CASE;
  IF FOUND THEN
    UPDATE public.alumni_giving_items
    SET title = v_title, description = COALESCE(v_event.description, v_event.short_description, v_item.description),
      purpose_type = 'event_fee', goal_amount = COALESCE(v_settings.amount, v_item.goal_amount),
      currency = COALESCE(v_settings.currency, v_item.currency, 'INR'),
      payment_mode = COALESCE(v_settings.payment_mode::public.alumni_giving_payment_mode, v_item.payment_mode, 'manual'),
      manual_instructions = COALESCE(v_settings.manual_instructions, v_item.manual_instructions),
      reference_label = COALESCE(v_settings.reference_label, v_item.reference_label, 'Transaction Reference / UTR'),
      requires_proof = COALESCE(v_settings.requires_proof, v_item.requires_proof, true),
      is_refundable = COALESCE(v_settings.is_refundable, v_item.is_refundable, false),
      refund_policy = COALESCE(v_settings.refund_policy, v_item.refund_policy),
      compliance_disclaimer = COALESCE(v_item.compliance_disclaimer, v_default_disclaimer),
      status = v_status, starts_at = v_event.start_date, ends_at = v_event.end_date, updated_at = now()
    WHERE id = v_item.id RETURNING * INTO v_item;
  ELSE
    INSERT INTO public.alumni_giving_items (
      title, description, purpose_type, goal_amount, currency, payment_mode, manual_instructions, reference_label,
      requires_proof, is_refundable, refund_policy, compliance_disclaimer, status, starts_at, ends_at, created_by,
      legacy_source_type, legacy_source_id
    ) VALUES (v_title, COALESCE(v_event.description, v_event.short_description), 'event_fee', v_settings.amount,
      COALESCE(v_settings.currency, 'INR'), COALESCE(v_settings.payment_mode::public.alumni_giving_payment_mode, 'manual'),
      v_settings.manual_instructions, COALESCE(v_settings.reference_label, 'Transaction Reference / UTR'),
      COALESCE(v_settings.requires_proof, true), COALESCE(v_settings.is_refundable, false), v_settings.refund_policy,
      v_default_disclaimer, v_status, v_event.start_date, v_event.end_date, auth.uid(),
      'event_payment_settings', p_event_id) RETURNING * INTO v_item;
  END IF;
  INSERT INTO public.alumni_giving_item_links (giving_item_id, link_type, linked_entity_id, is_primary, display_context)
  VALUES (v_item.id, 'event', p_event_id, true, 'full')
  ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label, new_values, source
  ) VALUES (v_item.id, auth.uid(), public.get_user_role(auth.uid()), 'bridge_event_payment', 'Bridge: event payment synced to hub item',
    jsonb_build_object('event_id', p_event_id, 'hub_item_id', v_item.id, 'status', v_status::text), 'rpc');
  RETURN v_item;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."ensure_alumni_giving_item_for_group_campaign"("p_campaign_id" "uuid") RETURNS "public"."alumni_giving_items"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_group public.groups%ROWTYPE;
  v_item public.alumni_giving_items%ROWTYPE;
  v_status public.alumni_giving_item_status;
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = v_campaign.group_id;

  SELECT * INTO v_item
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'group_campaign'
    AND legacy_source_id = p_campaign_id;

  CASE v_campaign.status
    WHEN 'active' THEN v_status := 'active';
    WHEN 'draft' THEN v_status := 'draft';
    WHEN 'paused' THEN v_status := 'paused';
    WHEN 'completed' THEN v_status := 'completed';
    WHEN 'cancelled' THEN v_status := 'cancelled';
    WHEN 'rejected' THEN v_status := 'rejected';
    ELSE v_status := 'draft';
  END CASE;

  IF FOUND THEN
    UPDATE public.alumni_giving_items
    SET title = COALESCE(v_campaign.title, v_item.title),
        description = COALESCE(v_campaign.description, v_item.description),
        purpose_type = 'group_campaign',
        goal_amount = COALESCE(v_campaign.goal_amount, v_item.goal_amount),
        currency = COALESCE(v_campaign.currency, v_item.currency, 'INR'),
        payment_mode = 'manual',
        compliance_disclaimer = COALESCE(v_campaign.compliance_disclaimer, v_item.compliance_disclaimer, v_default_disclaimer),
        allow_anonymous = COALESCE(v_campaign.allow_anonymous, v_item.allow_anonymous, false),
        status = v_status,
        starts_at = v_campaign.starts_at,
        ends_at = v_campaign.ends_at,
        updated_at = now()
    WHERE id = v_item.id
    RETURNING * INTO v_item;
  ELSE
    INSERT INTO public.alumni_giving_items (
      title, description, purpose_type, goal_amount, currency, payment_mode,
      compliance_disclaimer, allow_anonymous, status, starts_at, ends_at, created_by,
      legacy_source_type, legacy_source_id
    ) VALUES (
      v_campaign.title,
      v_campaign.description,
      'group_campaign',
      v_campaign.goal_amount,
      COALESCE(v_campaign.currency, 'INR'),
      'manual',
      COALESCE(v_campaign.compliance_disclaimer, v_default_disclaimer),
      COALESCE(v_campaign.allow_anonymous, false),
      v_status,
      v_campaign.starts_at,
      v_campaign.ends_at,
      auth.uid(),
      'group_campaign',
      p_campaign_id
    )
    RETURNING * INTO v_item;
  END IF;

  INSERT INTO public.alumni_giving_item_links (
    giving_item_id, link_type, linked_entity_id, is_primary, display_context
  ) VALUES (
    v_item.id, 'group', v_campaign.group_id, true, 'full'
  )
  ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label,
    new_values, source
  ) VALUES (
    v_item.id, auth.uid(), public.get_user_role(auth.uid()),
    'bridge_group_campaign', 'Bridge: group campaign synced to hub item',
    jsonb_build_object('campaign_id', p_campaign_id, 'hub_item_id', v_item.id, 'status', v_status::text),
    'rpc'
  );

  RETURN v_item;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."ensure_dm_thread_with"("p_other" "uuid") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_me     uuid := auth.uid();
  v_thread uuid;
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  v_thread := public.get_or_create_dm_thread(v_me, p_other);

  INSERT INTO public.dm_participants(thread_id, user_id)
  VALUES (v_thread, v_me)
  ON CONFLICT (thread_id, user_id) DO NOTHING;

  INSERT INTO public.dm_participants(thread_id, user_id)
  VALUES (v_thread, p_other)
  ON CONFLICT (thread_id, user_id) DO NOTHING;

  RETURN v_thread;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."ensure_dm_thread_with"("p_other_user_id" "uuid", "p_context_type" "text", "p_context_id" "uuid") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_thread_id uuid;
BEGIN
  -- Reuse the existing 1-arg helper that knows how to
  -- find/create a DM thread between the current user and p_other_user_id.
  v_thread_id := public.ensure_dm_thread_with(p_other_user_id);

  -- For now we ignore p_context_type / p_context_id.
  -- Later, if you add columns on dm_threads, you can store them here.

  RETURN v_thread_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."ensure_employer_company"() RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_actor_id  uuid;
  v_company_id uuid;
  v_name       text;
  v_logo       text;
  v_email      text;
BEGIN
  -- Get the current authenticated user ID
  v_actor_id := auth.uid();

  -- Fail clearly if no authenticated user
  IF v_actor_id IS NULL THEN
    RAISE EXCEPTION 'ensure_employer_company() requires an authenticated user (auth.uid() is null). This function cannot be called from service_role context.';
  END IF;

  -- Get profile data including email for fallback
  SELECT
    p.company_name,
    p.avatar_url,
    p.email
  INTO v_name, v_logo, v_email
  FROM public.profiles p
  WHERE p.id = v_actor_id;

  -- Check if company already exists for this user
  SELECT id
  INTO v_company_id
  FROM public.companies
  WHERE created_by = v_actor_id
  ORDER BY created_at
  LIMIT 1;

  -- If no company exists, create one
  IF v_company_id IS NULL THEN
    -- Use company_name from profile, or derive from email prefix (before @)
    -- Never use "My Company" as fallback
    IF v_name IS NULL OR btrim(v_name) = '' THEN
      IF v_email IS NOT NULL AND btrim(v_email) <> '' THEN
        -- Extract email prefix (part before @)
        v_name := split_part(v_email, '@', 1);
      ELSE
        RAISE EXCEPTION 'Cannot determine company name: profile.company_name is null and profile.email is null for user %', v_actor_id;
      END IF;
    END IF;

    -- Ensure company name is not null or empty
    IF v_name IS NULL OR btrim(v_name) = '' THEN
      RAISE EXCEPTION 'Company name cannot be null or empty for user %', v_actor_id;
    END IF;

    INSERT INTO public.companies(name, logo_url, created_by)
    VALUES (v_name, v_logo, v_actor_id)
    RETURNING id INTO v_company_id;
  ELSE
    -- Update logo if provided
    IF v_logo IS NOT NULL AND btrim(v_logo) <> '' THEN
      UPDATE public.companies
         SET logo_url = COALESCE(logo_url, v_logo)
       WHERE id = v_company_id;
    END IF;
  END IF;

  RETURN v_company_id;
END
$$;


CREATE OR REPLACE FUNCTION "public"."export_admin_metrics"("p_format" "text" DEFAULT 'json'::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  -- Admin role check
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
    AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Only admins can export metrics' USING ERRCODE = '42501';
  END IF;

  v_result := jsonb_build_object(
    'generated_at', NOW(),
    'users_by_role', (
      SELECT jsonb_object_agg(role, cnt)
      FROM (
        SELECT role, COUNT(*)::int AS cnt
        FROM public.profiles
        WHERE COALESCE(is_deleted, false) = false
        GROUP BY role
      ) sub
    ),
    'jobs_by_status', (
      SELECT jsonb_object_agg(status, cnt)
      FROM (
        SELECT status, COUNT(*)::int AS cnt
        FROM public.jobs
        GROUP BY status
      ) sub
    ),
    'events_by_status', (
      SELECT jsonb_object_agg(status, cnt)
      FROM (
        SELECT status, COUNT(*)::int AS cnt
        FROM public.events
        GROUP BY status
      ) sub
    ),
    'applications_30d', (
      SELECT COUNT(*)::int FROM public.job_applications WHERE created_at > NOW() - interval '30 days'
    ),
    'mentorships_active', (
      SELECT COUNT(*)::int FROM public.mentorship_relationships WHERE status = 'active'
    ),
    'new_users_7d', (
      SELECT COUNT(*)::int FROM public.profiles WHERE created_at > NOW() - interval '7 days' AND COALESCE(is_deleted, false) = false
    ),
    'pending_approvals', (
      SELECT COUNT(*)::int FROM public.profiles WHERE approval_status = 'pending' AND COALESCE(is_deleted, false) = false
    )
  );

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."export_alumni_giving_analytics"("p_start_date" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_end_date" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_item_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 1000) RETURNS TABLE("contribution_id" "uuid", "giving_item_id" "uuid", "item_title" "text", "contributor_id" "uuid", "amount" numeric, "currency" "text", "status" "public"."alumni_giving_contribution_status", "is_anonymous" boolean, "proof_reference" "text", "submitted_at" timestamp with time zone, "verified_at" timestamp with time zone, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
BEGIN
  IF NOT app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required to export analytics';
  END IF;
  RETURN QUERY
  SELECT c.id, c.giving_item_id, i.title, c.contributor_id,
         c.amount, c.currency, c.status, c.is_anonymous, c.proof_reference,
         c.submitted_at, c.verified_at, c.created_at
  FROM alumni_giving_contributions c
  JOIN alumni_giving_items i ON i.id = c.giving_item_id
  WHERE (p_start_date IS NULL OR c.created_at >= p_start_date)
    AND (p_end_date IS NULL OR c.created_at <= p_end_date)
    AND (p_item_id IS NULL OR c.giving_item_id = p_item_id)
  ORDER BY c.created_at DESC
  LIMIT p_limit;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."export_alumni_giving_audit_events"("p_start_date" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_end_date" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_item_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 1000) RETURNS TABLE("event_id" "uuid", "giving_item_id" "uuid", "contribution_id" "uuid", "actor_id" "uuid", "actor_role" "text", "action_code" "text", "action_label" "text", "old_values" "jsonb", "new_values" "jsonb", "metadata" "jsonb", "source" "text", "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
BEGIN
  IF NOT app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required to export audit events';
  END IF;
  RETURN QUERY
  SELECT e.id, e.giving_item_id, e.contribution_id, e.actor_id, e.actor_role,
         e.action_code, e.action_label, e.old_values, e.new_values, e.metadata,
         e.source, e.created_at
  FROM alumni_giving_audit_events e
  WHERE (p_start_date IS NULL OR e.created_at >= p_start_date)
    AND (p_end_date IS NULL OR e.created_at <= p_end_date)
    AND (p_item_id IS NULL OR e.giving_item_id = p_item_id)
  ORDER BY e.created_at DESC
  LIMIT p_limit;
END;
$$;


CREATE OR REPLACE FUNCTION public.export_news_analytics(
    p_format text DEFAULT 'json',
    p_days integer DEFAULT 30
) RETURNS json
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path = 'public', 'pg_temp'
    AS $$
DECLARE
    v_result jsonb;
BEGIN
    IF NOT public.is_admin_like(auth.uid()) THEN
        RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
    END IF;

    IF p_format NOT IN ('json', 'csv') THEN
        RAISE EXCEPTION 'Invalid format: %', p_format USING ERRCODE = '22023';
    END IF;

    v_result := jsonb_build_object(
        'format', p_format,
        'generated_at', now(),
        'days', p_days,
        'status_counts', (
            SELECT coalesce(jsonb_object_agg(status, cnt), '{}'::jsonb)
            FROM (
                SELECT status, count(*)::int AS cnt
                FROM public.news
                GROUP BY status
            ) s
        ),
        'category_stats', (
            SELECT coalesce(jsonb_agg(to_jsonb(s)), '[]'::jsonb)
            FROM (SELECT * FROM public.get_news_category_stats()) s
        ),
        'views_over_time', (
            SELECT coalesce(jsonb_agg(to_jsonb(s)), '[]'::jsonb)
            FROM (SELECT * FROM public.get_news_views_over_time(p_days)) s
        ),
        'popular_news', (
            SELECT coalesce(jsonb_agg(to_jsonb(s)), '[]'::jsonb)
            FROM (SELECT * FROM public.get_popular_news(10, p_days)) s
        ),
        'total_views', (
            SELECT count(*)::int
            FROM public.news_views
            WHERE viewed_at > now() - (p_days || ' days')::interval
        ),
        'total_comments', (
            SELECT count(*)::int
            FROM public.news_comments
            WHERE created_at > now() - (p_days || ' days')::interval
        ),
        'total_articles_published', (
            SELECT count(*)::int
            FROM public.news
            WHERE status = 'published'
              AND created_at > now() - (p_days || ' days')::interval
        )
    );

    RETURN v_result::json;
END;
$$;


CREATE OR REPLACE FUNCTION public.export_table_data(
  p_table_name text,
  p_max_rows integer DEFAULT 10000
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_allowed text[] := ARRAY['profiles','events','companies','jobs','mentorship_requests','group_posts'];
  v_result jsonb;
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_table_name IS NULL OR NOT (p_table_name = ANY (v_allowed)) THEN
    RAISE EXCEPTION 'Export not allowed for table: %', p_table_name
      USING ERRCODE = '22023';
  END IF;

  IF p_max_rows IS NULL OR p_max_rows <= 0 OR p_max_rows > 10000 THEN
    p_max_rows := 10000;
  END IF;

  EXECUTE format(
    'SELECT COALESCE(jsonb_agg(to_jsonb(t)), ''[]''::jsonb) FROM (SELECT * FROM public.%I LIMIT %L) t',
    p_table_name,
    p_max_rows
  ) INTO v_result;

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_activity_logs"("p_limit" integer DEFAULT 100, "p_offset" integer DEFAULT 0, "p_user_id" "uuid" DEFAULT NULL::"uuid", "p_category" "text" DEFAULT NULL::"text", "p_entity_type" "text" DEFAULT NULL::"text", "p_action_code" "text" DEFAULT NULL::"text", "p_from_date" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_to_date" timestamp with time zone DEFAULT NULL::timestamp with time zone, "p_search" "text" DEFAULT NULL::"text") RETURNS TABLE("id" "uuid", "user_id" "uuid", "category" "text", "action" "text", "action_label" "text", "resource_type" "text", "resource_id" "uuid", "entity_name" "text", "metadata" "jsonb", "old_values" "jsonb", "new_values" "jsonb", "route" "text", "source" "text", "impact" "jsonb", "created_at" timestamp with time zone, "log_source" "text", "actor_display_name" "text", "actor_email" "text", "actor_avatar_url" "text", "total_count" bigint)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_total bigint;
BEGIN
  -- Check admin permission
  IF get_user_role(auth.uid()) NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Access denied: Admin role required';
  END IF;

  -- Get total count first
  SELECT COUNT(*) INTO v_total
  FROM v_activity_log_admin v
  WHERE 
    (p_user_id IS NULL OR v.user_id = p_user_id)
    AND (p_category IS NULL OR v.category = p_category)
    AND (p_entity_type IS NULL OR v.resource_type = p_entity_type)
    AND (p_action_code IS NULL OR v.action ILIKE '%' || p_action_code || '%')
    AND (p_from_date IS NULL OR v.created_at >= p_from_date)
    AND (p_to_date IS NULL OR v.created_at <= p_to_date)
    AND (p_search IS NULL OR 
         v.actor_display_name ILIKE '%' || p_search || '%' OR
         v.email ILIKE '%' || p_search || '%' OR
         v.action_label ILIKE '%' || p_search || '%' OR
         v.entity_name ILIKE '%' || p_search || '%');

  RETURN QUERY
  SELECT 
    v.id,
    v.user_id,
    v.category,
    v.action,
    v.action_label,
    v.resource_type,
    v.resource_id,
    v.entity_name,
    v.metadata,
    v.old_values,
    v.new_values,
    v.route,
    v.source,
    v.impact,
    v.created_at,
    v.log_source,
    v.actor_display_name,
    v.email AS actor_email,
    v.avatar_url AS actor_avatar_url,
    v_total AS total_count
  FROM v_activity_log_admin v
  WHERE 
    (p_user_id IS NULL OR v.user_id = p_user_id)
    AND (p_category IS NULL OR v.category = p_category)
    AND (p_entity_type IS NULL OR v.resource_type = p_entity_type)
    AND (p_action_code IS NULL OR v.action ILIKE '%' || p_action_code || '%')
    AND (p_from_date IS NULL OR v.created_at >= p_from_date)
    AND (p_to_date IS NULL OR v.created_at <= p_to_date)
    AND (p_search IS NULL OR 
         v.actor_display_name ILIKE '%' || p_search || '%' OR
         v.email ILIKE '%' || p_search || '%' OR
         v.action_label ILIKE '%' || p_search || '%' OR
         v.entity_name ILIKE '%' || p_search || '%')
  ORDER BY v.created_at DESC
  LIMIT p_limit
  OFFSET p_offset;
END;
$$;


CREATE OR REPLACE FUNCTION public.get_admin_job_application(p_application_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  SELECT to_jsonb(t) INTO v_result
  FROM public.job_applications t
  WHERE t.id = p_application_id;

  IF v_result IS NULL THEN
    RAISE EXCEPTION 'Application not found'
      USING ERRCODE = 'P0002';
  END IF;

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_admin_recipient_ids"() RETURNS SETOF "uuid"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT id FROM public.profiles WHERE role IN ('admin', 'super_admin');
$$;


CREATE OR REPLACE FUNCTION "public"."get_admin_registration_chart"("p_days" integer DEFAULT 30) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  -- Admin role check
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
    AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Only admins can access registration chart'
    USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_agg(
    jsonb_build_object('date', label, 'count', COALESCE(day_counts.cnt, 0))
    ORDER BY label
  ) INTO v_result
  FROM (
    SELECT to_char(d, 'Mon DD') AS label, d::date AS day
    FROM generate_series(
      CURRENT_DATE - (p_days - 1),
      CURRENT_DATE,
      interval '1 day'
    ) AS d
  ) days
  LEFT JOIN (
    SELECT
      created_at::date AS day,
      COUNT(*)::int AS cnt
    FROM public.profiles
    WHERE created_at >= CURRENT_DATE - (p_days - 1)
      AND COALESCE(is_deleted, false) = false
    GROUP BY created_at::date
  ) day_counts ON day_counts.day = days.day;

  RETURN COALESCE(v_result, '[]'::jsonb);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_alert_performance_stats"("p_user_id" "uuid") RETURNS TABLE("alert_id" "uuid", "total_jobs" bigint, "jobs_this_week" bigint, "avg_match_score" numeric)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  RETURN QUERY
  SELECT 
    ja.id AS alert_id,
    COUNT(j.id)::BIGINT AS total_jobs,
    COUNT(CASE WHEN j.created_at >= NOW() - INTERVAL '7 days' THEN 1 END)::BIGINT AS jobs_this_week,
    ROUND(AVG(
      CASE 
        WHEN j.id IS NOT NULL THEN 
          -- Simple matching score based on keyword overlap
          COALESCE(
            (
              SELECT COUNT(*) * 20  -- 20 points per matching keyword (max 100)
              FROM UNNEST(ja.keywords) AS alert_keyword
              WHERE alert_keyword ILIKE ANY(
                SELECT '%' || keyword || '%'
                FROM UNNEST(
                  ARRAY[
                    COALESCE(j.title, ''),
                    COALESCE(j.description, ''),
                    COALESCE(j.company_name, ''),
                    COALESCE(j.industry, '')
                  ]
                ) AS keyword
                WHERE keyword != ''
              )
            ),
            0
          )
        ELSE 0
      END
    ), 0)::NUMERIC AS avg_match_score
  FROM job_alerts ja
  LEFT JOIN jobs j ON (
    -- Match by keywords in title/description
    (ja.keywords IS NULL OR ja.keywords = '{}' OR 
     EXISTS (
       SELECT 1 FROM UNNEST(ja.keywords) k
       WHERE j.title ILIKE '%' || k || '%'
          OR j.description ILIKE '%' || k || '%'
     )
    )
    -- Match by location
    AND (ja.location IS NULL OR ja.location = '' OR 
         j.location ILIKE '%' || ja.location || '%'
    )
    -- Match by job type
    AND (ja.job_type IS NULL OR ja.job_type = '' OR 
         j.job_type = ja.job_type
    )
    -- Only approved and open jobs
    AND j.status = 'approved'
    AND j.is_active = true
    -- Only jobs created after the alert was created
    AND j.created_at >= ja.created_at
  )
  WHERE ja.user_id = p_user_id
    AND ja.is_active = true
  GROUP BY ja.id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_alumni_approved_count"() RETURNS integer
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  SELECT count(*)
  FROM public.profiles p
  WHERE p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false
    AND COALESCE(p.is_active, true) = true;
$$;


CREATE OR REPLACE FUNCTION "public"."get_alumni_at_company"("p_user_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 5) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_company text;
  v_department text;
  v_batch integer;
  v_result jsonb;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get the current user's company
  SELECT COALESCE(p.current_company, p.company_name), p.department, p.graduation_year
  INTO v_company, v_department, v_batch
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  IF v_company IS NULL OR trim(v_company) = '' THEN
    RETURN jsonb_build_object('items', '[]'::jsonb, 'total_count', 0, 'company', null);
  END IF;

  WITH alumni AS (
    SELECT
      p.id, p.full_name, p.headline, p.current_position, p.current_company,
      p.company_name, p.department, p.graduation_year, p.avatar_url,
      p.location, p.skills, p.linkedin_url,
      CASE
        WHEN p.department IS NOT NULL AND v_department IS NOT NULL
             AND lower(trim(p.department)) = lower(trim(v_department)) THEN 1
        ELSE 0
      END AS same_department,
      CASE
        WHEN p.graduation_year IS NOT NULL AND v_batch IS NOT NULL
             AND p.graduation_year = v_batch THEN 1
        ELSE 0
      END AS same_batch,
      (
        SELECT count(*) FROM public.connections c
        WHERE c.status = 'accepted'
          AND ((c.requester_id = v_profile_id AND c.addressee_id = p.id)
            OR (c.requester_id = p.id AND c.addressee_id = v_profile_id))
      ) AS is_connected
    FROM public.profiles p
    WHERE p.id != v_profile_id
      AND p.role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND (
        lower(trim(COALESCE(p.current_company, ''))) = lower(trim(v_company))
        OR lower(trim(COALESCE(p.company_name, ''))) = lower(trim(v_company))
      )
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', a.id, 'full_name', a.full_name, 'headline', a.headline,
      'current_position', a.current_position, 'company', COALESCE(a.current_company, a.company_name),
      'department', a.department, 'graduation_year', a.graduation_year,
      'avatar_url', a.avatar_url, 'location', a.location,
      'same_department', a.same_department, 'same_batch', a.same_batch,
      'is_connected', a.is_connected > 0
    ) ORDER BY (a.same_department + a.same_batch) DESC, a.full_name), '[]'::jsonb),
    'total_count', count(*),
    'company', v_company
  ) INTO v_result FROM alumni a;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0, 'company', v_company));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_alumni_engagement_scores"("p_academic_year" "text" DEFAULT NULL::"text", "p_limit" integer DEFAULT 50) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF public.app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH engagement AS (
    SELECT
      p.id, p.full_name, p.graduation_year, p.department,
      p.current_company, p.location, p.avatar_url, p.headline,
      -- Engagement signals (last 90 days)
      (SELECT count(*) FROM public.connections c
        WHERE (c.requester_id = p.id OR c.addressee_id = p.id)
          AND c.status = 'accepted'
          AND c.created_at > now() - interval '90 days') AS new_connections_90d,
      (SELECT count(*) FROM public.mentorship_relationships mr
        WHERE mr.mentor_id = p.id AND mr.status = 'active') AS active_mentees,
      (SELECT count(*) FROM public.jobs j
        WHERE j.shared_by_profile_id = p.id
          AND j.created_at > now() - interval '90 days') AS jobs_shared_90d,
      (SELECT count(*) FROM public.event_rsvps er
        WHERE er.user_id = p.id
          AND er.created_at > now() - interval '90 days') AS events_attended_90d,
      (SELECT count(*) FROM public.job_applications ja
        WHERE ja.applicant_id = p.id
          AND ja.created_at > now() - interval '90 days') AS applications_90d,
      -- Profile completeness (reuse the score function)
      public.calculate_profile_completeness_score(p.id)->>'score' AS profile_score,
      -- Last active
      (SELECT max(n.created_at) FROM public.notifications n
        WHERE n.user_id = p.id) AS last_notification_at
    FROM public.profiles p
    WHERE p.role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
  ),
  scored AS (
    SELECT e.*,
      (
        COALESCE(e.new_connections_90d, 0) * 5 +
        COALESCE(e.active_mentees, 0) * 10 +
        COALESCE(e.jobs_shared_90d, 0) * 15 +
        COALESCE(e.events_attended_90d, 0) * 5 +
        COALESCE(e.applications_90d, 0) * 3 +
        COALESCE((e.profile_score)::integer, 0) / 5
      ) AS engagement_score
    FROM engagement e
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', s.id, 'full_name', s.full_name, 'graduation_year', s.graduation_year,
      'department', s.department, 'current_company', s.current_company,
      'location', s.location, 'avatar_url', s.avatar_url, 'headline', s.headline,
      'engagement_score', s.engagement_score,
      'new_connections_90d', s.new_connections_90d,
      'active_mentees', s.active_mentees,
      'jobs_shared_90d', s.jobs_shared_90d,
      'events_attended_90d', s.events_attended_90d,
      'applications_90d', s.applications_90d,
      'profile_score', s.profile_score,
      'last_active', s.last_notification_at
    ) ORDER BY s.engagement_score DESC NULLS LAST), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_alumni', count(*),
      'avg_engagement', round(avg(s.engagement_score), 1),
      'highly_engaged', count(*) FILTER (WHERE s.engagement_score >= 50),
      'moderately_engaged', count(*) FILTER (WHERE s.engagement_score >= 20 AND s.engagement_score < 50),
      'low_engagement', count(*) FILTER (WHERE s.engagement_score < 20)
    )
  ) INTO v_result FROM scored s;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_alumni_giving_admin_queue"("p_status_filter" "text" DEFAULT NULL::"text") RETURNS TABLE("contribution_id" "uuid", "giving_item_id" "uuid", "item_title" "text", "contributor_id" "uuid", "contributor_name" "text", "contributor_email" "text", "amount" numeric, "currency" "text", "status" "public"."alumni_giving_contribution_status", "proof_reference" "text", "proof_upload_url" "text", "is_anonymous" boolean, "contributor_note" "text", "submitted_at" timestamp with time zone, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    c.id AS contribution_id,
    c.giving_item_id,
    agi.title AS item_title,
    c.contributor_id,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name) AS contributor_name,
    p.email AS contributor_email,
    c.amount,
    c.currency,
    c.status,
    c.proof_reference,
    c.proof_upload_url,
    c.is_anonymous,
    c.contributor_note,
    c.submitted_at,
    c.created_at
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items agi ON agi.id = c.giving_item_id
  LEFT JOIN public.profiles p ON p.id = c.contributor_id
  WHERE c.status = COALESCE(p_status_filter::public.alumni_giving_contribution_status, c.status)
    AND (
      p_status_filter IS NOT NULL
      OR c.status IN ('payment_submitted', 'admin_verified')
    )
  ORDER BY c.submitted_at DESC NULLS LAST;
END;
$$;


CREATE OR REPLACE FUNCTION public.get_alumni_giving_item_by_id(
  p_item_id uuid
)
RETURNS public.alumni_giving_items
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
BEGIN
  SELECT * INTO v_item
  FROM public.alumni_giving_items
  WHERE id = p_item_id;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  -- Non-admin can only view active/completed/rejected/cancelled items
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    IF v_item.status NOT IN ('active', 'completed', 'rejected', 'cancelled') THEN
      RETURN NULL;
    END IF;
  END IF;

  RETURN v_item;
END;
$$;


CREATE OR REPLACE FUNCTION public.get_alumni_giving_item_stats(
  p_item_id uuid
)
RETURNS TABLE (
  total_raised numeric,
  contributor_count bigint
)
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT
    COALESCE(SUM(c.amount), 0) AS total_raised,
    COUNT(DISTINCT c.contributor_id) AS contributor_count
  FROM public.alumni_giving_contributions c
  WHERE c.giving_item_id = p_item_id
    AND c.status IN ('admin_verified', 'confirmed');
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_alumni_giving_items_for_entity"("p_link_type" "text", "p_linked_entity_id" "uuid") RETURNS TABLE("id" "uuid", "title" "text", "description" "text", "purpose_type" "public"."alumni_giving_item_purpose_type", "goal_amount" numeric, "currency" "text", "payment_mode" "public"."alumni_giving_payment_mode", "manual_instructions" "text", "reference_label" "text", "requires_proof" boolean, "is_refundable" boolean, "allow_anonymous" boolean, "allow_students" boolean, "allow_employers" boolean, "status" "public"."alumni_giving_item_status", "starts_at" timestamp with time zone, "ends_at" timestamp with time zone, "is_primary" boolean, "display_context" "text", "total_raised" numeric, "verified_contributor_count" bigint)
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  RETURN QUERY
  SELECT agi.id, agi.title, agi.description, agi.purpose_type, agi.goal_amount, agi.currency, agi.payment_mode,
    agi.manual_instructions, agi.reference_label, agi.requires_proof, agi.is_refundable, agi.allow_anonymous,
    agi.allow_students, agi.allow_employers, agi.status, agi.starts_at, agi.ends_at, agil.is_primary, agil.display_context,
    COALESCE((SELECT SUM(c.amount) FROM public.alumni_giving_contributions c WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')), 0) AS total_raised,
    COALESCE((SELECT COUNT(DISTINCT c.contributor_id) FROM public.alumni_giving_contributions c WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')), 0) AS verified_contributor_count
  FROM public.alumni_giving_items agi
  JOIN public.alumni_giving_item_links agil ON agil.giving_item_id = agi.id
  WHERE agil.link_type = p_link_type::public.alumni_giving_item_link_type
    AND agil.linked_entity_id = p_linked_entity_id
    AND agi.status IN ('active', 'completed')
  ORDER BY agil.is_primary DESC, agi.created_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION public.get_alumni_giving_leaderboard(p_limit integer DEFAULT 20)
RETURNS TABLE(
  giving_item_id uuid, item_title text, purpose_type public.alumni_giving_item_purpose_type,
  total_raised numeric, goal_amount numeric, currency text, contributor_count bigint,
  rank bigint, pct_complete numeric, days_active integer
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.require_feature_flag('alumni_giving_enabled');
  RETURN QUERY
  WITH stats AS (
    SELECT
      i.id AS giving_item_id,
      i.title AS item_title,
      i.purpose_type,
      i.goal_amount,
      i.currency,
      COALESCE(SUM(c.amount) FILTER (WHERE c.status IN ('confirmed', 'admin_verified')), 0) AS total_raised,
      COUNT(DISTINCT c.contributor_id) FILTER (WHERE c.status IN ('confirmed', 'admin_verified')) AS contributor_count,
      GREATEST(0, EXTRACT(day FROM now() - i.created_at)::int) AS days_active
    FROM public.alumni_giving_items i
    LEFT JOIN public.alumni_giving_contributions c ON c.giving_item_id = i.id
    WHERE i.status = 'active'
      AND i.tenant_id = public.current_tenant_id()
    GROUP BY i.id, i.title, i.purpose_type, i.goal_amount, i.currency, i.created_at
  )
  SELECT
    s.giving_item_id, s.item_title, s.purpose_type, s.total_raised, s.goal_amount, s.currency,
    s.contributor_count,
    ROW_NUMBER() OVER (ORDER BY s.total_raised DESC, s.contributor_count DESC) AS rank,
    CASE WHEN s.goal_amount > 0 THEN round((s.total_raised / s.goal_amount) * 100, 2) ELSE NULL END AS pct_complete,
    s.days_active
  FROM stats s
  ORDER BY s.total_raised DESC, s.contributor_count DESC
  LIMIT p_limit;
END;
$function$;


CREATE OR REPLACE FUNCTION "public"."get_applicant_profile_for_job"("p_job_id" "uuid", "p_applicant_id" "uuid") RETURNS "public"."directory_profiles_public"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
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


CREATE OR REPLACE FUNCTION "public"."get_applications_for_job_v2"("p_job_id" "uuid", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS TABLE("id" "uuid", "applicant_id" "uuid", "job_id" "uuid", "status" "text", "created_at" timestamp with time zone, "applicant_name" "text", "applicant_email" "text", "resume_url" "text", "rejection_reason" "text", "employer_internal_notes" "text", "total_count" bigint)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  with role_name as (
    select coalesce(
      nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
      nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
      'alumni'
    ) as r
  ),
  owner_ok as (
    select 1
    from public.jobs j, role_name rn
    where j.id = p_job_id
      and (
        rn.r in ('admin','super_admin')
        or j.created_by = auth.uid()
        or j.posted_by  = auth.uid()
        or j.user_id    = auth.uid()
      )
  ),
  base as (
    select
      a.id, a.applicant_id, a.job_id, a.status, a.created_at, a.resume_url,
      a.rejection_reason,
      a.employer_internal_notes,
      coalesce(p.full_name, concat_ws(' ', p.first_name, p.last_name)) as applicant_name,
      p.email as applicant_email
    from public.job_applications a
    join owner_ok ok on true
    left join public.profiles p on p.id = a.applicant_id
    where a.job_id = p_job_id
  )
  select
    b.id, b.applicant_id, b.job_id, b.status, b.created_at,
    b.applicant_name, b.applicant_email, b.resume_url,
    b.rejection_reason, b.employer_internal_notes,
    count(*) over() as total_count
  from base b
  order by b.created_at desc
  limit greatest(p_limit,0) offset greatest(p_offset,0);
$$;


CREATE OR REPLACE FUNCTION "public"."get_avg_session_rating"() RETURNS numeric
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT COALESCE(ROUND(AVG(rating)::numeric, 1), 0)
  FROM public.mentorship_session_feedback
  WHERE rating IS NOT NULL;
$$;


CREATE OR REPLACE FUNCTION "public"."get_avg_time_to_fill"("p_days" integer DEFAULT 90) RETURNS numeric
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT COALESCE(ROUND(AVG(EXTRACT(EPOCH FROM (ja.updated_at - j.created_at)) / 86400)::numeric, 1), 0)
  FROM public.jobs j
  INNER JOIN public.job_applications ja ON ja.job_id = j.id
  WHERE ja.status = 'hired'
    AND j.created_at >= now() - (p_days || ' days')::interval
    AND ja.updated_at >= j.created_at;
$$;


CREATE OR REPLACE FUNCTION "public"."get_batch_placement_report"("p_drive_id" "uuid") RETURNS TABLE("batch" "text", "total_applications" bigint, "total_shortlisted" bigint, "total_offered" bigint, "total_hired" bigint)
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.batch, 'Unknown') AS batch,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.profiles p
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.batch
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_career_trajectory_jobs"("p_user_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 5) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_current_title text;
  v_current_company text;
  v_industry text;
  v_years_experience integer;
  v_department text;
  v_skills jsonb;
  v_result jsonb;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT p.current_job_title, p.current_company, p.industry, p.years_experience,
         p.department, p.skills
  INTO v_current_title, v_current_company, v_industry, v_years_experience,
       v_department, v_skills
  FROM public.profiles p WHERE p.id = v_profile_id;

  -- Determine target experience level (next step up)
  -- If current is entry/mid, target mid/senior
  -- Score jobs that are senior to current role

  WITH trajectory AS (
    SELECT j.id, j.title, j.company_name, j.location, j.experience_level,
      j.salary_min, j.salary_max, j.industry, j.department, j.skills AS job_skills,
      j.application_deadline, j.created_at,
      (
        -- Industry match: 3 pts
        CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL
             AND lower(trim(j.industry)) = lower(trim(v_industry)) THEN 3 ELSE 0 END
        -- Department match: 2 pts
        + CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL
             AND lower(trim(j.department)) = lower(trim(v_department)) THEN 2 ELSE 0 END
        -- Skills overlap: 2 pts
        + CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
                    AND j.skills IS NOT NULL AND array_length(j.skills, 1) > 0
               THEN least(2, (
                 SELECT count(*) FROM (
                   SELECT jsonb_array_elements_text(v_skills) AS user_skill
                   INTERSECT
                   SELECT unnest(j.skills) AS job_skill
                 ) overlap
               )) ELSE 0 END
        -- Experience level progression: 3 pts for next level up
        + CASE
            WHEN v_years_experience IS NULL THEN 0
            WHEN v_years_experience < 3 AND j.experience_level IN ('mid', 'senior') THEN 3
            WHEN v_years_experience >= 3 AND v_years_experience < 7 AND j.experience_level = 'senior' THEN 3
            WHEN v_years_experience >= 7 AND j.experience_level = 'senior' THEN 1
            ELSE 0
          END
      ) AS trajectory_score,
      (
        SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
          CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL
               AND lower(trim(j.industry)) = lower(trim(v_industry))
               THEN jsonb_build_object('field', 'industry', 'label', 'Same industry') END,
          CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL
               AND lower(trim(j.department)) = lower(trim(v_department))
               THEN jsonb_build_object('field', 'department', 'label', 'Your department') END,
          CASE WHEN v_years_experience IS NOT NULL AND v_years_experience < 3
               AND j.experience_level IN ('mid', 'senior')
               THEN jsonb_build_object('field', 'level', 'label', 'Step up from entry-level') END,
          CASE WHEN v_years_experience IS NOT NULL AND v_years_experience >= 3 AND v_years_experience < 7
               AND j.experience_level = 'senior'
               THEN jsonb_build_object('field', 'level', 'label', 'Senior-level progression') END
        )) elem WHERE elem IS NOT NULL AND elem::text <> 'null'
      ) AS match_reasons
    FROM public.jobs j
    WHERE j.is_active = true
      AND j.approval_status = 'approved'
      AND coalesce(lower(j.status), 'active') = 'active'
      AND (j.application_deadline IS NULL OR j.application_deadline >= now())
      -- Exclude current company
      AND (v_current_company IS NULL OR
           lower(trim(COALESCE(j.company_name, ''))) != lower(trim(v_current_company)))
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', t.id, 'title', t.title, 'company_name', t.company_name,
      'location', t.location, 'experience_level', t.experience_level,
      'salary_min', t.salary_min, 'salary_max', t.salary_max,
      'industry', t.industry, 'department', t.department,
      'application_deadline', t.application_deadline,
      'trajectory_score', t.trajectory_score,
      'match_reasons', COALESCE(t.match_reasons, '[]'::jsonb)
    ) ORDER BY t.trajectory_score DESC, t.created_at DESC), '[]'::jsonb),
    'total_count', count(*) FILTER (WHERE t.trajectory_score > 0)
  ) INTO v_result FROM trajectory t;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_cohort_tracking"("p_graduation_year" integer DEFAULT NULL::integer) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF public.app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH cohorts AS (
    SELECT
      p.graduation_year,
      p.department,
      count(*) AS total_students,
      count(*) FILTER (WHERE p.role = 'alumni') AS alumni_count,
      count(*) FILTER (WHERE p.current_company IS NOT NULL AND p.current_company != '') AS employed_count,
      count(*) FILTER (WHERE p.linkedin_url IS NOT NULL AND p.linkedin_url != '') AS linkedin_connected,
      count(*) FILTER (WHERE p.avatar_url IS NOT NULL AND p.avatar_url != '') AS has_avatar,
      count(*) FILTER (WHERE p.headline IS NOT NULL AND p.headline != '') AS has_headline,
      -- Mentorship
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM public.mentorship_relationships mr
        WHERE mr.mentor_id = p.id AND mr.status = 'active'
      )) AS active_mentors,
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM public.mentorship_relationships mr
        WHERE mr.mentee_id = p.id AND mr.status = 'active'
      )) AS active_mentees,
      -- Placement
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM public.job_applications ja
        WHERE ja.applicant_id = p.id AND ja.status = 'offered'
      )) AS placed_count
    FROM public.profiles p
    WHERE p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_graduation_year IS NULL OR p.graduation_year = p_graduation_year)
    GROUP BY p.graduation_year, p.department
  )
  SELECT jsonb_build_object(
    'cohorts', COALESCE(jsonb_agg(jsonb_build_object(
      'graduation_year', c.graduation_year,
      'department', c.department,
      'total_students', c.total_students,
      'alumni_count', c.alumni_count,
      'employed_count', c.employed_count,
      'employment_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.employed_count::numeric / c.total_students) * 100, 1) ELSE 0 END,
      'linkedin_connected', c.linkedin_connected,
      'linkedin_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.linkedin_connected::numeric / c.total_students) * 100, 1) ELSE 0 END,
      'has_avatar', c.has_avatar,
      'has_headline', c.has_headline,
      'active_mentors', c.active_mentors,
      'active_mentees', c.active_mentees,
      'placed_count', c.placed_count,
      'placement_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.placed_count::numeric / c.total_students) * 100, 1) ELSE 0 END
    ) ORDER BY c.graduation_year DESC, c.total_students DESC), '[]'::jsonb)
  ) INTO v_result FROM cohorts c;

  RETURN COALESCE(v_result, jsonb_build_object('cohorts', '[]'::jsonb));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_company_hiring_report"("p_drive_id" "uuid") RETURNS TABLE("company_name" "text", "total_jobs" bigint, "total_applications" bigint, "total_offered" bigint, "total_hired" bigint)
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(j.company_name, 'Unknown') AS company_name,
    COUNT(DISTINCT j.id) AS total_jobs,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.jobs j
  LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    AND ja.placement_drive_id = p_drive_id
  WHERE j.placement_drive_id = p_drive_id
  GROUP BY j.company_name
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_company_team_members"("p_company_id" "uuid" DEFAULT NULL::"uuid") RETURNS TABLE("id" "uuid", "user_id" "uuid", "email" "text", "full_name" "text", "role" "text", "permissions" "jsonb", "is_active" boolean, "joined_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id UUID := auth.uid();
  v_company_id UUID;
BEGIN
  -- If company_id not provided, get caller's company
  IF p_company_id IS NULL THEN
    SELECT company_id INTO v_company_id
    FROM public.company_team_members
    WHERE user_id = v_caller_id AND is_active = true
    LIMIT 1;
  ELSE
    v_company_id := p_company_id;
  END IF;

  IF v_company_id IS NULL THEN
    RETURN;
  END IF;

  -- Verify caller is a team member
  IF NOT EXISTS (
    SELECT 1 FROM public.company_team_members
    WHERE company_id = v_company_id AND user_id = v_caller_id AND is_active = true
  ) THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT 
    ctm.id,
    ctm.user_id,
    p.email,
    p.full_name,
    ctm.role,
    ctm.permissions,
    ctm.is_active,
    ctm.joined_at
  FROM public.company_team_members ctm
  JOIN public.profiles p ON ctm.user_id = p.id
  WHERE ctm.company_id = v_company_id
  ORDER BY ctm.joined_at;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_connection_status"("user_1_id" "uuid", "user_2_id" "uuid") RETURNS "text"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  connection_status text;
BEGIN
  SELECT status INTO connection_status
  FROM connections
  WHERE (requester_id = user_1_id AND recipient_id = user_2_id)
     OR (requester_id = user_2_id AND recipient_id = user_1_id)
  LIMIT 1;

  IF connection_status IS NULL THEN
    RETURN 'idle';
  ELSE
    RETURN connection_status;
  END IF;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_dashboard_summary_for_user"("p_user_id" "uuid" DEFAULT NULL::"uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_viewer uuid := auth.uid();
  v_target uuid := COALESCE(p_user_id, v_viewer);
  v_role   text;
  v_is_deleted boolean;
  v_result jsonb;
BEGIN
  -- Require authentication
  IF v_viewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Users can only request their own summary
  IF v_target <> v_viewer THEN
    RAISE EXCEPTION 'Access denied: cannot view other users'' dashboard summary';
  END IF;

  -- Get role & deletion flag
  SELECT role, COALESCE(is_deleted, false)
  INTO v_role, v_is_deleted
  FROM public.profiles
  WHERE id = v_target;

  IF v_is_deleted OR v_role IS NULL THEN
    RAISE EXCEPTION 'User not found or deleted';
  END IF;

  -- Build JSON summary
  v_result := jsonb_build_object(
    'user_id', v_target,
    'role', v_role,

    'counts', jsonb_build_object(
      'total_alumni', (
        SELECT count(*)::int
        FROM public.profiles p
        WHERE p.role = 'alumni'
          AND p.approval_status = 'approved'
          AND COALESCE(p.is_deleted, false) = false
          AND COALESCE(p.is_active, true) = true
      ),
      'total_students', (
        SELECT count(*)::int
        FROM public.profiles p
        WHERE p.role = 'student'
          AND p.approval_status = 'approved'
          AND COALESCE(p.is_deleted, false) = false
          AND COALESCE(p.is_active, true) = true
      ),
      'total_employers', (
        SELECT count(*)::int
        FROM public.profiles p
        WHERE p.role = 'employer'
          AND p.approval_status = 'approved'
          AND COALESCE(p.is_deleted, false) = false
          AND COALESCE(p.is_active, true) = true
      ),
      'my_connections', (
        SELECT count(*)::int
        FROM public.connections c
        WHERE (c.requester_id = v_target OR c.recipient_id = v_target)
          AND c.status = 'accepted'
      ),
      'upcoming_events', (
        SELECT count(*)::int
        FROM public.events e
        WHERE e.start_date >= CURRENT_DATE
          AND e.is_published = true
          AND e.approval_status = 'approved'
      ),
      'active_jobs', (
        SELECT count(*)::int
        FROM public.jobs j
        WHERE j.is_active = true
          AND j.is_approved = true
      ),
      'unread_messages', (
        SELECT count(*)::int
        FROM public.messages m
        WHERE m.recipient_id = v_target
          AND m.read_at IS NULL
      )
    ),

    'upcoming_events_list', (
      SELECT COALESCE(
        jsonb_agg(
          jsonb_build_object(
            'id', e.id,
            'title', e.title,
            'start_date', e.start_date,
            'start_time', e.start_time,       -- alias from start_at
            'location', e.location,
            'event_type', e.event_type
          )
          ORDER BY e.start_date ASC, e.start_time ASC
        ),
        '[]'::jsonb
      )
      FROM (
        SELECT
          id,
          title,
          start_date,
          start_at AS start_time,            -- ← FIX: alias real column
          location,
          event_type
        FROM public.events
        WHERE start_date >= CURRENT_DATE
          AND is_published = true
          AND approval_status = 'approved'
        ORDER BY start_date ASC, start_at ASC
        LIMIT 3
      ) e
    ),

    'recommended_jobs_list', (
      SELECT COALESCE(
        jsonb_agg(
          jsonb_build_object(
            'id', j.id,
            'title', j.title,
            'company_name', COALESCE(c.name, j.company_name),
            'location', j.location,
            'salary_range',
              CASE 
                WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN
                  j.salary_min::text || ' - ' || j.salary_max::text
                WHEN j.salary_min IS NOT NULL THEN
                  'From ' || j.salary_min::text
                ELSE
                  'Not specified'
              END,
            'created_at', j.created_at
          )
          ORDER BY j.created_at DESC
        ),
        '[]'::jsonb
      )
      FROM (
        SELECT id, title, company_id, company_name, location,
               salary_min, salary_max, created_at
        FROM public.jobs
        WHERE is_active = true
          AND is_approved = true
        ORDER BY created_at DESC
        LIMIT 3
      ) j
      LEFT JOIN public.companies c ON c.id = j.company_id
    ),

    'role_data',
      CASE 
        WHEN v_role = 'employer' THEN
          jsonb_build_object(
            'my_active_jobs', (
              SELECT count(*)::int
              FROM public.jobs j
              WHERE j.created_by = v_target
                AND j.is_active = true
            ),
            'my_total_applications', (
              SELECT count(*)::int
              FROM public.job_applications ja
              JOIN public.jobs j ON j.id = ja.job_id
              WHERE j.created_by = v_target
            )
          )
        WHEN v_role IN ('student', 'alumni') THEN
          jsonb_build_object(
            'my_applications', (
              SELECT count(*)::int
              FROM public.job_applications ja
              WHERE ja.applicant_id = v_target
            ),
            'my_pending_applications', (
              SELECT count(*)::int
              FROM public.job_applications ja
              WHERE ja.applicant_id = v_target
                AND ja.status = 'pending'
            )
          )
        ELSE '{}'::jsonb
      END
  );

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION public.get_data_subject_requests_for_admin()
RETURNS TABLE (
  id UUID,
  user_id UUID,
  request_type TEXT,
  status TEXT,
  details TEXT,
  admin_notes TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_super_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Super Admin only';
  END IF;

  RETURN QUERY
  SELECT r.id, r.user_id, r.request_type, r.status, r.details, r.admin_notes, r.created_at
  FROM public.data_subject_requests r
  ORDER BY r.created_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_department_placement_report"("p_drive_id" "uuid") RETURNS TABLE("department" "text", "total_applications" bigint, "total_shortlisted" bigint, "total_offered" bigint, "total_hired" bigint)
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.department, 'Unknown') AS department,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.profiles p
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.department
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_department_placement_summary"("p_academic_year" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF public.app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH dept_stats AS (
    SELECT
      COALESCE(j.department, p.department, 'Unspecified') AS department,
      COUNT(DISTINCT ja.id) AS total_applications,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.status IN ('under_review', 'interviewing', 'offered')) AS shortlisted,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.status IN ('interviewing', 'offered')) AS interviewed,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.status IN ('offered')) AS offered,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.status = 'offered') AS hired,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.status = 'rejected') AS rejected,
      COUNT(DISTINCT j.id) AS unique_jobs,
      COUNT(DISTINCT pd.id) AS unique_drives
    FROM public.job_applications ja
    LEFT JOIN public.jobs j ON j.id = ja.job_id
    LEFT JOIN public.profiles p ON p.id = ja.applicant_id
    LEFT JOIN public.placement_drives pd ON pd.id = ja.placement_drive_id
    WHERE (p_academic_year IS NULL OR pd.academic_year = p_academic_year)
      AND ja.placement_drive_id IS NOT NULL
    GROUP BY COALESCE(j.department, p.department, 'Unspecified')
  )
  SELECT jsonb_build_object(
    'departments', COALESCE(jsonb_agg(jsonb_build_object(
      'department', d.department,
      'total_applications', d.total_applications,
      'shortlisted', d.shortlisted,
      'interviewed', d.interviewed,
      'offered', d.offered,
      'hired', d.hired,
      'rejected', d.rejected,
      'unique_jobs', d.unique_jobs,
      'unique_drives', d.unique_drives,
      'placement_rate_pct', CASE WHEN d.total_applications > 0
        THEN round((d.hired::numeric / d.total_applications) * 100, 1) ELSE 0 END,
      'shortlist_rate_pct', CASE WHEN d.total_applications > 0
        THEN round((d.shortlisted::numeric / d.total_applications) * 100, 1) ELSE 0 END
    ) ORDER BY d.total_applications DESC), '[]'::jsonb)
  ) INTO v_result FROM dept_stats d;

  RETURN COALESCE(v_result, jsonb_build_object('departments', '[]'::jsonb));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_directory_plan_features"() RETURNS TABLE("feature_key" "text", "enabled" boolean)
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT key::text, enabled FROM public.feature_flags WHERE key LIKE 'directory_%';
$$;


CREATE OR REPLACE FUNCTION "public"."get_drive_applicants"("p_drive_id" "uuid") RETURNS TABLE("application_id" "uuid", "job_id" "uuid", "job_title" "text", "applicant_id" "uuid", "applicant_email" "text", "applicant_name" "text", "applicant_department" "text", "applicant_batch" "text", "cgpa" numeric, "backlog_status" "text", "placement_status" "text", "placement_notes" "text", "shortlisted_at" timestamp with time zone, "interview_scheduled_at" timestamp with time zone, "interview_round" integer, "interview_feedback" "jsonb", "is_eligible" boolean, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        metadata
    )
    SELECT
        'placement_drive_applicants_view',
        'Viewed drive applicants',
        auth.uid(),
        p.role::text,
        'placement',
        'placement_drive',
        p_drive_id,
        jsonb_build_object('drive_id', p_drive_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    RETURN QUERY
    SELECT
        ja.id AS application_id,
        j.id AS job_id,
        j.title AS job_title,
        p.id AS applicant_id,
        p.email AS applicant_email,
        COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS applicant_name,
        p.department AS applicant_department,
        p.batch AS applicant_batch,
        spp.cgpa,
        spp.backlog_status,
        ja.placement_status,
        ja.placement_notes,
        ja.shortlisted_at,
        ja.interview_scheduled_at,
        ja.interview_round,
        ja.interview_feedback,
        public.check_student_eligibility_for_profile(p.id, pd.id, j.id) AS is_eligible,
        ja.created_at
    FROM public.placement_drives pd
    JOIN public.jobs j ON j.placement_drive_id = pd.id
    JOIN public.job_applications ja ON ja.job_id = j.id
    JOIN public.profiles p ON p.id = ja.applicant_id
    LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
    WHERE pd.id = p_drive_id
      AND pd.is_deleted = false
    ORDER BY ja.created_at DESC;
END $$;


CREATE OR REPLACE FUNCTION "public"."get_drives_matching_profile"("p_user_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 10) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_department text;
  v_graduation_year integer;
  v_cgpa numeric;
  v_backlog_status text;
  v_result jsonb;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get student profile data
  SELECT p.department, p.graduation_year, spp.cgpa, spp.backlog_status
  INTO v_department, v_graduation_year, v_cgpa, v_backlog_status
  FROM public.profiles p
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  WHERE p.id = v_profile_id;

  WITH scored_drives AS (
    SELECT
      pd.id, pd.title, pd.description, pd.academic_year, pd.season,
      pd.drive_type, pd.status, pd.open_at, pd.close_at,
      pd.company_id, c.name AS company_name, c.logo_url AS company_logo,
      -- Count of jobs in this drive
      (SELECT count(*) FROM public.jobs j WHERE j.placement_drive_id = pd.id AND j.is_active = true) AS job_count,
      -- Eligibility scoring
      (
        CASE
          WHEN er.eligible_departments IS NULL OR array_length(er.eligible_departments, 1) IS NULL THEN 1
          WHEN v_department IS NOT NULL AND EXISTS (
            SELECT 1 FROM unnest(er.eligible_departments) d
            WHERE lower(trim(d)) = lower(trim(v_department))
          ) THEN 1
          ELSE 0
        END
      ) AS dept_eligible,
      (
        CASE
          WHEN er.eligible_batches IS NULL OR array_length(er.eligible_batches, 1) IS NULL THEN 1
          WHEN v_graduation_year IS NOT NULL AND v_graduation_year::text = ANY(er.eligible_batches) THEN 1
          ELSE 0
        END
      ) AS batch_eligible,
      (
        CASE
          WHEN er.min_cgpa IS NULL THEN 1
          WHEN v_cgpa IS NOT NULL AND v_cgpa >= er.min_cgpa THEN 1
          ELSE 0
        END
      ) AS cgpa_eligible,
      (
        CASE
          WHEN er.max_backlogs IS NULL OR er.max_backlogs = 0 THEN
            CASE WHEN v_backlog_status IS NULL OR v_backlog_status = 'none' OR v_backlog_status = 'cleared' THEN 1 ELSE 0 END
          ELSE
            CASE WHEN v_backlog_status IS NULL OR v_backlog_status != 'active' THEN 1 ELSE 0 END
          END
      ) AS backlog_eligible,
      -- Match reasons
      (
        SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
          CASE WHEN er.eligible_departments IS NOT NULL AND array_length(er.eligible_departments, 1) > 0
               AND v_department IS NOT NULL AND EXISTS (
                 SELECT 1 FROM unnest(er.eligible_departments) d
                 WHERE lower(trim(d)) = lower(trim(v_department))
               )
               THEN jsonb_build_object('field', 'department', 'label', 'Your dept is eligible') END,
          CASE WHEN er.eligible_batches IS NOT NULL AND array_length(er.eligible_batches, 1) > 0
               AND v_graduation_year IS NOT NULL AND v_graduation_year::text = ANY(er.eligible_batches)
               THEN jsonb_build_object('field', 'batch', 'label', v_graduation_year || ' batch eligible') END,
          CASE WHEN er.min_cgpa IS NOT NULL AND v_cgpa IS NOT NULL AND v_cgpa >= er.min_cgpa
               THEN jsonb_build_object('field', 'cgpa', 'label', 'CGPA ' || v_cgpa || ' >= ' || er.min_cgpa) END,
          CASE WHEN er.max_backlogs IS NOT NULL AND er.max_backlogs = 0
               AND (v_backlog_status IS NULL OR v_backlog_status IN ('none', 'cleared'))
               THEN jsonb_build_object('field', 'backlog', 'label', 'No active backlogs') END
        )) elem WHERE elem IS NOT NULL AND elem::text <> 'null'
      ) AS match_reasons,
      -- Eligibility issues (what's blocking)
      (
        SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
          CASE WHEN er.eligible_departments IS NOT NULL AND array_length(er.eligible_departments, 1) > 0
               AND (v_department IS NULL OR NOT EXISTS (
                 SELECT 1 FROM unnest(er.eligible_departments) d
                 WHERE lower(trim(d)) = lower(trim(v_department))
               ))
               THEN jsonb_build_object('field', 'department', 'label', 'Your department is not in the eligible list') END,
          CASE WHEN er.eligible_batches IS NOT NULL AND array_length(er.eligible_batches, 1) > 0
               AND (v_graduation_year IS NULL OR NOT v_graduation_year::text = ANY(er.eligible_batches))
               THEN jsonb_build_object('field', 'batch', 'label', 'Your batch is not eligible') END,
          CASE WHEN er.min_cgpa IS NOT NULL AND (v_cgpa IS NULL OR v_cgpa < er.min_cgpa)
               THEN jsonb_build_object('field', 'cgpa', 'label', 'Need CGPA >= ' || er.min_cgpa || 
                    CASE WHEN v_cgpa IS NOT NULL THEN ' (you have ' || v_cgpa || ')' ELSE '' END) END,
          CASE WHEN er.max_backlogs IS NOT NULL AND er.max_backlogs = 0 AND v_backlog_status = 'active'
               THEN jsonb_build_object('field', 'backlog', 'label', 'Active backlogs not allowed') END
        )) elem WHERE elem IS NOT NULL AND elem::text <> 'null'
      ) AS eligibility_issues
    FROM public.placement_drives pd
    LEFT JOIN public.companies c ON c.id = pd.company_id
    LEFT JOIN public.placement_eligibility_rules er ON er.placement_drive_id = pd.id AND er.is_active = true
    WHERE pd.status IN ('open', 'draft')
      AND COALESCE(pd.is_deleted, false) = false
      AND (pd.close_at IS NULL OR pd.close_at >= now())
  ),
  ranked AS (
    SELECT s.*,
      (s.dept_eligible + s.batch_eligible + s.cgpa_eligible + s.backlog_eligible) AS eligibility_score,
      count(*) OVER () AS total_count
    FROM scored_drives s
    ORDER BY
      (s.dept_eligible + s.batch_eligible + s.cgpa_eligible + s.backlog_eligible) DESC,
      s.job_count DESC,
      s.title
    LIMIT greatest(1, least(p_limit, 50))
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'description', r.description,
      'academic_year', r.academic_year, 'season', r.season,
      'drive_type', r.drive_type, 'status', r.status,
      'open_at', r.open_at, 'close_at', r.close_at,
      'company_name', r.company_name, 'company_logo', r.company_logo,
      'job_count', r.job_count,
      'eligibility_score', r.eligibility_score,
      'is_eligible', r.eligibility_score = 4,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'eligibility_issues', COALESCE(r.eligibility_issues, '[]'::jsonb)
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_eligible_students_for_drive"("p_drive_id" "uuid", "p_job_id" "uuid" DEFAULT NULL::"uuid") RETURNS TABLE("profile_id" "uuid", "email" "text", "full_name" "text", "department" "text", "batch" "text", "cgpa" numeric, "backlog_status" "text", "is_eligible" boolean)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        metadata
    )
    SELECT
        'placement_eligibility_preview',
        'Previewed eligible students',
        auth.uid(),
        p.role::text,
        'placement',
        'placement_drive',
        p_drive_id,
        jsonb_build_object('drive_id', p_drive_id, 'job_id', p_job_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    RETURN QUERY
    SELECT
        p.id AS profile_id,
        p.email,
        COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS full_name,
        p.department,
        p.batch,
        spp.cgpa,
        spp.backlog_status,
        public.check_student_eligibility_for_profile(p.id, p_drive_id, p_job_id) AS is_eligible
    FROM public.profiles p
    LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
    WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
    ORDER BY p.email;
END $$;


CREATE OR REPLACE FUNCTION "public"."get_event_attendance_counts"("p_event_ids" "uuid"[]) RETURNS TABLE("event_id" "uuid", "total_attendees" integer)
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  SELECT e.id AS event_id,
         COALESCE(COUNT(r.*) FILTER (WHERE LOWER(r.attendance_status) = 'going'), 0) AS total_attendees
  FROM UNNEST(p_event_ids) AS e(id)
  LEFT JOIN public.event_rsvps r ON r.event_id = e.id
  GROUP BY e.id
$$;


CREATE OR REPLACE FUNCTION "public"."get_event_feedback_details"("p_event_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NOT is_admin_or_event_owner(p_event_id) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  
  RETURN (
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'id', ef.id,
        'profile_name', p.full_name,
        'overall_rating', ef.overall_rating,
        'content_rating', ef.content_rating,
        'speakers_rating', ef.speakers_rating,
        'logistics_rating', ef.logistics_rating,
        'venue_rating', ef.venue_rating,
        'communication_rating', ef.communication_rating,
        'worked_well', ef.worked_well,
        'could_improve', ef.could_improve,
        'interest_level', ef.interest_level,
        'future_suggestions', ef.future_suggestions,
        'submitted_at', ef.created_at
      ) ORDER BY ef.created_at DESC
    ), '[]'::jsonb)
    FROM public.event_feedback ef
    JOIN public.profiles p ON p.id = ef.user_id
    WHERE ef.event_id = p_event_id
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_event_feedback_summary"("p_event_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NOT is_admin_or_event_owner(p_event_id) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;
  
  RETURN (
    SELECT jsonb_build_object(
      'total_responses', COUNT(*),
      'avg_overall', ROUND(AVG(overall_rating)::numeric, 2),
      'avg_content', ROUND(AVG(content_rating)::numeric, 2),
      'avg_speakers', ROUND(AVG(speakers_rating)::numeric, 2),
      'avg_logistics', ROUND(AVG(logistics_rating)::numeric, 2),
      'avg_venue', ROUND(AVG(venue_rating)::numeric, 2),
      'avg_communication', ROUND(AVG(communication_rating)::numeric, 2),
      'interest_breakdown', jsonb_build_object(
        'very_interested', COUNT(*) FILTER (WHERE interest_level = 'very_interested'),
        'somewhat_interested', COUNT(*) FILTER (WHERE interest_level = 'somewhat_interested'),
        'not_interested', COUNT(*) FILTER (WHERE interest_level = 'not_interested')
      )
    )
    FROM public.event_feedback
    WHERE event_id = p_event_id
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_event_payment_info"("p_event_id" "uuid") RETURNS "public"."event_payment_settings"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_settings public.event_payment_settings;
  v_profile public.profiles%ROWTYPE;
BEGIN
  IF public.is_user_blocked(auth.uid()) THEN RAISE EXCEPTION 'Your account is blocked'; END IF;
  SELECT * INTO v_profile FROM public.profiles WHERE id = auth.uid();
  IF NOT FOUND THEN RAISE EXCEPTION 'Profile not found'; END IF;
  IF v_profile.approval_status = 'rejected' THEN RAISE EXCEPTION 'Your profile has been rejected'; END IF;
  IF v_profile.approval_status = 'pending' THEN RAISE EXCEPTION 'Your profile is pending approval'; END IF;
  IF v_profile.role != 'alumni'::public.app_role_enum THEN RAISE EXCEPTION 'Event payments are restricted to approved alumni'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.feature_flags WHERE key = 'event_payments_enabled' AND enabled = true) THEN
    RAISE EXCEPTION 'Event payments are not enabled';
  END IF;
  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND OR v_settings.payment_mode = 'none' THEN RAISE EXCEPTION 'Payments are not required for this event'; END IF;
  RETURN v_settings;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_event_satisfaction"() RETURNS numeric
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT COALESCE(ROUND(AVG(rating)::numeric, 1), 0)
  FROM public.event_feedback
  WHERE rating IS NOT NULL;
$$;


CREATE OR REPLACE FUNCTION "public"."get_job_application_resume_path_for_viewer"("p_application_id" "uuid") RETURNS "text"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_path text;
begin
  -- Get stored resume path or URL (newer flows use bucket path only)
  select coalesce(a.resume_path, a.resume_url)
  into v_path
  from public.job_applications a
  where a.id = p_application_id;

  if v_path is null then
    return null;
  end if;

  -- Enforce authorization via existing can_read_resume helper
  if not public.can_read_resume(v_path) then
    raise exception 'Not allowed to view resume for this application'
      using errcode = '42501';
  end if;

  return v_path;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."get_job_deadline_alerts"("p_user_id" "uuid" DEFAULT NULL::"uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_result jsonb;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  WITH alerts AS (
    SELECT
      j.id, j.title, j.company_name, j.location, j.application_deadline,
      j.salary_min, j.salary_max, j.job_type, j.department,
      EXTRACT(EPOCH FROM (j.application_deadline - now())) / 3600 AS hours_remaining,
      CASE
        WHEN j.application_deadline - now() <= interval '12 hours' THEN 'critical'
        WHEN j.application_deadline - now() <= interval '24 hours' THEN 'urgent'
        ELSE 'warning'
      END AS urgency_level,
      -- Check if user has started an application
      EXISTS (
        SELECT 1 FROM public.job_applications ja
        WHERE ja.job_id = j.id AND ja.applicant_id = v_profile_id
      ) AS has_applied
    FROM public.jobs j
    WHERE j.is_active = true
      AND j.approval_status = 'approved'
      AND coalesce(lower(j.status), 'active') = 'active'
      AND j.application_deadline IS NOT NULL
      AND j.application_deadline > now()
      AND j.application_deadline <= now() + interval '48 hours'
      -- Department match
      AND (
        j.department IS NULL OR
        EXISTS (
          SELECT 1 FROM public.profiles p
          WHERE p.id = v_profile_id
            AND p.department IS NOT NULL
            AND (lower(trim(j.department)) = lower(trim(p.department))
                 OR lower(trim(j.department)) ILIKE '%' || lower(trim(p.department)) || '%')
        )
      )
      -- User hasn't applied
      AND NOT EXISTS (
        SELECT 1 FROM public.job_applications ja
        WHERE ja.job_id = j.id AND ja.applicant_id = v_profile_id
      )
    ORDER BY j.application_deadline ASC
    LIMIT 10
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', a.id, 'title', a.title, 'company_name', a.company_name,
      'location', a.location, 'application_deadline', a.application_deadline,
      'salary_min', a.salary_min, 'salary_max', a.salary_max,
      'job_type', a.job_type, 'department', a.department,
      'hours_remaining', round(a.hours_remaining, 0),
      'urgency_level', a.urgency_level,
      'has_applied', a.has_applied
    )), '[]'::jsonb),
    'total_count', count(*)
  ) INTO v_result FROM alerts a;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_job_for_edit"("p_job_id" "uuid") RETURNS "public"."jobs"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select j.*
    from public.jobs j
   where j.id = p_job_id
     and (
           j.posted_by = auth.uid()
        or j.user_id   = auth.uid()
        or exists (
             select 1 from public.companies c
              where c.id = j.company_id
                and c.created_by = auth.uid()
          )
        or public.is_admin()
     )
  limit 1
$$;


CREATE OR REPLACE FUNCTION "public"."get_job_posting_funnel"("p_job_id" "uuid" DEFAULT NULL::"uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF public.app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH job_stats AS (
    SELECT
      j.id, j.title, j.company_name, j.department, j.location,
      j.created_at, j.deadline, j.application_deadline,
      COUNT(ja.id) AS total_applications,
      COUNT(ja.id) FILTER (WHERE ja.status = 'submitted' OR ja.status = 'submitted') AS submitted,
      COUNT(ja.id) FILTER (WHERE ja.status = 'under_review' OR ja.status = 'under_review') AS under_review,
      COUNT(ja.id) FILTER (WHERE ja.status = 'under_review' OR ja.status = 'under_review') AS shortlisted,
      COUNT(ja.id) FILTER (WHERE ja.status = 'interviewing' OR ja.status = 'interviewing') AS interviewing,
      COUNT(ja.id) FILTER (WHERE ja.status = 'offered' OR ja.status = 'offered') AS offered,
      COUNT(ja.id) FILTER (WHERE ja.status = 'offered' OR ja.status = 'offered') AS hired,
      COUNT(ja.id) FILTER (WHERE ja.status = 'rejected' OR ja.status = 'rejected') AS rejected,
      COUNT(ja.id) FILTER (WHERE ja.withdrawn_at IS NOT NULL OR ja.withdrawn_at IS NOT NULL) AS withdrawn,
      -- Time metrics
      AVG(EXTRACT(EPOCH FROM (ja.updated_at - ja.submitted_at)) / 86400) FILTER (WHERE ja.status IN ('offered')) AS avg_days_to_offer
    FROM public.jobs j
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE (p_job_id IS NULL OR j.id = p_job_id)
      AND j.is_active = true
    GROUP BY j.id, j.title, j.company_name, j.department, j.location, j.created_at, j.deadline, j.application_deadline
  )
  SELECT jsonb_build_object(
    'jobs', COALESCE(jsonb_agg(jsonb_build_object(
      'job_id', s.id, 'title', s.title, 'company_name', s.company_name,
      'department', s.department, 'location', s.location,
      'created_at', s.created_at, 'deadline', s.deadline,
      'application_deadline', s.application_deadline,
      'funnel', jsonb_build_array(
        jsonb_build_object('stage', 'Submitted', 'count', s.submitted),
        jsonb_build_object('stage', 'Under Review', 'count', s.under_review),
        jsonb_build_object('stage', 'Shortlisted', 'count', s.shortlisted),
        jsonb_build_object('stage', 'Interviewing', 'count', s.interviewing),
        jsonb_build_object('stage', 'Offered', 'count', s.offered),
        jsonb_build_object('stage', 'Hired', 'count', s.hired)
      ),
      'total_applications', s.total_applications,
      'submitted', s.submitted, 'under_review', s.under_review,
      'shortlisted', s.shortlisted, 'interviewing', s.interviewing,
      'offered', s.offered, 'hired', s.hired,
      'rejected', s.rejected, 'withdrawn', s.withdrawn,
      'avg_days_to_offer', CASE WHEN s.avg_days_to_offer IS NOT NULL
        THEN round(s.avg_days_to_offer, 1) ELSE null END,
      'conversion_rate_pct', CASE WHEN s.total_applications > 0
        THEN round((s.hired::numeric / s.total_applications) * 100, 1) ELSE 0 END
    ) ORDER BY s.total_applications DESC), '[]'::jsonb)
  ) INTO v_result FROM job_stats s;

  RETURN COALESCE(v_result, jsonb_build_object('jobs', '[]'::jsonb));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_job_success_rate"("p_days" integer DEFAULT 90) RETURNS TABLE("total_applications" bigint, "hired_count" bigint, "success_rate" numeric)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT
    COUNT(*)::bigint AS total_applications,
    COUNT(*) FILTER (WHERE status = 'hired')::bigint AS hired_count,
    CASE
      WHEN COUNT(*) = 0 THEN 0::numeric
      ELSE ROUND((COUNT(*) FILTER (WHERE status = 'hired')::numeric / COUNT(*)::numeric) * 100, 1)
    END AS success_rate
  FROM public.job_applications
  WHERE created_at >= now() - (p_days || ' days')::interval;
$$;


CREATE OR REPLACE FUNCTION "public"."get_mentor_contact"("mentor_uuid" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  allowed boolean := false;
  v jsonb := '{}'::jsonb;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  -- Accepted request or active/accepted relationship
  select exists (
    select 1
    from public.mentorship_requests rq
    where rq.mentor_id = mentor_uuid
      and rq.mentee_id = auth.uid()
      and rq.status = 'accepted'
    union
    select 1
    from public.mentorship_relationships rel
    where rel.mentor_id = mentor_uuid
      and rel.mentee_id = auth.uid()
      and rel.status in ('active','accepted')
  ) into allowed;

  if not allowed then
    raise exception 'Access denied: no accepted/active mentorship with this mentor';
  end if;

  -- Return ONLY safe contact info (extend when ready)
  select jsonb_build_object(
    'default_meeting_link', mp.default_meeting_link
  )
  into v
  from public.mentor_profiles mp
  where mp.user_id = mentor_uuid;

  return coalesce(v, '{}'::jsonb);
end;
$$;


CREATE OR REPLACE FUNCTION "public"."get_mentors_for_current_mentee"("p_limit" integer DEFAULT 20, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."v_mentors_public"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  SELECT *
  FROM public.v_mentors_public
  WHERE user_id <> auth.uid()    -- exclude current user
  ORDER BY created_at DESC
  LIMIT p_limit OFFSET p_offset;
$$;


CREATE OR REPLACE FUNCTION "public"."get_mentorship_effectiveness_report"("p_academic_year" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH mentorship_stats AS (
    SELECT
      mr.mentor_id,
      p.full_name AS mentor_name,
      p.department AS mentor_department,
      p.graduation_year AS mentor_batch,
      p.current_company AS mentor_company,
      p.headline AS mentor_headline,
      count(*) AS total_mentees,
      count(*) FILTER (WHERE mr.status = 'active') AS active_mentees,
      count(*) FILTER (WHERE mr.status = 'completed') AS completed_mentees,
      count(*) FILTER (WHERE mr.status = 'cancelled') AS cancelled_mentees,
      COALESCE(
        avg(EXTRACT(EPOCH FROM (mr.updated_at - mr.created_at)) / 86400)
          FILTER (WHERE mr.status = 'completed'),
        0
      ) AS avg_duration_days,
      count(*) FILTER (
        WHERE mr.status IN ('active', 'completed')
          AND EXISTS (
            SELECT 1 FROM public.job_applications ja
            WHERE ja.applicant_id = mr.mentee_id
              AND ja.status = 'offered'
          )
      ) AS mentees_placed
    FROM public.mentorship_relationships mr
    JOIN public.profiles p ON p.id = mr.mentor_id
    WHERE p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
    GROUP BY mr.mentor_id, p.full_name, p.department, p.graduation_year, p.current_company, p.headline
  ),
  program_stats AS (
    SELECT
      count(DISTINCT mentor_id) AS total_mentors,
      coalesce(sum(total_mentees), 0) AS total_mentees,
      coalesce(sum(active_mentees), 0) AS total_active,
      coalesce(sum(completed_mentees), 0) AS total_completed,
      coalesce(sum(cancelled_mentees), 0) AS total_cancelled,
      coalesce(sum(mentees_placed), 0) AS total_placed,
      coalesce(round(avg(avg_duration_days), 1), 0) AS avg_program_duration
    FROM mentorship_stats
  )
  SELECT jsonb_build_object(
    'mentors', (
      SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'mentor_id', m.mentor_id,
        'mentor_name', m.mentor_name,
        'mentor_department', m.mentor_department,
        'mentor_batch', m.mentor_batch,
        'mentor_company', m.mentor_company,
        'mentor_headline', m.mentor_headline,
        'total_mentees', m.total_mentees,
        'active_mentees', m.active_mentees,
        'completed_mentees', m.completed_mentees,
        'cancelled_mentees', m.cancelled_mentees,
        'avg_duration_days', round(m.avg_duration_days, 1),
        'mentees_placed', m.mentees_placed,
        'effectiveness_score', CASE WHEN m.total_mentees > 0
          THEN round(((m.completed_mentees * 3 + m.mentees_placed * 5 + m.active_mentees * 2)::numeric / m.total_mentees) * 10, 1) ELSE 0 END,
        'placement_rate', CASE WHEN m.total_mentees > 0
          THEN round((m.mentees_placed::numeric / m.total_mentees) * 100, 1) ELSE 0 END,
        'completion_rate', CASE WHEN m.total_mentees > 0
          THEN round((m.completed_mentees::numeric / m.total_mentees) * 100, 1) ELSE 0 END
      ) ORDER BY (m.completed_mentees + m.mentees_placed) DESC NULLS LAST), '[]'::jsonb)
      FROM mentorship_stats m
    ),
    'program_summary', (
      SELECT jsonb_build_object(
        'total_mentors', ps.total_mentors,
        'total_mentees', ps.total_mentees,
        'active_relationships', ps.total_active,
        'completed_relationships', ps.total_completed,
        'cancelled_relationships', ps.total_cancelled,
        'mentees_placed', ps.total_placed,
        'avg_duration_days', ps.avg_program_duration,
        'overall_completion_rate', CASE WHEN ps.total_mentees > 0
          THEN round((ps.total_completed::numeric / ps.total_mentees) * 100, 1) ELSE 0 END,
        'overall_placement_rate', CASE WHEN ps.total_mentees > 0
          THEN round((ps.total_placed::numeric / ps.total_mentees) * 100, 1) ELSE 0 END,
        'overall_effectiveness', CASE WHEN ps.total_mentees > 0
          THEN round(((ps.total_completed * 3 + ps.total_placed * 5 + ps.total_active * 2)::numeric / ps.total_mentees) * 10, 1) ELSE 0 END
      )
      FROM program_stats ps
    )
  ) INTO v_result;

  RETURN COALESCE(v_result, jsonb_build_object('mentors', '[]'::jsonb, 'program_summary', jsonb_build_object()));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_mentorship_progress"("p_relationship_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_participant BOOLEAN;
  v_relationship RECORD;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM public.mentorship_relationships mr
    WHERE mr.id = p_relationship_id
      AND (mr.mentor_id = v_user_id OR mr.mentee_id = v_user_id)
  ) INTO v_is_participant;

  IF NOT v_is_participant THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Not authorized to view this relationship');
    END IF;
  END IF;

  SELECT 
    id, goals, progress_percentage, mentor_feedback, mentee_feedback,
    status, start_date, end_date, completion_date,
    mentor_id, mentee_id
  INTO v_relationship
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF v_relationship IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'progress', jsonb_build_object(
      'relationship_id', v_relationship.id,
      'goals', v_relationship.goals,
      'progress_percentage', v_relationship.progress_percentage,
      'total_goals', jsonb_array_length(COALESCE(v_relationship.goals, '[]'::jsonb)),
      'achieved_goals', (
        SELECT COUNT(*)::int 
        FROM jsonb_array_elements(COALESCE(v_relationship.goals, '[]'::jsonb)) AS goal 
        WHERE (goal->>'achieved')::boolean = true
      ),
      'mentor_feedback_submitted', (v_relationship.mentor_feedback IS NOT NULL),
      'mentee_feedback_submitted', (v_relationship.mentee_feedback IS NOT NULL),
      'status', v_relationship.status,
      'start_date', v_relationship.start_date,
      'end_date', v_relationship.end_date,
      'completion_date', v_relationship.completion_date,
      'can_submit_feedback', v_relationship.status = 'active',
      'is_mentor', (v_relationship.mentor_id = v_user_id),
      'is_mentee', (v_relationship.mentee_id = v_user_id)
    )
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_mentorship_requests_this_month"() RETURNS bigint
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT COUNT(*)::bigint
  FROM public.mentorship_relationships
  WHERE created_at > now() - interval '1 month';
$$;


CREATE OR REPLACE FUNCTION public.get_mentorship_session_history(p_relationship_id UUID)
RETURNS TABLE(
  session_id UUID,
  scheduled_at TIMESTAMPTZ,
  started_at TIMESTAMPTZ,
  ended_at TIMESTAMPTZ,
  status TEXT,
  mentor_notes TEXT,
  goals JSONB,
  rating INTEGER,
  feedback_text TEXT,
  duration_minutes INTEGER
)
LANGUAGE sql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    s.id AS session_id,
    s.scheduled_at,
    s.started_at,
    s.ended_at,
    s.status,
    s.mentor_notes,
    s.goals,
    f.rating,
    f.feedback_text,
    CASE
      WHEN s.started_at IS NOT NULL AND s.ended_at IS NOT NULL
      THEN EXTRACT(EPOCH FROM (s.ended_at - s.started_at)) / 60
      ELSE NULL
    END::integer AS duration_minutes
  FROM public.mentorship_sessions s
  LEFT JOIN public.mentorship_session_feedback f ON f.session_id = s.id
  WHERE s.relationship_id = p_relationship_id
  ORDER BY s.scheduled_at DESC;
$$;


CREATE OR REPLACE FUNCTION "public"."get_mentorship_success_rate"("p_days" integer DEFAULT 90) RETURNS numeric
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT COALESCE(ROUND(
    (COUNT(*) FILTER (WHERE status = 'completed')::numeric /
     NULLIF(COUNT(*)::numeric, 0)) * 100, 1
  ), 0)
  FROM public.mentorship_relationships
  WHERE created_at >= now() - (p_days || ' days')::interval;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_achievements"() RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := auth.uid();
BEGIN
  RETURN (
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'id', pa.id,
        'category', pa.category,
        'title', pa.title,
        'organization', pa.organization,
        'year', pa.year,
        'url', pa.url,
        'description', pa.description
      ) ORDER BY pa.year DESC NULLS LAST, pa.created_at DESC
    ), '[]'::jsonb)
    FROM public.profile_achievements pa
    WHERE pa.profile_id = v_profile_id
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_alumni_giving_contributions"() RETURNS TABLE("contribution_id" "uuid", "giving_item_id" "uuid", "item_title" "text", "item_purpose_type" "public"."alumni_giving_item_purpose_type", "amount" numeric, "currency" "text", "status" "public"."alumni_giving_contribution_status", "is_anonymous" boolean, "proof_reference" "text", "submitted_at" timestamp with time zone, "verified_at" timestamp with time zone, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  RETURN QUERY
  SELECT c.id AS contribution_id, c.giving_item_id, agi.title AS item_title,
    agi.purpose_type AS item_purpose_type, c.amount, c.currency, c.status,
    c.is_anonymous, c.proof_reference, c.submitted_at, c.verified_at, c.created_at
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items agi ON agi.id = c.giving_item_id
  WHERE c.contributor_id = auth.uid()
  ORDER BY c.created_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_consent_preferences"() RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  RETURN COALESCE(
    (SELECT jsonb_agg(jsonb_build_object(
      'consent_type', pc.consent_type,
      'granted', pc.granted,
      'consent_version', pc.consent_version,
      'source', pc.source,
      'created_at', pc.created_at,
      'updated_at', pc.updated_at
    ))
    FROM public.privacy_consents pc
    WHERE pc.user_id = v_user_id),
    '[]'::jsonb
  );
END;
$$;


CREATE OR REPLACE FUNCTION public.get_my_consent_preferences()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  RETURN COALESCE(
    (SELECT jsonb_agg(jsonb_build_object(
      'consent_type', uc.consent_type,
      'granted',      uc.consent_given AND uc.revoked_at IS NULL,
      'consent_version', COALESCE(uc.consent_text_hash, '1.0'),
      'source',       'user_consents',
      'created_at',   uc.granted_at,
      'updated_at',   COALESCE(uc.revoked_at, uc.granted_at)
    ))
    FROM public.user_consents uc
    WHERE uc.user_id = v_user_id),
    '[]'::jsonb
  );
END;
$$;


CREATE OR REPLACE FUNCTION public.get_my_cookie_consent_history()
RETURNS TABLE (
  id UUID,
  consent_version TEXT,
  policy_version TEXT,
  categories_accepted TEXT[],
  categories_rejected TEXT[],
  source_page TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT c.id, c.consent_version, c.policy_version, c.categories_accepted,
         c.categories_rejected, c.source_page, c.created_at
  FROM public.cookie_consent_logs c
  WHERE c.user_id = auth.uid()
  ORDER BY c.created_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION public.get_my_data_subject_requests()
RETURNS TABLE (
  id UUID,
  request_type TEXT,
  status TEXT,
  details TEXT,
  admin_notes TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT r.id, r.request_type, r.status, r.details, r.admin_notes, r.created_at
  FROM public.data_subject_requests r
  WHERE r.user_id = auth.uid()
  ORDER BY r.created_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_degrees"() RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := auth.uid();
BEGIN
  RETURN (
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'id', pd.id,
        'degree_code', pd.degree_code,
        'institution_name', pd.institution_name,
        'program_name', pd.program_name,
        'graduation_year', pd.graduation_year,
        'is_primary', pd.is_primary
      ) ORDER BY pd.is_primary DESC, pd.graduation_year DESC NULLS LAST
    ), '[]'::jsonb)
    FROM public.profile_degrees pd
    WHERE pd.profile_id = v_profile_id
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_event_feedback"("p_event_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  RETURN (
    SELECT jsonb_build_object(
      'id', ef.id,
      'overall_rating', ef.overall_rating,
      'content_rating', ef.content_rating,
      'speakers_rating', ef.speakers_rating,
      'logistics_rating', ef.logistics_rating,
      'venue_rating', ef.venue_rating,
      'communication_rating', ef.communication_rating,
      'worked_well', ef.worked_well,
      'could_improve', ef.could_improve,
      'interest_level', ef.interest_level,
      'future_suggestions', ef.future_suggestions,
      'created_at', ef.created_at,
      'updated_at', ef.updated_at
    )
    FROM public.event_feedback ef
    WHERE ef.event_id = p_event_id AND ef.user_id = v_user_id
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_export_download_url"("p_export_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_export RECORD;
  v_user_id UUID := auth.uid();
BEGIN
  SELECT * INTO v_export
  FROM public.user_data_exports
  WHERE id = p_export_id AND user_id = v_user_id;

  IF v_export IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Export not found');
  END IF;

  IF v_export.status != 'ready' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Export is not ready yet', 'status', v_export.status);
  END IF;

  IF v_export.expires_at < NOW() THEN
    UPDATE public.user_data_exports
    SET status = 'expired'
    WHERE id = p_export_id;

    RETURN jsonb_build_object('success', false, 'error', 'Export link has expired. Please request a new export.');
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'export_id', v_export.id,
    'status', v_export.status,
    'requested_at', v_export.requested_at,
    'expires_at', v_export.expires_at,
    'data', v_export.metadata->'data'
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_posted_jobs"() RETURNS SETOF "public"."jobs"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select j.*
  from public.get_my_posted_jobs_v2(50,0,null,'created_at','desc') s
  join public.jobs j on j.id = s.id;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_posted_jobs"("user_id" "uuid") RETURNS TABLE("id" "uuid", "title" "text", "company_name" "text", "location" "text", "job_type" "text", "salary_range" "text", "description" "text", "posted_by" "uuid", "company_id" "uuid", "created_at" timestamp with time zone, "is_active" boolean, "is_approved" boolean, "external_url" "text", "contact_email" "text")
    LANGUAGE "sql"
    SET "search_path" TO 'public', 'auth', 'extensions'
    AS $$
  SELECT
    id,
    title,
    company_name,
    location,
    job_type,
    salary_range,
    description,
    posted_by,
    company_id,
    created_at,
    is_active,
    is_approved,
    external_url,
    contact_email
  FROM jobs
  WHERE posted_by = user_id
  ORDER BY created_at DESC;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_posted_jobs"("p_status" "text" DEFAULT NULL::"text", "p_offset" integer DEFAULT 0, "p_limit" integer DEFAULT 50) RETURNS SETOF "public"."jobs"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select *
  from public.jobs j
  where j.posted_by = auth.uid()
    and (p_status is null or j.status = p_status)
  order by j.created_at desc
  offset greatest(p_offset,0)
  limit  greatest(p_limit,1);
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_posted_jobs"("p_search_query" "text" DEFAULT NULL::"text", "p_sort_by" "text" DEFAULT 'created_at'::"text", "p_sort_order" "text" DEFAULT 'desc'::"text", "p_limit" integer DEFAULT 20, "p_offset" integer DEFAULT 0) RETURNS TABLE("id" "uuid", "title" "text", "company_name" "text", "company_logo_url" "text", "location" "text", "job_type" "text", "experience_level" "text", "salary_min" bigint, "salary_max" bigint, "application_deadline" timestamp with time zone, "is_active" boolean, "is_approved" boolean, "created_at" timestamp with time zone, "application_url" "text", "source_type" "text", "applicant_count" bigint, "is_bookmarked" boolean, "total_count" bigint)
    LANGUAGE "sql" STABLE
    SET "search_path" TO 'public', 'auth', 'extensions'
    AS $$
  with base as (
    select
      j.id,
      j.title,
      j.company_name,
      j.logo_url as company_logo_url,
      j.location,
      j.job_type,
      j.experience_level,
      j.salary_min,
      j.salary_max,
      j.application_deadline,
      coalesce(j.is_active,  true)   as is_active,
      coalesce(j.is_approved,false)  as is_approved,
      j.created_at,
      public.coalesce_application_url(j.apply_url, j.application_url, j.external_url) as application_url,
      case
        when public.coalesce_application_url(j.apply_url, j.application_url, j.external_url) is not null
          then 'quick_link' else 'in_app'
      end                                        as source_type
    from public.jobs j
    where j.posted_by = auth.uid()
      and (
        p_search_query is null or p_search_query = '' or
        j.title ilike '%'||p_search_query||'%' or
        j.company_name ilike '%'||p_search_query||'%'
      )
  )
  select
    b.id,
    b.title,
    b.company_name,
    b.company_logo_url,
    b.location,
    b.job_type,
    b.experience_level,
    b.salary_min,
    b.salary_max,
    b.application_deadline,
    b.is_active,
    b.is_approved,
    b.created_at,
    b.application_url,
    b.source_type,
    public.in_app_applicant_count(b.id, b.source_type) as applicant_count,
    exists (
      select 1 from public.job_bookmarks jb
      where jb.job_id = b.id and jb.user_id = auth.uid()
    ) as is_bookmarked,
    count(*) over() as total_count
  from base b
  order by
    case when p_sort_by='created_at' and p_sort_order='desc' then b.created_at end desc,
    case when p_sort_by='created_at' and p_sort_order='asc'  then b.created_at end asc
  limit p_limit offset p_offset;
$$;


CREATE OR REPLACE FUNCTION "public"."get_my_recurring_schedules"() RETURNS TABLE("id" "uuid", "giving_item_id" "uuid", "item_title" "text", "amount" numeric, "currency" "text", "frequency" "public"."alumni_giving_recurring_frequency", "status" "public"."alumni_giving_recurring_status", "start_date" timestamp with time zone, "end_date" timestamp with time zone, "next_reminder_date" timestamp with time zone, "last_reminder_date" timestamp with time zone, "reminders_sent" integer, "max_reminders" integer, "cancelled_at" timestamp with time zone, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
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


CREATE OR REPLACE FUNCTION "public"."get_my_referral_impact"() RETURNS TABLE("total_referrals" bigint, "converted_to_application" bigint, "converted_to_offer" bigint, "hired" bigint)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*)::bigint AS total_referrals,
        COUNT(*) FILTER (WHERE converted_to_application_at IS NOT NULL)::bigint AS converted_to_application,
        COUNT(*) FILTER (WHERE converted_to_offer_at IS NOT NULL)::bigint AS converted_to_offer,
        COUNT(*) FILTER (WHERE outcome_status = 'hired'::text)::bigint AS hired
    FROM public.alumni_referrals
    WHERE shared_by_profile_id = auth.uid();
END $$;


CREATE OR REPLACE FUNCTION "public"."get_naac_alumni_outcome_report"("p_academic_year" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF public.app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH naac_data AS (
    SELECT
      p.graduation_year,
      count(*) AS total_alumni,
      count(*) FILTER (WHERE p.current_company IS NOT NULL AND p.current_company != '') AS employed,
      count(*) FILTER (WHERE p.linkedin_url IS NOT NULL AND p.linkedin_url != '') AS linkedin_connected,
      count(*) FILTER (WHERE p.avatar_url IS NOT NULL AND p.avatar_url != '') AS profile_with_photo,
      count(*) FILTER (WHERE p.headline IS NOT NULL AND p.headline != '') AS profile_with_headline,
      count(*) FILTER (WHERE p.skills IS NOT NULL AND jsonb_typeof(p.skills) = 'array' AND jsonb_array_length(p.skills) > 0) AS profile_with_skills,
      -- Mentorship engagement
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM public.mentorship_relationships mr
        WHERE mr.mentor_id = p.id
      )) AS alumni_as_mentors,
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM public.mentorship_relationships mr
        WHERE mr.mentee_id = p.id
      )) AS alumni_as_mentees,
      -- Event participation
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM public.event_rsvps er
        WHERE er.user_id = p.id
      )) AS event_participants,
      -- Job contributions
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM public.jobs j
        WHERE j.shared_by_profile_id = p.id
      )) AS job_contributors,
      -- Industry diversity
      count(DISTINCT p.industry) FILTER (WHERE p.industry IS NOT NULL) AS unique_industries,
      -- Geographic diversity
      count(DISTINCT p.location) FILTER (WHERE p.location IS NOT NULL) AS unique_locations
    FROM public.profiles p
    WHERE p.role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
    GROUP BY p.graduation_year
  )
  SELECT jsonb_build_object(
    'report_year', COALESCE(p_academic_year, extract(year from now())::text),
    'cohorts', COALESCE(jsonb_agg(jsonb_build_object(
      'graduation_year', n.graduation_year,
      'total_alumni', n.total_alumni,
      'employed', n.employed,
      'employment_rate', CASE WHEN n.total_alumni > 0
        THEN round((n.employed::numeric / n.total_alumni) * 100, 2) ELSE 0 END,
      'linkedin_connected', n.linkedin_connected,
      'linkedin_rate', CASE WHEN n.total_alumni > 0
        THEN round((n.linkedin_connected::numeric / n.total_alumni) * 100, 2) ELSE 0 END,
      'profile_completeness', CASE WHEN n.total_alumni > 0
        THEN round(((n.profile_with_photo + n.profile_with_headline + n.profile_with_skills)::numeric / (n.total_alumni * 3)) * 100, 2) ELSE 0 END,
      'alumni_as_mentors', n.alumni_as_mentors,
      'alumni_as_mentees', n.alumni_as_mentees,
      'event_participants', n.event_participants,
      'job_contributors', n.job_contributors,
      'unique_industries', n.unique_industries,
      'unique_locations', n.unique_locations,
      'engagement_score', CASE WHEN n.total_alumni > 0
        THEN round(((n.employed + n.linkedin_connected + n.alumni_as_mentors * 2 + n.event_participants + n.job_contributors * 2)::numeric / n.total_alumni) * 10, 1) ELSE 0 END
    ) ORDER BY n.graduation_year DESC), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_alumni', sum(n.total_alumni),
      'total_employed', sum(n.employed),
      'total_linkedin', sum(n.linkedin_connected),
      'total_mentors', sum(n.alumni_as_mentors),
      'total_event_participants', sum(n.event_participants),
      'total_job_contributors', sum(n.job_contributors),
      'overall_employment_rate', CASE WHEN sum(n.total_alumni) > 0
        THEN round((sum(n.employed)::numeric / sum(n.total_alumni)) * 100, 2) ELSE 0 END,
      'overall_linkedin_rate', CASE WHEN sum(n.total_alumni) > 0
        THEN round((sum(n.linkedin_connected)::numeric / sum(n.total_alumni)) * 100, 2) ELSE 0 END
    )
  ) INTO v_result FROM naac_data n;

  RETURN COALESCE(v_result, jsonb_build_object('cohorts', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_nirf_placement_report"("p_academic_year" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF public.app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH nirf_data AS (
    SELECT
      p.department,
      p.graduation_year,
      count(*) AS total_students_graduated,
      count(*) FILTER (
        WHERE EXISTS (
          SELECT 1 FROM public.job_applications ja
          WHERE ja.applicant_id = p.id
            AND ja.status = 'offered'
        )
      ) AS total_placed,
      count(*) FILTER (
        WHERE p.current_company IS NOT NULL AND p.current_company != ''
      ) AS total_employed,
      count(*) FILTER (
        WHERE EXISTS (
          SELECT 1 FROM public.job_applications ja
          WHERE ja.applicant_id = p.id
            AND ja.status = 'offered'
        )
      ) AS total_offered,
      -- Median salary (approximate using avg as proxy)
      COALESCE(
        (SELECT avg(COALESCE(j.salary_max, j.salary_min, 0)::numeric)
         FROM public.job_applications ja
         JOIN public.jobs j ON j.id = ja.job_id
         JOIN public.profiles p2 ON p2.id = ja.applicant_id
         WHERE ja.status = 'offered'
           AND p2.department = p.department
           AND p2.graduation_year = p.graduation_year
           AND p2.role IN ('alumni', 'student')
           AND p2.approval_status = 'approved'
           AND COALESCE(p2.is_deleted, false) = false
           AND (p_academic_year IS NULL OR p2.graduation_year::text = p_academic_year)),
        0
      ) AS avg_salary_offered,
      -- Higher studies
      count(*) FILTER (
        WHERE p.headline ILIKE '%master%' OR p.headline ILIKE '%phd%'
              OR p.headline ILIKE '%higher studies%' OR p.headline ILIKE '%research%'
      ) AS higher_studies_count
    FROM public.profiles p
    WHERE p.role IN ('alumni', 'student')
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
    GROUP BY p.department, p.graduation_year
  )
  SELECT jsonb_build_object(
    'report_year', COALESCE(p_academic_year, extract(year from now())::text),
    'departments', COALESCE(jsonb_agg(jsonb_build_object(
      'department', n.department,
      'graduation_year', n.graduation_year,
      'total_graduated', n.total_students_graduated,
      'total_placed', n.total_placed,
      'total_offered', n.total_offered,
      'total_employed', n.total_employed,
      'placement_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.total_placed::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'employment_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.total_employed::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'higher_studies_count', n.higher_studies_count,
      'higher_studies_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.higher_studies_count::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'avg_salary_offered', round(n.avg_salary_offered, 2)
    ) ORDER BY n.graduation_year DESC, n.department), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_graduated', sum(n.total_students_graduated),
      'total_placed', sum(n.total_placed),
      'total_offered', sum(n.total_offered),
      'total_employed', sum(n.total_employed),
      'total_higher_studies', sum(n.higher_studies_count),
      'overall_placement_pct', CASE WHEN sum(n.total_students_graduated) > 0
        THEN round((sum(n.total_placed)::numeric / sum(n.total_students_graduated)) * 100, 2) ELSE 0 END,
      'overall_employment_pct', CASE WHEN sum(n.total_students_graduated) > 0
        THEN round((sum(n.total_employed)::numeric / sum(n.total_students_graduated)) * 100, 2) ELSE 0 END
    )
  ) INTO v_result FROM nirf_data n;

  RETURN COALESCE(v_result, jsonb_build_object('departments', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_notification_analytics"("p_days" integer DEFAULT 30) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$ DECLARE v_user_id uuid := auth.uid(); v_is_admin boolean; v_result jsonb; BEGIN IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF; SELECT public.app_is_admin_of(v_user_id) INTO v_is_admin; IF NOT v_is_admin THEN RETURN jsonb_build_object('success', false, 'error', 'Admin access required'); END IF; SELECT jsonb_build_object( 'rows', coalesce(jsonb_agg(row_data), '[]'::jsonb), 'generated_at', now() ) INTO v_result FROM ( SELECT type, count(*)::int AS total_sent, count(*) FILTER (WHERE is_read = true)::int AS read_count, count(*) FILTER (WHERE is_read = false)::int AS unread_count, CASE WHEN count(*) > 0 THEN round(100.0 * count(*) FILTER (WHERE is_read = true) / count(*), 2) ELSE 0 END AS read_rate FROM public.notifications WHERE created_at >= now() - (p_days || ' days')::interval GROUP BY type ORDER BY total_sent DESC ) row_data; RETURN v_result; END; $$;


CREATE OR REPLACE FUNCTION "public"."get_offer_letter_for_applicant"("p_application_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_user_id UUID;
    v_offer_record JSONB;
BEGIN
    v_user_id := auth.uid();
    
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;
    
    -- Get offer letter where applicant_id matches current user
    SELECT jsonb_build_object(
        'id', ol.id,
        'job_id', ol.job_id,
        'application_id', ol.application_id,
        'employer_id', ol.employer_id,
        'applicant_id', ol.applicant_id,
        'file_path', ol.file_path,
        'file_name', ol.file_name,
        'sent_at', ol.sent_at,
        'viewed_at', ol.viewed_at,
        'status', ol.status,
        'notes', ol.notes,
        'created_at', ol.created_at,
        'updated_at', ol.updated_at
    ) INTO v_offer_record
    FROM public.offer_letters ol
    WHERE ol.application_id = p_application_id
    AND ol.applicant_id = v_user_id
    ORDER BY ol.created_at DESC
    LIMIT 1;
    
    IF v_offer_record IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Offer letter not found');
    END IF;
    
    -- Update viewed_at if not already set
    UPDATE public.offer_letters
    SET viewed_at = COALESCE(viewed_at, now()),
        status = CASE WHEN status = 'sent' THEN 'viewed' ELSE status END
    WHERE application_id = p_application_id
    AND applicant_id = v_user_id
    AND viewed_at IS NULL;
    
    RETURN jsonb_build_object('success', true, 'offer', v_offer_record);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_offer_letter_signed_url"("p_file_path" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_folder_name TEXT[];
  v_employer_id UUID;
  v_applicant_id UUID;
  v_is_authorized BOOLEAN := false;
  v_signed_url TEXT;
BEGIN
  -- Validate user is authenticated
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  -- Extract folder structure: {employer_id}/{application_id}/{filename}
  v_folder_name := storage.foldername(p_file_path);
  
  -- Check if user is admin
  IF EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_user_id AND role IN ('admin', 'super_admin')
  ) THEN
    v_is_authorized := true;
  ELSE
    -- Check if user is the employer (folder[1])
    IF v_folder_name[1] = v_user_id::text THEN
      v_is_authorized := true;
    ELSE
      -- Check if user is the applicant via offer_letters table
      -- Extract application_id from folder[2]
      BEGIN
        SELECT applicant_id INTO v_applicant_id
        FROM public.offer_letters
        WHERE application_id = v_folder_name[2]::uuid
          AND file_path = p_file_path
        LIMIT 1;
        
        IF v_applicant_id = v_user_id THEN
          v_is_authorized := true;
        END IF;
      EXCEPTION WHEN OTHERS THEN
        -- Invalid UUID or other error, deny access
        v_is_authorized := false;
      END;
    END IF;
  END IF;
  
  IF NOT v_is_authorized THEN
    RETURN jsonb_build_object('success', false, 'error', 'Access denied');
  END IF;

  -- Generate signed URL (valid for 1 hour)
  -- Note: This uses the storage.generate_signed_url function internally
  -- We query the storage.objects table to trigger RLS, then generate URL
  SELECT 
    (
      SELECT signed_url 
      FROM storage.generate_signed_url(
        bucket_id := 'offer-letters',
        object_name := p_file_path,
        expires_in := 3600
      )
    ) INTO v_signed_url
  FROM storage.objects
  WHERE bucket_id = 'offer-letters' AND name = p_file_path;
  
  IF v_signed_url IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'File not found or could not generate signed URL');
  END IF;
  
  RETURN jsonb_build_object(
    'success', true,
    'signedUrl', v_signed_url,
    'expiresIn', 3600
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_or_create_dm_thread"("p_user1" "uuid", "p_user2" "uuid") RETURNS "uuid"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select public.dm_get_or_create_thread(p_user1, p_user2);
$$;


CREATE OR REPLACE FUNCTION public.get_org_branding()
RETURNS jsonb
LANGUAGE sql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    (SELECT org_branding FROM public.institution_settings ORDER BY updated_at DESC LIMIT 1),
    '{}'::jsonb
  );
$$;


CREATE OR REPLACE FUNCTION "public"."get_outcome_leadership_summary"() RETURNS json
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_total_alumni bigint;
  v_verified_alumni bigint;
  v_active_mentorships bigint;
  v_jobs_posted bigint;
  v_events_published bigint;
  v_verified_donation_total numeric;
  v_donor_count bigint;
  v_mentor_sessions_completed bigint;
  v_result json;
BEGIN
  -- Admin body-check (mirrors get_placement_drive_summary pattern)
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- 1. total_alumni: approved, non-deleted alumni
  SELECT COUNT(*) INTO v_total_alumni
  FROM public.profiles
  WHERE role = 'alumni'
    AND approval_status = 'approved'
    AND COALESCE(is_deleted, false) = false;

  -- 2. verified_alumni: for MVP, verified = approved (same as total_alumni)
  v_verified_alumni := v_total_alumni;

  -- 3. active_mentorships: relationships with status='active'
  SELECT COUNT(*) INTO v_active_mentorships
  FROM public.mentorship_relationships
  WHERE status = 'active';

  -- 4. jobs_posted: active + approved jobs
  SELECT COUNT(*) INTO v_jobs_posted
  FROM public.jobs
  WHERE status = 'active'
    AND approval_status = 'approved';

  -- 5. events_published: published + approved events
  SELECT COUNT(*) INTO v_events_published
  FROM public.events
  WHERE status = 'published'
    AND approval_status = 'approved';

  -- 6. verified_donation_total: SUM(amount) where status IN (admin_verified, confirmed)
  SELECT COALESCE(SUM(amount), 0) INTO v_verified_donation_total
  FROM public.alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  -- 7. donor_count: DISTINCT contributors with verified/confirmed contributions
  SELECT COUNT(DISTINCT contributor_id) INTO v_donor_count
  FROM public.alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  -- 8. mentor_sessions_completed: sessions with status='completed'
  SELECT COUNT(*) INTO v_mentor_sessions_completed
  FROM public.mentorship_sessions
  WHERE status = 'completed';

  v_result := json_build_object(
    'total_alumni', v_total_alumni,
    'verified_alumni', v_verified_alumni,
    'active_mentorships', v_active_mentorships,
    'jobs_posted', v_jobs_posted,
    'events_published', v_events_published,
    'verified_donation_total', v_verified_donation_total,
    'donor_count', v_donor_count,
    'mentor_sessions_completed', v_mentor_sessions_completed,
    'fetched_at', now()
  );

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_outcome_leadership_summary_filtered"("p_start_date" "date" DEFAULT NULL::"date", "p_end_date" "date" DEFAULT NULL::"date") RETURNS json
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_start timestamp with time zone := NULLIF(p_start_date, NULL)::timestamp with time zone;
  v_end timestamp with time zone := (NULLIF(p_end_date, NULL) + interval '1 day')::timestamp with time zone;
  v_total_alumni bigint;
  v_verified_alumni bigint;
  v_active_mentorships bigint;
  v_jobs_posted bigint;
  v_events_published bigint;
  v_verified_donation_total numeric;
  v_donor_count bigint;
  v_mentor_sessions_completed bigint;
  v_result json;
BEGIN
  -- Admin body-check
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- 1. total_alumni
  SELECT COUNT(*) INTO v_total_alumni
  FROM public.profiles
  WHERE role = 'alumni'
    AND approval_status = 'approved'
    AND COALESCE(is_deleted, false) = false
    AND (p_start_date IS NULL OR created_at >= v_start)
    AND (p_end_date IS NULL OR created_at < v_end);

  v_verified_alumni := v_total_alumni;

  -- 2. active_mentorships
  SELECT COUNT(*) INTO v_active_mentorships
  FROM public.mentorship_relationships
  WHERE status = 'active'
    AND (p_start_date IS NULL OR created_at >= v_start)
    AND (p_end_date IS NULL OR created_at < v_end);

  -- 3. jobs_posted
  SELECT COUNT(*) INTO v_jobs_posted
  FROM public.jobs
  WHERE status = 'active'
    AND approval_status = 'approved'
    AND (p_start_date IS NULL OR created_at >= v_start)
    AND (p_end_date IS NULL OR created_at < v_end);

  -- 4. events_published
  SELECT COUNT(*) INTO v_events_published
  FROM public.events
  WHERE status = 'published'
    AND approval_status = 'approved'
    AND (p_start_date IS NULL OR created_at >= v_start)
    AND (p_end_date IS NULL OR created_at < v_end);

  -- 5. verified_donation_total
  SELECT COALESCE(SUM(amount), 0) INTO v_verified_donation_total
  FROM public.alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed')
    AND (p_start_date IS NULL OR created_at >= v_start)
    AND (p_end_date IS NULL OR created_at < v_end);

  -- 6. donor_count
  SELECT COUNT(DISTINCT contributor_id) INTO v_donor_count
  FROM public.alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed')
    AND (p_start_date IS NULL OR created_at >= v_start)
    AND (p_end_date IS NULL OR created_at < v_end);

  -- 7. mentor_sessions_completed
  SELECT COUNT(*) INTO v_mentor_sessions_completed
  FROM public.mentorship_sessions
  WHERE status = 'completed'
    AND (p_start_date IS NULL OR created_at >= v_start)
    AND (p_end_date IS NULL OR created_at < v_end);

  v_result := json_build_object(
    'total_alumni', v_total_alumni,
    'verified_alumni', v_verified_alumni,
    'active_mentorships', v_active_mentorships,
    'jobs_posted', v_jobs_posted,
    'events_published', v_events_published,
    'verified_donation_total', v_verified_donation_total,
    'donor_count', v_donor_count,
    'mentor_sessions_completed', v_mentor_sessions_completed,
    'fetched_at', now()
  );

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_pending_transition_suggestions"("p_user_id" "uuid") RETURNS TABLE("suggestion_id" "uuid", "alert_id" "uuid", "alert_name" "text", "current_keywords" "text"[], "suggested_keywords" "text"[], "current_experience_level" "text", "suggested_experience_level" "text", "current_min_salary" numeric, "current_max_salary" numeric, "suggested_min_salary" numeric, "suggested_max_salary" numeric, "reasoning" "text", "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  RETURN QUERY
  SELECT 
    ats.id as suggestion_id,
    ats.alert_id,
    ja.alert_name,
    ats.current_keywords,
    ats.suggested_keywords,
    ats.current_experience_level,
    ats.suggested_experience_level,
    ats.current_min_salary,
    ats.current_max_salary,
    ats.suggested_min_salary,
    ats.suggested_max_salary,
    ats.reasoning,
    ats.created_at
  FROM alert_transition_suggestions ats
  JOIN job_alerts ja ON ja.id = ats.alert_id
  WHERE ats.user_id = p_user_id
    AND ats.status = 'pending'
  ORDER BY ats.created_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_people_you_may_know"("p_user_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 5) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_department text;
  v_batch integer;
  v_location text;
  v_skills jsonb;
  v_result jsonb;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get the current user's profile
  SELECT p.department, p.graduation_year, COALESCE(p.current_location, p.location), p.skills
  INTO v_department, v_batch, v_location, v_skills
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  WITH scored AS (
    SELECT
      p.id, p.full_name, p.headline, p.current_position, p.current_company,
      p.company_name, p.department, p.graduation_year, p.avatar_url,
      p.location, p.skills, p.linkedin_url, p.role,
      -- Weighted scoring (same as job matching but for people):
      -- department ×3, batch ×3, skills ×2, location ×1
      (
        CASE WHEN v_department IS NOT NULL AND p.department IS NOT NULL
             AND lower(trim(p.department)) = lower(trim(v_department)) THEN 3 ELSE 0 END
        + CASE WHEN v_batch IS NOT NULL AND p.graduation_year IS NOT NULL
             AND p.graduation_year = v_batch THEN 3 ELSE 0 END
        + CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
                    AND p.skills IS NOT NULL AND jsonb_typeof(p.skills) = 'array'
               THEN least(2, (
                 SELECT count(*) FROM (
                   SELECT jsonb_array_elements_text(v_skills) AS user_skill
                   INTERSECT
                   SELECT jsonb_array_elements_text(p.skills) AS peer_skill
                 ) overlap
               )) ELSE 0 END
        + CASE WHEN v_location IS NOT NULL AND p.location IS NOT NULL
             AND (lower(trim(p.location)) ILIKE '%' || lower(trim(v_location)) || '%'
                  OR lower(trim(v_location)) ILIKE '%' || lower(trim(p.location)) || '%')
             THEN 1 ELSE 0 END
      ) AS connection_score,
      -- Build match reasons
      (
        SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
          CASE WHEN v_department IS NOT NULL AND p.department IS NOT NULL
               AND lower(trim(p.department)) = lower(trim(v_department))
               THEN jsonb_build_object('field', 'department', 'label', 'Same dept: ' || p.department) END,
          CASE WHEN v_batch IS NOT NULL AND p.graduation_year IS NOT NULL
               AND p.graduation_year = v_batch
               THEN jsonb_build_object('field', 'batch', 'label', p.graduation_year || ' batch') END,
          CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
                    AND p.skills IS NOT NULL AND jsonb_typeof(p.skills) = 'array'
               AND (SELECT count(*) FROM (
                   SELECT jsonb_array_elements_text(v_skills) INTERSECT
                   SELECT jsonb_array_elements_text(p.skills)
                 ) overlap) > 0
               THEN jsonb_build_object('field', 'skills', 'label',
                 (SELECT count(*) FROM (
                   SELECT jsonb_array_elements_text(v_skills) INTERSECT
                   SELECT jsonb_array_elements_text(p.skills)
                 ) overlap) || ' shared skills') END,
          CASE WHEN v_location IS NOT NULL AND p.location IS NOT NULL
               AND (lower(trim(p.location)) ILIKE '%' || lower(trim(v_location)) || '%'
                    OR lower(trim(v_location)) ILIKE '%' || lower(trim(p.location)) || '%')
               THEN jsonb_build_object('field', 'location', 'label', p.location) END
        )) elem WHERE elem IS NOT NULL AND elem::text <> 'null'
      ) AS match_reasons,
      -- Check if already connected
      (
        SELECT count(*) FROM public.connections c
        WHERE c.status = 'accepted'
          AND ((c.requester_id = v_profile_id AND c.addressee_id = p.id)
            OR (c.requester_id = p.id AND c.addressee_id = v_profile_id))
      ) AS is_connected,
      -- Check if connection request already pending
      (
        SELECT count(*) FROM public.connections c
        WHERE c.status = 'pending'
          AND ((c.requester_id = v_profile_id AND c.addressee_id = p.id)
            OR (c.requester_id = p.id AND c.addressee_id = v_profile_id))
      ) AS is_pending
    FROM public.profiles p
    WHERE p.id != v_profile_id
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.role IN ('alumni', 'student')
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count
    FROM scored s
    WHERE s.connection_score >= 2  -- Minimum 2 connection signals
      AND s.is_connected = 0       -- Not already connected
    ORDER BY s.connection_score DESC, s.full_name
    LIMIT greatest(1, least(p_limit, 20))
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'full_name', r.full_name, 'headline', r.headline,
      'current_position', r.current_position, 'company', COALESCE(r.current_company, r.company_name),
      'department', r.department, 'graduation_year', r.graduation_year,
      'avatar_url', r.avatar_url, 'location', r.location, 'role', r.role,
      'connection_score', r.connection_score,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'is_connected', r.is_connected > 0,
      'is_pending', r.is_pending > 0
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_placement_drive_summary"("p_placement_drive_id" "uuid") RETURNS TABLE("total_jobs" bigint, "total_applications" bigint, "total_shortlisted" bigint, "total_offers" bigint, "total_hired" bigint)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    RETURN QUERY
    SELECT
        COUNT(DISTINCT j.id)::bigint AS total_jobs,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.id IS NOT NULL)::bigint AS total_applications,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'shortlisted'::text)::bigint AS total_shortlisted,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'offer'::text)::bigint AS total_offers,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'hired'::text)::bigint AS total_hired
    FROM public.placement_drives pd
    LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE pd.id = p_placement_drive_id;
END $$;


CREATE OR REPLACE FUNCTION "public"."get_placement_funnel"("p_academic_year" "text" DEFAULT NULL::"text", "p_drive_id" "uuid" DEFAULT NULL::"uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF public.app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH funnel AS (
    SELECT
      drive_id, drive_title, company_name, academic_year, season, drive_status,
      job_id, job_title, job_department,
      total_applied, in_screening_or_beyond, shortlisted, interviewed, offered, hired,
      rejected, withdrawn,
      -- Conversion rates
      CASE WHEN total_applied > 0 THEN round((shortlisted::numeric / total_applied) * 100, 1) ELSE 0 END AS screening_to_shortlist_pct,
      CASE WHEN shortlisted > 0 THEN round((interviewed::numeric / shortlisted) * 100, 1) ELSE 0 END AS shortlist_to_interview_pct,
      CASE WHEN interviewed > 0 THEN round((offered::numeric / interviewed) * 100, 1) ELSE 0 END AS interview_to_offer_pct,
      CASE WHEN offered > 0 THEN round((hired::numeric / offered) * 100, 1) ELSE 0 END AS offer_to_hire_pct,
      CASE WHEN total_applied > 0 THEN round((hired::numeric / total_applied) * 100, 1) ELSE 0 END AS overall_conversion_pct
    FROM public.placement_funnel_mv
    WHERE (p_academic_year IS NULL OR academic_year = p_academic_year)
      AND (p_drive_id IS NULL OR drive_id = p_drive_id)
      AND total_applied > 0
  ),
  -- Aggregate funnel totals across all drives
  totals AS (
    SELECT
      SUM(total_applied) AS sum_applied,
      SUM(in_screening_or_beyond) AS sum_screening,
      SUM(shortlisted) AS sum_shortlisted,
      SUM(interviewed) AS sum_interviewed,
      SUM(offered) AS sum_offered,
      SUM(hired) AS sum_hired,
      SUM(rejected) AS sum_rejected,
      SUM(withdrawn) AS sum_withdrawn,
      COUNT(DISTINCT drive_id) AS drive_count,
      COUNT(DISTINCT job_id) AS job_count
    FROM funnel
  )
  SELECT jsonb_build_object(
    'funnel_stages', (SELECT jsonb_build_array(
      jsonb_build_object('stage', 'Applied', 'count', COALESCE(t.sum_applied, 0), 'label', 'Total applications'),
      jsonb_build_object('stage', 'Screening', 'count', COALESCE(t.sum_screening, 0), 'label', 'Passed initial screening'),
      jsonb_build_object('stage', 'Shortlisted', 'count', COALESCE(t.sum_shortlisted, 0), 'label', 'Shortlisted'),
      jsonb_build_object('stage', 'Interviewed', 'count', COALESCE(t.sum_interviewed, 0), 'label', 'Interviewed'),
      jsonb_build_object('stage', 'Offered', 'count', COALESCE(t.sum_offered, 0), 'label', 'Offered'),
      jsonb_build_object('stage', 'Hired', 'count', COALESCE(t.sum_hired, 0), 'label', 'Hired')
    ) FROM totals t),
    'totals', (SELECT jsonb_build_object(
      'total_applied', COALESCE(t.sum_applied, 0),
      'total_screening', COALESCE(t.sum_screening, 0),
      'total_shortlisted', COALESCE(t.sum_shortlisted, 0),
      'total_interviewed', COALESCE(t.sum_interviewed, 0),
      'total_offered', COALESCE(t.sum_offered, 0),
      'total_hired', COALESCE(t.sum_hired, 0),
      'total_rejected', COALESCE(t.sum_rejected, 0),
      'total_withdrawn', COALESCE(t.sum_withdrawn, 0),
      'drive_count', COALESCE(t.drive_count, 0),
      'job_count', COALESCE(t.job_count, 0),
      'overall_conversion_pct', CASE WHEN COALESCE(t.sum_applied, 0) > 0
        THEN round((COALESCE(t.sum_hired, 0)::numeric / t.sum_applied) * 100, 1) ELSE 0 END,
      'offer_acceptance_pct', CASE WHEN COALESCE(t.sum_offered, 0) > 0
        THEN round((COALESCE(t.sum_hired, 0)::numeric / t.sum_offered) * 100, 1) ELSE 0 END
    ) FROM totals t),
    'by_drive', COALESCE((SELECT jsonb_agg(jsonb_build_object(
      'drive_id', f.drive_id, 'drive_title', f.drive_title, 'company_name', f.company_name,
      'academic_year', f.academic_year, 'season', f.season, 'drive_status', f.drive_status,
      'job_title', f.job_title, 'job_department', f.job_department,
      'total_applied', f.total_applied, 'shortlisted', f.shortlisted,
      'interviewed', f.interviewed, 'offered', f.offered, 'hired', f.hired,
      'rejected', f.rejected, 'withdrawn', f.withdrawn,
      'overall_conversion_pct', f.overall_conversion_pct
    ) ORDER BY f.total_applied DESC) FROM funnel f), '[]'::jsonb)
  ) INTO v_result;

  RETURN COALESCE(v_result, jsonb_build_object(
    'funnel_stages', '[]'::jsonb,
    'totals', jsonb_build_object(),
    'by_drive', '[]'::jsonb
  ));
END;
$$;


CREATE OR REPLACE FUNCTION public.get_placement_outcome_summary(
  p_academic_year text DEFAULT NULL::text,
  p_department text DEFAULT NULL::text,
  p_batch text DEFAULT NULL::text
)
RETURNS TABLE(
  total_students integer, placed_students integer, unplaced_students integer,
  placement_rate numeric, total_offers integer, accepted_offers integer,
  pending_offers integer, total_companies_visited integer, average_package numeric,
  highest_package numeric, department_breakdown jsonb, batch_breakdown jsonb
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.fc_is_placement_staff() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH ss AS (
    SELECT
      COUNT(*)::integer AS total_students,
      COUNT(DISTINCT ol.applicant_id)::integer AS placed_students
    FROM public.profiles p
    LEFT JOIN public.offer_letters ol ON p.id = ol.applicant_id
    WHERE p.role IN ('student', 'alumni')
      AND COALESCE(p.is_deleted, false) = false
      AND p.tenant_id = public.current_tenant_id()
      AND (p_department IS NULL OR p.department ILIKE '%' || p_department || '%')
      AND (p_batch IS NULL OR p.batch ILIKE '%' || p_batch || '%')
      AND (ol.id IS NULL OR ol.applicant_id IN (
        SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id()
      ))
  )
  SELECT ss.total_students, ss.placed_students,
    GREATEST(ss.total_students - ss.placed_students, 0),
    CASE WHEN ss.total_students > 0 THEN ROUND(ss.placed_students::numeric / ss.total_students * 100, 2) ELSE 0 END,
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())),
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
       AND ol.status = 'accepted'),
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
       AND ol.status NOT IN ('accepted', 'rejected', 'declined')),
    (SELECT COUNT(DISTINCT company_id)::integer FROM public.placement_drives
     WHERE company_id IS NOT NULL AND tenant_id = public.current_tenant_id()),
    COALESCE((SELECT AVG(ctc)::numeric FROM public.offer_letters ol
              WHERE ol.ctc IS NOT NULL
                AND ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())), 0),
    COALESCE((SELECT MAX(ctc)::numeric FROM public.offer_letters ol
              WHERE ol.ctc IS NOT NULL
                AND ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())), 0),
    '{}'::jsonb, '{}'::jsonb
  FROM ss;
END;
$function$;


CREATE OR REPLACE FUNCTION "public"."get_profile_achievements"("p_profile_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  RETURN (
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'id', pa.id,
        'category', pa.category,
        'title', pa.title,
        'organization', pa.organization,
        'year', pa.year,
        'url', pa.url
      ) ORDER BY pa.year DESC NULLS LAST, pa.created_at DESC
    ), '[]'::jsonb)
    FROM public.profile_achievements pa
    WHERE pa.profile_id = p_profile_id
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_profile_bookmarks"("p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'not_authenticated', 'bookmarks', '[]'::jsonb);
  END IF;

  RETURN (
    SELECT jsonb_build_object(
      'success', true,
      'bookmarks', COALESCE(jsonb_agg(
        jsonb_build_object(
          'bookmark_id', b.id,
          'profile_id', b.profile_id,
          'notes', b.notes,
          'created_at', b.created_at,
          'full_name', p.full_name,
          'avatar_url', p.avatar_url,
          'current_job_title', p.current_job_title,
          'company_name', p.company_name,
          'graduation_year', p.graduation_year,
          'location_city', p.location_city,
          'is_mentor', p.is_mentor
        )
        ORDER BY b.created_at DESC
      ), '[]'::jsonb)
    )
    FROM public.profile_bookmarks b
    JOIN public.directory_profiles_public p ON p.id = b.profile_id
    WHERE b.user_id = v_user_id
    LIMIT p_limit OFFSET p_offset
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_profile_by_id_admin"("p_user_id" "uuid") RETURNS SETOF "public"."profiles"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  SELECT p.* FROM public.profiles p
  WHERE p.id = p_user_id
    AND EXISTS (
      SELECT 1 FROM public.profiles admin_p
      WHERE admin_p.id = auth.uid()
        AND admin_p.role IN ('admin', 'super_admin')
    );
$$;


CREATE OR REPLACE FUNCTION "public"."get_profile_contact_details"("target_user_id" "uuid") RETURNS TABLE("profile_id" "uuid", "email" "text", "phone_number" "text", "has_private_email" boolean, "has_private_phone" boolean)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_viewer_id   uuid   := auth.uid();
  v_is_admin    boolean := public.app_is_admin();
  v_email_mode  text;
  v_phone_mode  text;
BEGIN
  -- If viewer is not authenticated → reveal nothing
  IF v_viewer_id IS NULL THEN
    RETURN QUERY
    SELECT target_user_id, NULL::text, NULL::text, true, true;
    RETURN;
  END IF;

  -- If self or admin → reveal full contact
  IF v_viewer_id = target_user_id OR v_is_admin THEN
    RETURN QUERY
    SELECT
      p.id AS profile_id,
      p.email,
      COALESCE(p.phone_number, p.phone) AS phone_number,
      false AS has_private_email,
      false AS has_private_phone
    FROM public.profiles p
    WHERE p.id = target_user_id;
    RETURN;
  END IF;

  -- Must be connected
  IF NOT public.are_users_connected(v_viewer_id, target_user_id) THEN
    RETURN QUERY
    SELECT target_user_id, NULL::text, NULL::text, true, true;
    RETURN;
  END IF;

  -- Fetch privacy settings
  SELECT
    COALESCE(p.privacy_settings ->> 'email', 'connections'),
    COALESCE(p.privacy_settings ->> 'phone', 'connections')
  INTO v_email_mode, v_phone_mode
  FROM public.profiles p
  WHERE p.id = target_user_id;

  -- Enforce privacy settings
  RETURN QUERY
  SELECT
    p.id AS profile_id,
    CASE WHEN v_email_mode IN ('public', 'connections') THEN p.email ELSE NULL END AS email,
    CASE WHEN v_phone_mode IN ('public', 'connections')
         THEN COALESCE(p.phone_number, p.phone) ELSE NULL END AS phone_number,
    (v_email_mode NOT IN ('public','connections')) AS has_private_email,
    (v_phone_mode NOT IN ('public','connections')) AS has_private_phone
  FROM public.profiles p
  WHERE p.id = target_user_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_profile_view_stats"("p_profile_id" "uuid") RETURNS TABLE("total_views" bigint, "unique_viewers" bigint, "views_this_week" bigint, "views_this_month" bigint, "top_sources" "jsonb")
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public'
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
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT COALESCE(ROUND(
    (COUNT(ea.id)::numeric / NULLIF(SUM(e.max_attendees), 0)) * 100, 1
  ), 0)
  FROM public.events e
  LEFT JOIN public.event_attendees ea ON ea.event_id = e.id
    AND ea.attendance_status IN ('going', 'attended')
  WHERE e.is_published = true;
$$;


CREATE OR REPLACE FUNCTION "public"."get_signed_avatar_url"("p_user_id" "uuid") RETURNS "text"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_allowed boolean;
  v_url     text;
begin
  v_allowed := public.can_view_profile_avatar(p_user_id);

  if not coalesce(v_allowed, false) then
    -- Soft-deny: behave as if no avatar is set
    return null;
  end if;

  select avatar_url into v_url
  from public.profiles
  where id = p_user_id;

  return v_url;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."get_signed_avatar_urls"("p_user_ids" "uuid"[]) RETURNS TABLE("user_id" "uuid", "avatar_url" "text")
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select p.id as user_id, p.avatar_url
  from public.profiles p
  where p.id = any (p_user_ids)
    and public.can_view_profile_avatar(p.id);
$$;


CREATE OR REPLACE FUNCTION "public"."get_support_ticket_detail"("p_ticket_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_ticket_user uuid;
  v_result jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();

  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'ticket', to_jsonb(t.*),
    'messages', coalesce((
      SELECT jsonb_agg(to_jsonb(m.*) ORDER BY m.created_at)
      FROM public.support_ticket_messages m
      WHERE m.ticket_id = p_ticket_id
        AND (v_is_admin OR m.is_internal = false)
    ), '[]'::jsonb),
    'history', coalesce((
      SELECT jsonb_agg(to_jsonb(h.*) ORDER BY h.created_at)
      FROM public.support_ticket_status_history h
      WHERE h.ticket_id = p_ticket_id
    ), '[]'::jsonb)
  ) INTO v_result
  FROM public.support_tickets t
  WHERE t.id = p_ticket_id;

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_tenant_available_locales"("p_tenant_id" "uuid") RETURNS "text"[]
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_second_locale text;
  v_has_entitlement boolean;
BEGIN
  -- Always have English
  -- Check if tenant has a second locale configured
  v_second_locale := get_tenant_second_locale(p_tenant_id);

  IF v_second_locale IS NULL OR v_second_locale = 'en' THEN
    RETURN ARRAY['en'];
  END IF;

  -- Verify the tenant has an active entitlement for this locale
  SELECT EXISTS (
    SELECT 1
    FROM tenant_entitlements te
    JOIN package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = p_tenant_id
      AND te.status = 'active'
      AND te.is_addon = true
      AND pf.feature_key = CONCAT('lang_', v_second_locale)
      AND pf.is_included = true
  ) INTO v_has_entitlement;

  IF v_has_entitlement THEN
    RETURN ARRAY['en', v_second_locale];
  ELSE
    -- Entitlement expired or removed — fall back to English only
    RETURN ARRAY['en'];
  END IF;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_tenant_language_pack"("p_locale" "text" DEFAULT 'en'::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
  v_available_locales text[];
  v_base_pack jsonb;
  v_overrides jsonb;
  v_locale text := COALESCE(p_locale, 'en');
BEGIN
  -- Must be authenticated
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Resolve caller's tenant via the existing helper
  v_tenant_id := current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No tenant found for current user';
  END IF;

  -- English is always allowed; any other locale must be in the tenant's available list
  IF v_locale <> 'en' THEN
    v_available_locales := get_tenant_available_locales(v_tenant_id);
    IF NOT v_locale = ANY(v_available_locales) THEN
      RAISE EXCEPTION 'Language % is not available for your institution', v_locale;
    END IF;
  END IF;

  -- Fetch the base pack (default to empty object if missing)
  SELECT pack INTO v_base_pack
    FROM language_packs
    WHERE locale = v_locale AND is_active = true
    LIMIT 1;
  IF v_base_pack IS NULL THEN
    v_base_pack := '{}'::jsonb;
  END IF;

  -- Fetch tenant overrides (default to empty object if missing)
  SELECT overrides INTO v_overrides
    FROM tenant_language_overrides
    WHERE tenant_id = v_tenant_id AND locale = v_locale
    LIMIT 1;
  IF v_overrides IS NULL THEN
    v_overrides := '{}'::jsonb;
  END IF;

  -- Deep-merge base + overrides and return
  RETURN jsonb_deep_merge(v_base_pack, v_overrides);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_tenant_second_locale"("p_tenant_id" "uuid") RETURNS "text"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT NULLIF(settings->>'second_locale', '') FROM tenants WHERE id = p_tenant_id;
$$;


CREATE OR REPLACE FUNCTION "public"."get_unplaced_students"("p_drive_id" "uuid") RETURNS TABLE("profile_id" "uuid", "full_name" "text", "email" "text", "department" "text", "batch" "text", "cgpa" numeric)
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    p.id AS profile_id,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS full_name,
    p.email,
    p.department,
    p.batch,
    spp.cgpa
  FROM public.profiles p
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
    AND ja.id IS NULL
  ORDER BY p.department, p.batch, p.full_name;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_user_analytics"("p_user_id" "uuid" DEFAULT NULL::"uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  viewer uuid := coalesce(p_user_id, auth.uid());
  is_admin boolean := exists (
    select 1 from public.profiles p
    where p.id = viewer and p.role in ('admin','superadmin')
  );
  out_json jsonb;
begin
  if is_admin then
    select jsonb_build_object(
      'totalUsers',       (select count(*) from public.profiles),
      'activeUsers30d',   (select count(distinct user_id) from public.user_activity_logs where created_at >= now() - interval '30 days'),
      'jobsPosted',       (select count(*) from public.jobs),
      'activeJobs',       (select count(*) from public.jobs where status = 'active'),
      'usersByRole',      (select jsonb_object_agg(role, cnt) from (
                             select role, count(*)::int cnt
                             from public.profiles group by role
                           ) r)
    ) into out_json;
    return out_json;
  end if;

  -- Per-user view
  select jsonb_build_object(
    'applications',      (select count(*) from public.job_applications ja where ja.applicant_id = viewer),
    'jobsPosted',        (select count(*) from public.jobs j where j.created_by = viewer),
    'activeJobs',        (select count(*) from public.jobs j where j.created_by = viewer and j.status='active'),
    'messagesSent',      (select count(*) from public.messages m where m.sender_id = viewer),
    'messagesReceived',  (select count(*) from public.messages m where m.recipient_id = viewer),
    'lastActivity',      (select max(created_at) from public.user_activity_logs where user_id = viewer)
  ) into out_json;

  return out_json;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."get_user_conversations_v2"("p_user_id" "uuid") RETURNS TABLE("conversation_id" "uuid", "last_message_at" timestamp with time zone, "created_at" timestamp with time zone, "participant_id" "uuid", "participant_name" "text", "participant_avatar" "text", "is_online" boolean, "unread_count" bigint)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  RETURN QUERY
  WITH user_conversations AS (
    SELECT cp.conversation_id
    FROM conversation_participants cp
    WHERE cp.user_id = p_user_id
  )
  SELECT
    c.id,
    c.last_message_at,
    c.created_at,
    other_participant.user_id,
    p.full_name,
    p.avatar_url,
    COALESCE(p.is_online, FALSE),
    (
      SELECT COUNT(*)
      FROM public.messages m
      WHERE m.conversation_id = c.id
        AND m.sender_id != p_user_id
        AND m.read_at IS NULL
    ) AS unread_count
  FROM conversations c
  JOIN user_conversations uc ON c.id = uc.conversation_id
  JOIN conversation_participants other_participant ON c.id = other_participant.conversation_id AND other_participant.user_id != p_user_id
  JOIN profiles p ON other_participant.user_id = p.id
  ORDER BY c.last_message_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."get_user_sessions"() RETURNS TABLE("id" "uuid", "device_info" "text", "ip_address" "inet", "last_active_at" timestamp with time zone, "created_at" timestamp with time zone)
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT id, device_info, ip_address, last_active_at, created_at
  FROM user_sessions
  WHERE user_id = (SELECT auth.uid() AS uid)
    AND last_active_at > now() - interval '24 hours'
  ORDER BY last_active_at DESC;
$$;


CREATE OR REPLACE FUNCTION "public"."inventory_legacy_alumni_giving_data"() RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_result jsonb;
  v_event_settings_count int; v_event_records_count int; v_campaigns_count int; v_campaign_contributions_count int;
  v_hub_event_items int; v_hub_event_links int; v_hub_campaign_items int; v_hub_campaign_links int;
  v_hub_event_contributions int; v_hub_campaign_contributions int;
  v_missing_event_items int; v_missing_campaign_items int;
  v_orphan_event_links int; v_orphan_campaign_links int;
  v_duplicate_hub_items int; v_amount_mismatch_count int;
  v_invalid_fk_event_records int; v_invalid_fk_campaign_contributions int;
BEGIN
  SELECT count(*) INTO v_event_settings_count FROM public.event_payment_settings;
  SELECT count(*) INTO v_event_records_count FROM public.event_payment_records;
  SELECT count(*) INTO v_campaigns_count FROM public.group_campaigns;
  SELECT count(*) INTO v_campaign_contributions_count FROM public.campaign_contributions;
  SELECT count(*) INTO v_hub_event_items FROM public.alumni_giving_items WHERE legacy_source_type = 'event_payment_settings';
  SELECT count(*) INTO v_hub_event_links FROM public.alumni_giving_item_links l JOIN public.alumni_giving_items i ON i.id = l.giving_item_id WHERE i.legacy_source_type = 'event_payment_settings';
  SELECT count(*) INTO v_hub_campaign_items FROM public.alumni_giving_items WHERE legacy_source_type = 'group_campaign';
  SELECT count(*) INTO v_hub_campaign_links FROM public.alumni_giving_item_links l JOIN public.alumni_giving_items i ON i.id = l.giving_item_id WHERE i.legacy_source_type = 'group_campaign';
  SELECT count(*) INTO v_hub_event_contributions FROM public.alumni_giving_contributions WHERE legacy_source_type = 'event_payment_record';
  SELECT count(*) INTO v_hub_campaign_contributions FROM public.alumni_giving_contributions WHERE legacy_source_type = 'campaign_contribution';
  SELECT count(*) INTO v_missing_event_items FROM public.event_payment_settings eps WHERE NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items agi WHERE agi.legacy_source_type = 'event_payment_settings' AND agi.legacy_source_id = eps.event_id);
  SELECT count(*) INTO v_missing_campaign_items FROM public.group_campaigns gc WHERE NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items agi WHERE agi.legacy_source_type = 'group_campaign' AND agi.legacy_source_id = gc.id);
  SELECT count(*) INTO v_orphan_event_links FROM public.alumni_giving_item_links l WHERE l.link_type = 'event' AND NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items i WHERE i.id = l.giving_item_id);
  SELECT count(*) INTO v_orphan_campaign_links FROM public.alumni_giving_item_links l WHERE l.link_type = 'group' AND NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items i WHERE i.id = l.giving_item_id);
  SELECT count(*) INTO v_duplicate_hub_items FROM (
    SELECT legacy_source_type, legacy_source_id FROM public.alumni_giving_items WHERE legacy_source_type IS NOT NULL
    GROUP BY legacy_source_type, legacy_source_id HAVING count(*) > 1) dups;
  SELECT count(*) INTO v_amount_mismatch_count FROM public.event_payment_settings eps
  JOIN public.alumni_giving_items agi ON agi.legacy_source_type = 'event_payment_settings' AND agi.legacy_source_id = eps.event_id
  WHERE agi.goal_amount IS DISTINCT FROM eps.amount;
  SELECT count(*) INTO v_invalid_fk_event_records FROM public.event_payment_records epr
  WHERE NOT EXISTS (SELECT 1 FROM public.events e WHERE e.id = epr.event_id)
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = epr.user_id);
  SELECT count(*) INTO v_invalid_fk_campaign_contributions FROM public.campaign_contributions cc
  WHERE NOT EXISTS (SELECT 1 FROM public.group_campaigns gc WHERE gc.id = cc.campaign_id)
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = cc.contributor_id);
  v_result := jsonb_build_object(
    'legacy_sources', jsonb_build_object(
      'event_payment_settings', v_event_settings_count, 'event_payment_records', v_event_records_count,
      'group_campaigns', v_campaigns_count, 'campaign_contributions', v_campaign_contributions_count
    ),
    'hub_targets', jsonb_build_object(
      'event_items', v_hub_event_items, 'event_links', v_hub_event_links,
      'campaign_items', v_hub_campaign_items, 'campaign_links', v_hub_campaign_links,
      'event_contributions', v_hub_event_contributions, 'campaign_contributions', v_hub_campaign_contributions
    ),
    'gaps', jsonb_build_object(
      'missing_event_items', v_missing_event_items, 'missing_campaign_items', v_missing_campaign_items,
      'orphan_event_links', v_orphan_event_links, 'orphan_campaign_links', v_orphan_campaign_links,
      'duplicate_hub_items', v_duplicate_hub_items, 'amount_mismatches', v_amount_mismatch_count,
      'invalid_fk_event_records', v_invalid_fk_event_records,
      'invalid_fk_campaign_contributions', v_invalid_fk_campaign_contributions
    ),
    'dry_run', true, 'timestamp', now()
  );
  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."is_profile_bookmarked"("p_profile_id" "uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_exists boolean;
BEGIN
  IF v_user_id IS NULL THEN RETURN false; END IF;
  SELECT EXISTS (
    SELECT 1 FROM public.profile_bookmarks
    WHERE user_id = v_user_id AND profile_id = p_profile_id
  ) INTO v_exists;
  RETURN v_exists;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."is_session_revoked"("p_session_id" "uuid") RETURNS boolean
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.revoked_sessions
    WHERE session_id = p_session_id
  );
$$;


CREATE OR REPLACE FUNCTION "public"."list_active_alumni_giving_items_with_stats"() RETURNS TABLE("id" "uuid", "title" "text", "description" "text", "purpose_type" "public"."alumni_giving_item_purpose_type", "goal_amount" numeric, "currency" "text", "payment_mode" "public"."alumni_giving_payment_mode", "manual_instructions" "text", "reference_label" "text", "requires_proof" boolean, "is_refundable" boolean, "allow_anonymous" boolean, "allow_students" boolean, "allow_employers" boolean, "compliance_disclaimer" "text", "status" "public"."alumni_giving_item_status", "starts_at" timestamp with time zone, "ends_at" timestamp with time zone, "created_at" timestamp with time zone, "total_raised" numeric, "verified_contributor_count" bigint)
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  RETURN QUERY
  SELECT
    agi.id,
    agi.title,
    agi.description,
    agi.purpose_type,
    agi.goal_amount,
    agi.currency,
    agi.payment_mode,
    agi.manual_instructions,
    agi.reference_label,
    agi.requires_proof,
    agi.is_refundable,
    agi.allow_anonymous,
    agi.allow_students,
    agi.allow_employers,
    agi.compliance_disclaimer,
    agi.status,
    agi.starts_at,
    agi.ends_at,
    agi.created_at,
    COALESCE(
      (SELECT SUM(c.amount) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS total_raised,
    COALESCE(
      (SELECT COUNT(DISTINCT c.contributor_id) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS verified_contributor_count
  FROM public.alumni_giving_items agi
  WHERE agi.status = 'active'
    AND (agi.starts_at IS NULL OR agi.starts_at <= now())
    AND (agi.ends_at IS NULL OR agi.ends_at >= now())
  ORDER BY agi.created_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."list_admin_and_po_profiles"() RETURNS SETOF "public"."profiles"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  SELECT p.* FROM public.profiles p
  WHERE p.role IN ('admin', 'super_admin', 'placement_officer')
    AND p.is_deleted = false
    AND EXISTS (
      SELECT 1 FROM public.profiles caller
      WHERE caller.id = auth.uid()
        AND caller.role IN ('admin', 'super_admin')
    )
  ORDER BY p.full_name;
$$;


CREATE OR REPLACE FUNCTION "public"."list_all_alumni_giving_items_with_stats"() RETURNS TABLE("id" "uuid", "title" "text", "description" "text", "purpose_type" "public"."alumni_giving_item_purpose_type", "goal_amount" numeric, "currency" "text", "payment_mode" "public"."alumni_giving_payment_mode", "status" "public"."alumni_giving_item_status", "starts_at" timestamp with time zone, "ends_at" timestamp with time zone, "created_at" timestamp with time zone, "created_by" "uuid", "total_raised" numeric, "verified_contributor_count" bigint, "link_count" bigint)
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    agi.id,
    agi.title,
    agi.description,
    agi.purpose_type,
    agi.goal_amount,
    agi.currency,
    agi.payment_mode,
    agi.status,
    agi.starts_at,
    agi.ends_at,
    agi.created_at,
    agi.created_by,
    COALESCE(
      (SELECT SUM(c.amount) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS total_raised,
    COALESCE(
      (SELECT COUNT(DISTINCT c.contributor_id) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS verified_contributor_count,
    COALESCE(
      (SELECT COUNT(*) FROM public.alumni_giving_item_links l WHERE l.giving_item_id = agi.id),
      0
    ) AS link_count
  FROM public.alumni_giving_items agi
  ORDER BY agi.created_at DESC;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."list_my_support_tickets"("p_status" "text" DEFAULT NULL::"text", "p_limit" integer DEFAULT 20, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."support_tickets"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE t.user_id = v_user_id
      AND (p_status IS NULL OR t.status = p_status)
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."log_breach_access"("p_action" "text", "p_incident_id" "uuid" DEFAULT NULL::"uuid", "p_metadata" "jsonb" DEFAULT '{}'::"jsonb") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
BEGIN
  INSERT INTO breach_access_audit (user_id, action, incident_id, metadata)
  VALUES (auth.uid(), p_action, p_incident_id, p_metadata);
END;
$$;


CREATE OR REPLACE FUNCTION public.log_cookie_consent(
  p_anonymous_session_id TEXT,
  p_consent_version TEXT,
  p_policy_version TEXT,
  p_categories_accepted TEXT[],
  p_categories_rejected TEXT[],
  p_source_page TEXT,
  p_ip_address_hash TEXT,
  p_user_agent_hash TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
BEGIN
  INSERT INTO public.cookie_consent_logs (
    user_id, anonymous_session_id, consent_version, policy_version,
    categories_accepted, categories_rejected, source_page,
    ip_address_hash, user_agent_hash
  ) VALUES (
    v_user_id, p_anonymous_session_id, p_consent_version, p_policy_version,
    p_categories_accepted, p_categories_rejected, p_source_page,
    p_ip_address_hash, p_user_agent_hash
  );

  RETURN jsonb_build_object('success', true);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."log_directory_action"("p_action" "text", "p_target_profile_id" "uuid" DEFAULT NULL::"uuid", "p_meta" "jsonb" DEFAULT '{}'::"jsonb") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_actor uuid := auth.uid();
BEGIN
  IF v_actor IS NULL THEN RETURN NULL; END IF;
  INSERT INTO public.directory_audit_logs (actor_id, action, target_profile_id, meta)
  VALUES (v_actor, p_action, p_target_profile_id, p_meta)
  RETURNING id INTO v_actor;
  RETURN v_actor;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."log_profile_view"("p_viewed_id" "uuid", "p_source" "text" DEFAULT 'directory'::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE v_viewer uuid := auth.uid(); v_exists boolean;
BEGIN
  IF v_viewer IS NULL OR v_viewer = p_viewed_id THEN RETURN; END IF;
  SELECT EXISTS (
    SELECT 1 FROM public.profile_views
    WHERE viewer_id = v_viewer AND viewed_id = p_viewed_id
      AND created_at >= date_trunc('day', now())
      AND created_at < date_trunc('day', now()) + interval '1 day'
  ) INTO v_exists;
  IF NOT v_exists THEN
    INSERT INTO public.profile_views (viewer_id, viewed_id, source) VALUES (v_viewer, p_viewed_id, p_source);
  END IF;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."manual_eligibility_override"("p_application_id" "uuid", "p_eligible" boolean, "p_reason" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
    v_drive_id uuid;
    v_job_id uuid;
    v_override_allowed boolean;
    v_override_id uuid;
    v_now timestamp with time zone := now();
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_eligible IS NULL OR p_reason IS NULL THEN
        RAISE EXCEPTION 'Application ID, eligibility, and reason are required';
    END IF;

    IF length(btrim(p_reason)) < 10 THEN
        RAISE EXCEPTION 'Override reason must be at least 10 characters';
    END IF;

    SELECT ja.placement_drive_id, ja.job_id
    INTO v_drive_id, v_job_id
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_drive_id IS NULL THEN
        RAISE EXCEPTION 'Application is not linked to a placement drive';
    END IF;

    SELECT COALESCE(bool_or(r.manual_override_allowed), false)
    INTO v_override_allowed
    FROM public.placement_eligibility_rules r
    WHERE r.is_active = true
      AND (r.placement_drive_id = v_drive_id OR r.job_id = v_job_id);

    IF NOT v_override_allowed THEN
        RAISE EXCEPTION 'Manual override is not allowed for this drive/job';
    END IF;

    INSERT INTO public.placement_eligibility_overrides (
        application_id,
        eligible,
        reason,
        created_by
    )
    VALUES (
        p_application_id,
        p_eligible,
        p_reason,
        auth.uid()
    )
    RETURNING id INTO v_override_id;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        new_values,
        metadata
    )
    SELECT
        'placement_eligibility_override',
        'Manual eligibility override',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object(
            'eligible', p_eligible,
            'reason', p_reason,
            'override_id', v_override_id
        ),
        jsonb_build_object('application_id', p_application_id, 'drive_id', v_drive_id, 'job_id', v_job_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();
END $$;


CREATE OR REPLACE FUNCTION "public"."mentorship_request_cancel"("p_request_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_req     public.mentorship_requests;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT *
  INTO v_req
  FROM public.mentorship_requests
  WHERE id = p_request_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_req.mentee_id <> v_user_id THEN
    RAISE EXCEPTION 'You can only cancel your own requests'
      USING ERRCODE = '42501';
  END IF;

  IF v_req.status <> 'pending' THEN
    RAISE EXCEPTION 'Only pending requests can be cancelled'
      USING ERRCODE = '40900';
  END IF;

  UPDATE public.mentorship_requests
  SET status       = 'cancelled_by_user',
      responded_at = now(),
      updated_at   = now()
  WHERE id = v_req.id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."mentorship_request_create"("p_mentor_id" "uuid", "p_message" "text", "p_goals" "text") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_mentee_id       uuid := auth.uid();
  v_mentee_ok       boolean;
  v_mentor_ok       boolean;
  v_programs_ok     boolean;
  v_recent_count    integer;
  v_has_active_rel  boolean;
  v_request_id      uuid;
begin
  if v_mentee_id is null then
    raise exception 'Not authenticated'
      using errcode = '28000';
  end if;

  -- 1) Mentee must be approved & active
  select (approval_status = 'approved'
          and coalesce(is_deleted, false) = false
          and coalesce(is_active, true) = true)
  into v_mentee_ok
  from public.profiles
  where id = v_mentee_id;

  if not v_mentee_ok then
    raise exception 'Mentee profile not eligible for mentorship';
  end if;

  -- 2) Overall program limit
  v_programs_ok := public.is_mentee_below_program_limit(v_mentee_id);
  if not v_programs_ok then
    raise exception 'You have reached the maximum of 5 mentorship programs (active or pending).'
      using errcode = 'P0001';
  end if;

  -- 3) Mentor must be selectable
  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  if not v_mentor_ok then
    raise exception 'Mentor not available for selection';
  end if;

  -- 4) Block if there is an ACTIVE relationship with this mentor
  select exists (
    select 1
    from public.mentorship_relationships
    where mentor_id = p_mentor_id
      and mentee_id = v_mentee_id
      and status = 'active'   -- ← plain text
      and end_date is null
  ) into v_has_active_rel;

  if v_has_active_rel then
    raise exception 'You already have an active mentorship with this mentor.';
  end if;

  -- 5) Rate limit: max 3 requests in the last 48 hours to this mentor
  select count(*) into v_recent_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and mentor_id = p_mentor_id
    and created_at >= now() - interval '48 hours';

  if v_recent_count >= 3 then
    raise exception 'You have already sent 3 requests to this mentor in the last 48 hours. Please try again later.'
      using errcode = 'P0001';
  end if;

  -- 6) Create new request
  insert into public.mentorship_requests (
    mentee_id,
    mentor_id,
    status,
    message,
    goals
  ) values (
    v_mentee_id,
    p_mentor_id,
    'pending',          -- plain text
    p_message,
    p_goals
  )
  returning id into v_request_id;

  return v_request_id;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."mentorship_request_respond_v2"("p_request_id" "uuid", "p_action" "public"."mentorship_request_status", "p_reason" "text" DEFAULT NULL::"text") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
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


CREATE OR REPLACE FUNCTION "public"."mentorship_toggle_availability"("p_next" boolean) RETURNS "public"."profiles"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user uuid := auth.uid();
  v_prof public.profiles;
  v_old_val boolean;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  -- Only approved mentors can toggle availability
  SELECT * INTO v_prof
  FROM public.profiles
  WHERE id = v_user
    AND mentor_status = 'approved'
    AND is_approved = true;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'not_approved_mentor'
      USING ERRCODE = '42501',
            MESSAGE = 'Only approved mentors can toggle availability.';
  END IF;

  v_old_val := v_prof.is_available_for_mentorship;

  UPDATE public.profiles
  SET is_available_for_mentorship = p_next
  WHERE id = v_user
  RETURNING * INTO v_prof;

  -- Audit log
  PERFORM public.log_mentorship_audit(
    v_user,
    'mentor',
    'mentor_availability',
    v_user,
    'availability_changed',
    v_old_val::text,
    p_next::text,
    NULL,
    jsonb_build_object('old', v_old_val, 'new', p_next)
  );

  RETURN v_prof;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."notify_admin"("p_type" "text", "p_title" "text", "p_message" "text", "p_link" "text" DEFAULT NULL::"text", "p_severity" "text" DEFAULT 'info'::"text", "p_entity_type" "text" DEFAULT NULL::"text", "p_entity_id" "uuid" DEFAULT NULL::"uuid", "p_action_required" boolean DEFAULT false, "p_extra_metadata" "jsonb" DEFAULT '{}'::"jsonb") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid;
  v_metadata jsonb;
  v_idempotency_key text;
BEGIN
  -- Validate type
  IF p_type NOT IN ('alert', 'system') THEN
    RAISE EXCEPTION 'notify_admin only accepts type "alert" or "system", got: %', p_type;
  END IF;

  -- Validate severity
  IF p_severity NOT IN ('critical', 'warning', 'info') THEN
    RAISE EXCEPTION 'Invalid severity: %. Must be critical, warning, or info', p_severity;
  END IF;

  -- Build metadata
  v_metadata := jsonb_build_object(
    'audience', 'admin',
    'severity', p_severity,
    'action_required', p_action_required
  );

  IF p_entity_type IS NOT NULL THEN
    v_metadata := v_metadata || jsonb_build_object('entity_type', p_entity_type);
  END IF;

  IF p_entity_id IS NOT NULL THEN
    v_metadata := v_metadata || jsonb_build_object('entity_id', p_entity_id::text);
  END IF;

  -- Merge extra metadata
  v_metadata := v_metadata || p_extra_metadata;

  -- Generate idempotency key for deduplication (optional, based on entity)
  IF p_entity_id IS NOT NULL THEN
    v_idempotency_key := format('admin_%s_%s_%s', p_type, p_entity_type, p_entity_id);
  END IF;

  -- Create notification for each admin/super_admin
  FOR v_admin_id IN 
    SELECT id 
    FROM public.profiles 
    WHERE role IN ('admin', 'super_admin')
      AND id IS NOT NULL
  LOOP
    -- Insert with ON CONFLICT to handle idempotency
    INSERT INTO public.notifications (
      recipient_id,
      type,
      title,
      message,
      link,
      metadata,
      idempotency_key,
      is_read,
      created_at
    )
    VALUES (
      v_admin_id,
      p_type,
      p_title,
      p_message,
      p_link,
      v_metadata,
      v_idempotency_key,
      false,
      now()
    )
    ON CONFLICT (idempotency_key) 
    WHERE idempotency_key IS NOT NULL
    DO NOTHING;  -- Skip if duplicate within dedup window
  END LOOP;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."predict_placement_outcome"("p_user_id" "uuid" DEFAULT NULL::"uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_profile record;
  v_cgpa numeric;
  v_department text;
  v_graduation_year integer;
  v_skills_count integer;
  v_has_resume boolean;
  v_has_linkedin boolean;
  v_profile_completeness integer;
  v_historical_dept_placement_rate numeric;
  v_historical_cohort_placement_rate numeric;
  v_prediction_score numeric;
  v_confidence text;
  v_factors jsonb;
  v_recommendations jsonb;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get profile data
  SELECT p.* INTO v_profile
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'Profile not found');
  END IF;

  -- Get CGPA from student placement profile
  SELECT spp.cgpa INTO v_cgpa
  FROM public.student_placement_profiles spp
  WHERE spp.profile_id = v_profile_id
  LIMIT 1;

  v_department := v_profile.department;
  v_graduation_year := v_profile.graduation_year;
  v_skills_count := CASE
    WHEN v_profile.skills IS NOT NULL AND jsonb_typeof(v_profile.skills) = 'array'
    THEN jsonb_array_length(v_profile.skills)
    ELSE 0
  END;
  v_has_resume := v_profile.resume_url IS NOT NULL AND v_profile.resume_url != '';
  v_has_linkedin := v_profile.linkedin_url IS NOT NULL AND v_profile.linkedin_url != '';

  -- Get profile completeness score
  SELECT (public.calculate_profile_completeness_score(v_profile_id)->>'score')::integer
  INTO v_profile_completeness;

  -- Historical placement rate for this department
  SELECT CASE WHEN count(*) > 0
    THEN (count(*) FILTER (WHERE EXISTS (
      SELECT 1 FROM public.job_applications ja
      WHERE ja.applicant_id = p.id AND ja.status = 'offered'
    ))::numeric / count(*)) * 100
    ELSE 0 END
  INTO v_historical_dept_placement_rate
  FROM public.profiles p
  WHERE p.department = v_department
    AND p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false;

  -- Historical placement rate for this cohort
  SELECT CASE WHEN count(*) > 0
    THEN (count(*) FILTER (WHERE EXISTS (
      SELECT 1 FROM public.job_applications ja
      WHERE ja.applicant_id = p.id AND ja.status = 'offered'
    ))::numeric / count(*)) * 100
    ELSE 0 END
  INTO v_historical_cohort_placement_rate
  FROM public.profiles p
  WHERE p.graduation_year = v_graduation_year
    AND p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false;

  -- ============================================================
  -- Prediction Model (weighted logistic-like estimate)
  -- ============================================================
  -- Base score from historical data: 30 pts max
  -- CGPA: 20 pts max (7.5+ = full, scaled below)
  -- Skills: 15 pts max (5+ skills = full)
  -- Profile completeness: 15 pts max
  -- Resume: 10 pts
  -- LinkedIn: 10 pts
  -- ============================================================

  v_prediction_score := 0;
  v_factors := '[]'::jsonb;
  v_recommendations := '[]'::jsonb;

  -- Historical department rate (30 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := least(30, v_historical_dept_placement_rate * 0.3);
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'Department historical placement',
      'value', round(v_historical_dept_placement_rate, 1) || '%',
      'points', round(v_pts, 1)
    );
  END;

  -- CGPA (20 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := CASE
      WHEN v_cgpa IS NULL THEN 0
      WHEN v_cgpa >= 8.5 THEN 20
      WHEN v_cgpa >= 7.5 THEN 15
      WHEN v_cgpa >= 6.5 THEN 10
      WHEN v_cgpa >= 6.0 THEN 5
      ELSE 0
    END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'CGPA',
      'value', COALESCE(v_cgpa::text, 'Not set'),
      'points', v_pts
    );
    IF v_cgpa IS NULL OR v_cgpa < 7.5 THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Improve CGPA to 7.5+',
        'potential_points', CASE WHEN v_cgpa IS NULL THEN 15 ELSE 20 - v_pts END
      );
    END IF;
  END;

  -- Skills (15 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := CASE
      WHEN v_skills_count >= 5 THEN 15
      WHEN v_skills_count >= 3 THEN 10
      WHEN v_skills_count >= 1 THEN 5
      ELSE 0
    END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'Skills',
      'value', v_skills_count || ' skills',
      'points', v_pts
    );
    IF v_skills_count < 5 THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Add ' || (5 - v_skills_count) || ' more skills (target: 5+)',
        'potential_points', 15 - v_pts
      );
    END IF;
  END;

  -- Profile completeness (15 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := round((v_profile_completeness::numeric / 100) * 15, 1);
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'Profile completeness',
      'value', v_profile_completeness || '/100',
      'points', v_pts
    );
    IF v_profile_completeness < 80 THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Complete your profile to 80%+',
        'potential_points', round((80 - v_profile_completeness) * 0.15, 1)
      );
    END IF;
  END;

  -- Resume (10 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := CASE WHEN v_has_resume THEN 10 ELSE 0 END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'Resume uploaded',
      'value', CASE WHEN v_has_resume THEN 'Yes' ELSE 'No' END,
      'points', v_pts
    );
    IF NOT v_has_resume THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Upload your resume',
        'potential_points', 10
      );
    END IF;
  END;

  -- LinkedIn (10 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := CASE WHEN v_has_linkedin THEN 10 ELSE 0 END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'LinkedIn connected',
      'value', CASE WHEN v_has_linkedin THEN 'Yes' ELSE 'No' END,
      'points', v_pts
    );
    IF NOT v_has_linkedin THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Connect your LinkedIn profile',
        'potential_points', 10
      );
    END IF;
  END;

  -- Cap at 100
  v_prediction_score := least(100, v_prediction_score);

  -- Confidence level
  v_confidence := CASE
    WHEN v_prediction_score >= 70 THEN 'High'
    WHEN v_prediction_score >= 50 THEN 'Moderate'
    WHEN v_prediction_score >= 30 THEN 'Developing'
    ELSE 'Needs improvement'
  END;

  -- Sort recommendations by potential points
  v_recommendations := (
    SELECT jsonb_agg(elem ORDER BY (elem->>'potential_points')::numeric DESC)
    FROM jsonb_array_elements(v_recommendations) AS elem
  );

  RETURN jsonb_build_object(
    'prediction_score', round(v_prediction_score, 1),
    'confidence_level', v_confidence,
    'factors', v_factors,
    'recommendations', COALESCE(v_recommendations, '[]'::jsonb),
    'historical_dept_rate', round(v_historical_dept_placement_rate, 1),
    'historical_cohort_rate', round(v_historical_cohort_placement_rate, 1),
    'disclaimer', 'This is a statistical estimate based on profile attributes and historical placement data. It is not a guarantee of placement.'
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."recommend_events_for_user"("p_user_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 10, "p_offset" integer DEFAULT 0) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := greatest(1, least(coalesce(p_limit, 10), 50));
  v_offset int := greatest(0, coalesce(p_offset, 0));
  v_department text;
  v_industry text;
  v_location text;
  v_interests jsonb;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT p.department, p.industry, COALESCE(p.current_location, p.location), p.interests
  INTO v_department, v_industry, v_location, v_interests
  FROM public.profiles p WHERE p.id = v_profile_id;

  WITH scored AS (
    SELECT e.id, e.title, e.description, e.short_description, e.start_date, e.start_at,
      e.end_date, e.end_at, e.location, e.venue, e.is_virtual, e.event_type, e.category,
      e.tags, e.featured_image_url, e.organizer_name, e.registration_url, e.is_featured,
      e.max_attendees, e.slug, e.cost, e.price, e.price_type,
      (
        CASE WHEN v_interests IS NOT NULL AND jsonb_typeof(v_interests) = 'array' AND e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
             THEN least(2, (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_interests) AS user_interest INTERSECT SELECT unnest(e.tags) AS event_tag) overlap)) ELSE 0 END
        + CASE WHEN v_department IS NOT NULL AND e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
               AND EXISTS (SELECT 1 FROM unnest(e.tags) AS tag WHERE lower(trim(tag)) ILIKE '%' || lower(trim(v_department)) || '%') THEN 2 ELSE 0 END
        + CASE WHEN v_department IS NOT NULL AND e.category IS NOT NULL AND lower(trim(e.category)) ILIKE '%' || lower(trim(v_department)) || '%' THEN 1 ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND ((e.tags IS NOT NULL AND array_length(e.tags, 1) > 0 AND EXISTS (SELECT 1 FROM unnest(e.tags) AS tag WHERE lower(trim(tag)) ILIKE '%' || lower(trim(v_industry)) || '%')) OR (e.category IS NOT NULL AND lower(trim(e.category)) ILIKE '%' || lower(trim(v_industry)) || '%') OR (e.description IS NOT NULL AND lower(e.description) ILIKE '%' || lower(trim(v_industry)) || '%')) THEN 2 ELSE 0 END
        + CASE WHEN v_location IS NOT NULL AND e.location IS NOT NULL AND (lower(trim(e.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(e.location)) || '%') THEN 1 ELSE 0 END
      ) AS match_score,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
        CASE WHEN v_interests IS NOT NULL AND jsonb_typeof(v_interests) = 'array' AND e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
             AND (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_interests) INTERSECT SELECT unnest(e.tags)) overlap) > 0
             THEN jsonb_build_object('field', 'interests', 'label', 'Matches your interests') END,
        CASE WHEN v_department IS NOT NULL AND e.tags IS NOT NULL AND array_length(e.tags, 1) > 0
             AND EXISTS (SELECT 1 FROM unnest(e.tags) AS tag WHERE lower(trim(tag)) ILIKE '%' || lower(trim(v_department)) || '%')
             THEN jsonb_build_object('field', 'department', 'label', 'Department-relevant event') END,
        CASE WHEN v_industry IS NOT NULL AND ((e.tags IS NOT NULL AND array_length(e.tags, 1) > 0 AND EXISTS (SELECT 1 FROM unnest(e.tags) AS tag WHERE lower(trim(tag)) ILIKE '%' || lower(trim(v_industry)) || '%')) OR (e.category IS NOT NULL AND lower(trim(e.category)) ILIKE '%' || lower(trim(v_industry)) || '%'))
             THEN jsonb_build_object('field', 'industry', 'label', 'Industry-relevant event') END,
        CASE WHEN v_location IS NOT NULL AND e.location IS NOT NULL AND (lower(trim(e.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(e.location)) || '%')
             THEN jsonb_build_object('field', 'location', 'label', 'Local event: ' || e.location) END
      )) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM public.events e
    WHERE e.is_published = true AND e.approval_status = 'approved' AND e.start_date >= now()
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count FROM scored s WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.start_date ASC OFFSET v_offset LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'description', r.description, 'short_description', r.short_description,
      'start_date', r.start_date, 'start_at', r.start_at, 'end_date', r.end_date, 'end_at', r.end_at,
      'location', r.location, 'venue', r.venue, 'is_virtual', r.is_virtual, 'event_type', r.event_type,
      'category', r.category, 'tags', to_jsonb(r.tags), 'featured_image_url', r.featured_image_url,
      'organizer_name', r.organizer_name, 'registration_url', r.registration_url, 'is_featured', r.is_featured,
      'max_attendees', r.max_attendees, 'slug', r.slug, 'cost', r.cost, 'price', r.price, 'price_type', r.price_type,
      'match_score', r.match_score, 'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb)
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."recommend_jobs_for_user"("p_user_id" "uuid" DEFAULT NULL::"uuid", "p_limit" integer DEFAULT 10, "p_offset" integer DEFAULT 0) RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := greatest(1, least(coalesce(p_limit, 10), 50));
  v_offset int := greatest(0, coalesce(p_offset, 0));
  v_department text;
  v_industry text;
  v_location text;
  v_skills jsonb;
  v_experience_level text;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT p.department, p.industry, COALESCE(p.current_location, p.location), p.skills,
    CASE
      WHEN p.graduation_year IS NULL THEN NULL
      WHEN p.graduation_year >= extract(year from now()) - 1 THEN 'entry'
      WHEN p.graduation_year >= extract(year from now()) - 4 THEN 'mid'
      ELSE 'senior'
    END
  INTO v_department, v_industry, v_location, v_skills, v_experience_level
  FROM public.profiles p WHERE p.id = v_profile_id;

  IF v_industry IS NULL OR v_location IS NULL THEN
    SELECT
      CASE WHEN v_industry IS NULL AND array_length(rp.desired_industries, 1) > 0
           THEN array_to_string(rp.desired_industries, ',') END,
      CASE WHEN v_location IS NULL AND array_length(rp.preferred_locations, 1) > 0
           THEN array_to_string(rp.preferred_locations, ',') END
    INTO v_industry, v_location
    FROM public.resume_profiles rp WHERE rp.user_id = v_profile_id LIMIT 1;
  END IF;

  WITH scored AS (
    SELECT j.id, j.title, j.company_name, j.company_id, j.location, j.job_type,
      j.experience_level, j.industry AS job_industry, j.department AS job_department,
      j.salary_min, j.salary_max, j.deadline, j.application_deadline, j.created_at,
      j.logo_url, j.source_type, j.job_origin, j.placement_drive_id,
      j.shared_by_profile_id, j.skills AS job_skills,
      (
        CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL AND lower(trim(j.department)) = lower(trim(v_department)) THEN 3
             WHEN v_department IS NOT NULL AND j.department IS NOT NULL AND lower(trim(j.department)) ILIKE '%' || lower(trim(v_department)) || '%' THEN 2 ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL AND lower(trim(j.industry)) = lower(trim(v_industry)) THEN 2
               WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL AND (lower(trim(j.industry)) ILIKE '%' || lower(trim(v_industry)) || '%' OR lower(trim(v_industry)) ILIKE '%' || lower(trim(j.industry)) || '%') THEN 1 ELSE 0 END
        + CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' AND j.skills IS NOT NULL AND array_length(j.skills, 1) > 0
               THEN least(2, (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_skills) AS user_skill INTERSECT SELECT unnest(j.skills) AS job_skill) overlap)) ELSE 0 END
        + CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN 1 ELSE 0 END
        + CASE WHEN v_experience_level IS NOT NULL AND j.experience_level IS NOT NULL AND lower(trim(j.experience_level)) = lower(trim(v_experience_level)) THEN 1 ELSE 0 END
      ) AS match_score,
      (SELECT count(*) FROM public.profiles ap
        WHERE ap.role = 'alumni' AND ap.approval_status = 'approved'
          AND COALESCE(ap.is_deleted, false) = false
          AND j.company_name IS NOT NULL
          AND (lower(trim(ap.current_company)) = lower(trim(j.company_name))
               OR lower(trim(ap.company_name)) = lower(trim(j.company_name)))
      ) AS alumni_colleague_count,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
        CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL AND lower(trim(j.department)) = lower(trim(v_department)) THEN jsonb_build_object('field', 'department', 'label', 'Department match: ' || j.department) END,
        CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL AND lower(trim(j.industry)) = lower(trim(v_industry)) THEN jsonb_build_object('field', 'industry', 'label', 'Industry match: ' || j.industry) END,
        CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN jsonb_build_object('field', 'location', 'label', 'Location match: ' || j.location) END,
        CASE WHEN v_experience_level IS NOT NULL AND j.experience_level IS NOT NULL AND lower(trim(j.experience_level)) = lower(trim(v_experience_level)) THEN jsonb_build_object('field', 'experience', 'label', 'Experience level match') END
      )) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM public.jobs j
    WHERE j.is_active = true AND j.approval_status = 'approved' AND coalesce(lower(j.status), 'active') = 'active'
      AND (j.deadline IS NULL OR j.deadline >= now()) AND (j.application_deadline IS NULL OR j.application_deadline >= now())
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count FROM scored s WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.created_at DESC OFFSET v_offset LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'company_name', r.company_name, 'company_id', r.company_id,
      'location', r.location, 'job_type', r.job_type, 'experience_level', r.experience_level,
      'industry', r.job_industry, 'department', r.job_department, 'salary_min', r.salary_min,
      'salary_max', r.salary_max, 'deadline', r.deadline, 'application_deadline', r.application_deadline,
      'created_at', r.created_at, 'logo_url', r.logo_url, 'source_type', r.source_type,
      'job_origin', r.job_origin, 'placement_drive_id', r.placement_drive_id,
      'shared_by_profile_id', r.shared_by_profile_id, 'match_score', r.match_score,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'alumni_colleague_count', r.alumni_colleague_count
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."record_failed_login"("p_email" "text", "p_ip_address" "inet" DEFAULT NULL::"inet", "p_user_agent" "text" DEFAULT NULL::"text") RETURNS TABLE("locked_until" timestamp with time zone, "remaining_attempts" integer, "max_attempts" integer)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_max_attempts INTEGER := 5;
  v_lockout_minutes INTEGER := 30;
  v_existing RECORD;
BEGIN
  SELECT * INTO v_existing FROM failed_login_attempts WHERE email = lower(trim(p_email)) FOR UPDATE;
  
  IF v_existing IS NULL THEN
    INSERT INTO failed_login_attempts (email, ip_address, user_agent, attempt_count, last_attempt_at)
    VALUES (lower(trim(p_email)), p_ip_address, p_user_agent, 1, NOW());
    RETURN QUERY SELECT NULL::TIMESTAMPTZ, v_max_attempts - 1, v_max_attempts;
  ELSE
    -- Check if previous lockout has expired
    IF v_existing.locked_until IS NOT NULL AND v_existing.locked_until < NOW() THEN
      -- Reset after lockout expires
      UPDATE failed_login_attempts 
      SET attempt_count = 1, locked_until = NULL, last_attempt_at = NOW(), ip_address = p_ip_address, user_agent = p_user_agent
      WHERE email = lower(trim(p_email));
      RETURN QUERY SELECT NULL::TIMESTAMPTZ, v_max_attempts - 1, v_max_attempts;
    ELSE
      -- Increment attempt count
      UPDATE failed_login_attempts 
      SET attempt_count = attempt_count + 1, last_attempt_at = NOW(), ip_address = p_ip_address, user_agent = p_user_agent
      WHERE email = lower(trim(p_email));
      
      IF v_existing.attempt_count + 1 >= v_max_attempts THEN
        UPDATE failed_login_attempts 
        SET locked_until = NOW() + (v_lockout_minutes || ' minutes')::INTERVAL
        WHERE email = lower(trim(p_email));
        RETURN QUERY SELECT NOW() + (v_lockout_minutes || ' minutes')::INTERVAL, 0, v_max_attempts;
      ELSE
        RETURN QUERY SELECT NULL::TIMESTAMPTZ, v_max_attempts - (v_existing.attempt_count + 1), v_max_attempts;
      END IF;
    END IF;
  END IF;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."record_interview_feedback"("p_application_id" "uuid", "p_feedback" "text", "p_outcome" "text", "p_round" integer DEFAULT NULL::integer) RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_current_round integer;
    v_new_status text;
    v_feedback jsonb;
    v_now timestamp with time zone := now();
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_feedback IS NULL OR length(btrim(p_feedback)) = 0 THEN
        RAISE EXCEPTION 'Application ID and feedback are required';
    END IF;

    IF p_outcome NOT IN ('next_round', 'offer', 'reject', 'no_show') THEN
        RAISE EXCEPTION 'Invalid interview outcome';
    END IF;

    SELECT ja.placement_status, ja.interview_round, ja.interview_feedback
    INTO v_old_status, v_current_round, v_feedback
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('interview_scheduled', 'interview_completed') THEN
        RAISE EXCEPTION 'Feedback can only be recorded for interview_scheduled or interview_completed applications';
    END IF;

    IF p_round IS NULL THEN
        p_round := COALESCE(v_current_round, 1);
    END IF;

    v_new_status := CASE p_outcome
        WHEN 'next_round' THEN 'interview_completed'
        WHEN 'offer' THEN 'interview_completed'
        WHEN 'reject' THEN 'rejected'
        WHEN 'no_show' THEN 'rejected'
    END;

    v_feedback := COALESCE(v_feedback, '[]'::jsonb) || jsonb_build_object(
        'round', p_round,
        'feedback', p_feedback,
        'outcome', p_outcome,
        'recorded_by', auth.uid(),
        'recorded_at', v_now
    );

    UPDATE public.job_applications
    SET
        placement_status = v_new_status,
        interview_feedback = v_feedback,
        interview_round = p_round,
        updated_at = v_now
    WHERE id = p_application_id;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        old_values,
        new_values,
        metadata
    )
    SELECT
        'placement_interview_feedback',
        'Recorded interview feedback',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object(
            'placement_status', v_new_status,
            'interview_feedback', v_feedback,
            'outcome', p_outcome,
            'round', p_round
        ),
        jsonb_build_object('application_id', p_application_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();
END $$;


CREATE OR REPLACE FUNCTION "public"."record_password_history"("p_password_hash" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
BEGIN
  INSERT INTO password_history (user_id, password_hash)
  VALUES (auth.uid(), p_password_hash);
  
  -- Keep only the last 10 passwords
  DELETE FROM password_history
  WHERE user_id = auth.uid()
    AND id NOT IN (
      SELECT id FROM password_history
      WHERE user_id = auth.uid()
      ORDER BY created_at DESC
      LIMIT 10
    );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."record_support_search"("p_query" "text", "p_page" "text" DEFAULT NULL::"text", "p_module" "text" DEFAULT NULL::"text", "p_results_count" integer DEFAULT 0, "p_clicked_article_id" "uuid" DEFAULT NULL::"uuid") RETURNS "public"."support_search_logs"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_redacted text;
  v_hash text;
  v_log public.support_search_logs;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  -- Simple redaction of email-like patterns
  v_redacted := regexp_replace(
    left(coalesce(p_query, ''), 500),
    '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
    '[REDACTED_EMAIL]',
    'g'
  );

  v_hash := md5(lower(trim(coalesce(p_query, ''))));

  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id;

  INSERT INTO public.support_search_logs (
    user_id, role_at_search, page, module,
    query_redacted, query_hash, results_count, clicked_article_id
  ) VALUES (
    v_user_id, v_role, p_page, p_module,
    v_redacted, v_hash, p_results_count, p_clicked_article_id
  )
  RETURNING * INTO v_log;

  RETURN v_log;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."register_user_session"("p_session_token_hash" "text", "p_device_info" "text" DEFAULT NULL::"text", "p_ip_address" "inet" DEFAULT NULL::"inet") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_session_count integer;
  MAX_SESSIONS integer := 5;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- Insert or update the session
  INSERT INTO user_sessions (user_id, session_token_hash, device_info, ip_address)
  VALUES (v_user_id, p_session_token_hash, p_device_info, p_ip_address)
  ON CONFLICT (session_token_hash) DO UPDATE
    SET last_active_at = now(),
        device_info = EXCLUDED.device_info,
        ip_address = EXCLUDED.ip_address;

  -- Count active sessions (last active within 24 hours)
  SELECT COUNT(*) INTO v_session_count
  FROM user_sessions
  WHERE user_id = v_user_id
    AND last_active_at > now() - interval '24 hours';

  -- If over limit, remove oldest sessions
  IF v_session_count > MAX_SESSIONS THEN
    DELETE FROM user_sessions
    WHERE user_id = v_user_id
      AND id NOT IN (
        SELECT id FROM user_sessions
        WHERE user_id = v_user_id
        ORDER BY last_active_at DESC
        LIMIT MAX_SESSIONS
      );
  END IF;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."registration_check_identity"("p_email" "text", "p_phone" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_email_lower text := lower(coalesce(p_email, ''));
  v_phone       text := nullif(trim(coalesce(p_phone, '')), '');
  v_email_taken boolean := false;
  v_phone_taken boolean := false;
  v_ip inet := inet_client_addr();
  v_ip_attempts integer;
  v_email_attempts integer;
BEGIN
  SELECT coalesce(sum(attempt_count), 0) INTO v_ip_attempts
  FROM public.registration_rate_limits
  WHERE ip_address = v_ip
    AND last_attempt_at > now() - interval '1 hour';

  IF v_ip_attempts >= 10 THEN
    RETURN jsonb_build_object(
      'error', 'rate_limited',
      'message', 'Too many requests. Please try again later.',
      'retry_after', 3600
    );
  END IF;

  IF v_email_lower <> '' THEN
    SELECT coalesce(sum(attempt_count), 0) INTO v_email_attempts
    FROM public.registration_rate_limits
    WHERE email_lower = v_email_lower
      AND last_attempt_at > now() - interval '1 day';

    IF v_email_attempts >= 5 THEN
      RETURN jsonb_build_object(
        'error', 'rate_limited',
        'message', 'Too many attempts for this email. Please try again later.',
        'retry_after', 86400
      );
    END IF;
  END IF;

  IF v_email_lower <> '' THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE deleted_at IS NULL
        AND lower(email) = v_email_lower
    ) INTO v_email_taken;
  END IF;

  IF v_phone IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE deleted_at IS NULL
        AND phone = v_phone
    ) INTO v_phone_taken;
  END IF;

  INSERT INTO public.registration_rate_limits (ip_address, email_lower, attempt_count, first_attempt_at, last_attempt_at)
  VALUES (v_ip, v_email_lower, 1, now(), now())
  ON CONFLICT (ip_address, email_lower) DO UPDATE
  SET attempt_count = registration_rate_limits.attempt_count + 1,
      last_attempt_at = now();

  RETURN jsonb_build_object(
    'available', NOT (v_email_taken OR v_phone_taken),
    'message', CASE
      WHEN v_email_taken OR v_phone_taken THEN 'This email or phone may already be registered. Please try logging in or use a different contact.'
      ELSE 'Contact information looks good. You may proceed with registration.'
    END
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."reject_transition_suggestion"("p_suggestion_id" "uuid", "p_user_id" "uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  UPDATE alert_transition_suggestions
  SET 
    status = 'rejected',
    responded_at = NOW()
  WHERE id = p_suggestion_id
    AND user_id = p_user_id
    AND status = 'pending';
  
  RETURN FOUND;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."remove_connection"("p_connection_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  conn record;
  me uuid := auth.uid();
begin
  select id, requester_id, recipient_id, status
  into conn
  from public.connections
  where id = p_connection_id;

  if not found then
    raise exception 'Connection not found' using errcode = 'P0002';
  end if;

  if conn.requester_id <> me and conn.recipient_id <> me then
    raise exception 'Not permitted' using errcode = '42501';
  end if;

  -- Normalize behavior:
  -- pending & requester clicks -> cancel (update to allowed value)
  if conn.status = 'pending' and conn.requester_id = me then
    update public.connections
       set status = 'cancelled',
           updated_at = now()
     where id = conn.id;
    return;
  end if;

  -- pending & recipient clicks -> decline (update)
  if conn.status = 'pending' and conn.recipient_id = me then
    update public.connections
       set status = 'declined',
           updated_at = now()
     where id = conn.id;
    return;
  end if;

  -- accepted/connected -> delete the connection
  if conn.status in ('accepted','connected') then
    delete from public.connections where id = conn.id;
    return;
  end if;

  -- For any other terminal states, just no-op
  return;
end
$$;


CREATE OR REPLACE FUNCTION "public"."remove_connection"("p_user" "uuid", "p_other" "uuid") RETURNS integer
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_rows integer := 0;
begin
  -- Delete any existing accepted/connected connections in either direction.
  delete from public.connections c
   where ((c.requester_id = p_user and c.recipient_id = p_other)
       or (c.requester_id = p_other and c.recipient_id = p_user))
     and c.status in ('accepted','connected');

  get diagnostics v_rows = row_count;
  return v_rows;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."remove_package_feature_mapping"("p_package_key" "text", "p_feature_key" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_package_id uuid;
BEGIN
  PERFORM public.require_super_admin();

  SELECT id INTO v_package_id FROM public.packages WHERE package_key = p_package_key;
  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Package not found: %', p_package_key
      USING ERRCODE = 'P0002';
  END IF;

  DELETE FROM public.package_features
  WHERE package_id = v_package_id AND feature_key = p_feature_key;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."remove_team_member"("p_member_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_role TEXT;
  v_member RECORD;
  v_owner_count INTEGER;
BEGIN
  -- Get member to remove
  SELECT * INTO v_member
  FROM public.company_team_members
  WHERE id = p_member_id;

  IF v_member IS NULL THEN
    RAISE EXCEPTION 'Team member not found';
  END IF;

  -- Get caller's role in the same company
  SELECT role INTO v_caller_role
  FROM public.company_team_members
  WHERE company_id = v_member.company_id
    AND user_id = v_caller_id
    AND is_active = true;

  IF v_caller_role IS NULL THEN
    RAISE EXCEPTION 'You are not a member of this company team';
  END IF;

  -- Check if caller is admin/owner
  IF v_caller_role NOT IN ('owner', 'admin') THEN
    RAISE EXCEPTION 'Only company owners and admins can remove team members';
  END IF;

  -- Count owners
  SELECT COUNT(*) INTO v_owner_count
  FROM public.company_team_members
  WHERE company_id = v_member.company_id
    AND role = 'owner'
    AND is_active = true;

  -- Prevent removing the last owner
  IF v_member.role = 'owner' AND v_owner_count <= 1 THEN
    RAISE EXCEPTION 'Cannot remove the last company owner';
  END IF;

  -- Remove member
  DELETE FROM public.company_team_members WHERE id = p_member_id;

  RETURN jsonb_build_object('success', true, 'message', 'Team member removed');
END;
$$;


CREATE OR REPLACE FUNCTION "public"."remove_tenant_member"("p_tenant_id" "uuid", "p_user_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_is_super_admin boolean;
BEGIN
  SELECT COALESCE(role = 'super_admin', false) INTO v_is_super_admin
  FROM public.profiles WHERE id = auth.uid();
  
  IF NOT v_is_super_admin THEN
    RAISE EXCEPTION 'Only super_admin can remove tenant members';
  END IF;
  
  DELETE FROM public.tenant_memberships
  WHERE tenant_id = p_tenant_id AND user_id = p_user_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."request_account_deletion"("p_reason" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_request_id UUID;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Check if already pending
  IF EXISTS (
    SELECT 1 FROM public.account_deletion_requests
    WHERE user_id = v_user_id AND status = 'pending'
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Deletion request already pending');
  END IF;

  -- Create request record
  INSERT INTO public.account_deletion_requests (user_id, status, reason, initiated_by)
  VALUES (v_user_id, 'pending', p_reason, 'user_self')
  RETURNING id INTO v_request_id;

  RETURN jsonb_build_object(
    'success', true,
    'request_id', v_request_id,
    'message', 'Deletion request submitted. Your account will be anonymized within 30 days.'
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."request_connection_for_event"("p_event_id" "uuid") RETURNS TABLE("connection_id" "uuid", "status" "text")
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_owner uuid;
  v_id uuid;
  v_status text;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(e.organizer_id, e.created_by)
  INTO v_owner
  FROM public.events e
  WHERE e.id = p_event_id;

  IF v_owner IS NULL OR v_owner = auth.uid() THEN
    RAISE EXCEPTION 'Invalid or self connection' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.connections AS c (requester_id, recipient_id, status)
  VALUES (auth.uid(), v_owner, 'pending')
  ON CONFLICT DO NOTHING
  RETURNING c.id, c.status INTO v_id, v_status;

  IF v_id IS NULL THEN
    SELECT c.id, c.status
    INTO v_id, v_status
    FROM public.connections c
    WHERE c.requester_id = auth.uid()
      AND c.recipient_id = v_owner
    LIMIT 1;
  END IF;

  RETURN QUERY SELECT v_id, v_status;
END;
$$;


CREATE OR REPLACE FUNCTION public.request_connection_for_event(p_event_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_organizer_id uuid;
  v_id uuid;
  v_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT organizer_id INTO v_organizer_id
  FROM public.events
  WHERE id = p_event_id;

  IF v_organizer_id IS NULL OR v_organizer_id = v_user_id THEN
    RAISE EXCEPTION 'Invalid or self connection' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.connections (requester_id, recipient_id, status)
  VALUES (v_user_id, v_organizer_id, 'pending')
  ON CONFLICT (requester_id, recipient_id) DO NOTHING
  RETURNING id, status INTO v_id, v_status;

  IF v_id IS NULL THEN
    SELECT c.id, c.status
    INTO v_id, v_status
    FROM public.connections c
    WHERE c.requester_id = v_user_id
      AND c.recipient_id = v_organizer_id
    LIMIT 1;
  END IF;

  RETURN jsonb_build_object('id', v_id, 'status', v_status);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."request_connection_for_job"("p_job_id" "uuid") RETURNS TABLE("connection_id" "uuid", "status" "text")
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_owner uuid;
  v_id uuid;
  v_status text;
begin
  if auth.uid() is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  select j.posted_by
  into v_owner
  from public.jobs j
  where j.id = p_job_id;

  if v_owner is null or v_owner = auth.uid() then
    raise exception 'Invalid or self connection' using errcode = 'P0001';
  end if;

  insert into public.connections as c (requester_id, recipient_id, status)
  values (auth.uid(), v_owner, 'pending')
  on conflict do nothing
  returning c.id, c.status into v_id, v_status;

  if v_id is null then
    select c.id, c.status
    into v_id, v_status
    from public.connections c
    where c.requester_id = auth.uid()
      and c.recipient_id = v_owner
    limit 1;
  end if;

  return query select v_id, v_status;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."request_my_data_export"() RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_export_id UUID;
  v_existing_export_id UUID;
  v_profile_data JSONB;
  v_applications_data JSONB;
  v_connections_data JSONB;
  v_event_registrations_data JSONB;
  v_mentorships_data JSONB;
  v_groups_data JSONB;
  v_full_export JSONB;
  v_file_path TEXT;
  v_file_size INTEGER;
BEGIN
  -- Check if user has a recent export (< 24 hours old)
  SELECT id INTO v_existing_export_id
  FROM public.user_data_exports
  WHERE user_id = v_user_id
    AND status = 'ready'
    AND requested_at > NOW() - INTERVAL '24 hours'
    AND expires_at > NOW()
  ORDER BY requested_at DESC
  LIMIT 1;

  IF v_existing_export_id IS NOT NULL THEN
    RETURN jsonb_build_object(
      'success', true,
      'export_id', v_existing_export_id,
      'status', 'ready',
      'message', 'A recent export is available. You can request a new one after 24 hours.',
      'existing', true
    );
  END IF;

  INSERT INTO public.user_data_exports (user_id, status)
  VALUES (v_user_id, 'processing')
  RETURNING id INTO v_export_id;

  -- Collect user profile data
  SELECT jsonb_build_object(
    'id', p.id,
    'email', u.email,
    'full_name', p.full_name,
    'first_name', p.first_name,
    'last_name', p.last_name,
    'batch', p.batch,
    'department', p.department,
    'location', p.location,
    'bio', p.bio,
    'phone', p.phone,
    'linkedin_url', p.linkedin_url,
    'created_at', p.created_at,
    'updated_at', p.updated_at,
    'role', p.role,
    'is_approved', p.is_approved,
    'approval_status', p.approval_status
  )
  INTO v_profile_data
  FROM public.profiles p
  JOIN auth.users u ON u.id = p.id
  WHERE p.id = v_user_id;

  -- Collect job applications data
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', ja.id,
      'job_id', ja.job_id,
      'status', ja.status,
      'created_at', ja.created_at,
      'updated_at', ja.updated_at,
      'rejection_reason', ja.rejection_reason,
      'job_title', j.title,
      'company_name', j.company_name
    )
  ), '[]'::jsonb)
  INTO v_applications_data
  FROM public.job_applications ja
  LEFT JOIN public.jobs j ON j.id = ja.job_id
  WHERE ja.applicant_id = v_user_id;

  -- Collect connections data
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', c.id,
      'status', c.status,
      'created_at', c.created_at,
      'updated_at', c.updated_at,
      'other_user_id', CASE WHEN c.requester_id = v_user_id THEN c.recipient_id ELSE c.requester_id END,
      'other_user_name', COALESCE(p.full_name, p.first_name || ' ' || p.last_name),
      'direction', CASE WHEN c.requester_id = v_user_id THEN 'sent' ELSE 'received' END
    )
  ), '[]'::jsonb)
  INTO v_connections_data
  FROM public.connections c
  LEFT JOIN public.profiles p ON p.id = CASE WHEN c.requester_id = v_user_id THEN c.recipient_id ELSE c.requester_id END
  WHERE c.requester_id = v_user_id OR c.recipient_id = v_user_id;

  -- Collect event registrations data
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', ea.id,
      'event_id', ea.event_id,
      'status', ea.status,
      'registered_at', ea.registered_at,
      'event_title', e.title,
      'event_date', e.event_date,
      'event_location', e.location
    )
  ), '[]'::jsonb)
  INTO v_event_registrations_data
  FROM public.event_attendees ea
  LEFT JOIN public.events e ON e.id = ea.event_id
  WHERE ea.attendee_id = v_user_id;

  -- Collect mentorship data
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', mr.id,
      'mentor_id', mr.mentor_id,
      'mentee_id', mr.mentee_id,
      'status', mr.status,
      'request_message', mr.request_message,
      'response_message', mr.response_message,
      'created_at', mr.created_at,
      'updated_at', mr.updated_at,
      'role', CASE WHEN mr.mentor_id = v_user_id THEN 'mentor' ELSE 'mentee' END
    )
  ), '[]'::jsonb)
  INTO v_mentorships_data
  FROM public.mentorship_requests mr
  WHERE mr.mentor_id = v_user_id OR mr.mentee_id = v_user_id;

  -- Collect groups data (memberships only)
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', gm.id,
      'group_id', gm.group_id,
      'role', gm.role,
      'joined_at', gm.joined_at,
      'group_name', g.name
    )
  ), '[]'::jsonb)
  INTO v_groups_data
  FROM public.group_members gm
  LEFT JOIN public.groups g ON g.id = gm.group_id
  WHERE gm.user_id = v_user_id;

  -- Combine all data
  v_full_export := jsonb_build_object(
    'export_info', jsonb_build_object(
      'export_id', v_export_id,
      'user_id', v_user_id,
      'requested_at', NOW(),
      'platform', 'AMET Alumni Platform',
      'version', '1.0'
    ),
    'profile', COALESCE(v_profile_data, '{}'::jsonb),
    'job_applications', v_applications_data,
    'connections', v_connections_data,
    'event_registrations', v_event_registrations_data,
    'mentorships', v_mentorships_data,
    'groups_memberships', v_groups_data,
    'export_schema', jsonb_build_object(
      'profile', 'User profile information and settings',
      'job_applications', 'Jobs applied to and application statuses',
      'connections', 'Connection requests and accepted connections',
      'event_registrations', 'Event registrations and attendance',
      'mentorships', 'Mentorship requests and relationships',
      'groups_memberships', 'Group memberships'
    )
  );

  v_file_size := pg_column_size(v_full_export);
  v_file_path := v_user_id::text || '/' || v_export_id::text || '.json';

  UPDATE public.user_data_exports
  SET status = 'ready',
      file_path = v_file_path,
      file_size_bytes = v_file_size,
      completed_at = NOW(),
      metadata = jsonb_build_object(
        'data', v_full_export,
        'download_url', '/api/exports/' || v_export_id
      )
  WHERE id = v_export_id;

  INSERT INTO public.activity_logs (user_id, action, details)
  VALUES (v_user_id, 'data_export_requested', jsonb_build_object(
    'export_id', v_export_id,
    'file_size_bytes', v_file_size
  ));

  RETURN jsonb_build_object(
    'success', true,
    'export_id', v_export_id,
    'status', 'ready',
    'file_path', v_file_path,
    'file_size_bytes', v_file_size,
    'expires_at', NOW() + INTERVAL '7 days',
    'download_url', '/api/exports/' || v_export_id,
    'message', 'Your data export is ready for download. Link expires in 7 days.'
  );
END;
$$;


CREATE OR REPLACE FUNCTION public.request_super_admin_change(
  p_target_user_id uuid,
  p_old_role text,
  p_new_role text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_request jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_target_user_id IS NULL OR p_old_role IS NULL OR p_new_role IS NULL THEN
    RAISE EXCEPTION 'target_user_id, old_role and new_role are required'
      USING ERRCODE = '23502';
  END IF;

  IF p_target_user_id = v_actor THEN
    RAISE EXCEPTION 'Cannot request a role change for yourself'
      USING ERRCODE = '42501';
  END IF;

  IF p_new_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Invalid new_role. Must be admin or super_admin'
      USING ERRCODE = '22023';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_target_user_id) THEN
    RAISE EXCEPTION 'Target user not found'
      USING ERRCODE = 'P0002';
  END IF;

  INSERT INTO public.super_admin_role_changes (
    target_user_id,
    requested_by,
    old_role,
    new_role
  )
  VALUES (
    p_target_user_id,
    v_actor,
    p_old_role,
    p_new_role
  )
  RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_request;

  RETURN v_request;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."resolve_sso_provider"("p_email" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_domain text;
  v_config public.sso_provider_configs%ROWTYPE;
BEGIN
  v_domain := lower(split_part(p_email, '@', 2));
  SELECT * INTO v_config FROM public.sso_provider_configs
  WHERE domain_hint = v_domain AND enabled = true LIMIT 1;
  IF v_config.id IS NULL THEN RETURN null; END IF;
  RETURN jsonb_build_object('provider', v_config.provider_name, 'protocol', v_config.protocol, 'entity_id', v_config.entity_id);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."respond_to_offer"("p_offer_id" "uuid", "p_response" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_offer_id uuid;
  v_application_id uuid;
  v_job_id uuid;
  v_employer_id uuid;
  v_job_title text;
  v_new_job_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Verify offer belongs to current user and get related data
  SELECT ol.id, ol.application_id, ol.job_id, ol.employer_id, j.title
  INTO v_offer_id, v_application_id, v_job_id, v_employer_id, v_job_title
  FROM public.offer_letters ol
  JOIN public.jobs j ON ol.job_id = j.id
  WHERE ol.id = p_offer_id
    AND ol.applicant_id = v_user_id
    AND ol.status = 'sent';

  IF v_offer_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found or already responded to');
  END IF;

  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;

  -- Update offer letter status
  UPDATE public.offer_letters
  SET status = p_response,
      updated_at = now()
  WHERE id = v_offer_id;

  -- Update job application status based on response
  v_new_job_status := CASE
    WHEN p_response = 'accepted' THEN 'hired'
    ELSE 'withdrawn'
  END;

  UPDATE public.job_applications
  SET status = v_new_job_status,
      updated_at = now()
  WHERE id = p_application_id
  AND applicant_id = v_user_id;

  -- Send notification to employer
  INSERT INTO public.notifications (
    recipient_id, type, title, message, link, metadata, created_at
  ) VALUES (
    v_employer_id,
    'job_offer_response',
    'Offer ' || CASE p_response WHEN 'accepted' THEN 'Accepted' ELSE 'Declined' END || ': ' || COALESCE(v_job_title, 'Position'),
    CASE
      WHEN p_response = 'accepted' THEN 'The applicant has accepted your offer!'
      ELSE 'The applicant has declined your offer.'
    END,
    '/jobs/' || v_job_id || '/applications',
    jsonb_build_object(
      'offer_id', v_offer_id,
      'application_id', p_application_id,
      'job_id', v_job_id,
      'response', p_response
    ),
    NOW()
  );

  -- Log activity
  INSERT INTO public.activity_logs (
    profile_id, action, entity_type, entity_id, details, created_at
  ) VALUES (
    v_user_id,
    'offer_' || p_response,
    'job_application',
    p_application_id::text,
    jsonb_build_object(
      'offer_id', v_offer_id,
      'job_id', v_job_id,
      'employer_id', v_employer_id
    ),
    NOW()
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', CASE
      WHEN p_response = 'accepted' THEN 'Offer accepted successfully'
      ELSE 'Offer declined'
    END,
    'new_status', v_new_job_status
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."respond_to_placement_offer"("p_offer_id" "uuid", "p_response" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer RECORD;
  v_new_offer_status TEXT;
  v_new_app_status TEXT;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;

  SELECT ol.id, ol.application_id, ol.job_id, ol.applicant_id, ol.status, ol.offer_source
  INTO v_offer
  FROM public.offer_letters ol
  WHERE ol.id = p_offer_id
    AND ol.applicant_id = v_user_id
    AND ol.offer_source = 'placement_admin';

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found or not authorized');
  END IF;

  IF v_offer.status NOT IN ('sent', 'viewed') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer has already been responded to or expired');
  END IF;

  v_new_offer_status := p_response;
  v_new_app_status := CASE
    WHEN p_response = 'accepted' THEN 'hired'
    WHEN p_response = 'declined' THEN 'rejected'
    ELSE v_offer.status
  END;

  UPDATE public.offer_letters
  SET status = v_new_offer_status,
      responded_at = now(),
      response_notes = p_notes,
      updated_at = now()
  WHERE id = p_offer_id;

  UPDATE public.job_applications
  SET placement_status = v_new_app_status,
      updated_at = now()
  WHERE id = v_offer.application_id;

  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
  SELECT 'placement_offer_responded', 'Student responded to placement offer', v_user_id, p.role::text, 'placement', 'job_application', v_offer.application_id,
    jsonb_build_object('status', v_offer.status), jsonb_build_object('status', v_new_offer_status, 'response', p_response),
    jsonb_build_object('offer_id', p_offer_id, 'job_id', v_offer.job_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'message', 'Response recorded', 'status', v_new_offer_status);
END $$;


CREATE OR REPLACE FUNCTION "public"."revoke_my_session"("p_session_id" "uuid", "p_expires_at" timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;
  INSERT INTO public.revoked_sessions (user_id, session_id, expires_at)
  VALUES (auth.uid(), p_session_id, p_expires_at)
  ON CONFLICT (session_id) DO NOTHING;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."revoke_tenant_entitlement"("p_entitlement_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  PERFORM public.require_super_admin();

  UPDATE public.tenant_entitlements
  SET status = 'cancelled',
      current_period_end = now(),
      updated_at = now()
  WHERE id = p_entitlement_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."revoke_user_session"("p_session_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
BEGIN
  DELETE FROM user_sessions
  WHERE id = p_session_id
    AND user_id = auth.uid();
END;
$$;


CREATE OR REPLACE FUNCTION "public"."rollback_email_template_version"("p_template_id" "uuid", "p_version_number" integer) RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_template_id uuid;
  v_max_version integer;
  v_version_record public.email_template_versions%ROWTYPE;
  v_template_key text;
BEGIN
  -- Get version to rollback to
  SELECT * INTO v_version_record
  FROM public.email_template_versions
  WHERE template_id = p_template_id AND version = p_version_number;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Version not found';
  END IF;
  
  -- Get template_key
  SELECT template_key INTO v_template_key
  FROM public.email_templates
  WHERE id = p_template_id;
  
  -- Update template with version content
  UPDATE public.email_templates
  SET 
    subject = v_version_record.subject,
    html_content = v_version_record.html_body,
    text_content = v_version_record.text_body,
    updated_at = now()
  WHERE id = p_template_id
  RETURNING id INTO v_template_id;
  
  -- Get next version number
  SELECT COALESCE(MAX(version), 0) + 1
  INTO v_max_version
  FROM public.email_template_versions
  WHERE template_id = p_template_id;
  
  -- Create new version for rollback (using correct column names)
  INSERT INTO public.email_template_versions (
    template_id,
    template_key,
    version,
    subject,
    html_body,
    text_body,
    change_reason,
    changed_by
  ) VALUES (
    v_template_id,
    v_template_key,
    v_max_version,
    v_version_record.subject,
    v_version_record.html_body,
    v_version_record.text_body,
    'Rollback to version ' || p_version_number,
    auth.uid()
  );
  
  RETURN v_template_id;
END;
$$;


CREATE OR REPLACE FUNCTION public.save_employer_pipeline_stages(
  p_company_id uuid,
  p_stages jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_authorized boolean;
  v_stage record;
  v_count integer := 0;
  v_old_stages jsonb;
BEGIN
  -- Check authorization: must be an active team member with owner/admin role
  -- OR placement staff (admin/super_admin/placement_officer)
  SELECT EXISTS(
    SELECT 1 FROM public.company_team_members ctm
    WHERE ctm.company_id = p_company_id
      AND ctm.user_id = v_user_id
      AND ctm.is_active = true
      AND ctm.role IN ('owner', 'admin')
  ) OR public.fc_is_placement_staff(v_user_id)
  INTO v_is_authorized;

  IF NOT v_is_authorized THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to manage pipeline stages for this company');
  END IF;

  -- Capture old state for audit
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'stage_key', stage_key,
      'stage_label', stage_label,
      'sort_order', sort_order
    ) ORDER BY sort_order
  ), '[]'::jsonb)
  INTO v_old_stages
  FROM public.employer_pipeline_stages
  WHERE company_id = p_company_id AND is_active = true;

  -- Delete existing active stages
  DELETE FROM public.employer_pipeline_stages
  WHERE company_id = p_company_id;

  -- Insert new stages
  FOR v_stage IN
    SELECT
      elem->>'stage_key' AS stage_key,
      elem->>'stage_label' AS stage_label,
      COALESCE(elem->>'stage_color', '#4165E1') AS stage_color,
      COALESCE(elem->>'stage_bg', '#EEF3FF') AS stage_bg,
      COALESCE((elem->>'sort_order')::int, 0) AS sort_order,
      COALESCE((elem->>'is_terminal')::boolean, false) AS is_terminal
    FROM jsonb_array_elements(p_stages) AS elem
  LOOP
    IF v_stage.stage_key IS NULL OR v_stage.stage_label IS NULL THEN
      CONTINUE; -- Skip invalid entries
    END IF;

    INSERT INTO public.employer_pipeline_stages (
      company_id, stage_key, stage_label, stage_color, stage_bg,
      sort_order, is_terminal, is_active
    )
    VALUES (
      p_company_id, v_stage.stage_key, v_stage.stage_label,
      v_stage.stage_color, v_stage.stage_bg,
      v_stage.sort_order, v_stage.is_terminal, true
    );

    v_count := v_count + 1;
  END LOOP;

  -- Log activity
  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role, category,
    entity_type, entity_id, old_values, new_values, metadata
  )
  SELECT
    'employer_pipeline_stages_save',
    'Saved employer pipeline stages',
    v_user_id,
    p.role::text,
    'employer',
    'company',
    p_company_id,
    v_old_stages,
    p_stages,
    jsonb_build_object('company_id', p_company_id, 'stage_count', v_count)
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'stage_count', v_count);
END;
$function$;


CREATE OR REPLACE FUNCTION "public"."save_mentor_profile"("p_mentoring_capacity_hours_per_month" integer, "p_expertise" "text"[], "p_mentoring_preferences" "jsonb", "p_mentoring_experience_years" integer, "p_mentoring_statement" "text", "p_max_mentees" integer, "p_mentoring_experience_description" "text") RETURNS "public"."mentors"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_user_id uuid := auth.uid();
  v_role text;
  v_existing public.mentors%rowtype;
begin
  if v_user_id is null then
    raise exception 'not_authenticated';
  end if;

  select lower(role::text) into v_role
  from public.profiles
  where id = v_user_id;

  if v_role is null then
    raise exception 'profile_missing';
  end if;

  if v_role = 'student' then
    raise exception 'students_cannot_be_mentors';
  end if;

  select * into v_existing from public.mentors where user_id = v_user_id;

  if v_existing.user_id is null then
    insert into public.mentors (
      user_id,
      mentoring_capacity_hours_per_month,
      expertise,
      mentoring_preferences,
      mentoring_experience_years,
      mentoring_statement,
      max_mentees,
      mentoring_experience_description,
      status
    )
    values (
      v_user_id,
      p_mentoring_capacity_hours_per_month,
      p_expertise,
      p_mentoring_preferences,
      p_mentoring_experience_years,
      p_mentoring_statement,
      p_max_mentees,
      p_mentoring_experience_description,
      'pending'
    )
    returning * into v_existing;
  else
    update public.mentors
       set mentoring_capacity_hours_per_month = coalesce(p_mentoring_capacity_hours_per_month, mentoring_capacity_hours_per_month),
           expertise = coalesce(p_expertise, expertise),
           mentoring_preferences = coalesce(p_mentoring_preferences, mentoring_preferences),
           mentoring_experience_years = coalesce(p_mentoring_experience_years, mentoring_experience_years),
           mentoring_statement = coalesce(p_mentoring_statement, mentoring_statement),
           max_mentees = coalesce(p_max_mentees, max_mentees),
           mentoring_experience_description = coalesce(p_mentoring_experience_description, mentoring_experience_description),
           status = case when status = 'rejected' then 'pending' else status end,
           updated_at = now()
     where user_id = v_user_id
     returning * into v_existing;
  end if;

  return v_existing;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."schedule_interview"("p_application_id" "uuid", "p_scheduled_at" timestamp with time zone, "p_round" integer DEFAULT 1, "p_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_now timestamp with time zone := now();
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_scheduled_at IS NULL THEN
        RAISE EXCEPTION 'Application ID and scheduled time are required';
    END IF;

    IF p_scheduled_at <= v_now THEN
        RAISE EXCEPTION 'Interview must be scheduled in the future';
    END IF;

    IF p_round IS NULL OR p_round < 1 THEN
        RAISE EXCEPTION 'Interview round must be at least 1';
    END IF;

    SELECT ja.placement_status INTO v_old_status
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('shortlisted', 'interview_completed') THEN
        RAISE EXCEPTION 'Interview can only be scheduled for shortlisted or interview_completed applications';
    END IF;

    UPDATE public.job_applications
    SET
        placement_status = 'interview_scheduled',
        interview_scheduled_at = p_scheduled_at,
        interview_round = p_round,
        interview_notes = p_notes,
        updated_at = v_now
    WHERE id = p_application_id;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        old_values,
        new_values,
        metadata
    )
    SELECT
        'placement_interview_schedule',
        'Scheduled interview',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object(
            'placement_status', 'interview_scheduled',
            'interview_scheduled_at', p_scheduled_at,
            'interview_round', p_round,
            'interview_notes', p_notes
        ),
        jsonb_build_object('application_id', p_application_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();
END $$;


CREATE OR REPLACE FUNCTION "public"."schedule_mentorship_video_session"("p_mentorship_request_id" "uuid", "p_scheduled_start_time" timestamp with time zone, "p_scheduled_end_time" timestamp with time zone, "p_timezone" "text" DEFAULT 'Asia/Kolkata'::"text", "p_meeting_url" "text" DEFAULT NULL::"text", "p_session_notes" "text" DEFAULT NULL::"text", "p_duration_minutes" integer DEFAULT 30) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_current_user_id uuid := auth.uid();
  v_mentorship_request record;
  v_mentor_email text;
  v_mentee_email text;
  v_result jsonb;
begin
  -- Validate inputs
  if p_mentorship_request_id is null then
    raise exception 'mentorship_request_id is required';
  end if;

  if p_scheduled_start_time is null then
    raise exception 'scheduled_start_time is required';
  end if;

  if p_scheduled_end_time is null then
    raise exception 'scheduled_end_time is required';
  end if;

  if p_scheduled_end_time <= p_scheduled_start_time then
    raise exception 'scheduled_end_time must be after scheduled_start_time';
  end if;

  -- Get mentorship request details
  select mr.*, 
         m.email as mentor_email,
         me.email as mentee_email
  into v_mentorship_request
  from public.mentorship_requests mr
  join public.profiles m on mr.mentor_id = m.id
  join public.profiles me on mr.mentee_id = me.id
  where mr.id = p_mentorship_request_id;

  if not found then
    raise exception 'mentorship_request_not_found';
  end if;

  -- Check if user is authorized (must be mentor or mentee or admin)
  if not (
    v_current_user_id = v_mentorship_request.mentor_id or
    v_current_user_id = v_mentorship_request.mentee_id or
    is_site_admin()
  ) then
    raise exception 'not_authorized' using errcode = '42501';
  end if;

  -- Check if mentorship request is approved
  if v_mentorship_request.status != 'approved' then
    raise exception 'mentorship_request_must_be_approved';
  end if;

  -- Update mentorship request with scheduling details
  update public.mentorship_requests
  set 
    scheduled_start_time = p_scheduled_start_time,
    scheduled_end_time = p_scheduled_end_time,
    is_video_session_scheduled = true,
    meeting_url = coalesce(p_meeting_url, meeting_url),
    session_notes = coalesce(p_session_notes, session_notes),
    duration_minutes = coalesce(p_duration_minutes, duration_minutes, 30),
    updated_at = now()
  where id = p_mentorship_request_id;

  -- Return success
  select jsonb_build_object(
    'success', true,
    'mentorship_request_id', p_mentorship_request_id,
    'mentor_email', v_mentorship_request.mentor_email,
    'mentee_email', v_mentorship_request.mentee_email,
    'scheduled_start_time', p_scheduled_start_time,
    'scheduled_end_time', p_scheduled_end_time,
    'timezone', p_timezone,
    'meeting_url', coalesce(p_meeting_url, v_mentorship_request.meeting_url),
    'message', 'Video session scheduled successfully'
  ) into v_result;

  return v_result;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."search_jobs_with_education"() RETURNS "jsonb"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select public.search_jobs_with_education('{}'::jsonb);
$$;


CREATE OR REPLACE FUNCTION "public"."search_jobs_with_education"("p_filters" "jsonb" DEFAULT '{}'::"jsonb") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := auth.uid();
  v_match_my_education boolean := COALESCE((p_filters->>'match_my_education')::boolean, false);
  v_tokens text[] := '{}';
  v_result jsonb;
BEGIN
  IF v_match_my_education AND v_profile_id IS NOT NULL THEN
    -- Primary tokens from profile_degrees (degree_code + program_name)
    SELECT ARRAY(
             SELECT DISTINCT lower(trim(concat_ws(' ', pd.degree_code, pd.program_name)))
             FROM public.profile_degrees pd
             WHERE pd.profile_id = v_profile_id
               AND nullif(trim(concat_ws(' ', pd.degree_code, pd.program_name)), '') IS NOT NULL
           )
      INTO v_tokens;

    -- Fallback tokens from profiles visible degree fields
    IF v_tokens IS NULL OR array_length(v_tokens, 1) IS NULL THEN
      SELECT ARRAY_REMOVE(ARRAY[
               lower(nullif(trim(p.degree), '')),
               lower(nullif(trim(p.degree_program), '')),
               lower(nullif(trim(p.major), '')),
               lower(nullif(trim(p.major_specialization), '')),
               lower(nullif(trim(p.department), '')),
               lower(nullif(trim(p.degree_code), ''))
             ], NULL)
        INTO v_tokens
        FROM public.profiles p
        WHERE p.id = v_profile_id;
    END IF;
  END IF;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', j.id,
      'title', j.title,
      'company_name', j.company_name,
      'location', j.location,
      'job_type', j.job_type,
      'description', j.description,
      'salary_range', j.salary_range,
      'requirements', j.requirements,
      'education_requirements', j.education_requirements,
      'contact_name', CASE WHEN j.approval_status = 'approved' THEN j.contact_name END,
      'contact_email', CASE WHEN j.approval_status = 'approved' THEN j.contact_email END,
      'contact_phone', CASE WHEN j.approval_status = 'approved' THEN j.contact_phone END,
      'application_url', j.application_url,
      'created_at', j.created_at,
      'is_approved', j.is_approved,
      'approval_status', j.approval_status
    ) ORDER BY j.created_at DESC
  ), '[]'::jsonb)
  INTO v_result
  FROM public.jobs j
  WHERE j.approval_status = 'approved'
    AND COALESCE(j.is_active, true) = true
    AND (
      NOT v_match_my_education
      OR (array_length(v_tokens, 1) IS NOT NULL AND EXISTS (
          SELECT 1
          FROM unnest(v_tokens) t
          WHERE lower(COALESCE(j.requirements, '')) LIKE '%' || t || '%'
      ))
    );

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."search_jobs_with_education"("p_match_education" boolean DEFAULT false, "p_limit" integer DEFAULT 20, "p_offset" integer DEFAULT 0) RETURNS SETOF "public"."jobs"
    LANGUAGE "sql" STABLE
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
WITH user_terms AS (
  SELECT DISTINCT lower(trim(term)) AS term
  FROM public.profile_degrees pd
  CROSS JOIN LATERAL (VALUES (pd.degree_code), (pd.program_name)) v(term)
  WHERE pd.profile_id = auth.uid()
    AND term IS NOT NULL
    AND trim(term) <> ''
),
filtered_jobs AS (
  SELECT j.*
  FROM public.jobs j
  WHERE j.is_active = true
    AND j.is_approved = true
    AND (
      p_match_education IS FALSE
      OR EXISTS (
        SELECT 1
        FROM user_terms ut
        WHERE j.requirements IS NOT NULL
          AND lower(j.requirements) LIKE ('%' || ut.term || '%')
      )
    )
)
SELECT * FROM filtered_jobs
ORDER BY created_at DESC
LIMIT p_limit OFFSET p_offset;
$$;


CREATE OR REPLACE FUNCTION "public"."search_jobs_with_education"("p_search_query" "text" DEFAULT NULL::"text", "p_sort_by" "text" DEFAULT 'created_at'::"text", "p_sort_order" "text" DEFAULT 'desc'::"text", "p_limit" integer DEFAULT 12, "p_offset" integer DEFAULT 0, "p_job_type" "text" DEFAULT NULL::"text", "p_experience_level" "text" DEFAULT NULL::"text", "p_salary_min" bigint DEFAULT NULL::bigint, "p_salary_max" bigint DEFAULT NULL::bigint, "p_posted_since_days" integer DEFAULT NULL::integer, "p_match_my_education" boolean DEFAULT true) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := auth.uid();
  v_limit int := greatest(1, least(coalesce(p_limit, 12), 100));
  v_offset int := greatest(0, coalesce(p_offset, 0));
  v_sort_col text := lower(coalesce(nullif(p_sort_by, ''), 'created_at'));
  v_sort_dir text := case when lower(coalesce(p_sort_order, 'desc')) = 'asc' then 'asc' else 'desc' end;
  v_keywords text[];
  v_result jsonb;
BEGIN
  -- Collect degree keywords from primary + additional degrees
  SELECT array_agg(token) INTO v_keywords
  FROM (
    SELECT DISTINCT token
    FROM (
      SELECT regexp_split_to_table(
               regexp_replace(lower(coalesce(value, '')), '[^a-z0-9 ]', ' ', 'g'),
               '\s+') AS token
      FROM (
        SELECT degree_code AS value FROM public.profiles WHERE id = v_profile_id
        UNION ALL
        SELECT degree_code FROM public.profile_degrees WHERE profile_id = v_profile_id
        UNION ALL
        SELECT institution_name FROM public.profile_degrees WHERE profile_id = v_profile_id
      ) raw
    ) tokens
    WHERE token IS NOT NULL
      AND token <> ''
      AND length(token) >= 3
    LIMIT 64
  ) kw;

  IF v_keywords IS NULL OR array_length(v_keywords, 1) = 0 THEN
    RETURN jsonb_build_object('items', '[]'::jsonb, 'total_count', 0);
  END IF;

  WITH keyword_tokens AS (
    SELECT unnest(v_keywords) AS token
  ),
  base AS (
    SELECT j.*, array_agg(DISTINCT kw.token) AS matched_tokens
    FROM public.jobs j
    JOIN keyword_tokens kw
      ON (
        (j.description ILIKE '%' || kw.token || '%') OR
        (j.requirements ILIKE '%' || kw.token || '%')
      )
    WHERE j.approval_status = 'approved'
      AND j.is_active = true
      AND coalesce(lower(j.status), 'active') = 'active'
      AND (p_job_type IS NULL OR j.job_type = p_job_type)
      AND (p_experience_level IS NULL OR j.experience_level = p_experience_level)
      AND (p_salary_min IS NULL OR j.salary_max >= p_salary_min)
      AND (p_salary_max IS NULL OR j.salary_min <= p_salary_max)
      AND (
        p_posted_since_days IS NULL OR
        j.created_at >= (now() - (p_posted_since_days || ' days')::interval)
      )
      AND (
        p_search_query IS NULL OR trim(p_search_query) = '' OR
        j.title ILIKE '%' || p_search_query || '%' OR
        j.location ILIKE '%' || p_search_query || '%' OR
        j.company_name ILIKE '%' || p_search_query || '%' OR
        j.description ILIKE '%' || p_search_query || '%' OR
        j.requirements ILIKE '%' || p_search_query || '%'
      )
    GROUP BY j.id
  ),
  ordered AS (
    SELECT b.*, COUNT(*) OVER () AS total_count
    FROM base b
    ORDER BY
      CASE WHEN v_sort_col = 'title' AND v_sort_dir = 'asc' THEN b.title END ASC NULLS LAST,
      CASE WHEN v_sort_col = 'title' AND v_sort_dir = 'desc' THEN b.title END DESC NULLS LAST,
      CASE WHEN v_sort_col = 'deadline' AND v_sort_dir = 'asc' THEN b.application_deadline END ASC NULLS LAST,
      CASE WHEN v_sort_col = 'deadline' AND v_sort_dir = 'desc' THEN b.application_deadline END DESC NULLS LAST,
      CASE WHEN v_sort_col = 'created_at' AND v_sort_dir = 'asc' THEN b.created_at END ASC NULLS LAST,
      CASE WHEN v_sort_dir = 'desc' THEN b.created_at END DESC NULLS LAST
    OFFSET v_offset
    LIMIT v_limit
  )
  SELECT jsonb_build_object(
           'items', COALESCE(jsonb_agg(jsonb_build_object(
             'id', o.id,
             'title', o.title,
             'company_name', o.company_name,
             'location', o.location,
             'job_type', o.job_type,
             'experience_level', o.experience_level,
             'description', o.description,
             'requirements', o.requirements,
             'salary_min', o.salary_min,
             'salary_max', o.salary_max,
             'salary_range', o.salary_range,
             'application_url', o.application_url,
             'application_deadline', o.application_deadline,
             'created_at', o.created_at,
             'logo_url', o.logo_url,
             'source_type', o.source_type,
             'status', o.status,
             'is_active', o.is_active,
             'is_approved', o.is_approved,
             'matched_on', to_jsonb(o.matched_tokens),
             'contact_name', CASE WHEN o.approval_status = 'approved' THEN o.contact_name END,
             'contact_email', CASE WHEN o.approval_status = 'approved' THEN o.contact_email END,
             'contact_phone', CASE WHEN o.approval_status = 'approved' THEN o.contact_phone END
           )), '[]'::jsonb),
           'total_count', COALESCE(MAX(o.total_count), 0)
         )
  INTO v_result
  FROM ordered o;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;


CREATE OR REPLACE FUNCTION "public"."search_support_articles"("p_query" "text", "p_module" "text" DEFAULT NULL::"text", "p_limit" integer DEFAULT 10) RETURNS TABLE("id" "uuid", "slug" "text", "title" "text", "module" "text", "snippet" "text", "rank" real)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_limit > 50 THEN p_limit := 50; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;

  -- Get user's role for allowed_roles filtering
  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN QUERY
    SELECT
      a.id,
      a.slug,
      a.title,
      a.module,
      left(a.content, 200) AS snippet,
      coalesce(ts_rank(a.search_vector, plainto_tsquery('english', p_query)), 0)::real AS rank
    FROM public.support_articles a
    WHERE a.is_published = true
      AND (p_module IS NULL OR a.module = p_module)
      AND (a.allowed_roles = '{}' OR v_role = ANY(a.allowed_roles))
      AND (
        a.search_vector @@ plainto_tsquery('english', p_query)
        OR a.title ILIKE '%' || p_query || '%'
        OR a.content ILIKE '%' || p_query || '%'
      )
    ORDER BY rank DESC, a.sort_order ASC, a.created_at DESC
    LIMIT p_limit;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."send_dm_message"("p_thread_id" "uuid", "p_content" "text") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v dm_messages;
BEGIN
  v := public.send_dm_message(p_thread_id, p_content, NULL::text, '{}'::jsonb);
  RETURN v.id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."send_dm_message"("p_thread_id" "uuid", "p_body" "text", "p_client_id" "text" DEFAULT NULL::"text", "p_meta" "jsonb" DEFAULT '{}'::"jsonb") RETURNS "public"."dm_messages"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v         public.dm_messages;
  v_user_a  uuid;
  v_user_b  uuid;
  v_other   uuid;
  v_role    text;
BEGIN
  -- Require authentication
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Load role (may still be useful for future policy tweaks)
  SELECT role INTO v_role
  FROM public.profiles
  WHERE id = auth.uid();

  -- Block non-fully-approved users for messaging
  IF NOT public.fc_is_fully_approved(auth.uid()) THEN
    RAISE EXCEPTION 'User not approved for messaging';
  END IF;

  -- Validate thread exists and participants
  SELECT t.user_a, t.user_b
  INTO v_user_a, v_user_b
  FROM public.dm_threads t
  WHERE t.id = p_thread_id;

  IF v_user_a IS NULL THEN
    RAISE EXCEPTION 'Thread not found';
  END IF;

  -- The sender must be a participant
  IF auth.uid() NOT IN (v_user_a, v_user_b) THEN
    RAISE EXCEPTION 'Not a participant';
  END IF;

  -- Determine the other participant
  v_other := CASE
    WHEN auth.uid() = v_user_a THEN v_user_b
    ELSE v_user_a
  END;

  -- HARD backend rule:
  -- No active connection → No messaging (covers all roles, including employers)
  IF NOT public.are_connected(auth.uid(), v_other) THEN
    RAISE EXCEPTION 'Not connected';
  END IF;

  -- Insert or update idempotent message
  INSERT INTO public.dm_messages (thread_id, sender_id, body, client_id, metadata)
  VALUES (p_thread_id, auth.uid(), p_body, p_client_id, p_meta)
  ON CONFLICT (thread_id, sender_id, client_id)
  DO UPDATE SET body = EXCLUDED.body, metadata = EXCLUDED.metadata
  RETURNING * INTO v;

  RETURN v;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."send_drive_bulk_message"("p_drive_id" "uuid", "p_subject" "text", "p_message" "text", "p_recipient_filter" "text" DEFAULT 'all'::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid(); v_is_admin BOOLEAN; v_count INTEGER := 0; v_recipient RECORD; v_drive_title TEXT;
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF;
  v_is_admin := public.fc_is_placement_admin(v_user_id);
  IF NOT v_is_admin THEN RETURN jsonb_build_object('success', false, 'error', 'Admin access required'); END IF;
  IF p_drive_id IS NULL OR p_subject IS NULL OR p_message IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Drive ID, subject, and message are required'); END IF;
  IF length(btrim(p_subject)) = 0 OR length(btrim(p_message)) = 0 THEN RETURN jsonb_build_object('success', false, 'error', 'Subject and message cannot be empty'); END IF;
  SELECT title INTO v_drive_title FROM public.placement_drives WHERE id = p_drive_id;
  IF v_drive_title IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Drive not found'); END IF;
  FOR v_recipient IN
    SELECT DISTINCT ja.applicant_id FROM public.job_applications ja
    WHERE ja.placement_drive_id = p_drive_id AND ja.applicant_id IS NOT NULL
      AND (p_recipient_filter = 'all' OR
        (p_recipient_filter = 'shortlisted' AND ja.placement_status = 'shortlisted') OR
        (p_recipient_filter = 'interviewed' AND ja.placement_status IN ('interview_scheduled', 'interview_completed')) OR
        (p_recipient_filter = 'offered' AND ja.placement_status = 'offered') OR
        (p_recipient_filter = 'hired' AND ja.placement_status = 'hired') OR
        (p_recipient_filter = 'rejected' AND ja.placement_status = 'rejected'))
  LOOP
    INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, is_read, created_at)
    VALUES (v_recipient.applicant_id, 'placement_bulk_message', p_subject, p_message, '/placement/status',
      jsonb_build_object('drive_id', p_drive_id, 'drive_title', v_drive_title, 'sent_by', v_user_id, 'filter', p_recipient_filter), false, now());
    v_count := v_count + 1;
  END LOOP;
  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, new_values, metadata)
  SELECT 'placement_bulk_message', 'Sent bulk message to drive applicants', v_user_id, p.role::text, 'placement', 'placement_drive', p_drive_id,
    jsonb_build_object('subject', p_subject, 'recipient_count', v_count, 'filter', p_recipient_filter), jsonb_build_object('drive_id', p_drive_id)
  FROM public.profiles p WHERE p.id = v_user_id;
  RETURN jsonb_build_object('success', true, 'message', 'Bulk message sent', 'recipient_count', v_count);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."send_offer_letter"("p_application_id" "uuid", "p_file_path" "text", "p_file_name" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$ DECLARE v_user_id UUID := auth.uid(); v_job_owner UUID; BEGIN IF NOT public.require_plan_tier(v_user_id, ARRAY['plus', 'enterprise']) THEN RETURN jsonb_build_object('success', false, 'error', 'Upgrade to Plus plan required to send offer letters'); END IF; SELECT COALESCE(j.posted_by, j.created_by) INTO v_job_owner FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE ja.id = p_application_id; IF v_job_owner IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Application not found'); END IF; IF v_job_owner <> v_user_id AND NOT public.app_is_admin_of(v_user_id) THEN RETURN jsonb_build_object('success', false, 'error', 'Not authorized'); END IF; INSERT INTO public.offer_letters (application_id, file_path, file_name, notes, status, created_by) VALUES (p_application_id, p_file_path, p_file_name, p_notes, 'sent', v_user_id); RETURN jsonb_build_object('success', true, 'message', 'Offer letter sent'); END; $$;


CREATE OR REPLACE FUNCTION "public"."send_offer_letter"("p_application_id" "uuid", "p_file_path" "text", "p_file_name" "text", "p_notes" "text" DEFAULT NULL::"text", "p_expires_at" timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_applicant_id uuid;
  v_job_id uuid;
  v_offer_id uuid;
BEGIN
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF;
  SELECT ja.applicant_id, ja.job_id INTO v_applicant_id, v_job_id FROM public.job_applications ja WHERE ja.id = p_application_id;
  IF v_job_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Application not found'); END IF;
  IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN RETURN jsonb_build_object('success', false, 'error', 'Not authorized'); END IF;
  IF p_expires_at IS NOT NULL AND p_expires_at <= now() THEN RETURN jsonb_build_object('success', false, 'error', 'Expiration time must be in the future'); END IF;

  UPDATE public.job_applications
  SET offer_letter_url = p_file_path, status = 'offered', internal_notes = COALESCE(p_notes, internal_notes),
      last_status_changed_at = now(), status_changed_by = v_user_id, updated_at = now()
  WHERE id = p_application_id;

  INSERT INTO public.offer_letters (application_id, job_id, employer_id, applicant_id, file_path, file_name, notes, status, sent_at, expires_at)
  VALUES (p_application_id, v_job_id, v_user_id, v_applicant_id, p_file_path, p_file_name, p_notes, 'sent', now(), p_expires_at)
  RETURNING id INTO v_offer_id;

  INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, created_at)
  VALUES (v_applicant_id, 'offer_letter_received', 'Offer Letter Available!', 'An employer has sent you an offer letter.', '/my-applications',
          jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'file_name', p_file_name, 'offer_id', v_offer_id, 'expires_at', p_expires_at), now());

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, 'send_offer_letter', 'job_application', p_application_id::text,
          jsonb_build_object('job_id', v_job_id, 'applicant_id', v_applicant_id, 'file_name', p_file_name, 'offer_id', v_offer_id, 'expires_at', p_expires_at), now());

  RETURN jsonb_build_object('success', true, 'message', 'Offer letter sent successfully', 'application_id', p_application_id, 'offer_id', v_offer_id);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;


CREATE OR REPLACE FUNCTION public.set_admin_job_application_status(
  p_application_id uuid,
  p_status text,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
  v_valid_statuses text[] := ARRAY[
    'submitted','under_review','shortlisted','interviewing','offered','hired','rejected','withdrawn'
  ];
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_status IS NULL OR NOT (p_status = ANY (v_valid_statuses)) THEN
    RAISE EXCEPTION 'Invalid application status: %', p_status
      USING ERRCODE = '22023';
  END IF;

  UPDATE public.job_applications t
  SET
    status                 = p_status,
    internal_notes         = COALESCE(p_notes, t.internal_notes),
    last_status_changed_at = now(),
    status_changed_by      = auth.uid(),
    updated_at             = now()
  WHERE t.id = p_application_id
  RETURNING to_jsonb(t.*) INTO v_result;

  IF v_result IS NULL THEN
    RAISE EXCEPTION 'Application not found'
      USING ERRCODE = 'P0002';
  END IF;

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."set_application_status"("p_application_id" "uuid", "p_status" "text", "p_notes" "text" DEFAULT NULL::"text", "p_rejection_reason" "text" DEFAULT NULL::"text", "p_internal_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    SELECT ja.applicant_id, j.id, j.posted_by, ja.status
    INTO v_applicant_id, v_job_id, v_job_poster, v_old_status
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
        RAISE EXCEPTION 'Not authorized';
    END IF;

    UPDATE public.job_applications
    SET
        status = p_status,
        rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id;

    IF p_status NOT IN ('submitted', 'applied') THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at
        ) VALUES (
            v_applicant_id,
            'job_application_status_change',
            'Application Status Updated',
            format('Status: %s', p_status),
            '/my-applications',
            jsonb_build_object('application_id', p_application_id, 'new_status', p_status, 'has_rejection_reason', p_rejection_reason IS NOT NULL),
            NOW()
        );
    END IF;

    INSERT INTO public.activity_logs (
        profile_id, action, entity_type, entity_id, details, created_at
    ) VALUES (
        v_user_id,
        'update_application_status',
        'job_application',
        p_application_id::text,
        jsonb_build_object('old_status', v_old_status, 'new_status', p_status),
        NOW()
    );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."set_current_tenant"("p_tenant_id" "uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_has_access boolean := false;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN false;
  END IF;

  IF is_platform_admin(v_user_id) THEN
    v_has_access := true;
  ELSE
    SELECT EXISTS (
      SELECT 1 FROM tenant_memberships tm
      WHERE tm.user_id = v_user_id
        AND tm.tenant_id = p_tenant_id
        AND tm.is_active = true
    ) INTO v_has_access;
  END IF;

  IF NOT v_has_access THEN
    RETURN false;
  END IF;

  PERFORM set_config('app.current_tenant_id', p_tenant_id::text, true);
  RETURN true;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."set_primary_resume"("p_user_id" "uuid", "p_resume_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
BEGIN
  -- Verify ownership
  IF NOT EXISTS (
    SELECT 1 FROM user_resumes
    WHERE id = p_resume_id AND user_id = p_user_id
  ) THEN
    RAISE EXCEPTION 'Resume not found or not owned by user';
  END IF;

  -- Lock all user's resumes to prevent concurrent updates
  PERFORM 1 FROM user_resumes 
  WHERE user_id = p_user_id 
  FOR UPDATE;

  -- Set all to false, then set selected to true in same transaction
  UPDATE user_resumes 
  SET is_primary = false 
  WHERE user_id = p_user_id;

  UPDATE user_resumes 
  SET is_primary = true 
  WHERE id = p_resume_id AND user_id = p_user_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."set_tenant_second_locale"("p_locale" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
  v_has_entitlement boolean;
BEGIN
  -- Get caller's tenant
  SELECT tenant_id INTO v_tenant_id FROM profiles WHERE id = auth.uid();
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No tenant found for current user';
  END IF;

  -- Only admin or super_admin can set this
  IF NOT is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Only admins can set the institution language';
  END IF;

  -- 'en' or NULL means "English only" — always allowed
  IF p_locale IS NULL OR p_locale = 'en' THEN
    UPDATE tenants
    SET settings = settings - 'second_locale'
    WHERE id = v_tenant_id;
    RETURN;
  END IF;

  -- Verify entitlement for the requested locale
  SELECT EXISTS (
    SELECT 1
    FROM tenant_entitlements te
    JOIN package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.status = 'active'
      AND te.is_addon = true
      AND pf.feature_key = CONCAT('lang_', p_locale)
      AND pf.is_included = true
  ) INTO v_has_entitlement;

  IF NOT v_has_entitlement THEN
    RAISE EXCEPTION 'Your institution does not have an active subscription for the % language. Please purchase the language add-on first.', p_locale;
  END IF;

  -- Set the second locale
  UPDATE tenants
  SET settings = jsonb_set(settings, '{second_locale}', to_jsonb(p_locale)),
      updated_at = now()
  WHERE id = v_tenant_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."set_user_preferred_locale"("p_locale" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
  v_available_locales text[];
BEGIN
  -- Get caller's tenant
  SELECT tenant_id INTO v_tenant_id FROM profiles WHERE id = auth.uid();
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No tenant found for current user';
  END IF;

  -- Get available locales for this tenant
  v_available_locales := get_tenant_available_locales(v_tenant_id);

  -- Validate the requested locale is available
  IF p_locale IS NULL OR p_locale = 'en' THEN
    -- English is always allowed — set to NULL (default)
    UPDATE profiles SET preferred_locale = NULL WHERE id = auth.uid();
    RETURN;
  END IF;

  IF NOT p_locale = ANY(v_available_locales) THEN
    RAISE EXCEPTION 'Language % is not available for your institution. Available languages: %', p_locale, array_to_string(v_available_locales, ', ');
  END IF;

  -- Set the user's preferred locale
  UPDATE profiles SET preferred_locale = p_locale WHERE id = auth.uid();
END;
$$;


CREATE OR REPLACE FUNCTION "public"."submit_alumni_giving_contribution"("p_giving_item_id" "uuid", "p_amount" numeric, "p_proof_reference" "text", "p_is_anonymous" boolean DEFAULT false, "p_contributor_note" "text" DEFAULT NULL::"text", "p_proof_upload_url" "text" DEFAULT NULL::"text") RETURNS "public"."alumni_giving_contributions"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_existing public.alumni_giving_contributions%ROWTYPE;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.feature_flags WHERE key = 'alumni_giving_enabled' AND enabled = true) THEN
    RAISE EXCEPTION 'Alumni Giving is not enabled';
  END IF;
  IF NOT public.can_user_contribute_to_item(auth.uid(), p_giving_item_id) THEN
    RAISE EXCEPTION 'You are not eligible to contribute to this item. Only approved alumni can contribute unless the item explicitly allows other roles.';
  END IF;
  SELECT * INTO v_item FROM public.alumni_giving_items WHERE id = p_giving_item_id;
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Amount must be greater than 0';
  END IF;
  IF v_item.payment_mode = 'mock' AND NOT public.is_mock_payment_allowed() THEN
    RAISE EXCEPTION 'Mock contributions are not allowed in production';
  END IF;
  IF p_is_anonymous = true AND v_item.allow_anonymous = false THEN
    RAISE EXCEPTION 'This item does not allow anonymous contributions';
  END IF;
  SELECT * INTO v_existing FROM public.alumni_giving_contributions
  WHERE giving_item_id = p_giving_item_id AND contributor_id = auth.uid()
    AND status IN ('pending', 'payment_submitted', 'admin_verified', 'confirmed');
  IF FOUND THEN
    UPDATE public.alumni_giving_contributions
    SET amount = p_amount, proof_reference = p_proof_reference,
      contributor_note = COALESCE(p_contributor_note, contributor_note),
      proof_upload_url = COALESCE(p_proof_upload_url, proof_upload_url),
      status = 'payment_submitted', is_anonymous = p_is_anonymous, submitted_at = now(), updated_at = now()
    WHERE id = v_existing.id RETURNING * INTO v_contribution;
  ELSE
    INSERT INTO public.alumni_giving_contributions (
      giving_item_id, contributor_id, amount, currency, status,
      is_anonymous, contributor_note, proof_reference, proof_upload_url, submitted_at
    ) VALUES (p_giving_item_id, auth.uid(), p_amount, v_item.currency, 'payment_submitted',
      p_is_anonymous, p_contributor_note, p_proof_reference, p_proof_upload_url, now())
    RETURNING * INTO v_contribution;
  END IF;
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role, action_code, action_label, new_values, source
  ) VALUES (p_giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_submitted', 'Contribution submitted',
    jsonb_build_object('amount', p_amount, 'currency', v_item.currency, 'status', 'payment_submitted'), 'rpc');
  RETURN v_contribution;
END;
$$;


CREATE OR REPLACE FUNCTION public.submit_data_subject_request(
  p_request_type TEXT,
  p_details TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_request_id UUID;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  INSERT INTO public.data_subject_requests (
    user_id, request_type, details, status
  ) VALUES (
    v_user_id, p_request_type, p_details, 'pending'
  ) RETURNING id INTO v_request_id;

  RETURN jsonb_build_object('success', true, 'request_id', v_request_id);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."submit_event_feedback"("p_event_id" "uuid", "p_overall_rating" smallint, "p_content_rating" smallint DEFAULT NULL::smallint, "p_speakers_rating" smallint DEFAULT NULL::smallint, "p_logistics_rating" smallint DEFAULT NULL::smallint, "p_venue_rating" smallint DEFAULT NULL::smallint, "p_communication_rating" smallint DEFAULT NULL::smallint, "p_worked_well" "text" DEFAULT NULL::"text", "p_could_improve" "text" DEFAULT NULL::"text", "p_interest_level" "text" DEFAULT NULL::"text", "p_future_suggestions" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_interest feedback_interest_level;
  v_interest_text text;
  v_result_id uuid;
  v_rsvp text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Auth required' USING ERRCODE = '28000';
  END IF;

  -- Already submitted? Disallow edits entirely
  IF EXISTS (
    SELECT 1 FROM public.event_feedback ef
    WHERE ef.event_id = p_event_id AND ef.user_id = v_user_id
  ) THEN
    RAISE EXCEPTION 'Feedback already submitted and cannot be edited' USING ERRCODE = '23505';
  END IF;

  -- Check user has RSVP/attendance
  IF NOT EXISTS (
    SELECT 1 FROM public.event_rsvps WHERE event_id = p_event_id AND user_id = v_user_id
  ) AND NOT EXISTS (
    SELECT 1 FROM public.event_attendees WHERE event_id = p_event_id AND user_id = v_user_id
  ) THEN
    RAISE EXCEPTION 'Only attendees can submit feedback' USING ERRCODE = '42501';
  END IF;

  -- Check event started
  IF NOT EXISTS (
    SELECT 1 FROM public.events e
    WHERE e.id = p_event_id AND (e.start_date < now() OR e.start_at < now())
  ) THEN
    RAISE EXCEPTION 'Feedback can only be submitted after the event starts' USING ERRCODE = 'check_violation';
  END IF;

  -- Validate rating
  IF p_overall_rating IS NULL OR p_overall_rating < 1 OR p_overall_rating > 5 THEN
    RAISE EXCEPTION 'Overall rating must be between 1 and 5' USING ERRCODE = 'check_violation';
  END IF;

  -- Normalize interest level aliases
  IF p_interest_level IS NOT NULL THEN
    v_interest_text := lower(replace(trim(p_interest_level), ' ', '_'));
    IF v_interest_text IN ('maybe', 'interested') THEN
      v_interest_text := 'somewhat_interested';
    END IF;
    IF v_interest_text NOT IN ('very_interested', 'somewhat_interested', 'not_interested') THEN
      RAISE EXCEPTION 'Invalid interest level' USING ERRCODE = '23514';
    END IF;
    v_interest := v_interest_text::feedback_interest_level;
  ELSE
    v_interest := NULL;
  END IF;

  -- Snapshot RSVP status at submit time (for admin reports)
  SELECT a.attendance_status
  INTO v_rsvp
  FROM public.event_attendees a
  WHERE a.event_id = p_event_id AND a.user_id = v_user_id
  LIMIT 1;
  IF v_rsvp IS NULL THEN
    SELECT r.attendance_status
    INTO v_rsvp
    FROM public.event_rsvps r
    WHERE r.event_id = p_event_id AND r.user_id = v_user_id
    LIMIT 1;
  END IF;

  -- Insert only (no updates allowed)
  INSERT INTO public.event_feedback (
    event_id, user_id,
    overall_rating, content_rating, speakers_rating, logistics_rating, venue_rating, communication_rating,
    worked_well, could_improve, interest_level, future_suggestions, rsvp_status
  ) VALUES (
    p_event_id, v_user_id,
    p_overall_rating, p_content_rating, p_speakers_rating, p_logistics_rating, p_venue_rating, p_communication_rating,
    p_worked_well, p_could_improve, v_interest, p_future_suggestions, v_rsvp
  )
  RETURNING id INTO v_result_id;

  RETURN jsonb_build_object('success', true, 'id', v_result_id);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."submit_event_payment"("p_event_id" "uuid", "p_proof_reference" "text", "p_proof_notes" "text" DEFAULT NULL::"text", "p_proof_upload_url" "text" DEFAULT NULL::"text") RETURNS "public"."event_payment_records"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_settings public.event_payment_settings;
  v_record public.event_payment_records;
  v_profile public.profiles%ROWTYPE;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.feature_flags WHERE key = 'event_payments_enabled' AND enabled = true) THEN
    RAISE EXCEPTION 'Event payments are not enabled';
  END IF;
  IF NOT public.check_payment_rate_limit(auth.uid(), 'submit_event_payment', 10, 60) THEN
    RAISE EXCEPTION 'Too many payment submission attempts. Please try again later.';
  END IF;
  IF public.is_user_blocked(auth.uid()) THEN RAISE EXCEPTION 'Your account is blocked and cannot submit payments'; END IF;
  SELECT * INTO v_profile FROM public.profiles WHERE id = auth.uid();
  IF NOT FOUND THEN RAISE EXCEPTION 'Profile not found'; END IF;
  IF v_profile.approval_status = 'rejected' THEN RAISE EXCEPTION 'Your profile has been rejected and cannot submit payments'; END IF;
  IF v_profile.approval_status = 'pending' THEN RAISE EXCEPTION 'Your profile is pending approval. Please wait for admin approval before making a payment.'; END IF;
  IF v_profile.role != 'alumni'::public.app_role_enum THEN RAISE EXCEPTION 'Event payments are restricted to approved alumni'; END IF;
  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND OR v_settings.payment_mode = 'none' THEN RAISE EXCEPTION 'Payments are not required for this event'; END IF;
  IF v_settings.payment_mode = 'mock' AND NOT public.is_mock_payment_allowed() THEN
    RAISE EXCEPTION 'Mock payments are not allowed in production';
  END IF;
  SELECT * INTO v_record FROM public.event_payment_records
  WHERE event_id = p_event_id AND user_id = auth.uid()
    AND status IN ('pending_payment','payment_submitted','admin_verified','confirmed');
  IF FOUND THEN
    UPDATE public.event_payment_records
    SET proof_reference = p_proof_reference, proof_notes = COALESCE(p_proof_notes, proof_notes),
      proof_upload_url = COALESCE(p_proof_upload_url, proof_upload_url), status = 'payment_submitted',
      submitted_at = now(), updated_at = now()
    WHERE id = v_record.id RETURNING * INTO v_record;
  ELSE
    INSERT INTO public.event_payment_records (
      event_id, user_id, amount, currency, status, proof_reference, proof_notes, proof_upload_url, submitted_at
    ) VALUES (p_event_id, auth.uid(), v_settings.amount, v_settings.currency, 'payment_submitted',
      p_proof_reference, p_proof_notes, p_proof_upload_url, now()) RETURNING * INTO v_record;
  END IF;
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label, entity_type, entity_id, source, metadata
  ) VALUES (auth.uid(), public.get_user_role(auth.uid()), 'create', 'event_payment_submitted', 'Event payment submitted',
    'rsvp', v_record.id, 'rpc', jsonb_build_object('event_id', p_event_id, 'amount', v_settings.amount, 'currency', v_settings.currency, 'payment_mode', v_settings.payment_mode));
  RETURN v_record;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."submit_mentorship_feedback"("p_relationship_id" "uuid", "p_feedback" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_relationship record;
  v_other_feedback_exists boolean;
  v_all_goals_achieved boolean;
  v_auto_completed boolean := false;
  v_action text;
BEGIN
  SELECT mentor_id, mentee_id, mentor_feedback, mentee_feedback, goals, status
  INTO v_relationship
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF v_relationship IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
  END IF;

  v_is_mentor := (v_relationship.mentor_id = v_user_id);
  v_is_mentee := (v_relationship.mentee_id = v_user_id);

  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can submit feedback');
    END IF;
  END IF;

  IF v_is_mentor OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
    UPDATE public.mentorship_relationships SET mentor_feedback = p_feedback, updated_at = now() WHERE id = p_relationship_id;
    v_other_feedback_exists := (v_relationship.mentee_feedback IS NOT NULL);
    v_action := 'mentor_feedback_submitted';
  ELSE
    UPDATE public.mentorship_relationships SET mentee_feedback = p_feedback, updated_at = now() WHERE id = p_relationship_id;
    v_other_feedback_exists := (v_relationship.mentor_feedback IS NOT NULL);
    v_action := 'mentee_feedback_submitted';
  END IF;

  v_all_goals_achieved := NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(COALESCE(v_relationship.goals, '[]'::jsonb)) AS goal WHERE (goal->>'achieved')::boolean = false
  );

  IF v_other_feedback_exists AND v_all_goals_achieved AND v_relationship.status = 'active' THEN
    UPDATE public.mentorship_relationships SET status = 'completed', end_date = now(), completion_date = now(), updated_at = now() WHERE id = p_relationship_id;
    v_auto_completed := true;
    INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
    VALUES (v_user_id, 'mentorship_auto_completed', 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('reason', 'both_feedback_and_all_goals_achieved'), now());
  END IF;

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, v_action, 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('feedback_length', length(p_feedback)), now());

  RETURN jsonb_build_object('success', true, 'message', 'Feedback submitted successfully', 'auto_completed', v_auto_completed);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."toggle_goal_achieved"("p_relationship_id" "uuid", "p_goal_id" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_mentor BOOLEAN;
  v_is_mentee BOOLEAN;
  v_goals JSONB;
  v_new_goals JSONB;
  v_goal_index INTEGER;
  v_current_achieved BOOLEAN;
  v_progress INTEGER;
  v_total INTEGER;
  v_achieved INTEGER;
BEGIN
  SELECT 
    (mentor_id = v_user_id),
    (mentee_id = v_user_id)
  INTO v_is_mentor, v_is_mentee
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can update goals');
    END IF;
  END IF;

  SELECT goals INTO v_goals
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF v_goals IS NULL OR jsonb_array_length(v_goals) = 0 THEN
    RETURN jsonb_build_object('success', false, 'error', 'No goals found for this relationship');
  END IF;

  -- Find goal index by id
  SELECT (ordinality - 1) INTO v_goal_index
  FROM jsonb_array_elements(v_goals) WITH ORDINALITY AS elem
  WHERE elem->>'id' = p_goal_id
  LIMIT 1;

  IF v_goal_index IS NULL THEN
    BEGIN
      v_goal_index := p_goal_id::int;
    EXCEPTION WHEN OTHERS THEN
      RETURN jsonb_build_object('success', false, 'error', 'Goal not found');
    END;
  END IF;

  v_current_achieved := (v_goals->v_goal_index->>'achieved')::boolean;
  
  v_new_goals := jsonb_set(
    v_goals,
    ARRAY[v_goal_index::text, 'achieved'],
    to_jsonb(NOT v_current_achieved)
  );

  v_total := jsonb_array_length(v_new_goals);
  v_achieved := (
    SELECT COUNT(*)::int 
    FROM jsonb_array_elements(v_new_goals) AS goal 
    WHERE (goal->>'achieved')::boolean = true
  );
  v_progress := LEAST(100, (v_achieved * 100 / v_total));

  UPDATE public.mentorship_relationships
  SET goals = v_new_goals,
      progress_percentage = v_progress,
      updated_at = NOW()
  WHERE id = p_relationship_id;

  INSERT INTO public.activity_logs (user_id, action, details)
  VALUES (v_user_id, 'mentorship_goal_toggled', jsonb_build_object(
    'relationship_id', p_relationship_id,
    'goal_id', p_goal_id,
    'new_achieved', NOT v_current_achieved,
    'progress', v_progress
  ));

  RETURN jsonb_build_object(
    'success', true,
    'achieved', NOT v_current_achieved,
    'progress_percentage', v_progress,
    'total_goals', v_total,
    'achieved_goals', v_achieved
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."toggle_job_bookmark"("p_job_id" "uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_exists boolean;
BEGIN
  -- Safety: must be logged in
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.job_bookmarks
    WHERE user_id = auth.uid()
      AND job_id = p_job_id
  )
  INTO v_exists;

  IF v_exists THEN
    DELETE FROM public.job_bookmarks
    WHERE user_id = auth.uid()
      AND job_id = p_job_id;

    RETURN FALSE; -- now unbookmarked
  ELSE
    INSERT INTO public.job_bookmarks(user_id, job_id)
    VALUES (auth.uid(), p_job_id)
    ON CONFLICT (job_id, user_id) DO NOTHING;

    RETURN TRUE; -- now bookmarked
  END IF;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."toggle_job_visibility"("p_job_id" "uuid", "p_is_active" boolean) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_is_owner boolean;
  v_existing_job jobs%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;
  
  -- Get existing job
  SELECT * INTO v_existing_job FROM jobs WHERE id = p_job_id;
  IF v_existing_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;
  
  -- Check ownership or admin
  v_is_admin := fc_is_admin();
  v_is_owner := (v_existing_job.posted_by = v_user_id OR v_existing_job.created_by = v_user_id OR v_existing_job.user_id = v_user_id);
  
  IF NOT v_is_admin AND NOT v_is_owner THEN
    RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to modify this job');
  END IF;
  
  -- Cannot resume a rejected job
  IF p_is_active = true AND v_existing_job.is_rejected = true THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot resume a rejected job');
  END IF;
  
  UPDATE jobs SET
    is_active = p_is_active,
    updated_at = now()
  WHERE id = p_job_id;
  
  RETURN jsonb_build_object(
    'success', true,
    'is_active', p_is_active,
    'message', CASE WHEN p_is_active THEN 'Job resumed' ELSE 'Job paused' END
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."toggle_profile_bookmark"("p_profile_id" "uuid", "p_notes" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_existing record;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'not_authenticated');
  END IF;

  IF p_profile_id IS NULL OR v_user_id = p_profile_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_target');
  END IF;

  SELECT id INTO v_existing FROM public.profile_bookmarks
  WHERE user_id = v_user_id AND profile_id = p_profile_id LIMIT 1;

  IF FOUND THEN
    DELETE FROM public.profile_bookmarks WHERE id = v_existing.id;
    RETURN jsonb_build_object('success', true, 'action', 'removed', 'bookmarked', false);
  ELSE
    INSERT INTO public.profile_bookmarks (user_id, profile_id, notes)
    VALUES (v_user_id, p_profile_id, p_notes);
    RETURN jsonb_build_object('success', true, 'action', 'added', 'bookmarked', true);
  END IF;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_alumni_giving_item_status"("p_item_id" "uuid", "p_new_status" "text") RETURNS "public"."alumni_giving_items"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
  v_old_status public.alumni_giving_item_status;
  v_new_status public.alumni_giving_item_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_item FROM public.alumni_giving_items WHERE id = p_item_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Item not found';
  END IF;

  v_old_status := v_item.status;
  v_new_status := p_new_status::public.alumni_giving_item_status;

  CASE v_old_status
    WHEN 'draft' THEN
      IF v_new_status NOT IN ('active', 'admin_review', 'rejected', 'cancelled') THEN
        RAISE EXCEPTION 'Invalid transition from draft to %', v_new_status;
      END IF;
    WHEN 'admin_review' THEN
      IF v_new_status NOT IN ('active', 'rejected', 'cancelled') THEN
        RAISE EXCEPTION 'Invalid transition from admin_review to %', v_new_status;
      END IF;
    WHEN 'active' THEN
      IF v_new_status NOT IN ('paused', 'completed', 'cancelled') THEN
        RAISE EXCEPTION 'Invalid transition from active to %', v_new_status;
      END IF;
    WHEN 'paused' THEN
      IF v_new_status NOT IN ('active', 'cancelled') THEN
        RAISE EXCEPTION 'Invalid transition from paused to %', v_new_status;
      END IF;
    WHEN 'completed' THEN
      RAISE EXCEPTION 'Completed items cannot change status';
    WHEN 'rejected' THEN
      RAISE EXCEPTION 'Rejected items cannot change status';
    WHEN 'cancelled' THEN
      RAISE EXCEPTION 'Cancelled items cannot change status';
    ELSE
      RAISE EXCEPTION 'Unknown current status: %', v_old_status;
  END CASE;

  UPDATE public.alumni_giving_items
  SET status = v_new_status,
      reviewed_by = auth.uid(),
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_item_id
  RETURNING * INTO v_item;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label,
    old_values, new_values, source
  ) VALUES (
    v_item.id, auth.uid(), public.get_user_role(auth.uid()),
    'item_status_updated', 'Item status updated',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', v_new_status::text),
    'rpc'
  );

  RETURN v_item;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_application_pipeline_status"("p_application_id" "uuid", "p_new_status" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_allowed boolean := false;
    v_shortlisted_at timestamp with time zone := NULL;
    v_now timestamp with time zone := now();
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL THEN
        RAISE EXCEPTION 'Application ID is required';
    END IF;

    SELECT ja.placement_status INTO v_old_status
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    v_allowed := (
        (v_old_status = 'applied' AND p_new_status IN ('in_review', 'rejected', 'withdrawn')) OR
        (v_old_status = 'in_review' AND p_new_status IN ('shortlisted', 'rejected', 'withdrawn')) OR
        (v_old_status = 'shortlisted' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
        (v_old_status = 'interview_scheduled' AND p_new_status IN ('interview_completed', 'rejected', 'withdrawn')) OR
        (v_old_status = 'interview_completed' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
        (v_old_status = 'offered' AND p_new_status IN ('hired', 'rejected', 'withdrawn')) OR
        (v_old_status IN ('rejected', 'withdrawn') AND p_new_status IN ('rejected', 'withdrawn'))
    );

    IF NOT v_allowed THEN
        RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_new_status;
    END IF;

    IF p_new_status = 'rejected' AND (p_notes IS NULL OR length(btrim(p_notes)) = 0) THEN
        RAISE EXCEPTION 'Rejection reason is required';
    END IF;

    IF p_new_status = 'shortlisted' THEN
        v_shortlisted_at := v_now;
    END IF;

    UPDATE public.job_applications
    SET
        placement_status = p_new_status,
        placement_notes = CASE
            WHEN p_notes IS NOT NULL THEN p_notes
            ELSE placement_notes
        END,
        shortlisted_at = COALESCE(v_shortlisted_at, shortlisted_at),
        updated_at = v_now
    WHERE id = p_application_id;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        old_values,
        new_values,
        metadata
    )
    SELECT
        'placement_pipeline_status_update',
        'Updated application pipeline status',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object('placement_status', p_new_status, 'notes', p_notes),
        jsonb_build_object('application_id', p_application_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();
END $$;


CREATE OR REPLACE FUNCTION "public"."update_connection_status"("p_connection_id" "uuid", "p_new_status" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  v_conn record;
begin
  SELECT * INTO v_conn FROM public.connections WHERE id = p_connection_id FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Connection not found: %', p_connection_id
      USING ERRCODE = 'P0002';
  END IF;

  -- Authorization: only requester or recipient can update
  IF auth.uid() IS DISTINCT FROM v_conn.requester_id
     AND auth.uid() IS DISTINCT FROM v_conn.recipient_id
     AND NOT public.is_site_admin() THEN
    RAISE EXCEPTION 'Not authorized to update this connection'
      USING ERRCODE = '42501';
  END IF;

  -- The trigger will enforce valid transitions
  UPDATE public.connections
    SET status = p_new_status, updated_at = now()
    WHERE id = p_connection_id;
end;
$$;


CREATE OR REPLACE FUNCTION public.update_data_subject_request(
  p_request_id UUID,
  p_status TEXT,
  p_admin_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);
  IF v_role != 'super_admin' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Super Admin only');
  END IF;

  UPDATE public.data_subject_requests
  SET status = p_status,
      admin_notes = p_admin_notes,
      completed_at = CASE WHEN p_status IN ('completed','rejected') THEN NOW() ELSE completed_at END,
      updated_at = NOW()
  WHERE id = p_request_id;

  RETURN jsonb_build_object('success', true);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_event_safe"("p_event_id" "uuid", "p_event_data" "jsonb") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_event       record;
  v_old_title   text;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role FROM public.profiles WHERE id = v_caller_id;

  SELECT id, title, organizer_id INTO v_event FROM public.events WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_title := v_event.title;

  IF v_caller_role NOT IN ('admin', 'super_admin')
     AND v_event.organizer_id IS DISTINCT FROM v_caller_id
  THEN
    RAISE EXCEPTION 'Only admins or the event organizer can update this event' USING ERRCODE = '42501';
  END IF;

  UPDATE public.events
  SET
    title             = COALESCE(p_event_data->>'title', title),
    description       = COALESCE(p_event_data->>'description', description),
    long_description  = COALESCE(p_event_data->>'long_description', p_event_data->>'longDescription', long_description),
    category          = COALESCE(p_event_data->>'category', category),
    event_type        = COALESCE(p_event_data->>'event_type', p_event_data->>'type', event_type),
    start_date        = COALESCE((p_event_data->>'start_date')::timestamptz, start_date),
    end_date          = COALESCE((p_event_data->>'end_date')::timestamptz, end_date),
    registration_deadline = COALESCE(NULLIF((p_event_data->>'registration_deadline')::timestamptz, NULL), registration_deadline),
    venue             = COALESCE(p_event_data->>'venue', venue),
    address           = COALESCE(p_event_data->>'address', address),
    virtual_link      = COALESCE(p_event_data->>'virtual_link', p_event_data->>'virtualLink', virtual_link),
    max_attendees     = COALESCE(NULLIF((p_event_data->>'max_attendees')::int, NULL), max_attendees),
    price             = COALESCE(NULLIF((p_event_data->>'price')::numeric, NULL), price),
    has_cost          = COALESCE((p_event_data->>'has_cost')::boolean, has_cost),
    sponsor_info      = COALESCE(p_event_data->>'sponsor_info', p_event_data->>'sponsorInfo', sponsor_info),
    tags              = CASE WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags')) WHEN p_event_data->>'tags' IS NOT NULL THEN string_to_array(p_event_data->>'tags', ',') ELSE tags END,
    agenda            = CASE WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda' WHEN p_event_data->>'agenda' IS NOT NULL THEN p_event_data->'agenda' ELSE agenda END,
    requirements      = CASE WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements')) ELSE requirements END,
    amenities         = CASE WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities')) ELSE amenities END,
    organizer_name    = COALESCE(p_event_data->>'organizer_name', p_event_data->>'organizerName', organizer_name),
    organizer_email   = COALESCE(p_event_data->>'organizer_email', p_event_data->>'organizerEmail', organizer_email),
    organizer_phone   = COALESCE(p_event_data->>'organizer_phone', p_event_data->>'organizerPhone', organizer_phone),
    allow_volunteering = COALESCE((p_event_data->>'allow_volunteering')::boolean, allow_volunteering),
    allow_waitlist    = COALESCE((p_event_data->>'allow_waitlist')::boolean, allow_waitlist),
    updated_at        = now(),
    updated_by        = v_caller_id
  WHERE id = p_event_id;

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (
    v_caller_id, 'update_event', 'event', p_event_id,
    'Event updated via RPC',
    jsonb_build_object('old_title', v_old_title, 'updated_by_role', v_caller_role)
  );
END;
$$;


CREATE OR REPLACE FUNCTION public.update_institution_branding(
  p_tenant_id uuid DEFAULT NULL,
  p_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_sidebar_background text DEFAULT NULL,
  p_discipline text DEFAULT NULL
)
RETURNS public.tenants
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_is_admin boolean;
  v_tenant public.tenants%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := coalesce(p_tenant_id, public.current_tenant_id());
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No institution context found' USING ERRCODE = '23503';
  END IF;

  -- Verify caller is an admin of the target tenant
  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = v_tenant_id
      AND is_active = true
      AND role IN ('admin', 'super_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can update branding' USING ERRCODE = '42501';
  END IF;

  UPDATE public.tenants
  SET
    name = coalesce(p_name, name),
    domain = coalesce(p_domain, domain),
    primary_color = coalesce(p_primary_color, primary_color),
    logo_url = coalesce(p_logo_url, logo_url),
    settings = case
      when p_discipline is null then settings
      else settings || jsonb_build_object('discipline', p_discipline)
    end,
    updated_at = now()
  WHERE id = v_tenant_id
  RETURNING * INTO v_tenant;

  IF p_primary_color IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_logo_url IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_sidebar_background IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', p_sidebar_background))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  RETURN v_tenant;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_job_alert"("p_id" "uuid", "p_alert_name" "text" DEFAULT NULL::"text", "p_keywords" "text"[] DEFAULT NULL::"text"[], "p_location" "text" DEFAULT NULL::"text", "p_job_type" "text" DEFAULT NULL::"text", "p_experience_level" "text" DEFAULT NULL::"text", "p_min_salary" integer DEFAULT NULL::integer, "p_max_salary" integer DEFAULT NULL::integer, "p_frequency" "text" DEFAULT NULL::"text", "p_is_active" boolean DEFAULT NULL::boolean) RETURNS SETOF "public"."job_alerts"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public'
    AS $$
BEGIN
  RETURN QUERY
  UPDATE job_alerts SET
    alert_name = COALESCE(p_alert_name, alert_name),
    keywords = COALESCE(p_keywords, keywords),
    location = COALESCE(p_location, location),
    job_type = COALESCE(p_job_type, job_type),
    experience_level = COALESCE(p_experience_level, experience_level),
    min_salary = COALESCE(p_min_salary, min_salary),
    max_salary = COALESCE(p_max_salary, max_salary),
    frequency = COALESCE(p_frequency, frequency),
    is_active = COALESCE(p_is_active, is_active),
    updated_at = now()
  WHERE id = p_id AND user_id = auth.uid()
  RETURNING *;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_job_validated"("p_job_id" "uuid", "p_job_data" "jsonb") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $_$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_is_owner boolean;
  v_existing_job jobs%ROWTYPE;
  v_title text;
  v_company_name text;
  v_location text;
  v_job_type text;
  v_description text;
  v_requirements text;
  v_salary_range text;
  v_salary_min bigint;
  v_salary_max bigint;
  v_application_url text;
  v_deadline timestamptz;
  v_skills text[];
  v_contact_name text;
  v_contact_email text;
  v_contact_phone text;
  v_logo_url text;
BEGIN
  -- Get current user
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;
  
  -- Check if user is blocked
  IF is_user_blocked(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked');
  END IF;
  
  -- Get existing job
  SELECT * INTO v_existing_job FROM jobs WHERE id = p_job_id;
  IF v_existing_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;
  
  -- Check ownership or admin
  v_is_admin := fc_is_admin();
  v_is_owner := (v_existing_job.posted_by = v_user_id OR v_existing_job.created_by = v_user_id OR v_existing_job.user_id = v_user_id);
  
  IF NOT v_is_admin AND NOT v_is_owner THEN
    RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to edit this job');
  END IF;
  
  -- Extract and validate fields (use existing values as defaults)
  v_title := COALESCE(NULLIF(trim(p_job_data->>'title'), ''), v_existing_job.title);
  IF length(v_title) > 200 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job title must be 200 characters or less');
  END IF;
  
  v_company_name := CASE 
    WHEN p_job_data ? 'company_name' THEN trim(p_job_data->>'company_name')
    ELSE v_existing_job.company_name
  END;
  IF v_company_name IS NOT NULL AND length(v_company_name) > 100 THEN
    v_company_name := left(v_company_name, 100);
  END IF;
  
  v_location := CASE WHEN p_job_data ? 'location' THEN trim(p_job_data->>'location') ELSE v_existing_job.location END;
  v_job_type := CASE WHEN p_job_data ? 'job_type' THEN lower(trim(p_job_data->>'job_type')) ELSE v_existing_job.job_type END;
  v_description := CASE WHEN p_job_data ? 'description' THEN trim(p_job_data->>'description') ELSE v_existing_job.description END;
  v_requirements := CASE WHEN p_job_data ? 'requirements' THEN trim(p_job_data->>'requirements') ELSE v_existing_job.requirements END;
  v_salary_range := CASE WHEN p_job_data ? 'salary_range' THEN trim(p_job_data->>'salary_range') ELSE v_existing_job.salary_range END;
  
  -- Parse salary min/max
  v_salary_min := CASE WHEN p_job_data ? 'salary_min' THEN (p_job_data->>'salary_min')::bigint ELSE v_existing_job.salary_min END;
  v_salary_max := CASE WHEN p_job_data ? 'salary_max' THEN (p_job_data->>'salary_max')::bigint ELSE v_existing_job.salary_max END;
  
  -- Validate salary range
  IF v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary');
  END IF;
  
  -- Validate application URL
  v_application_url := CASE WHEN p_job_data ? 'application_url' THEN trim(p_job_data->>'application_url') ELSE v_existing_job.application_url END;
  IF v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT is_safe_url(v_application_url) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:');
    END IF;
  END IF;
  
  -- Parse deadline
  IF p_job_data ? 'deadline' THEN
    BEGIN
      v_deadline := (p_job_data->>'deadline')::timestamptz;
    EXCEPTION WHEN OTHERS THEN
      v_deadline := v_existing_job.deadline;
    END;
  ELSE
    v_deadline := v_existing_job.deadline;
  END IF;
  
  -- Parse skills array
  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"'))
    INTO v_skills
    FROM jsonb_array_elements_text(p_job_data->'skills') elem
    WHERE trim(elem) != '';
  ELSE
    v_skills := v_existing_job.skills;
  END IF;
  
  -- Contact info
  v_contact_name := CASE WHEN p_job_data ? 'contact_name' THEN trim(p_job_data->>'contact_name') ELSE v_existing_job.contact_name END;
  v_contact_email := CASE WHEN p_job_data ? 'contact_email' THEN trim(p_job_data->>'contact_email') ELSE v_existing_job.contact_email END;
  v_contact_phone := CASE WHEN p_job_data ? 'contact_phone' THEN trim(p_job_data->>'contact_phone') ELSE v_existing_job.contact_phone END;
  v_logo_url := CASE WHEN p_job_data ? 'logo_url' THEN trim(p_job_data->>'logo_url') ELSE v_existing_job.logo_url END;
  
  -- Validate contact email format if provided
  IF v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format');
    END IF;
  END IF;
  
  -- Update the job
  UPDATE jobs SET
    title = v_title,
    company_name = v_company_name,
    location = v_location,
    job_type = v_job_type,
    description = v_description,
    requirements = v_requirements,
    salary_range = v_salary_range,
    salary_min = v_salary_min,
    salary_max = v_salary_max,
    application_url = v_application_url,
    deadline = v_deadline,
    application_deadline = v_deadline,
    skills = v_skills,
    contact_name = v_contact_name,
    contact_email = v_contact_email,
    contact_phone = v_contact_phone,
    logo_url = v_logo_url,
    updated_at = now()
  WHERE id = p_job_id;
  
  RETURN jsonb_build_object(
    'success', true,
    'job_id', p_job_id,
    'message', 'Job updated successfully'
  );
  
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$_$;


CREATE OR REPLACE FUNCTION "public"."update_mentorship_goals"("p_relationship_id" "uuid", "p_goals" "jsonb") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_new_goals jsonb;
  v_progress integer;
  v_total integer;
  v_achieved integer;
BEGIN
  SELECT (mentor_id = v_user_id), (mentee_id = v_user_id)
  INTO v_is_mentor, v_is_mentee
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can update goals');
    END IF;
  END IF;

  v_new_goals := COALESCE(p_goals, '[]'::jsonb);
  v_total := jsonb_array_length(v_new_goals);
  IF v_total = 0 THEN
    v_progress := 0; v_achieved := 0;
  ELSE
    v_achieved := (SELECT COUNT(*)::int FROM jsonb_array_elements(v_new_goals) AS goal WHERE (goal->>'achieved')::boolean = true);
    v_progress := LEAST(100, (v_achieved * 100 / v_total));
  END IF;

  UPDATE public.mentorship_relationships SET goals = v_new_goals, progress_percentage = v_progress, updated_at = now() WHERE id = p_relationship_id;

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, 'mentorship_goals_updated', 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('total_goals', v_total, 'achieved_goals', v_achieved, 'progress', v_progress), now());

  RETURN jsonb_build_object('success', true, 'progress_percentage', v_progress, 'total_goals', v_total, 'achieved_goals', v_achieved, 'message', 'Goals updated successfully');
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_my_consent_preference"("p_consent_type" "text", "p_granted" boolean) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_version text;
  r record;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  IF p_consent_type IS NULL THEN
    RAISE EXCEPTION 'consent_type is required' USING ERRCODE = '22023';
  END IF;

  SELECT version INTO v_version
  FROM public.consent_versions
  WHERE policy_type = p_consent_type
    AND is_active = true
  ORDER BY published_at DESC
  LIMIT 1;

  IF v_version IS NULL THEN
    v_version := '1.0';
  END IF;

  INSERT INTO public.privacy_consents (user_id, consent_type, granted, consent_version, source)
  VALUES (v_user_id, p_consent_type, p_granted, v_version, 'user')
  ON CONFLICT (user_id, consent_type) DO UPDATE
    SET granted = EXCLUDED.granted,
        consent_version = EXCLUDED.consent_version,
        source = 'user',
        updated_at = now()
  RETURNING * INTO r;

  RETURN jsonb_build_object(
    'success', true,
    'consent_type', r.consent_type,
    'granted', r.granted,
    'consent_version', r.consent_version
  );
END;
$$;


CREATE OR REPLACE FUNCTION public.update_my_consent_preference(
  p_consent_type text,
  p_granted boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_version text := '1.0';
  r record;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  IF p_consent_type IS NULL THEN
    RAISE EXCEPTION 'consent_type is required' USING ERRCODE = '22023';
  END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    v_tenant_id := (SELECT default_tenant_id FROM public.profiles WHERE id = v_user_id);
  END IF;

  IF v_tenant_id IS NULL THEN
    v_tenant_id := '00000000-0000-0000-0000-000000000001'::uuid;
  END IF;

  INSERT INTO public.user_consents (
    tenant_id,
    user_id,
    consent_type,
    consent_given,
    consent_text_hash,
    granted_at,
    revoked_at
  )
  VALUES (
    v_tenant_id,
    v_user_id,
    p_consent_type,
    p_granted,
    v_version,
    now(),
    CASE WHEN p_granted THEN NULL ELSE now() END
  )
  ON CONFLICT (tenant_id, user_id, consent_type)
  DO UPDATE SET
    consent_given     = p_granted,
    consent_text_hash = v_version,
    granted_at        = CASE WHEN p_granted THEN now() ELSE public.user_consents.granted_at END,
    revoked_at        = CASE WHEN p_granted THEN NULL ELSE now() END
  RETURNING
    consent_type,
    consent_given,
    consent_text_hash
  INTO r;

  RETURN jsonb_build_object(
    'success', true,
    'consent_type', r.consent_type,
    'granted', r.consent_given,
    'consent_version', r.consent_text_hash
  );
END;
$$;


CREATE OR REPLACE FUNCTION public.update_org_branding(
  p_org_branding jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_allowed_keys text[] := ARRAY['primaryColor', 'secondaryColor', 'logoUrl', 'faviconUrl', 'customCss', 'footerText'];
  v_key text;
  v_sanitized jsonb := '{}'::jsonb;
  v_existing record;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- Sanitize: only allowed keys, strip dangerous CSS/JS
  FOR v_key IN SELECT jsonb_object_keys(p_org_branding) LOOP
    IF v_key = ANY(v_allowed_keys) THEN
      IF v_key = 'customCss' THEN
        -- Strip <script> tags and javascript: URLs
        v_sanitized := jsonb_set(v_sanitized, ARRAY[v_key], to_jsonb(regexp_replace(
          regexp_replace(p_org_branding->>v_key, '<script[^>]*>.*?</script>', '', 'gi'),
          'javascript:', '', 'gi'
        )));
      ELSE
        v_sanitized := jsonb_set(v_sanitized, ARRAY[v_key], to_jsonb(p_org_branding->>v_key));
      END IF;
    END IF;
  END LOOP;

  SELECT * INTO v_existing FROM public.institution_settings ORDER BY updated_at DESC LIMIT 1;

  IF FOUND THEN
    UPDATE public.institution_settings
    SET org_branding = v_sanitized,
        updated_at = NOW(),
        updated_by = auth.uid()
    WHERE id = v_existing.id;
  ELSE
    INSERT INTO public.institution_settings (institution_name, org_branding, updated_by)
    VALUES ('Alumni Association', v_sanitized, auth.uid());
  END IF;

  RETURN v_sanitized;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_package_feature_mapping"("p_package_key" "text", "p_feature_key" "text", "p_is_included" boolean DEFAULT true, "p_is_addon" boolean DEFAULT false) RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_package_id uuid;
BEGIN
  PERFORM public.require_super_admin();

  SELECT id INTO v_package_id FROM public.packages WHERE package_key = p_package_key;
  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Package not found: %', p_package_key
      USING ERRCODE = 'P0002';
  END IF;

  INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
  VALUES (v_package_id, p_feature_key, p_is_included, p_is_addon)
  ON CONFLICT (package_id, feature_key)
  DO UPDATE SET is_included = EXCLUDED.is_included, is_addon = EXCLUDED.is_addon;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_placement_drive_status"("p_drive_id" "uuid", "p_new_status" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  v_old_status text;
begin
  SELECT status INTO v_old_status
    FROM public.placement_drives
    WHERE id = p_drive_id
    FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Placement drive not found: %', p_drive_id
      USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_valid_drive_status_transition(v_old_status, p_new_status) THEN
    RAISE EXCEPTION 'Invalid drive status transition from % to %',
      v_old_status, p_new_status
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.placement_drives
    SET status = p_new_status,
        updated_at = now()
    WHERE id = p_drive_id;
end;
$$;


CREATE OR REPLACE FUNCTION "public"."update_session_feedback"("p_session_history_id" "uuid", "p_mentor_feedback" "text" DEFAULT NULL::"text", "p_mentor_rating" integer DEFAULT NULL::integer, "p_mentor_feedback_topics" "text"[] DEFAULT NULL::"text"[], "p_mentee_feedback" "text" DEFAULT NULL::"text", "p_mentee_rating" integer DEFAULT NULL::integer, "p_mentee_feedback_topics" "text"[] DEFAULT NULL::"text"[]) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_session RECORD;
  v_current_user_id UUID := auth.uid();
  v_result JSONB;
BEGIN
  -- Get the session history record
  SELECT * INTO v_session
  FROM public.sessions_history
  WHERE id = p_session_history_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'session_history_not_found';
  END IF;
  
  -- Check authorization
  IF NOT (
    v_current_user_id = v_session.mentor_id OR
    v_current_user_id = v_session.mentee_id OR
    is_site_admin()
  ) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;
  
  -- Update feedback based on user role
  IF v_current_user_id = v_session.mentor_id THEN
    UPDATE public.sessions_history
    SET 
      mentor_feedback = COALESCE(p_mentor_feedback, mentor_feedback),
      mentor_rating = COALESCE(p_mentor_rating, mentor_rating),
      mentor_feedback_topics = COALESCE(p_mentor_feedback_topics, mentor_feedback_topics),
      updated_at = now()
    WHERE id = p_session_history_id;
  ELSIF v_current_user_id = v_session.mentee_id THEN
    UPDATE public.sessions_history
    SET 
      mentee_feedback = COALESCE(p_mentee_feedback, mentee_feedback),
      mentee_rating = COALESCE(p_mentee_rating, mentee_rating),
      mentee_feedback_topics = COALESCE(p_mentee_feedback_topics, mentee_feedback_topics),
      updated_at = now()
    WHERE id = p_session_history_id;
  END IF;
  
  -- Return success
  SELECT jsonb_build_object(
    'success', true,
    'session_history_id', p_session_history_id,
    'message', 'Feedback updated successfully'
  ) INTO v_result;
  
  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_team_member_role"("p_member_id" "uuid", "p_new_role" "text", "p_new_permissions" "jsonb" DEFAULT NULL::"jsonb") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_role TEXT;
  v_company_id UUID;
  v_member RECORD;
BEGIN
  -- Validate role
  IF p_new_role NOT IN ('owner', 'admin', 'member', 'viewer') THEN
    RAISE EXCEPTION 'Invalid role: %', p_new_role;
  END IF;

  -- Get member to update
  SELECT * INTO v_member
  FROM public.company_team_members
  WHERE id = p_member_id;

  IF v_member IS NULL THEN
    RAISE EXCEPTION 'Team member not found';
  END IF;

  -- Get caller's role in the same company
  SELECT role INTO v_caller_role
  FROM public.company_team_members
  WHERE company_id = v_member.company_id
    AND user_id = v_caller_id
    AND is_active = true;

  IF v_caller_role IS NULL THEN
    RAISE EXCEPTION 'You are not a member of this company team';
  END IF;

  -- Check if caller is admin/owner
  IF v_caller_role NOT IN ('owner', 'admin') THEN
    RAISE EXCEPTION 'Only company owners and admins can update team member roles';
  END IF;

  -- Prevent demoting the last owner
  IF v_member.role = 'owner' AND p_new_role != 'owner' THEN
    IF (
      SELECT COUNT(*) FROM public.company_team_members
      WHERE company_id = v_member.company_id
        AND role = 'owner'
        AND is_active = true
    ) <= 1 THEN
      RAISE EXCEPTION 'Cannot demote the last company owner';
    END IF;
  END IF;

  -- Prevent non-owners from promoting to owner
  IF p_new_role = 'owner' AND v_caller_role != 'owner' THEN
    RAISE EXCEPTION 'Only company owners can promote members to owner';
  END IF;

  -- Update member
  UPDATE public.company_team_members
  SET 
    role = p_new_role,
    permissions = COALESCE(p_new_permissions, permissions),
    updated_at = now()
  WHERE id = p_member_id;

  RETURN jsonb_build_object('success', true, 'message', 'Team member role updated');
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_tenant"("p_tenant_id" "uuid", "p_name" "text" DEFAULT NULL::"text", "p_plan" "text" DEFAULT NULL::"text", "p_primary_color" "text" DEFAULT NULL::"text", "p_domain" "text" DEFAULT NULL::"text", "p_logo_url" "text" DEFAULT NULL::"text", "p_is_active" boolean DEFAULT NULL::boolean, "p_settings" "jsonb" DEFAULT NULL::"jsonb") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_is_super_admin boolean;
BEGIN
  SELECT COALESCE(role = 'super_admin', false) INTO v_is_super_admin
  FROM public.profiles WHERE id = auth.uid();
  
  IF NOT v_is_super_admin THEN
    RAISE EXCEPTION 'Only super_admin can update tenants';
  END IF;
  
  UPDATE public.tenants SET
    name = COALESCE(p_name, name),
    plan = COALESCE(p_plan, plan),
    primary_color = COALESCE(p_primary_color, primary_color),
    domain = COALESCE(p_domain, domain),
    logo_url = COALESCE(p_logo_url, logo_url),
    is_active = COALESCE(p_is_active, is_active),
    settings = COALESCE(p_settings, settings),
    updated_at = now()
  WHERE id = p_tenant_id;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."update_user_avatar"("p_file_path" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_full_url text;
BEGIN
  -- Rate limiting check (5 uploads/hour)
  PERFORM public.enforce_avatar_upload_rate(v_user_id);
  
  -- Construct full public URL with CORRECT Supabase project
  v_full_url := 'https://sjksibkuxvduuuvakwqx.supabase.co/storage/v1/object/public/avatars/' || p_file_path;
  
  -- Update profiles table
  UPDATE public.profiles
  SET
    avatar_url = v_full_url,
    avatar_source = 'supabase',
    avatar_storage_bucket = 'avatars',
    updated_at = now()
  WHERE id = v_user_id;
  
  -- Log upload for rate limiting
  INSERT INTO public.avatar_upload_log (user_id) 
  VALUES (v_user_id);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."upsert_my_achievement"("p_id" "uuid" DEFAULT NULL::"uuid", "p_category" "text" DEFAULT NULL::"text", "p_title" "text" DEFAULT NULL::"text", "p_issuer" "text" DEFAULT NULL::"text", "p_date_awarded" "date" DEFAULT NULL::"date", "p_url" "text" DEFAULT NULL::"text", "p_description" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := auth.uid();
  v_result_id uuid;
  v_category achievement_category;
  v_year int;
BEGIN
  -- Validate title
  IF p_title IS NULL OR trim(p_title) = '' THEN
    RAISE EXCEPTION 'Title is required' USING ERRCODE = 'check_violation';
  END IF;

  -- Validate / cast category
  IF p_category IS NOT NULL THEN
    BEGIN
      v_category := p_category::achievement_category;
    EXCEPTION WHEN invalid_text_representation THEN
      RAISE EXCEPTION 'Invalid category. Must be: award, publication, patent, or certification' USING ERRCODE = 'check_violation';
    END;
  END IF;

  -- Derive year from date_awarded if present
  IF p_date_awarded IS NOT NULL THEN
    v_year := EXTRACT(YEAR FROM p_date_awarded)::int;
  ELSE
    v_year := NULL;
  END IF;

  -- Validate year if derived
  IF v_year IS NOT NULL AND (v_year < 1900 OR v_year > EXTRACT(YEAR FROM now())::int + 5) THEN
    RAISE EXCEPTION 'Invalid year' USING ERRCODE = 'check_violation';
  END IF;

  -- Validate URL format if provided
  IF p_url IS NOT NULL AND p_url !~ '^https?://' THEN
    RAISE EXCEPTION 'URL must start with http:// or https://' USING ERRCODE = 'check_violation';
  END IF;

  IF p_id IS NOT NULL THEN
    -- Update existing
    UPDATE public.profile_achievements
    SET category     = COALESCE(v_category, category),
        title        = COALESCE(trim(p_title), title),
        organization = p_issuer,
        year         = v_year,
        url          = p_url,
        description  = p_description,
        updated_at   = now()
    WHERE id = p_id AND profile_id = v_profile_id
    RETURNING id INTO v_result_id;

    IF v_result_id IS NULL THEN
      RAISE EXCEPTION 'Achievement not found or not owned by you' USING ERRCODE = '42501';
    END IF;
  ELSE
    -- Insert new (category required for insert)
    IF v_category IS NULL THEN
      RAISE EXCEPTION 'Category is required for new achievements' USING ERRCODE = 'check_violation';
    END IF;

    INSERT INTO public.profile_achievements (
      profile_id,
      category,
      title,
      organization,
      year,
      url,
      description
    )
    VALUES (
      v_profile_id,
      v_category,
      trim(p_title),
      p_issuer,
      v_year,
      p_url,
      p_description
    )
    RETURNING id INTO v_result_id;
  END IF;

  RETURN jsonb_build_object('success', true, 'id', v_result_id);
END;
$$;


CREATE OR REPLACE FUNCTION "public"."upsert_my_degree"("p_id" "uuid" DEFAULT NULL::"uuid", "p_degree_code" "text" DEFAULT NULL::"text", "p_institution_name" "text" DEFAULT NULL::"text", "p_graduation_year" integer DEFAULT NULL::integer, "p_is_primary" boolean DEFAULT false) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_profile_id uuid := auth.uid();
  v_result_id uuid;
begin
  -- Auth check (preserved from hardening)
  if v_profile_id is null then
    raise exception 'Authentication required';
  end if;

  -- Validate degree_code
  if p_degree_code is null or trim(p_degree_code) = '' then
    raise exception 'Degree code is required' using errcode = 'check_violation';
  end if;
  
  -- Validate graduation_year if provided
  if p_graduation_year is not null and (p_graduation_year < 1900 or p_graduation_year > extract(year from now()) + 10) then
    raise exception 'Invalid graduation year' using errcode = 'check_violation';
  end if;
  
  if p_id is not null then
    -- Update existing
    update public.profile_degrees
    set degree_code = coalesce(p_degree_code, degree_code),
        institution_name = p_institution_name,
        graduation_year = p_graduation_year,
        is_primary = p_is_primary,
        updated_at = now()
    where id = p_id and profile_id = v_profile_id
    returning id into v_result_id;
    
    if v_result_id is null then
      raise exception 'Degree not found or not owned by you' using errcode = '42501';
    end if;
  else
    -- Insert new
    insert into public.profile_degrees (profile_id, degree_code, institution_name, graduation_year, is_primary)
    values (v_profile_id, trim(p_degree_code), p_institution_name, p_graduation_year, p_is_primary)
    returning id into v_result_id;
  end if;
  
  return jsonb_build_object('success', true, 'id', v_result_id);
end;
$$;


CREATE OR REPLACE FUNCTION "public"."validate_backfill_status"() RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_result jsonb;
  v_legacy_event_total numeric;
  v_legacy_event_verified numeric;
  v_legacy_campaign_total numeric;
  v_legacy_campaign_verified numeric;
  v_hub_event_total numeric;
  v_hub_event_verified numeric;
  v_hub_campaign_total numeric;
  v_hub_campaign_verified numeric;
  v_legacy_event_count int;
  v_hub_event_count int;
  v_legacy_campaign_count int;
  v_hub_campaign_count int;
  v_legacy_event_contrib_count int;
  v_hub_event_contrib_count int;
  v_legacy_campaign_contrib_count int;
  v_hub_campaign_contrib_count int;
BEGIN
  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_event_total
  FROM public.event_payment_records
  WHERE status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_event_verified
  FROM public.event_payment_records WHERE status = 'confirmed';

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_campaign_total
  FROM public.campaign_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_campaign_verified
  FROM public.campaign_contributions WHERE status = 'confirmed';

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_event_total
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings'
    AND c.status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_event_verified
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings'
    AND c.status = 'confirmed';

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_campaign_total
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign'
    AND c.status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_campaign_verified
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign'
    AND c.status = 'confirmed';

  SELECT count(*) INTO v_legacy_event_count FROM public.event_payment_settings;
  SELECT count(*) INTO v_hub_event_count
  FROM public.alumni_giving_items WHERE legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_legacy_campaign_count FROM public.group_campaigns;
  SELECT count(*) INTO v_hub_campaign_count
  FROM public.alumni_giving_items WHERE legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_legacy_event_contrib_count FROM public.event_payment_records;
  SELECT count(*) INTO v_hub_event_contrib_count
  FROM public.alumni_giving_contributions WHERE legacy_source_type = 'event_payment_record';

  SELECT count(*) INTO v_legacy_campaign_contrib_count FROM public.campaign_contributions;
  SELECT count(*) INTO v_hub_campaign_contrib_count
  FROM public.alumni_giving_contributions WHERE legacy_source_type = 'campaign_contribution';

  v_result := jsonb_build_object(
    'item_counts', jsonb_build_object(
      'legacy_event_settings', v_legacy_event_count,
      'hub_event_items', v_hub_event_count,
      'legacy_campaigns', v_legacy_campaign_count,
      'hub_campaign_items', v_hub_campaign_count
    ),
    'contribution_counts', jsonb_build_object(
      'legacy_event_records', v_legacy_event_contrib_count,
      'hub_event_contributions', v_hub_event_contrib_count,
      'legacy_campaign_contributions', v_legacy_campaign_contrib_count,
      'hub_campaign_contributions', v_hub_campaign_contrib_count
    ),
    'amounts', jsonb_build_object(
      'event_total', jsonb_build_object('legacy', v_legacy_event_total, 'hub', v_hub_event_total, 'match', v_legacy_event_total = v_hub_event_total),
      'event_confirmed', jsonb_build_object('legacy', v_legacy_event_verified, 'hub', v_hub_event_verified, 'match', v_legacy_event_verified = v_hub_event_verified),
      'campaign_total', jsonb_build_object('legacy', v_legacy_campaign_total, 'hub', v_hub_campaign_total, 'match', v_legacy_campaign_total = v_hub_campaign_total),
      'campaign_confirmed', jsonb_build_object('legacy', v_legacy_campaign_verified, 'hub', v_hub_campaign_verified, 'match', v_legacy_campaign_verified = v_hub_campaign_verified)
    ),
    'timestamp', now()
  );

  RETURN v_result;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."validate_invitation_token"("p_token" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_invitation public.user_invitations;
BEGIN
  -- Auto-expire
  PERFORM public.auto_expire_invitations();

  SELECT * INTO v_invitation
  FROM public.user_invitations
  WHERE token = p_token
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('valid', false, 'reason', 'Token not found');
  END IF;

  IF v_invitation.status = 'accepted' THEN
    RETURN jsonb_build_object('valid', false, 'reason', 'This invitation has already been used');
  END IF;

  IF v_invitation.status = 'revoked' THEN
    RETURN jsonb_build_object('valid', false, 'reason', 'This invitation has been revoked');
  END IF;

  IF v_invitation.status = 'expired' OR v_invitation.expires_at < now() THEN
    RETURN jsonb_build_object('valid', false, 'reason', 'This invitation has expired');
  END IF;

  -- Valid invitation
  RETURN jsonb_build_object(
    'valid', true,
    'email', v_invitation.email,
    'role', v_invitation.role::text,
    'first_name', v_invitation.first_name,
    'last_name', v_invitation.last_name,
    'department_id', v_invitation.department_id,
    'invitation_id', v_invitation.id,
    'expires_at', v_invitation.expires_at
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."verify_alumni_giving_contribution"("p_contribution_id" "uuid", "p_decision" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "public"."alumni_giving_contributions"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_old_status public.alumni_giving_contribution_status;
  v_new_status public.alumni_giving_contribution_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_contribution FROM public.alumni_giving_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  IF v_contribution.contributor_id = auth.uid() THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, contribution_id, actor_id, actor_role,
      action_code, action_label, metadata, source
    ) VALUES (
      v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
      'self_verification_attempt_blocked', 'Self-verification attempt blocked',
      jsonb_build_object('reason', 'Verifier cannot verify their own contribution'),
      'rpc'
    );
    RETURN NULL;
  END IF;

  v_old_status := v_contribution.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_contribution.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify contributions with status payment_submitted. Current: %', v_contribution.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_contribution.status NOT IN ('payment_submitted', 'pending') THEN
        RAISE EXCEPTION 'Cannot reject contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_contribution.status NOT IN ('pending', 'payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_contribution.status NOT IN ('admin_verified', 'confirmed') THEN
        RAISE EXCEPTION 'Cannot refund contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  UPDATE public.alumni_giving_contributions
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role,
    action_code, action_label, old_values, new_values, metadata, source
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_' || p_decision, 'Contribution ' || p_decision || ' by admin',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', v_new_status::text, 'verified_by', auth.uid()),
    jsonb_build_object('notes', p_notes),
    'rpc'
  );

  RETURN v_contribution;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."verify_and_reset_password_combined"("p_email" "text", "p_answer" "text", "p_new_password" "text", "p_ip_address" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_rate_check jsonb;
  v_profile_id uuid;
  v_stored_hash text;
  v_email_normalized text;
  v_answer_matches boolean;
  v_reset_token text;
  v_token_hash text;
  v_expires_at timestamptz;
  v_failed_count int;
  v_remaining int;
  v_bcrypt_hash text;
BEGIN
  v_email_normalized := lower(trim(p_email));

  IF v_email_normalized IS NULL OR v_email_normalized = '' THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_email', 'message', 'Email is required.');
  END IF;

  IF p_answer IS NULL OR length(trim(p_answer)) < 1 THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_answer', 'message', 'Answer is required.');
  END IF;

  IF p_new_password IS NULL OR length(p_new_password) < 12 THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_password', 'message', 'Password must be at least 12 characters.');
  END IF;

  -- Rate limit check
  v_rate_check := _check_sq_rate_limit(v_email_normalized, p_ip_address, 'verify');
  IF NOT (v_rate_check->>'allowed')::boolean THEN
    RETURN jsonb_build_object('success', false, 'error', v_rate_check->>'reason', 'message', v_rate_check->>'message', 'lockout_until', v_rate_check->>'lockout_until');
  END IF;

  -- Look up profile + stored answer hash
  SELECT p.id, sq.answer_hash
  INTO v_profile_id, v_stored_hash
  FROM profiles p
  JOIN auth.users u ON u.id = p.id
  LEFT JOIN security_questions sq ON sq.profile_id = p.id
  WHERE u.email = v_email_normalized;

  IF v_profile_id IS NULL OR v_stored_hash IS NULL THEN
    PERFORM _record_sq_attempt(v_email_normalized, p_ip_address, 'verify', false);
    PERFORM pg_sleep(0.2 + random() * 0.3);
    RETURN jsonb_build_object('success', false, 'error', 'verification_failed', 'message', 'Unable to verify. Please check your email and answer, or use email reset.');
  END IF;

  -- Verify answer
  v_answer_matches := v_stored_hash = crypt(lower(trim(p_answer)), v_stored_hash);
  PERFORM _record_sq_attempt(v_email_normalized, p_ip_address, 'verify', v_answer_matches);

  IF NOT v_answer_matches THEN
    SELECT count(*) INTO v_failed_count
    FROM security_question_attempts
    WHERE email = v_email_normalized
      AND attempt_type = 'verify'
      AND success = false
      AND created_at > now() - interval '30 minutes';

    v_remaining := 3 - v_failed_count;
    IF v_remaining <= 0 THEN
      RETURN jsonb_build_object('success', false, 'error', 'account_locked', 'message', 'Too many failed attempts. Your account is temporarily locked. Please use email reset or try again in 30 minutes.');
    ELSE
      RETURN jsonb_build_object('success', false, 'error', 'wrong_answer', 'message', 'Incorrect answer. ' || v_remaining || ' attempt(s) remaining.', 'remaining_attempts', v_remaining);
    END IF;
  END IF;

  -- Answer verified — generate token (internal only, never returned)
  v_reset_token := encode(gen_random_bytes(32), 'hex');
  v_token_hash := encode(digest(v_reset_token, 'sha256'), 'hex');
  v_expires_at := now() + interval '15 minutes';

  -- Invalidate previous unused tokens for this user only
  UPDATE password_reset_tokens
  SET used_at = now()
  WHERE profile_id = v_profile_id AND used_at IS NULL;

  INSERT INTO password_reset_tokens (profile_id, token_hash, expires_at)
  VALUES (v_profile_id, v_token_hash, v_expires_at);

  -- Update password directly in auth.users with bcrypt cost 12 (OWASP 2024 minimum)
  v_bcrypt_hash := crypt(p_new_password, gen_salt('bf', 12));
  UPDATE auth.users
  SET encrypted_password = v_bcrypt_hash,
      updated_at = now(),
      last_password_change = now()
  WHERE id = v_profile_id;

  -- Mark token as used immediately (same transaction — atomic)
  UPDATE password_reset_tokens
  SET used_at = now()
  WHERE token_hash = v_token_hash;

  -- Log events
  INSERT INTO activity_events (
    actor_id, category, action_code, action_label,
    entity_type, entity_id, metadata
  ) VALUES (
    v_profile_id, 'update', 'password_reset_completed', 'Password reset completed via security question (combined flow)',
    'profile', v_profile_id, jsonb_build_object('method', 'security_question_combined', 'ip', p_ip_address)
  );

  RETURN jsonb_build_object('success', true, 'message', 'Password reset successfully. You can now log in with your new password.');
END;
$$;


CREATE OR REPLACE FUNCTION "public"."verify_event_payment"("p_payment_id" "uuid", "p_decision" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "public"."event_payment_records"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
  v_new_status public.event_payment_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_record FROM public.event_payment_records WHERE id = p_payment_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment record not found';
  END IF;

  -- SELF-VERIFICATION BLOCK — must happen before any writes
  IF auth.uid() = v_record.user_id THEN
    RAISE EXCEPTION 'You cannot verify your own payment';
  END IF;

  v_old_status := v_record.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_record.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify payments with status payment_submitted. Current: %', v_record.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_record.status NOT IN ('payment_submitted','pending_payment') THEN
        RAISE EXCEPTION 'Cannot reject payment in status %', v_record.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_record.status NOT IN ('pending_payment','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel payment in status %', v_record.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_record.status NOT IN ('admin_verified','confirmed') THEN
        RAISE EXCEPTION 'Cannot refund payment in status %', v_record.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  -- Require notes for reject/cancel/refund
  IF p_decision IN ('reject','cancel','refund') AND (p_notes IS NULL OR length(trim(p_notes)) < 3) THEN
    RAISE EXCEPTION 'Notes are required for reject, cancel, and refund decisions';
  END IF;

  UPDATE public.event_payment_records
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_payment_id
  RETURNING * INTO v_record;

  -- Canonical audit trail (activity_events) — this INSERT survives because
  -- the self-verify check already passed and no exception follows it.
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_' || p_decision,
    'Event payment ' || p_decision || ' by admin',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', v_new_status, 'verified_by', auth.uid()),
    'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id,
                       'user_id', v_record.user_id, 'notes', p_notes)
  );

  -- Notify user on verify or refund
  IF v_new_status IN ('admin_verified','refunded') THEN
    INSERT INTO public.notifications (
      recipient_id, sender_id, title, message, type,
      event_id, module, metadata, is_bell_visible
    ) VALUES (
      v_record.user_id, auth.uid(),
      CASE WHEN v_new_status = 'admin_verified' THEN 'Payment Verified' ELSE 'Payment Refunded' END,
      CASE WHEN v_new_status = 'admin_verified'
           THEN 'Your payment has been verified and your registration is confirmed.'
           ELSE 'Your payment has been marked as refunded.' END,
      'event',
      v_record.event_id, 'events',
      jsonb_build_object('payment_id', v_record.id, 'amount', v_record.amount, 'currency', v_record.currency,
                         'payment_action', CASE WHEN v_new_status = 'admin_verified' THEN 'verified' ELSE 'refunded' END),
      true
    );
  END IF;

  RETURN v_record;
END;
$$;


CREATE OR REPLACE FUNCTION "public"."withdraw_application"("p_application_id" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_application RECORD;
  v_old_status TEXT;
  v_job_id UUID;
  v_employer_id UUID;
  v_job_title TEXT;
BEGIN
  -- Verify user is authenticated
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'User not authenticated' USING ERRCODE = 'P0001';
  END IF;

  -- Lock and fetch application
  SELECT 
    ja.id,
    ja.status,
    ja.job_id,
    ja.applicant_id,
    j.title,
    COALESCE(j.posted_by, j.user_id, j.created_by) as job_owner_id
  INTO v_application
  FROM public.job_applications ja
  INNER JOIN public.jobs j ON ja.job_id = j.id
  WHERE ja.id = p_application_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Application not found' USING ERRCODE = 'P0001';
  END IF;

  -- Verify user is the applicant
  IF v_application.applicant_id != v_uid THEN
    RAISE EXCEPTION 'You can only withdraw your own applications' USING ERRCODE = 'P0001';
  END IF;

  -- Check if already withdrawn or in terminal state
  v_old_status := v_application.status;
  IF v_old_status = 'withdrawn' THEN
    RETURN jsonb_build_object(
      'success', true,
      'message', 'Application already withdrawn',
      'application_id', p_application_id
    );
  END IF;

  IF v_old_status = 'rejected' OR v_old_status = 'hired' THEN
    RAISE EXCEPTION 'Cannot withdraw application that is already %', v_old_status USING ERRCODE = 'P0001';
  END IF;

  -- Store job details for notification
  v_job_id := v_application.job_id;
  v_job_title := v_application.title;
  v_employer_id := v_application.job_owner_id;

  -- Update status to withdrawn
  UPDATE public.job_applications
  SET 
    status = 'withdrawn',
    updated_at = NOW(),
    last_status_changed_at = NOW(),
    status_changed_by = v_uid
  WHERE id = p_application_id;

  -- Send notification to employer
  IF v_employer_id IS NOT NULL AND v_employer_id != v_uid THEN
    INSERT INTO public.notifications (
      user_id,
      type,
      title,
      message,
      link,
      metadata,
      created_at
    ) VALUES (
      v_employer_id,
      'application_withdrawn',
      'Application Withdrawn: ' || COALESCE(v_job_title, 'Position'),
      CASE 
        WHEN p_reason IS NOT NULL THEN 
          'A candidate has withdrawn their application. Reason: ' || LEFT(p_reason, 100)
        ELSE 
          'A candidate has withdrawn their application.'
      END,
      '/jobs/' || v_job_id || '/applications',
      jsonb_build_object(
        'application_id', p_application_id,
        'job_id', v_job_id,
        'old_status', v_old_status,
        'new_status', 'withdrawn',
        'reason', p_reason
      ),
      NOW()
    );
  END IF;

  -- Log activity
  INSERT INTO public.activity_logs (
    user_id,
    action,
    entity_type,
    entity_id,
    details,
    created_at
  ) VALUES (
    v_uid,
    'withdraw_application',
    'job_application',
    p_application_id::text,
    jsonb_build_object(
      'old_status', v_old_status,
      'new_status', 'withdrawn',
      'job_id', v_job_id,
      'reason', p_reason
    ),
    NOW()
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Application withdrawn successfully',
    'application_id', p_application_id,
    'old_status', v_old_status,
    'new_status', 'withdrawn'
  );
END;
$$;


CREATE OR REPLACE FUNCTION "public"."withdraw_placement_offer"("p_offer_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_offer RECORD;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = v_user_id
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT id, application_id, job_id, status INTO v_offer
  FROM public.offer_letters
  WHERE id = p_offer_id AND offer_source = 'placement_admin';

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found');
  END IF;

  IF v_offer.status IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot withdraw an offer that has already been responded to');
  END IF;

  UPDATE public.offer_letters SET status = 'withdrawn', updated_at = now() WHERE id = p_offer_id;
  UPDATE public.job_applications SET placement_status = 'withdrawn', updated_at = now() WHERE id = v_offer.application_id;

  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
  SELECT 'placement_offer_withdrawn', 'Admin withdrew placement offer', v_user_id, p.role::text, 'placement', 'job_application', v_offer.application_id,
    jsonb_build_object('status', v_offer.status), jsonb_build_object('status', 'withdrawn'),
    jsonb_build_object('offer_id', p_offer_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn');
END $$;



-- ============================================================================
-- Stub for create_job_safe (not found in any legacy/canonical source)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_job_safe(p_job_data jsonb)
    RETURNS jsonb
    LANGUAGE plpgsql
    SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
BEGIN
    -- Delegates to the canonical validated job creation RPC.
    RETURN public.create_job_validated(p_job_data);
END;
$$;


-- ============================================================================
-- Default grants for consolidated RPCs
-- ============================================================================

REVOKE ALL ON FUNCTION public.accept_transition_suggestion("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.accept_transition_suggestion("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.add_company_team_member("uuid", "text", "text", "jsonb", :, :, :) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.add_company_team_member("uuid", "text", "text", "jsonb", :, :, :) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.add_support_ticket_message("uuid", "text", "text"[], boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.add_support_ticket_message("uuid", "text", "text"[], boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.add_tenant_member("uuid", "uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.add_tenant_member("uuid", "uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_approve_event("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_approve_event("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_assign_support_ticket("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_assign_support_ticket("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_block_user("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_block_user("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_count_profiles_for_approval("text", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_count_profiles_for_approval("text", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_create_invitation("text", "public", "text", "text", "uuid", "jsonb", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_create_invitation("text", "public", "text", "text", "uuid", "jsonb", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_delete_event("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_delete_event("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_delete_job("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_delete_job("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_force_mentor_unavailable("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_force_mentor_unavailable("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_get_avatar("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_avatar("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_get_event_feedback_csv("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_event_feedback_csv("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_get_event_volunteers("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_event_volunteers("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_get_profile_approval_audit("uuid", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_profile_approval_audit("uuid", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_get_validation_runs(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_validation_runs(integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_list_invitations("text", "text", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_invitations("text", "text", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_list_profiles_for_approval("public", "public", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval("public", "public", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_list_profiles_for_approval("text", "text", "text", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval("text", "text", "text", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_list_reports("text", "text", "uuid", "uuid", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_reports("text", "text", "uuid", "uuid", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_list_support_tickets("text", "text", "text", "uuid", "text", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_support_tickets("text", "text", "text", "uuid", "text", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_list_users_with_last_login("text", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_users_with_last_login("text", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_pending_counts() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_pending_counts() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_purge_user_data("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_purge_user_data("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_reject_event("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_reject_event("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_resend_invitation("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_resend_invitation("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_resolve_report("uuid", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_resolve_report("uuid", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_restore_user("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_restore_user("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_revoke_invitation("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_revoke_invitation("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_run_validation("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_run_validation("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_soft_delete_user("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_soft_delete_user("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_toggle_active("uuid", boolean, "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_toggle_active("uuid", boolean, "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_update_mentee_status("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_mentee_status("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_update_mentor_status("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_update_profile_approval("uuid", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval("uuid", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_update_support_ticket_status("uuid", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_support_ticket_status("uuid", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.advance_recurring_schedule("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.advance_recurring_schedule("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.are_users_connected("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.are_users_connected("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.assign_tenant_entitlement("uuid", "text", "text", boolean, timestamp, timestamp) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.assign_tenant_entitlement("uuid", "text", "text", boolean, timestamp, timestamp) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.backfill_legacy_event_payments(boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.backfill_legacy_event_payments(boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.backfill_legacy_group_campaigns(boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.backfill_legacy_group_campaigns(boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.bulk_set_application_status("uuid"[], "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.bulk_set_application_status("uuid"[], "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.calculate_profile_completeness_score("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.calculate_profile_completeness_score("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.cancel_mentorship_session("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_mentorship_session("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.cancel_recurring_schedule("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_recurring_schedule("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.check_account_lockout("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.check_account_lockout("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.check_job_posting_rate_limit() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.check_job_posting_rate_limit() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.check_password_history("text", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.check_password_history("text", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.check_student_eligibility("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.check_student_eligibility("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.clear_failed_logins("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.clear_failed_logins("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.confirm_alumni_giving_contribution("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.confirm_alumni_giving_contribution("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.confirm_event_payment("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.confirm_event_payment("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.connection_accept("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.connection_accept("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_alumni_giving_item("text", "text", "text", numeric, "text", "text", "text", "text", boolean, boolean, "text", boolean, boolean, boolean, "text", timestamp, timestamp) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_alumni_giving_item("text", "text", "text", numeric, "text", "text", "text", "text", boolean, boolean, "text", boolean, boolean, boolean, "text", timestamp, timestamp) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_event_safe("jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_event_safe("jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_job_alert("text", "text"[], "text", "text", "text", integer, integer, "text", boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_job_alert("text", "text"[], "text", "text", "text", integer, integer, "text", boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_job_validated("jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_job_validated("jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_placement_offer("uuid", "text", "text", "text", numeric, "text", "text", "date", timestamp) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_placement_offer("uuid", "text", "text", "text", numeric, "text", "text", "date", timestamp) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_recurring_schedule("uuid", numeric, "text", "text", timestamp, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_recurring_schedule("uuid", numeric, "text", "text", timestamp, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_session_history_from_request("uuid", "text", "text", timestamp, timestamp) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_session_history_from_request("uuid", "text", "text", timestamp, timestamp) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_support_ticket("text", "text", "text", "text", "text", "text", "text", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_support_ticket("text", "text", "text", "text", "text", "text", "text", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_tenant("text", "text", "text", "text", "text", "text", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_tenant("text", "text", "text", "text", "text", "text", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.delete_event_safe("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_event_safe("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.delete_job_alert("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_job_alert("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.delete_my_achievement("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_my_achievement("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.delete_my_degree("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_my_degree("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.delete_user_avatar() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_user_avatar() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.disable_job_secure("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.disable_job_secure("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.dm_export_user_data("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.dm_export_user_data("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.dm_get_or_create_thread("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.dm_get_or_create_thread("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.dm_mark_thread_read("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.dm_mark_thread_read("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.end_impersonation("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.end_impersonation("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.ensure_alumni_giving_item_for_event_payment("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ensure_alumni_giving_item_for_event_payment("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.ensure_alumni_giving_item_for_group_campaign("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ensure_alumni_giving_item_for_group_campaign("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.ensure_dm_thread_with("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ensure_dm_thread_with("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.ensure_dm_thread_with("uuid", "text", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ensure_dm_thread_with("uuid", "text", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.ensure_employer_company() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ensure_employer_company() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.export_admin_metrics("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.export_admin_metrics("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.export_alumni_giving_analytics(timestamp, timestamp, "uuid", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.export_alumni_giving_analytics(timestamp, timestamp, "uuid", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.export_alumni_giving_audit_events(timestamp, timestamp, "uuid", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.export_alumni_giving_audit_events(timestamp, timestamp, "uuid", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_activity_logs(integer, integer, "uuid", "text", "text", "text", timestamp, timestamp, "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_activity_logs(integer, integer, "uuid", "text", "text", "text", timestamp, timestamp, "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_admin_recipient_ids() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_recipient_ids() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_admin_registration_chart(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_registration_chart(integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_alert_performance_stats("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_alert_performance_stats("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_alumni_approved_count() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_alumni_approved_count() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_alumni_at_company("uuid", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_alumni_at_company("uuid", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_alumni_engagement_scores("text", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_alumni_engagement_scores("text", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_alumni_giving_admin_queue("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_alumni_giving_admin_queue("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_alumni_giving_items_for_entity("text", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_alumni_giving_items_for_entity("text", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_applicant_profile_for_job("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_applicant_profile_for_job("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_applications_for_job_v2("uuid", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_applications_for_job_v2("uuid", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_avg_session_rating() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_avg_session_rating() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_avg_time_to_fill(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_avg_time_to_fill(integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_batch_placement_report("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_batch_placement_report("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_career_trajectory_jobs("uuid", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_career_trajectory_jobs("uuid", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_cohort_tracking(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_cohort_tracking(integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_company_hiring_report("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_company_hiring_report("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_company_team_members("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_company_team_members("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_connection_status("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_connection_status("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_dashboard_summary_for_user("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_dashboard_summary_for_user("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_department_placement_report("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_department_placement_report("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_department_placement_summary("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_department_placement_summary("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_directory_plan_features() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_directory_plan_features() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_drive_applicants("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_drive_applicants("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_drives_matching_profile("uuid", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_drives_matching_profile("uuid", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_eligible_students_for_drive("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_eligible_students_for_drive("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_event_attendance_counts("uuid"[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_event_attendance_counts("uuid"[]) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_event_feedback_details("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_event_feedback_details("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_event_feedback_summary("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_event_feedback_summary("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_event_payment_info("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_event_payment_info("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_event_satisfaction() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_event_satisfaction() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_job_application_resume_path_for_viewer("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_job_application_resume_path_for_viewer("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_job_deadline_alerts("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_job_deadline_alerts("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_job_for_edit("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_job_for_edit("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_job_posting_funnel("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_job_posting_funnel("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_job_success_rate(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_job_success_rate(integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_mentor_contact("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentor_contact("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_mentors_for_current_mentee(integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentors_for_current_mentee(integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_mentorship_effectiveness_report("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentorship_effectiveness_report("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_mentorship_progress("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentorship_progress("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_mentorship_requests_this_month() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentorship_requests_this_month() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_mentorship_success_rate(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentorship_success_rate(integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_achievements() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_achievements() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_alumni_giving_contributions() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_alumni_giving_contributions() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_consent_preferences() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_consent_preferences() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_degrees() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_degrees() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_event_feedback("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_event_feedback("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_export_download_url("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_export_download_url("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_posted_jobs() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_posted_jobs() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_posted_jobs("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_posted_jobs("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_posted_jobs("text", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_posted_jobs("text", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_posted_jobs("text", "text", "text", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_posted_jobs("text", "text", "text", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_recurring_schedules() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_recurring_schedules() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_my_referral_impact() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_referral_impact() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_naac_alumni_outcome_report("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_naac_alumni_outcome_report("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_nirf_placement_report("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_nirf_placement_report("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_notification_analytics(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_notification_analytics(integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_offer_letter_for_applicant("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_offer_letter_for_applicant("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_offer_letter_signed_url("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_offer_letter_signed_url("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_or_create_dm_thread("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_or_create_dm_thread("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_outcome_leadership_summary() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_outcome_leadership_summary() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_outcome_leadership_summary_filtered("date", "date") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_outcome_leadership_summary_filtered("date", "date") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_pending_transition_suggestions("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_pending_transition_suggestions("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_people_you_may_know("uuid", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_people_you_may_know("uuid", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_placement_drive_summary("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_placement_drive_summary("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_placement_funnel("text", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_placement_funnel("text", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_profile_achievements("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_profile_achievements("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_profile_bookmarks(integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_profile_bookmarks(integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_profile_by_id_admin("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_profile_by_id_admin("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_profile_contact_details("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_profile_contact_details("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_profile_view_stats("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_profile_view_stats("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_rsvp_rate() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_rsvp_rate() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_signed_avatar_url("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_signed_avatar_url("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_signed_avatar_urls("uuid"[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_signed_avatar_urls("uuid"[]) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_support_ticket_detail("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_support_ticket_detail("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_tenant_available_locales("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_tenant_available_locales("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_tenant_language_pack("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_tenant_language_pack("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_tenant_second_locale("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_tenant_second_locale("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_unplaced_students("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_unplaced_students("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_user_analytics("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_user_analytics("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_user_conversations_v2("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_user_conversations_v2("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_user_sessions() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_user_sessions() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.inventory_legacy_alumni_giving_data() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.inventory_legacy_alumni_giving_data() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.is_profile_bookmarked("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_profile_bookmarked("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.is_session_revoked("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_session_revoked("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.list_active_alumni_giving_items_with_stats() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_active_alumni_giving_items_with_stats() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.list_admin_and_po_profiles() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_admin_and_po_profiles() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.list_all_alumni_giving_items_with_stats() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_all_alumni_giving_items_with_stats() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.list_my_support_tickets("text", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_my_support_tickets("text", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.log_breach_access("text", "uuid", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.log_breach_access("text", "uuid", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.log_directory_action("text", "uuid", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.log_directory_action("text", "uuid", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.log_profile_view("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.log_profile_view("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.manual_eligibility_override("uuid", boolean, "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.manual_eligibility_override("uuid", boolean, "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.mentorship_request_cancel("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mentorship_request_cancel("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.mentorship_request_create("uuid", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mentorship_request_create("uuid", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.mentorship_request_respond_v2("uuid", "public", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mentorship_request_respond_v2("uuid", "public", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.mentorship_toggle_availability(boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mentorship_toggle_availability(boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.notify_admin("text", "text", "text", "text", "text", "text", "uuid", boolean, "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.notify_admin("text", "text", "text", "text", "text", "text", "uuid", boolean, "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.predict_placement_outcome("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.predict_placement_outcome("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.recommend_events_for_user("uuid", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.recommend_events_for_user("uuid", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.recommend_jobs_for_user("uuid", integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.recommend_jobs_for_user("uuid", integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.record_failed_login("text", "inet", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_failed_login("text", "inet", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.record_interview_feedback("uuid", "text", "text", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_interview_feedback("uuid", "text", "text", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.record_password_history("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_password_history("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.record_support_search("text", "text", "text", integer, "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_support_search("text", "text", "text", integer, "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.register_user_session("text", "text", "inet") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_user_session("text", "text", "inet") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.registration_check_identity("text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.registration_check_identity("text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.reject_transition_suggestion("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.reject_transition_suggestion("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.remove_connection("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.remove_connection("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.remove_connection("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.remove_connection("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.remove_package_feature_mapping("text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.remove_package_feature_mapping("text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.remove_team_member("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.remove_team_member("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.remove_tenant_member("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.remove_tenant_member("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.request_account_deletion("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_account_deletion("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.request_connection_for_event("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_connection_for_event("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.request_connection_for_job("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_connection_for_job("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.request_my_data_export() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_my_data_export() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.resolve_sso_provider("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.resolve_sso_provider("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.respond_to_offer("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.respond_to_offer("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.respond_to_placement_offer("uuid", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.respond_to_placement_offer("uuid", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.revoke_my_session("uuid", timestamp) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.revoke_my_session("uuid", timestamp) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.revoke_tenant_entitlement("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.revoke_tenant_entitlement("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.revoke_user_session("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.revoke_user_session("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.rollback_email_template_version("uuid", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rollback_email_template_version("uuid", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.save_mentor_profile(integer, "text"[], "jsonb", integer, "text", integer, "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.save_mentor_profile(integer, "text"[], "jsonb", integer, "text", integer, "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.schedule_interview("uuid", timestamp, integer, "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.schedule_interview("uuid", timestamp, integer, "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.schedule_mentorship_video_session("uuid", timestamp, timestamp, "text", "text", "text", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.schedule_mentorship_video_session("uuid", timestamp, timestamp, "text", "text", "text", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.search_jobs_with_education() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_jobs_with_education() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.search_jobs_with_education("jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_jobs_with_education("jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.search_jobs_with_education(boolean, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_jobs_with_education(boolean, integer, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.search_jobs_with_education("text", "text", "text", integer, integer, "text", "text", bigint, bigint, integer, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_jobs_with_education("text", "text", "text", integer, integer, "text", "text", bigint, bigint, integer, boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.search_support_articles("text", "text", integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_support_articles("text", "text", integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.send_dm_message("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_dm_message("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.send_dm_message("uuid", "text", "text", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_dm_message("uuid", "text", "text", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.send_drive_bulk_message("uuid", "text", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_drive_bulk_message("uuid", "text", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.send_offer_letter("uuid", "text", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_offer_letter("uuid", "text", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.send_offer_letter("uuid", "text", "text", "text", timestamp) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_offer_letter("uuid", "text", "text", "text", timestamp) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.set_application_status("uuid", "text", "text", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_application_status("uuid", "text", "text", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.set_current_tenant("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_current_tenant("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.set_primary_resume("uuid", "uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_primary_resume("uuid", "uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.set_tenant_second_locale("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_tenant_second_locale("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.set_user_preferred_locale("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_user_preferred_locale("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.submit_alumni_giving_contribution("uuid", numeric, "text", boolean, "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_alumni_giving_contribution("uuid", numeric, "text", boolean, "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.submit_event_feedback("uuid", smallint, smallint, smallint, smallint, smallint, smallint, "text", "text", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_event_feedback("uuid", smallint, smallint, smallint, smallint, smallint, smallint, "text", "text", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.submit_event_payment("uuid", "text", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_event_payment("uuid", "text", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.submit_mentorship_feedback("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_mentorship_feedback("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.toggle_goal_achieved("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.toggle_goal_achieved("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.toggle_job_bookmark("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.toggle_job_bookmark("uuid") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.toggle_job_visibility("uuid", boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.toggle_job_visibility("uuid", boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.toggle_profile_bookmark("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.toggle_profile_bookmark("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_alumni_giving_item_status("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_alumni_giving_item_status("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_application_pipeline_status("uuid", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_application_pipeline_status("uuid", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_connection_status("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_connection_status("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_event_safe("uuid", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_event_safe("uuid", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_job_alert("uuid", "text", "text"[], "text", "text", "text", integer, integer, "text", boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_job_alert("uuid", "text", "text"[], "text", "text", "text", integer, integer, "text", boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_job_validated("uuid", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_job_validated("uuid", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_mentorship_goals("uuid", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_mentorship_goals("uuid", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_my_consent_preference("text", boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_my_consent_preference("text", boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_package_feature_mapping("text", "text", boolean, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_package_feature_mapping("text", "text", boolean, boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_placement_drive_status("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_placement_drive_status("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_session_feedback("uuid", "text", integer, "text"[], "text", integer, "text"[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_session_feedback("uuid", "text", integer, "text"[], "text", integer, "text"[]) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_team_member_role("uuid", "text", "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_team_member_role("uuid", "text", "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_tenant("uuid", "text", "text", "text", "text", "text", boolean, "jsonb") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_tenant("uuid", "text", "text", "text", "text", "text", boolean, "jsonb") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_user_avatar("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_user_avatar("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.upsert_my_achievement("uuid", "text", "text", "text", "date", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.upsert_my_achievement("uuid", "text", "text", "text", "date", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.upsert_my_degree("uuid", "text", "text", integer, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.upsert_my_degree("uuid", "text", "text", integer, boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.validate_backfill_status() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.validate_backfill_status() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.validate_invitation_token("text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.validate_invitation_token("text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.verify_alumni_giving_contribution("uuid", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.verify_alumni_giving_contribution("uuid", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.verify_and_reset_password_combined("text", "text", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.verify_and_reset_password_combined("text", "text", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.verify_event_payment("uuid", "text", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.verify_event_payment("uuid", "text", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.withdraw_application("uuid", "text") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.withdraw_application("uuid", "text") TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.withdraw_placement_offer("uuid") FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.withdraw_placement_offer("uuid") TO authenticated, service_role;
