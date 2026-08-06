-- Migration: 20260810_000002_package_aware_student_audience_rpcs
-- Purpose: Fix P0 role-reference bugs and wire allow_students through creation
--          and update RPCs for events, groups, and jobs.

-- 1. create_event_safe
--    - Replaces broken `SELECT role FROM profiles` with canonical permission check.
--    - Persists `allow_students`; for placement package it is forced to true.
--    - Approval status is `approved` only for admin-like users.
CREATE OR REPLACE FUNCTION public.create_event_safe(p_event_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_new_id      uuid;
  v_now         timestamptz := now();
  v_organizer_id uuid;
  v_creator_id   uuid;
  v_created_by   uuid;
  v_user_id      uuid;
  v_approval_status approval_status;
  v_allow_students boolean;
BEGIN
  PERFORM public.require_feature_flag('events_enabled');

  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.fc_is_fully_approved(v_caller_id) THEN
    RAISE EXCEPTION 'Your account must be approved before you can create events' USING ERRCODE = '42501';
  END IF;

  IF NOT (public.fc_is_admin() OR public.has_tenant_permission(public.current_tenant_id(), 'events.create')) THEN
    RAISE EXCEPTION 'You do not have permission to create events' USING ERRCODE = '42501';
  END IF;

  v_caller_role := public.app_role_of(v_caller_id);

  -- Placement package is student-only by default, so the toggle is hidden.
  v_allow_students := CASE
    WHEN NOT public.is_package_supporting_student_audience() THEN true
    ELSE COALESCE((p_event_data->>'allow_students')::boolean, false)
  END;

  v_approval_status := CASE
    WHEN public.fc_is_admin() OR v_caller_role IN ('admin','super_admin') THEN 'approved'::public.approval_status
    ELSE 'pending'::public.approval_status
  END;

  v_organizer_id := COALESCE(NULLIF((p_event_data->>'organizer_id')::uuid, NULL), v_caller_id);
  v_organizer_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_organizer_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_creator_id := COALESCE(NULLIF((p_event_data->>'creator_id')::uuid, NULL), v_caller_id);
  v_creator_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_creator_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_created_by := COALESCE(NULLIF((p_event_data->>'created_by')::uuid, NULL), v_caller_id);
  v_created_by := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_created_by AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_user_id := COALESCE(NULLIF((p_event_data->>'user_id')::uuid, NULL), v_caller_id);
  v_user_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_user_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  INSERT INTO public.events (
    title, description, long_description, category, event_type, start_date, end_date,
    registration_deadline, venue, address, virtual_link, max_attendees, cost, price,
    has_cost, sponsor_info, tags, agenda, requirements, amenities, is_published,
    is_public, approval_status, organizer_id, creator_id, created_by, user_id,
    organizer_name, organizer_email, organizer_phone, allow_volunteering, allow_waitlist,
    featured_image_url, featured_image_path, allow_students, created_at, updated_at, tenant_id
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
    CASE
      WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags'))
      WHEN p_event_data->>'tags' IS NOT NULL THEN
        string_to_array(p_event_data->>'tags', ',')
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda'
      WHEN p_event_data->'agenda' IS NOT NULL THEN p_event_data->'agenda'
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements'))
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities'))
      ELSE NULL
    END,
    COALESCE((p_event_data->>'is_published')::boolean, true),
    COALESCE((p_event_data->>'is_public')::boolean, true),
    v_approval_status,
    v_organizer_id,
    v_creator_id,
    v_created_by,
    v_user_id,
    COALESCE(p_event_data->>'organizer_name', ''),
    COALESCE(p_event_data->>'organizer_email', ''),
    COALESCE(p_event_data->>'organizer_phone', ''),
    COALESCE((p_event_data->>'allow_volunteering')::boolean, false),
    COALESCE((p_event_data->>'allow_waitlist')::boolean, false),
    NULLIF(p_event_data->>'featured_image_url', ''),
    NULLIF(p_event_data->>'featured_image_path', ''),
    v_allow_students,
    v_now,
    v_now,
    public.current_tenant_id()
  )
  RETURNING id INTO v_new_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata, tenant_id
  ) VALUES (
    v_caller_id,
    'create_event',
    'event',
    v_new_id,
    'Event created via RPC',
    jsonb_build_object(
      'title', p_event_data->>'title',
      'created_by_role', v_caller_role,
      'allow_students', v_allow_students
    ),
    public.current_tenant_id()
  );

  RETURN jsonb_build_object('id', v_new_id);
