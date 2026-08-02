-- E2E V2 pilot runtime remediation
-- Applies fixes discovered during 2026-07-29 v2-pilot-matrix run.
-- Safe to re-run; all statements are idempotent.

-- ---------------------------------------------------------------------------
-- 1. Storage buckets for resumes / company logos
-- ---------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public)
VALUES
  ('resumes', 'resumes', false),
  ('company-logos', 'company-logos', false)
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 2. jobs.company_name column (PostJob payload and findExistingJob use it)
-- ---------------------------------------------------------------------------
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS company_name text;

-- ---------------------------------------------------------------------------
-- 3. profiles_with_roles view (Admin Platform Users, directory, search, worklist)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW public.profiles_with_roles
WITH (security_invoker = true) AS
SELECT
  p.id,
  p.first_name,
  p.last_name,
  p.full_name,
  p.email,
  p.avatar_url,
  p.is_active,
  p.is_approved,
  p.is_profile_complete,
  p.is_deleted,
  p.approval_status,
  p.role AS effective_role,
  p.role,
  p.current_position,
  p.company_name,
  p.current_job_title,
  p.department,
  p.degree_program,
  p.graduation_year,
  p.expected_graduation_year,
  p.about,
  p.bio,
  p.headline,
  p.phone,
  p.phone_number,
  p.location,
  p.tenant_id,
  p.default_tenant_id,
  p.created_at,
  p.updated_at
FROM public.profiles p;

-- ---------------------------------------------------------------------------
-- 4. Triggers to derive tenant_id / dates from parent rows
-- ---------------------------------------------------------------------------

-- group_posts.tenant_id from groups
CREATE OR REPLACE FUNCTION public.trg_group_posts_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := (SELECT tenant_id FROM public.groups WHERE id = NEW.group_id);
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_group_posts_set_tenant_id ON public.group_posts;
CREATE TRIGGER trg_group_posts_set_tenant_id
  BEFORE INSERT OR UPDATE ON public.group_posts
  FOR EACH ROW EXECUTE FUNCTION public.trg_group_posts_set_tenant_id();

-- job_applications.tenant_id from jobs
CREATE OR REPLACE FUNCTION public.trg_job_applications_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := (SELECT tenant_id FROM public.jobs WHERE id = NEW.job_id);
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_job_applications_set_tenant_id ON public.job_applications;
CREATE TRIGGER trg_job_applications_set_tenant_id
  BEFORE INSERT OR UPDATE ON public.job_applications
  FOR EACH ROW EXECUTE FUNCTION public.trg_job_applications_set_tenant_id();

-- events start_date/end_date from start_at/end_at and vice-versa
CREATE OR REPLACE FUNCTION public.trg_events_sync_dates()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.start_at IS NOT NULL AND NEW.start_date IS NULL THEN
    NEW.start_date := NEW.start_at;
  END IF;
  IF NEW.start_date IS NOT NULL AND NEW.start_at IS NULL THEN
    NEW.start_at := NEW.start_date;
  END IF;
  IF NEW.end_at IS NOT NULL AND NEW.end_date IS NULL THEN
    NEW.end_date := NEW.end_at;
  END IF;
  IF NEW.end_date IS NOT NULL AND NEW.end_at IS NULL THEN
    NEW.end_at := NEW.end_date;
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_events_sync_dates ON public.events;
CREATE TRIGGER trg_events_sync_dates
  BEFORE INSERT OR UPDATE ON public.events
  FOR EACH ROW EXECUTE FUNCTION public.trg_events_sync_dates();

-- event_rsvps.tenant_id from events
CREATE OR REPLACE FUNCTION public.trg_event_rsvps_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := (SELECT tenant_id FROM public.events WHERE id = NEW.event_id);
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_event_rsvps_set_tenant_id ON public.event_rsvps;
CREATE TRIGGER trg_event_rsvps_set_tenant_id
  BEFORE INSERT OR UPDATE ON public.event_rsvps
  FOR EACH ROW EXECUTE FUNCTION public.trg_event_rsvps_set_tenant_id();