END;
$function$;

-- 2. update_event_safe
--    - Replaces broken `SELECT role FROM profiles`.
--    - Allows admin, events.create permission holder, or the original organizer.
--    - Updates allow_students only when the package supports the option.
CREATE OR REPLACE FUNCTION public.update_event_safe(p_event_id uuid, p_event_data jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_event       record;
  v_old_title   text;
  v_allow_students boolean;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  v_caller_role := public.app_role_of(v_caller_id);

  SELECT id, title, organizer_id INTO v_event
  FROM public.events
  WHERE id = p_event_id
    AND tenant_id = public.current_tenant_id();

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT (
    public.fc_is_admin()
    OR public.has_tenant_permission(public.current_tenant_id(), 'events.create')
    OR v_event.organizer_id = v_caller_id
  ) THEN
    RAISE EXCEPTION 'Only admins, the event organizer, or users with events.create permission can update this event' USING ERRCODE = '42501';
  END IF;

  v_allow_students := CASE
    WHEN public.is_package_supporting_student_audience() THEN
      COALESCE((p_event_data->>'allow_students')::boolean, (SELECT allow_students FROM public.events WHERE id = p_event_id))
    ELSE true
  END;

  v_old_title := v_event.title;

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
    agenda            = CASE WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda' WHEN p_event_data->'agenda' IS NOT NULL THEN p_event_data->'agenda' ELSE agenda END,
    requirements      = CASE WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements')) ELSE requirements END,
    amenities         = CASE WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities')) ELSE amenities END,
    is_published      = COALESCE((p_event_data->>'is_published')::boolean, is_published),
    is_public         = COALESCE((p_event_data->>'is_public')::boolean, is_public),
    allow_students    = v_allow_students,
    allow_volunteering = COALESCE((p_event_data->>'allow_volunteering')::boolean, allow_volunteering),
    allow_waitlist    = COALESCE((p_event_data->>'allow_waitlist')::boolean, allow_waitlist),
    organizer_name    = COALESCE(p_event_data->>'organizer_name', p_event_data->>'organizerName', organizer_name),
    organizer_email   = COALESCE(p_event_data->>'organizer_email', p_event_data->>'organizerEmail', organizer_email),
    organizer_phone   = COALESCE(p_event_data->>'organizer_phone', p_event_data->>'organizerPhone', organizer_phone),
    updated_at        = now(),
    updated_by        = v_caller_id
  WHERE id = p_event_id
    AND tenant_id = public.current_tenant_id();

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (
    v_caller_id, 'update_event', 'event', p_event_id,
    'Event updated via RPC',
    jsonb_build_object('old_title', v_old_title, 'updated_by_role', v_caller_role),
    public.current_tenant_id()
  );
END;
$function$;

-- 3. create_group_and_add_admin
--    - Replaces broken `SELECT role FROM profiles` admin notification query.
--    - Adds `group_allow_students` parameter with default to keep existing callers working.
--    - Forces allow_students to true for placement package.
CREATE OR REPLACE FUNCTION public.create_group_and_add_admin(
  group_name text,
  group_description text,
  group_is_private boolean,
  group_tags text[],
  group_allow_students boolean DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id  uuid := auth.uid();
  v_role     text;
  v_group_id uuid;
  v_admin    record;
  v_group_create_limit int;
  v_tenant_id uuid := public.current_tenant_id();
  v_allow_students boolean;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  v_role := public.app_role_of(v_user_id);

  v_group_create_limit := CASE
    WHEN public.fc_is_admin() THEN 50
    ELSE 5
  END;

  PERFORM public.increment_group_rate_limit('group_create', v_group_create_limit, '1 day');

  IF NOT (public.fc_is_admin() OR v_role IN ('alumni','admin','super_admin')) THEN
    RAISE EXCEPTION 'Only alumni or admins can create groups' USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_user_id) OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Profile is not approved to create groups' USING ERRCODE = '42501';
  END IF;

  v_allow_students := CASE
    WHEN NOT public.is_package_supporting_student_audience() THEN true
    ELSE COALESCE(group_allow_students, false)
  END;

  INSERT INTO public.groups (
    name, description, is_private, tags, created_by, is_approved, approval_status, is_rejected, alumni_only, allow_students, tenant_id
  ) VALUES (
    trim(group_name),
    coalesce(trim(group_description), ''),
    coalesce(group_is_private, false),
    coalesce(group_tags, ARRAY[]::text[]),
    v_user_id,
    false,
    'pending'::public.approval_status,
    false,
    false,
    v_allow_students,
    v_tenant_id
  )
  RETURNING id INTO v_group_id;

  -- Notify active admins (using primary_role instead of the dropped `role` column).
  FOR v_admin IN
    SELECT id FROM public.profiles
    WHERE primary_role IN ('admin','super_admin','institute_admin','institute_owner')
      AND is_active = true
      AND COALESCE(is_deleted, false) = false
      AND tenant_id = v_tenant_id
  LOOP
    PERFORM public.create_group_notification_once(
      'group', v_admin.id, v_group_id, v_user_id,
      'New group "' || COALESCE(trim(group_name), 'this group') || '" is pending approval.',
      'New group pending approval',
      '/admin/groups/' || v_group_id::text,
      300
    );
  END LOOP;

  INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, tenant_id)
  VALUES (v_group_id, v_user_id, 'admin', 'approved', now(), v_tenant_id)
  ON CONFLICT (group_id, user_id) DO UPDATE
    SET role = EXCLUDED.role, status = 'approved', joined_at = EXCLUDED.joined_at, tenant_id = EXCLUDED.tenant_id;

  RETURN v_group_id;
END;
$function$;

-- 4. approve_group
--    - Replaces broken `SELECT role FROM profiles`.
--    - Uses canonical admin check.
CREATE OR REPLACE FUNCTION public.approve_group(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_group RECORD;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN RAISE EXCEPTION 'Not authenticated'; END IF;

  IF NOT public.fc_is_admin() THEN
    RAISE EXCEPTION 'Only site admins can approve groups';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Group not found'; END IF;

  UPDATE public.groups
  SET is_approved = true, approval_status = 'approved', reviewed_by = v_caller_id, reviewed_at = now()
  WHERE id = p_group_id AND tenant_id = v_tenant_id;

  PERFORM public.create_group_notification(v_group.created_by, 'group_approved', 'Group Approved',
    'Your group "' || v_group.name || '" has been approved!', p_group_id, '{}'::jsonb);
  PERFORM public.log_group_action(p_group_id, 'group_approved', '{}'::jsonb);
END;
$function$;

-- 5. reject_group
--    - Replaces broken `SELECT role FROM profiles`.
CREATE OR REPLACE FUNCTION public.reject_group(p_group_id uuid, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_group RECORD;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN RAISE EXCEPTION 'Not authenticated'; END IF;

  IF NOT public.fc_is_admin() THEN
    RAISE EXCEPTION 'Only site admins can reject groups';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Group not found'; END IF;

  UPDATE public.groups
  SET is_approved = false, is_rejected = true, approval_status = 'rejected', rejection_reason = p_reason, reviewed_by = v_caller_id, reviewed_at = now()
  WHERE id = p_group_id AND tenant_id = v_tenant_id;

  PERFORM public.create_group_notification(v_group.created_by, 'group_rejected', 'Group Rejected',
    'Your group "' || v_group.name || '" has been rejected. Reason: ' || COALESCE(p_reason, 'N/A'), p_group_id, '{}'::jsonb);
  PERFORM public.log_group_action(p_group_id, 'group_rejected', jsonb_build_object('reason', p_reason));
END;
$function$;

-- 6. create_job_validated
--    - Adds allow_students handling.
--    - Forces allow_students to true for placement package.
--    - Also fixes approve_job side effect so approved jobs are active and rejected jobs are not.
CREATE OR REPLACE FUNCTION public.create_job_validated(p_job_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_company_id_str text;
  v_company_id uuid;
  v_is_admin boolean;
  v_can_post boolean;
  v_is_alumni boolean;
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
  v_approval_status public.approval_status;
  v_status text;
  v_job_origin text;
  v_app_mgmt_enabled boolean;
  v_allow_students boolean;
BEGIN
  PERFORM public.require_tenant_feature('jobs_enabled');

  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Authentication required'); END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'No active tenant selected'); END IF;

  IF NOT EXISTS (SELECT 1 FROM public.tenant_memberships WHERE user_id = v_user_id AND tenant_id = v_tenant_id AND is_active = true) THEN
    RETURN jsonb_build_object('success', false, 'error', 'You are not an active member of the selected tenant');
  END IF;

  IF public.is_user_blocked(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked');
  END IF;

  v_is_admin := public.fc_is_admin();
  v_can_post := v_is_admin
    OR public.has_any_tenant_permission_for_user(v_user_id, 'jobs.manage')
    OR public.has_any_tenant_permission_for_user(v_user_id, 'jobs.post');

  IF NOT v_can_post THEN
    RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to post jobs');
  END IF;

  v_is_alumni := public.has_any_tenant_permission_for_user(v_user_id, 'jobs.post')
    AND NOT public.has_any_tenant_permission_for_user(v_user_id, 'jobs.manage')
    AND NOT v_is_admin;

  IF NOT v_is_admin AND NOT v_is_alumni AND public.has_any_tenant_permission_for_user(v_user_id, 'jobs.manage') THEN
    PERFORM public.require_tenant_feature('employer_jobs_enabled');
  END IF;

  IF NOT public.check_job_posting_rate_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Maximum 10 jobs per day.');
  END IF;

  v_title := trim(p_job_data->>'title');
  IF v_title IS NULL OR v_title = '' THEN RETURN jsonb_build_object('success', false, 'error', 'Job title is required'); END IF;
  IF length(v_title) > 200 THEN RETURN jsonb_build_object('success', false, 'error', 'Job title must be 200 characters or less'); END IF;

  v_company_name := trim(p_job_data->>'company_name');
  IF v_company_name IS NOT NULL AND length(v_company_name) > 100 THEN v_company_name := left(v_company_name, 100); END IF;

  v_company_id_str := trim(p_job_data->>'company_id');
  IF v_company_id_str IS NOT NULL AND v_company_id_str != '' THEN
    BEGIN v_company_id := v_company_id_str::uuid; EXCEPTION WHEN OTHERS THEN v_company_id := NULL; END;
    IF NOT EXISTS (SELECT 1 FROM public.companies WHERE id = v_company_id AND tenant_id = v_tenant_id) THEN
      v_company_id := NULL;
    END IF;
  END IF;

  v_location := trim(p_job_data->>'location');
  IF v_location IS NULL OR v_location = '' THEN
    v_location := 'Not specified';
  END IF;

  v_job_type := lower(trim(p_job_data->>'job_type'));
  v_description := trim(p_job_data->>'description');
  v_requirements := trim(p_job_data->>'requirements');
  v_salary_range := trim(p_job_data->>'salary_range');

  BEGIN v_salary_min := (p_job_data->>'salary_min')::bigint; EXCEPTION WHEN OTHERS THEN v_salary_min := NULL; END;
  BEGIN v_salary_max := (p_job_data->>'salary_max')::bigint; EXCEPTION WHEN OTHERS THEN v_salary_max := NULL; END;

  IF NOT v_is_alumni AND v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary');
  END IF;

  v_application_url := trim(p_job_data->>'application_url');
  IF NOT v_is_alumni AND v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT public.is_safe_url(v_application_url) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:');
    END IF;
  END IF;

  BEGIN v_deadline := (p_job_data->>'deadline')::timestamptz; EXCEPTION WHEN OTHERS THEN v_deadline := NULL; END;

  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"')) INTO v_skills
    FROM jsonb_array_elements_text(p_job_data->'skills') elem
    WHERE trim(elem) != '';
  END IF;

  v_contact_name := trim(p_job_data->>'contact_name');
  v_contact_email := trim(p_job_data->>'contact_email');
  v_contact_phone := trim(p_job_data->>'contact_phone');
  v_logo_url := trim(p_job_data->>'logo_url');

  IF NOT v_is_alumni AND v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format');
    END IF;
  END IF;

  IF v_is_admin THEN
    v_approval_status := 'approved'::public.approval_status;
    v_status := 'active';
    v_job_origin := 'admin_shared';
    v_app_mgmt_enabled := false;
  ELSIF v_is_alumni THEN
    v_approval_status := 'pending'::public.approval_status;
    v_status := 'draft';
    v_job_origin := 'alumni_shared';
    v_app_mgmt_enabled := false;
  ELSE
    v_approval_status := 'pending'::public.approval_status;
    v_status := 'draft';
    v_job_origin := 'employer_posted';
    v_app_mgmt_enabled := COALESCE((p_job_data->>'application_management_enabled')::boolean, false);
  END IF;

  v_allow_students := CASE
    WHEN NOT public.is_package_supporting_student_audience() THEN true
    ELSE COALESCE((p_job_data->>'allow_students')::boolean, false)
  END;

  INSERT INTO public.jobs (
    title, company_name, company_id, location, job_type, description, requirements,
    salary_range, salary_min, salary_max, application_url, deadline, application_deadline, skills,
    contact_name, contact_email, contact_phone, logo_url, posted_by, created_by, tenant_id,
    is_active, is_approved, status, job_origin, approval_status, application_management_enabled,
    allow_students
  ) VALUES (
    v_title, v_company_name, v_company_id, v_location, v_job_type, v_description, v_requirements,
    v_salary_range, v_salary_min, v_salary_max, v_application_url, v_deadline, v_deadline, v_skills,
    v_contact_name, v_contact_email, v_contact_phone, v_logo_url, v_user_id, v_user_id, v_tenant_id,
    true,
    CASE WHEN v_is_admin THEN true ELSE false END,
    v_status,
    v_job_origin,
    v_approval_status,
    v_app_mgmt_enabled,
    v_allow_students
  )
  RETURNING id INTO v_job_id;

  RETURN jsonb_build_object('success', true, 'job_id', v_job_id,
    'message', CASE WHEN v_is_admin THEN 'Job published successfully' ELSE 'Job submitted for approval' END);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

-- 7. approve_job
--    - Also sets status = 'active' and is_active = true on approve.
--    - Sets status = 'draft' and is_active = false on reject.
CREATE OR REPLACE FUNCTION public.approve_job(p_job_id uuid, p_approved boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_role   text;
  v_status public.approval_status;
  v_tenant uuid := public.current_tenant_id();
BEGIN
  v_role := public.current_role_text();

  IF coalesce(v_role, '') NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Only admins and super_admins can approve jobs';
  END IF;

  IF NOT public.is_platform_admin() THEN
    IF NOT EXISTS (SELECT 1 FROM public.jobs j WHERE j.id = p_job_id AND j.tenant_id = v_tenant) THEN
      RAISE EXCEPTION 'Job not found in your tenant' USING ERRCODE = '42501';
    END IF;
  END IF;

  v_status := CASE
                WHEN coalesce(p_approved, true)
                  THEN 'approved'::public.approval_status
                ELSE 'rejected'::public.approval_status
              END;

  UPDATE public.jobs
  SET is_approved     = coalesce(p_approved, true),
      approval_status = v_status,
      is_rejected     = CASE WHEN coalesce(p_approved, true) THEN false ELSE true END,
      status          = CASE WHEN coalesce(p_approved, true) THEN 'active' ELSE 'draft' END,
      is_active       = coalesce(p_approved, true),
      reviewed_by     = auth.uid(),
      reviewed_at     = now()
  WHERE id = p_job_id
    AND (tenant_id = v_tenant OR public.is_platform_admin());
END;
$function$;