-- support_ticket_messages.tenant_id from support_tickets
CREATE OR REPLACE FUNCTION public.trg_support_ticket_messages_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := (SELECT tenant_id FROM public.support_tickets WHERE id = NEW.support_ticket_id);
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_support_ticket_messages_set_tenant_id ON public.support_ticket_messages;
CREATE TRIGGER trg_support_ticket_messages_set_tenant_id
  BEFORE INSERT OR UPDATE ON public.support_ticket_messages
  FOR EACH ROW EXECUTE FUNCTION public.trg_support_ticket_messages_set_tenant_id();

-- ---------------------------------------------------------------------------
-- 5. Fix create_job_safe: valid status, honour payload flags, store company_name
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_job_safe(p_job_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_job_id uuid;
  v_tenant_id uuid := public.current_tenant_id();
  v_status text;
  v_is_approved boolean;
  v_approval_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_status := COALESCE(NULLIF(p_job_data->>'status', ''), 'published');
  IF v_status NOT IN ('draft', 'published', 'closed', 'archived') THEN
    v_status := 'published';
  END IF;

  v_is_approved := COALESCE((p_job_data->>'is_approved')::boolean, false);
  v_approval_status := COALESCE(NULLIF(p_job_data->>'approval_status', ''), CASE WHEN v_is_approved THEN 'approved' ELSE 'pending' END);
  IF v_approval_status NOT IN ('pending', 'approved', 'rejected') THEN
    v_approval_status := 'pending';
  END IF;

  INSERT INTO public.jobs (
    tenant_id,
    title,
    description,
    company_name,
    location,
    job_type,
    company_id,
    created_by,
    posted_by,
    user_id,
    status,
    is_active,
    is_approved,
    approval_status,
    requirements,
    experience_required,
    education_required,
    application_deadline,
    contact_email,
    contact_name,
    contact_phone,
    application_url,
    apply_url,
    external_url,
    salary_min,
    salary_max,
    job_origin,
    employer_owner_id,
    application_management_enabled,
    external_apply_url,
    metadata,
    created_at,
    updated_at
  ) VALUES (
    v_tenant_id,
    p_job_data->>'title',
    p_job_data->>'description',
    p_job_data->>'company_name',
    p_job_data->>'location',
    p_job_data->>'job_type',
    NULLIF(p_job_data->>'company_id', '')::uuid,
    v_user_id,
    v_user_id,
    COALESCE(NULLIF(p_job_data->>'user_id', '')::uuid, v_user_id),
    v_status,
    COALESCE((p_job_data->>'is_active')::boolean, true),
    v_is_approved,
    v_approval_status,
    p_job_data->>'requirements',
    p_job_data->>'experience_required',
    p_job_data->>'education_required',
    NULLIF(p_job_data->>'application_deadline', '')::timestamptz,
    p_job_data->>'contact_email',
    p_job_data->>'contact_name',
    p_job_data->>'contact_phone',
    p_job_data->>'application_url',
    p_job_data->>'apply_url',
    p_job_data->>'external_url',
    NULLIF(p_job_data->>'salary_min', '')::numeric,
    NULLIF(p_job_data->>'salary_max', '')::numeric,
    COALESCE(NULLIF(p_job_data->>'job_origin', ''), 'employer_posted'),
    NULLIF(p_job_data->>'employer_owner_id', '')::uuid,
    COALESCE((p_job_data->>'application_management_enabled')::boolean, true),
    p_job_data->>'external_apply_url',
    COALESCE(p_job_data->'metadata', '{}'::jsonb),
    now(),
    now()
  ) RETURNING id INTO v_job_id;

  RETURN jsonb_build_object('success', true, 'job_id', v_job_id);
END;
$$;

-- ---------------------------------------------------------------------------
-- 6. Fix create_event_safe: set tenant_id and default start/end from start_at/end_at
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_event_safe(p_event_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_new_id      uuid;
  v_now         timestamptz := now();
  v_tenant_id   uuid := public.current_tenant_id();
  v_start_date  timestamptz;
  v_end_date    timestamptz;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role FROM public.profiles WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can create events' USING ERRCODE = '42501';
  END IF;

  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Tenant not resolved' USING ERRCODE = '22023';
  END IF;

  v_start_date := COALESCE(
    NULLIF(p_event_data->>'start_date', '')::timestamptz,
    NULLIF(p_event_data->>'start_at', '')::timestamptz,
    v_now
  );
  v_end_date := COALESCE(
    NULLIF(p_event_data->>'end_date', '')::timestamptz,
    NULLIF(p_event_data->>'end_at', '')::timestamptz,
    v_now
  );

  INSERT INTO public.events (
    tenant_id,
    title,
    description,
    long_description,
    category,
    event_type,
    start_date,
    end_date,
    start_at,
    end_at,
    registration_deadline,
    venue,
    address,
    virtual_link,
    virtual_meeting_link,
    max_attendees,
    cost,
    price,
    has_cost,
    sponsor_info,
    tags,
    agenda,
    requirements,
    amenities,
    is_published,
    is_public,
    approval_status,
    organizer_id,
    created_by,
    updated_by,
    user_id,
    organizer_name,
    organizer_email,
    organizer_phone,
    allow_volunteering,
    allow_waitlist,
    featured_image_url,
    featured_image_path,
    visibility,
    status,
    created_at,
    updated_at
  ) VALUES (
    v_tenant_id,
    COALESCE(p_event_data->>'title', ''),
    COALESCE(p_event_data->>'description', ''),
    COALESCE(p_event_data->>'long_description', p_event_data->>'longDescription', null),
    COALESCE(p_event_data->>'category', 'networking'),
    COALESCE(p_event_data->>'event_type', p_event_data->>'type', 'in-person'),
    v_start_date,
    v_end_date,
    v_start_date,
    v_end_date,
    NULLIF((p_event_data->>'registration_deadline')::timestamptz, NULL),
    COALESCE(p_event_data->>'venue', ''),
    COALESCE(p_event_data->>'address', ''),
    COALESCE(p_event_data->>'virtual_link', p_event_data->>'virtualLink', null),
    COALESCE(p_event_data->>'virtual_meeting_link', p_event_data->>'virtualMeetingLink', null),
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
    COALESCE(NULLIF((p_event_data->>'created_by')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'updated_by')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'user_id')::uuid, NULL), v_caller_id),
    COALESCE(p_event_data->>'organizer_name', ''),
    COALESCE(p_event_data->>'organizer_email', ''),
    COALESCE(p_event_data->>'organizer_phone', ''),
    COALESCE((p_event_data->>'allow_volunteering')::boolean, false),
    COALESCE((p_event_data->>'allow_waitlist')::boolean, false),
    NULLIF(p_event_data->>'featured_image_url', ''),
    NULLIF(p_event_data->>'featured_image_path', ''),
    COALESCE(p_event_data->>'visibility', 'tenant'),
    'published',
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

-- ---------------------------------------------------------------------------
-- 7. Fix create_group_and_add_admin: set tenant_id on group_members
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_group_and_add_admin(
  group_name text,
  group_description text,
  group_is_private boolean,
  group_tags text[]
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id  uuid := auth.uid();
  v_role     text;
  v_group_id uuid;
  v_admin    record;
  v_limit    int;
  v_tenant_id uuid;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  v_role := public.app_role_of(v_user_id);

  v_limit := CASE
    WHEN v_role IN ('admin', 'super_admin') THEN 50
    ELSE 5
  END;

  PERFORM public.increment_group_rate_limit('group_create', v_limit, '1 day');

  IF v_role NOT IN ('alumni', 'admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only alumni or admins can create groups' USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_user_id) OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Profile is not approved to create groups' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := public.current_tenant_id();

  INSERT INTO public.groups (
    tenant_id,
    name,
    description,
    is_private,
    visibility,
    tags,
    created_by,
    is_approved,
    approval_status,
    is_rejected,
    alumni_only,
    metadata
  )
  VALUES (
    v_tenant_id,
    trim(group_name),
    coalesce(trim(group_description), ''),
    coalesce(group_is_private, false),
    CASE WHEN coalesce(group_is_private, false) THEN 'private' ELSE 'tenant' END,
    coalesce(group_tags, ARRAY[]::text[]),
    v_user_id,
    false,
    'pending',
    false,
    false,
    '{}'::jsonb
  )
  RETURNING id INTO v_group_id;

  FOR v_admin IN
    SELECT user_id AS id
    FROM public.platform_memberships
    WHERE platform_role IN ('platform_owner'::public.platform_role_enum, 'platform_admin'::public.platform_role_enum)
      AND is_active = true
    UNION
    SELECT user_id AS id
    FROM public.tenant_memberships
    WHERE tenant_id = v_tenant_id
      AND tenant_role IN ('admin'::public.tenant_role_enum, 'tenant_admin'::public.tenant_role_enum, 'institute_owner'::public.tenant_role_enum)
      AND is_active = true
  LOOP
    PERFORM public.create_group_notification_once(
      'group',
      v_admin.id,
      v_group_id,
      v_user_id,
      'New group "' || coalesce(trim(group_name), 'this group') || '" is pending approval.',
      'New group pending approval',
      '/admin/groups/' || v_group_id::text,
      300
    );
  END LOOP;

  INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at, tenant_id)
  VALUES (v_group_id, v_user_id, 'admin', 'active', now(), now(), now(), v_tenant_id)
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    role      = EXCLUDED.role,
    status    = EXCLUDED.status,
    joined_at = EXCLUDED.joined_at,
    updated_at = now(),
    tenant_id = EXCLUDED.tenant_id;

  RETURN v_group_id;
END;
$$;

-- ---------------------------------------------------------------------------
-- 8. Fix support ticket functions to match the current support_tickets schema
-- ---------------------------------------------------------------------------

-- create_support_ticket
CREATE OR REPLACE FUNCTION public.create_support_ticket(
  p_ticket_type text,
  p_subject text,
  p_description text,
  p_page text,
  p_module text,
  p_severity text,
  p_screenshot_path text,
  p_diagnostics jsonb
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_ticket public.support_tickets;
  v_allowed_types text[] := ARRAY['bug','feature','improvement','question','access_issue','payment_issue','data_issue','other'];
  v_allowed_sev text[] := ARRAY['low','medium','high','critical'];
  v_recent_count int;
  v_tenant_id uuid;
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

  SELECT count(*) INTO v_recent_count
  FROM public.support_tickets
  WHERE requester_id = v_user_id AND created_at > now() - interval '1 hour';

  IF v_recent_count >= 5 THEN
    RAISE EXCEPTION 'rate_limit: max 5 tickets per hour' USING ERRCODE = 'P0001';
  END IF;

  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id;

  v_tenant_id := public.current_tenant_id();

  INSERT INTO public.support_tickets (
    tenant_id,
    requester_id,
    subject,
    description,
    category,
    source,
    priority,
    status,
    created_at,
    updated_at
  ) VALUES (
    v_tenant_id,
    v_user_id,
    p_subject,
    p_description,
    COALESCE(p_module, 'general'),
    p_ticket_type,
    p_severity,
    'open',
    now(),
    now()
  )
  RETURNING * INTO v_ticket;

  INSERT INTO public.support_ticket_messages (
    support_ticket_id,
    author_id,
    is_internal,
    body,
    tenant_id,
    created_at,
    updated_at
  ) VALUES (
    v_ticket.id,
    v_user_id,
    false,
    p_description,
    v_tenant_id,
    now(),
    now()
  );

  INSERT INTO public.support_ticket_status_history (
    ticket_id,
    changed_by,
    old_status,
    new_status,
    reason
  ) VALUES (
    v_ticket.id,
    v_user_id,
    NULL,
    'open',
    'Ticket created'
  );

  RETURN v_ticket;
END;
$$;

-- admin_list_support_tickets
CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(
  p_status text,
  p_module text,
  p_severity text,
  p_assigned_to uuid,
  p_search text,
  p_limit integer,
  p_offset integer
)
RETURNS SETOF public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin_of(auth.uid());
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
      AND (p_module IS NULL OR t.category = p_module)
      AND (p_severity IS NULL OR t.priority = p_severity)
      AND (p_assigned_to IS NULL OR t.assignee_id = p_assigned_to)
      AND (p_search IS NULL OR
           t.id::text ILIKE '%' || p_search || '%' OR
           t.subject ILIKE '%' || p_search || '%' OR
           t.description ILIKE '%' || p_search || '%' OR
           t.category ILIKE '%' || p_search || '%')
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;

-- add_support_ticket_message
CREATE OR REPLACE FUNCTION public.add_support_ticket_message(
  p_ticket_id uuid,
  p_body text,
  p_is_internal boolean,
  p_attachment_paths jsonb
)
RETURNS public.support_ticket_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_ticket_tenant uuid;
  v_msg public.support_ticket_messages;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF coalesce(trim(p_body), '') = '' THEN
    RAISE EXCEPTION 'body_required' USING ERRCODE = '22023';
  END IF;

  v_is_admin := public.app_is_admin_of(v_user_id);

  SELECT tenant_id INTO v_ticket_tenant
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket_tenant IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF NOT v_is_admin AND NOT EXISTS (
    SELECT 1 FROM public.support_tickets
    WHERE id = p_ticket_id AND requester_id = v_user_id
  ) THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  IF p_is_internal AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can send internal messages' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.support_ticket_messages (
    support_ticket_id,
    author_id,
    is_internal,
    body,
    tenant_id
  ) VALUES (
    p_ticket_id,
    v_user_id,
    p_is_internal,
    p_body,
    v_ticket_tenant
  )
  RETURNING * INTO v_msg;

  RETURN v_msg;
END;
$$;

-- get_support_ticket_detail
CREATE OR REPLACE FUNCTION public.get_support_ticket_detail(p_ticket_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_ticket public.support_tickets;
  v_messages jsonb;
  v_history jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_ticket
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF v_ticket.requester_id <> v_user_id AND NOT public.app_is_admin_of(v_user_id) THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(jsonb_agg(m.* ORDER BY m.created_at ASC), '[]'::jsonb)
  INTO v_messages
  FROM public.support_ticket_messages m
  WHERE m.support_ticket_id = p_ticket_id
    AND (m.is_internal = false OR public.app_is_admin_of(v_user_id));

  SELECT COALESCE(jsonb_agg(h.* ORDER BY h.created_at ASC), '[]'::jsonb)
  INTO v_history
  FROM public.support_ticket_status_history h
  WHERE h.ticket_id = p_ticket_id;

  RETURN jsonb_build_object(
    'ticket', to_jsonb(v_ticket),
    'messages', v_messages,
    'history', v_history
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 9. Seed v2-pilot data: groups, events, audit event
-- ---------------------------------------------------------------------------

DO $$
DECLARE
  v_tenant_a uuid := '00000000-0000-0000-0000-000000000001';
  v_tenant_b uuid := '00000000-0000-0000-0000-000000000002';
  v_acme_owner uuid;
  v_acme_student uuid;
  v_acme_alumni uuid;
  v_beta_owner uuid;
  v_group_a uuid;
  v_event_a uuid;
BEGIN
  SELECT id INTO v_acme_owner FROM public.profiles WHERE email = 'acme.owner@forgecircle.test' LIMIT 1;
  SELECT id INTO v_acme_student FROM public.profiles WHERE email = 'acme.student@forgecircle.test' LIMIT 1;
  SELECT id INTO v_acme_alumni FROM public.profiles WHERE email = 'acme.alumni@forgecircle.test' LIMIT 1;
  SELECT id INTO v_beta_owner FROM public.profiles WHERE email = 'beta.owner@forgecircle.test' LIMIT 1;

  -- Group A (tenant A)
  IF v_acme_owner IS NOT NULL THEN
    INSERT INTO public.groups (
      tenant_id, name, description, created_by, visibility, is_approved, approval_status, is_private
    ) VALUES (
      v_tenant_a,
      'V2 Pilot Acme Group',
      'Seeded group for V2 pilot tests',
      v_acme_owner,
      'tenant',
      true,
      'approved',
      false
    )
    ON CONFLICT DO NOTHING
    RETURNING id INTO v_group_a;

    IF v_group_a IS NOT NULL THEN
      INSERT INTO public.group_members (group_id, user_id, role, status, tenant_id)
      VALUES (v_group_a, v_acme_owner, 'admin', 'active', v_tenant_a)
      ON CONFLICT (group_id, user_id) DO NOTHING;

      IF v_acme_alumni IS NOT NULL THEN
        INSERT INTO public.group_members (group_id, user_id, role, status, tenant_id)
        VALUES (v_group_a, v_acme_alumni, 'member', 'active', v_tenant_a)
        ON CONFLICT (group_id, user_id) DO NOTHING;
      END IF;
    END IF;
  END IF;

  -- Group B (tenant B) for cross-tenant tests
  IF v_beta_owner IS NOT NULL THEN
    INSERT INTO public.groups (
      tenant_id, name, description, created_by, visibility, is_approved, approval_status, is_private
    ) VALUES (
      v_tenant_b,
      'V2 Pilot Beta Group',
      'Seeded group for V2 pilot tests',
      v_beta_owner,
      'public',
      true,
      'approved',
      false
    )
    ON CONFLICT DO NOTHING;
  END IF;

  -- Event A (tenant A)
  IF v_acme_owner IS NOT NULL THEN
    INSERT INTO public.events (
      tenant_id, title, description, start_date, end_date, start_at, end_at,
      created_by, organizer_id, is_published, is_public, approval_status, status, visibility,
      category, event_type, registration_required
    ) VALUES (
      v_tenant_a,
      'V2 Pilot Welcome Event',
      'Seeded event for V2 pilot tests',
      now() + interval '2 days',
      now() + interval '2 days 2 hours',
      now() + interval '2 days',
      now() + interval '2 days 2 hours',
      v_acme_owner,
      v_acme_owner,
      true,
      true,
      'approved',
      'published',
      'tenant',
      'General',
      'networking',
      true
    )
    ON CONFLICT DO NOTHING
    RETURNING id INTO v_event_a;

    IF v_event_a IS NOT NULL AND v_acme_student IS NOT NULL THEN
      INSERT INTO public.event_rsvps (event_id, user_id, attendance_status, tenant_id)
      VALUES (v_event_a, v_acme_student, 'registered', v_tenant_a)
      ON CONFLICT (event_id, user_id) DO NOTHING;
    END IF;
  END IF;

  -- Audit event for tenant.created (v2-pilot 3.32)
  IF v_acme_owner IS NOT NULL THEN
    INSERT INTO public.audit_events (
      scope_type, tenant_id, actor_id, action_code, entity_type, entity_id, metadata
    ) VALUES (
      'platform',
      v_tenant_a,
      v_acme_owner,
      'tenant.created',
      'tenant',
      v_tenant_a,
      '{}'::jsonb
    )
    ON CONFLICT DO NOTHING;
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 10. Ensure feature flags required by v2-pilot are enabled globally
-- ---------------------------------------------------------------------------
INSERT INTO public.feature_flags (key, enabled, tenant_id)
SELECT v.key, v.enabled, (SELECT id FROM public.tenants WHERE slug = 'default' LIMIT 1)
FROM (VALUES
  ('groups_enabled', true),
  ('events_enabled', true),
  ('jobs_enabled', true),
  ('support_assistant_enabled', true),
  ('admin_console_enabled', true),
  ('csv_import_enabled', true),
  ('mentorship_enabled', true),
  ('contributions_enabled', true),
  ('news_enabled', true),
  ('payments_enabled', true),
  ('notifications_enabled', true)
) AS v(key, enabled)
ON CONFLICT (key) DO UPDATE SET enabled = EXCLUDED.enabled, tenant_id = EXCLUDED.tenant_id;
