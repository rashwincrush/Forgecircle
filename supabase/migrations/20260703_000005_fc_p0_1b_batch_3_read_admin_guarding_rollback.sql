-- ============================================================================
-- FC-P0-1B Batch 3 Rollback: Read/Admin RPC Guarding + Information-Leakage Closure
-- Description: Restores pre-Batch-3 definitions for all functions, triggers, and
--              policies modified in Batch 3.
-- ============================================================================

BEGIN;

-- Drop Batch 3 triggers
DROP TRIGGER IF EXISTS trg_block_dm_message_when_disabled ON public.dm_messages;
DROP TRIGGER IF EXISTS trg_block_dm_thread_when_disabled ON public.dm_threads;

DROP FUNCTION IF EXISTS public.trg_block_dm_message_when_disabled();
DROP FUNCTION IF EXISTS public.trg_block_dm_thread_when_disabled();
DROP FUNCTION IF EXISTS public.is_internal_feature_flag(text);

-- Restore original feature_flags read policy
DROP POLICY IF EXISTS feature_flags_read_admin_only ON public.feature_flags;
CREATE POLICY feature_flags_read_all_authenticated
  ON public.feature_flags
  FOR SELECT
  TO authenticated
  USING (true);

-- Restore original get_feature_flags
CREATE OR REPLACE FUNCTION public.get_feature_flags()
 RETURNS TABLE(key text, enabled boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT ff.key, ff.enabled
  FROM public.feature_flags ff;
$function$;

-- Restore original get_directory_profiles_secure (3-arg)
CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(p_search text, p_limit integer, p_offset integer)
 RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, approval_status text, is_active boolean, is_deleted boolean, show_in_directory boolean, total_count bigint)
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT *
  FROM public.get_directory_profiles_secure(
    p_search, p_limit, p_offset, 'name', 'asc'
  );
$function$;

-- Restore original get_directory_profiles_secure (5-arg)
CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(p_search text, p_limit integer, p_offset integer, p_sort_field text, p_sort_dir text)
 RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, approval_status text, is_active boolean, is_deleted boolean, show_in_directory boolean, total_count bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_role       text    := public.get_user_role();
  v_is_admin   boolean := public.app_is_admin();
  v_sort_field text    := lower(coalesce(nullif(p_sort_field, ''), 'name'));
  v_sort_dir   text    := case
                             when lower(p_sort_dir) in ('asc','desc') then lower(p_sort_dir)
                             else 'asc'
                           end;
  v_search     text    := nullif(trim(coalesce(p_search, '')), '');
BEGIN
  IF v_role = 'employer' THEN
    RETURN;
  END IF;

  IF v_is_admin THEN
    RETURN QUERY
    SELECT
      d.id,
      d.first_name,
      d.last_name,
      d.full_name,
      d.graduation_year,
      d.degree_program,
      d.department,
      d.current_job_title,
      d.company_name,
      d.location,
      d.location_city,
      d.location_country,
      d.avatar_url,
      d.role::text,
      d.approval_status::text,
      d.is_active,
      d.is_deleted,
      d.show_in_directory,
      COUNT(*) OVER () AS total_count
    FROM public.directory_profiles_base AS d
    WHERE
      COALESCE(d.is_deleted, false) = false
      AND COALESCE(d.is_active, true) = true
      AND (
        v_search IS NULL
        OR d.full_name ILIKE '%' || v_search || '%'
        OR (COALESCE(d.first_name, '') || ' ' || COALESCE(d.last_name, '')) ILIKE '%' || v_search || '%'
        OR COALESCE(d.role::text, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.degree_program, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.department, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.current_job_title, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.company_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_city, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_country, '') ILIKE '%' || v_search || '%'
      )
    ORDER BY
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN d.graduation_year ELSE NULL END ASC,
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN d.graduation_year ELSE NULL END DESC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END ASC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END DESC,
      COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
  ELSE
    RETURN QUERY
    SELECT
      d.id,
      d.first_name,
      d.last_name,
      d.full_name,
      d.graduation_year,
      d.degree_program,
      d.department,
      d.current_job_title,
      d.company_name,
      d.location,
      d.location_city,
      d.location_country,
      d.avatar_url,
      d.role::text,
      NULL::text AS approval_status,
      NULL::boolean AS is_active,
      NULL::boolean AS is_deleted,
      NULL::boolean AS show_in_directory,
      COUNT(*) OVER () AS total_count
    FROM public.directory_profiles_public AS d
    WHERE
      (
        v_search IS NULL
        OR d.full_name ILIKE '%' || v_search || '%'
        OR (COALESCE(d.first_name, '') || ' ' || COALESCE(d.last_name, '')) ILIKE '%' || v_search || '%'
        OR COALESCE(d.role::text, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.degree_program, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.department, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.current_job_title, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.company_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_city, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_country, '') ILIKE '%' || v_search || '%'
      )
    ORDER BY
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN d.graduation_year ELSE NULL END ASC,
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN d.graduation_year ELSE NULL END DESC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END ASC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END DESC,
      COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
  END IF;
END;
$function$;

-- Restore original get_directory_profiles (0-arg)
CREATE OR REPLACE FUNCTION public.get_directory_profiles()
 RETURNS SETOF directory_profiles_base
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_role     text    := public.get_user_role();
  v_is_admin boolean := public.app_is_admin();
BEGIN
  IF v_role = 'employer' THEN
    RETURN;
  END IF;

  IF v_is_admin THEN
    RETURN QUERY
      SELECT * FROM public.directory_profiles_base;
  ELSE
    RETURN QUERY
      SELECT *
      FROM public.directory_profiles_base
      WHERE
        is_employer        = false
        AND show_in_directory = true
        AND is_deleted     = false
        AND is_active      = true
        AND approval_status = 'approved'::public.profile_approval_status;
  END IF;
END
$function$;

-- Restore original get_directory_profiles (2-arg)
CREATE OR REPLACE FUNCTION public.get_directory_profiles(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS SETOF directory_profiles_base
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT *
  FROM public.directory_profiles_base
  WHERE
    (SELECT role FROM public.profiles WHERE id = auth.uid()) <> 'employer'
    AND is_deleted = false
    AND is_active = true
    AND approval_status = 'approved'
    AND show_in_directory = true
  OFFSET p_offset
  LIMIT p_limit;
$function$;

-- Restore original get_directory_profiles_search
CREATE OR REPLACE FUNCTION public.get_directory_profiles_search(p_search text, p_limit integer, p_offset integer)
 RETURNS SETOF directory_profiles_base
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_role     text    := public.get_user_role();
  v_is_admin boolean := public.app_is_admin();
BEGIN
  IF v_role = 'employer' THEN
    RETURN;
  END IF;

  IF v_is_admin THEN
    RETURN QUERY
      SELECT *
      FROM public.directory_profiles_base dp
      WHERE
        (
          COALESCE(p_search, '') = ''
          OR dp.full_name ILIKE '%' || p_search || '%'
          OR (COALESCE(dp.first_name, '') || ' ' || COALESCE(dp.last_name, '')) ILIKE '%' || p_search || '%'
          OR dp.degree_program     ILIKE '%' || p_search || '%'
          OR dp.department         ILIKE '%' || p_search || '%'
          OR dp.current_job_title  ILIKE '%' || p_search || '%'
          OR dp.company_name       ILIKE '%' || p_search || '%'
          OR dp.location           ILIKE '%' || p_search || '%'
          OR dp.location_city      ILIKE '%' || p_search || '%'
          OR dp.location_country   ILIKE '%' || p_search || '%'
          OR dp.role::text         ILIKE '%' || p_search || '%'
        )
      ORDER BY dp.last_name NULLS LAST, dp.first_name NULLS LAST
      LIMIT p_limit OFFSET p_offset;
  ELSE
    RETURN QUERY
      SELECT *
      FROM public.directory_profiles_base dp
      WHERE
        dp.is_employer = false
        AND dp.show_in_directory = true
        AND dp.is_deleted = false
        AND dp.is_active = true
        AND dp.approval_status = 'approved'::public.profile_approval_status
        AND (
          COALESCE(p_search, '') = ''
          OR dp.full_name ILIKE '%' || p_search || '%'
          OR (COALESCE(dp.first_name, '') || ' ' || COALESCE(dp.last_name, '')) ILIKE '%' || p_search || '%'
          OR dp.degree_program     ILIKE '%' || p_search || '%'
          OR dp.department         ILIKE '%' || p_search || '%'
          OR dp.current_job_title  ILIKE '%' || p_search || '%'
          OR dp.company_name       ILIKE '%' || p_search || '%'
          OR dp.location           ILIKE '%' || p_search || '%'
          OR dp.location_city      ILIKE '%' || p_search || '%'
          OR dp.location_country   ILIKE '%' || p_search || '%'
          OR dp.role::text         ILIKE '%' || p_search || '%'
        )
      ORDER BY dp.last_name NULLS LAST, dp.first_name NULLS LAST
      LIMIT p_limit OFFSET p_offset;
  END IF;
END
$function$;

-- Restore original get_directory_profiles_advanced
CREATE OR REPLACE FUNCTION public.get_directory_profiles_advanced(p_search text, p_graduation_year integer DEFAULT NULL::integer, p_department text DEFAULT NULL::text, p_degree_program text DEFAULT NULL::text, p_current_job_title text DEFAULT NULL::text, p_company_name text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_skills text[] DEFAULT NULL::text[], p_industry text DEFAULT NULL::text, p_limit integer DEFAULT 24, p_offset integer DEFAULT 0, p_sort_field text DEFAULT 'name'::text, p_sort_dir text DEFAULT 'asc'::text)
 RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, skills text[], industry text, total_count bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_role text := public.get_user_role();
  v_sort_f text := lower(coalesce(nullif(p_sort_field,''),'name'));
  v_sort_d text := case when lower(p_sort_dir) in ('asc','desc') then lower(p_sort_dir) else 'asc' end;
  v_search text := nullif(trim(coalesce(p_search,'')),'');
BEGIN
  IF v_role = 'employer' THEN RETURN; END IF;
  RETURN QUERY
  SELECT d.id, d.first_name, d.last_name, d.full_name, d.graduation_year, d.degree_program, d.department,
    d.current_job_title, d.company_name, d.location, d.location_city, d.location_country, d.avatar_url,
    d.role::text, p.skills, p.industry, COUNT(*) OVER () AS total_count
  FROM public.directory_profiles_base d
  JOIN public.profiles p ON p.id = d.id
  WHERE COALESCE(d.is_deleted,false)=false AND COALESCE(d.is_active,true)=true
    AND COALESCE(d.show_in_directory,true)=true
    AND d.approval_status = 'approved'::public.profile_approval_status
    AND d.role <> 'employer'::public.app_role_enum
    AND COALESCE(p.privacy_level,'public') = 'public'
    AND (v_search IS NULL OR d.full_name ILIKE '%'||v_search||'%'
      OR (COALESCE(d.first_name,'')||' '||COALESCE(d.last_name,'')) ILIKE '%'||v_search||'%'
      OR COALESCE(d.degree_program,'') ILIKE '%'||v_search||'%'
      OR COALESCE(d.department,'') ILIKE '%'||v_search||'%'
      OR COALESCE(d.current_job_title,'') ILIKE '%'||v_search||'%'
      OR COALESCE(d.company_name,'') ILIKE '%'||v_search||'%'
      OR COALESCE(d.location,'') ILIKE '%'||v_search||'%'
      OR COALESCE(d.location_city,'') ILIKE '%'||v_search||'%'
      OR COALESCE(d.location_country,'') ILIKE '%'||v_search||'%')
    AND (p.graduation_year = p_graduation_year OR p_graduation_year IS NULL)
    AND (p.department ILIKE '%'||p_department||'%' OR p_department IS NULL)
    AND (p.degree_program ILIKE '%'||p_degree_program||'%' OR p_degree_program IS NULL)
    AND (p.current_job_title ILIKE '%'||p_current_job_title||'%' OR p_current_job_title IS NULL)
    AND (p.company_name ILIKE '%'||p_company_name||'%' OR p_company_name IS NULL)
    AND (p.location ILIKE '%'||p_location||'%' OR p.location_city ILIKE '%'||p_location||'%' OR p.location_country ILIKE '%'||p_location||'%' OR p_location IS NULL)
    AND (p.skills && p_skills OR p_skills IS NULL)
    AND (p.industry ILIKE '%'||p_industry||'%' OR p_industry IS NULL)
  ORDER BY
    CASE WHEN v_sort_f = 'graduation_year' AND v_sort_d = 'asc' THEN d.graduation_year END ASC,
    CASE WHEN v_sort_f = 'graduation_year' AND v_sort_d = 'desc' THEN d.graduation_year END DESC,
    CASE WHEN v_sort_f <> 'graduation_year' AND v_sort_d = 'asc' THEN COALESCE(NULLIF(trim(d.first_name),''),NULLIF(trim(d.full_name),'')) END ASC,
    CASE WHEN v_sort_f <> 'graduation_year' AND v_sort_d = 'desc' THEN COALESCE(NULLIF(trim(d.first_name),''),NULLIF(trim(d.full_name),'')) END DESC,
    COALESCE(NULLIF(trim(d.full_name),''),'') ASC
  LIMIT COALESCE(p_limit,24) OFFSET COALESCE(p_offset,0);
END;
$function$;

-- Restore original get_directory_cards
CREATE OR REPLACE FUNCTION public.get_directory_cards(p_search text, p_limit integer, p_offset integer)
 RETURNS TABLE(id uuid, full_name text, graduation_year integer, degree_program text, department text, current_title text, company_name text, location text, avatar_url text, role app_role_enum, is_employer boolean, connection_status text, connection_pending_side text, is_available_for_mentorship boolean, mentor_status text, mentor_expertise text[], mentor_preferences jsonb)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
WITH base AS (
  SELECT *
  FROM public.get_directory_profiles_search(p_search, p_limit, p_offset)
)
SELECT
  b.id,
  card.full_name,
  b.graduation_year,
  b.degree_program,
  b.department,
  card.current_title,
  b.company_name,
  b.location,
  p.avatar_url,
  b.role,
  b.is_employer,
  conn.status       AS connection_status,
  conn.pending_side AS connection_pending_side,
  md.is_available_for_mentorship,
  md.mentor_status,
  md.expertise      AS mentor_expertise,
  md.mentoring_preferences AS mentor_preferences
FROM base b
JOIN public.profiles p
  ON p.id = b.id
LEFT JOIN public.v_profiles_directory_card       card ON card.id           = b.id
LEFT JOIN public.v_directory_connection_states   conn ON conn.other_user_id = b.id
LEFT JOIN public.mentors_directory               md   ON md.id             = b.id;
$function$;

-- Restore original get_directory_profile
CREATE OR REPLACE FUNCTION public.get_directory_profile(p_id uuid)
 RETURNS TABLE(id uuid, first_name text, last_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, avatar_url text, is_employer boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
         p.department, p.current_job_title, p.company_name, p.location,
         p.avatar_url, (p.role = 'employer') AS is_employer
  FROM public.profiles p
  WHERE p.id = p_id
    AND coalesce(p.is_deleted, false) = false
    AND coalesce(p.show_in_directory, true) = true
    AND p.approval_status = 'approved'
    AND p.is_active = true;
$function$;

-- Restore original get_directory_plan_features
CREATE OR REPLACE FUNCTION public.get_directory_plan_features()
 RETURNS TABLE(feature_key text, enabled boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT key::text, enabled FROM public.feature_flags WHERE key LIKE 'directory_%';
$function$;

-- Restore original get_notifications_paginated
CREATE OR REPLACE FUNCTION public.get_notifications_paginated(p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_is_read boolean DEFAULT NULL::boolean)
 RETURNS SETOF bell_notifications
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select *
  from public.bell_notifications
  where recipient_id = auth.uid()
    and (p_is_read is null or is_read = p_is_read)
  order by created_at desc
  limit least(p_limit, 12)
  offset p_offset;
$function$;

-- Restore original get_unread_notification_count
CREATE OR REPLACE FUNCTION public.get_unread_notification_count()
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT count(*)
  FROM public.bell_notifications
  WHERE recipient_id = auth.uid()
    AND is_read = false;
$function$;

-- Restore original admin_set_job_approval (3-arg)
CREATE OR REPLACE FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean DEFAULT false)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.admin_set_job_approval(p_job_id, p_approved, p_rejected, NULL::text);
$function$;

-- Restore original admin_set_job_approval (4-arg)
CREATE OR REPLACE FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean DEFAULT false, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_uid        uuid := auth.uid();
  v_role       text := get_user_role(v_uid);
  v_old_status public.approval_status;
  v_new_status public.approval_status;
BEGIN
  IF v_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Not allowed'
      USING errcode = '42501';
  END IF;

  IF p_approved AND p_rejected THEN
    RAISE EXCEPTION 'Job cannot be both approved and rejected';
  END IF;

  SELECT approval_status
  INTO v_old_status
  FROM public.jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found'
      USING errcode = 'P0001';
  END IF;

  IF p_approved AND NOT p_rejected THEN
    v_new_status := 'approved';
  ELSIF p_rejected THEN
    v_new_status := 'rejected';
  ELSE
    v_new_status := 'pending';
  END IF;

  UPDATE public.jobs
  SET
    approval_status = v_new_status,
    is_active = CASE
                  WHEN v_new_status = 'approved'
                    THEN coalesce(is_active, TRUE)
                  ELSE FALSE
                END,
    reviewed_by = v_uid,
    reviewed_at = now()
  WHERE id = p_job_id;

  INSERT INTO public.activity_logs (id, profile_id, action, entity_type, entity_id, details)
  VALUES (
    gen_random_uuid(),
    v_uid,
    'job_approval',
    'job',
    p_job_id::text,
    jsonb_build_object(
      'approved',            p_approved,
      'rejected',            p_rejected,
      'old_approval_status', v_old_status,
      'new_approval_status', v_new_status,
      'reason',              p_reason
    )
  );
END;
$function$;

-- Restore original admin_delete_job
CREATE OR REPLACE FUNCTION public.admin_delete_job(p_job_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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

  begin delete from public.job_applications where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_bookmarks where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_views where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_skills where job_id = p_job_id; exception when undefined_table then null; end;

  delete from public.jobs where id = p_job_id;
end;
$function$;

-- Restore original admin_delete_event
CREATE OR REPLACE FUNCTION public.admin_delete_event(p_event_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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

  begin delete from public.event_rsvps where event_id = p_event_id; exception when undefined_table then null; end;
  begin delete from public.event_groups where event_id = p_event_id; exception when undefined_table then null; end;
  begin delete from public.event_feedback where event_id = p_event_id; exception when undefined_table then null; end;
  begin delete from public.event_comments where event_id = p_event_id; exception when undefined_table then null; end;

  delete from public.events where id = p_event_id;
end;
$function$;

-- Restore original admin_moderate_group
CREATE OR REPLACE FUNCTION public.admin_moderate_group(p_group_id uuid, p_action text, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_platform_admin boolean;
  v_is_super_admin    boolean;
  v_creator_id        uuid;
  v_group_name        text;
BEGIN
  v_is_platform_admin := public.is_platform_admin(auth.uid());
  v_is_super_admin    := public.fc_is_super_admin();

  IF NOT v_is_platform_admin THEN
    RAISE EXCEPTION 'Only admins can moderate groups'
      USING ERRCODE = '42501';
  END IF;

  SELECT created_by, name INTO v_creator_id, v_group_name
  FROM public.groups
  WHERE id = p_group_id;

  IF v_creator_id IS NULL THEN
    RAISE EXCEPTION 'Group not found'
      USING ERRCODE = '22023';
  END IF;

  IF p_action = 'approve' THEN
    UPDATE public.groups
    SET is_approved = true,
        is_rejected = false,
        approval_status = 'approved'::public.approval_status,
        reviewed_by = auth.uid(),
        reviewed_at = now(),
        review_notes = NULL
    WHERE id = p_group_id;

    PERFORM public.create_group_notification_once(
      'group_approved',
      v_creator_id,
      p_group_id,
      auth.uid(),
      format('Your group %s has been approved', v_group_name),
      'Group approved',
      '/groups/' || p_group_id::text,
      300
    );

  ELSIF p_action = 'reject' THEN
    UPDATE public.groups
    SET is_approved = false,
        is_rejected = true,
        approval_status = 'rejected'::public.approval_status,
        reviewed_by = auth.uid(),
        reviewed_at = now(),
        rejection_reason = p_reason,
        review_notes = p_reason
    WHERE id = p_group_id;

    PERFORM public.create_group_notification_once(
      'group_rejected',
      v_creator_id,
      p_group_id,
      auth.uid(),
      COALESCE(p_reason, format('Your group %s has been rejected', v_group_name)),
      'Group rejected',
      '/groups/' || p_group_id::text,
      300
    );

  ELSIF p_action = 'archive' THEN
    UPDATE public.groups
    SET is_archived = true
    WHERE id = p_group_id;

  ELSIF p_action = 'unarchive' THEN
    UPDATE public.groups
    SET is_archived = false
    WHERE id = p_group_id;

  ELSIF p_action = 'delete' THEN
    IF NOT v_is_super_admin THEN
      RAISE EXCEPTION 'Only super_admin can delete groups'
        USING ERRCODE = '42501';
    END IF;

    DELETE FROM public.groups
    WHERE id = p_group_id;

  ELSE
    RAISE EXCEPTION 'Unknown action %', p_action
      USING ERRCODE = '22023';
  END IF;
END;
$function$;

-- Restore original admin_review_group
CREATE OR REPLACE FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not public.is_platform_admin(auth.uid()) then
    raise exception 'Not authorized';
  end if;

  if p_action = 'approve' then
    update public.groups
      set is_approved = true,
          is_rejected = false,
          approved_by = auth.uid(),
          review_notes = p_notes,
          updated_at = now()
    where id = p_group_id;

  elsif p_action = 'reject' then
    update public.groups
      set is_approved = false,
          is_rejected = true,
          approved_by = auth.uid(),
          rejection_reason = coalesce(p_notes,''),
          updated_at = now()
    where id = p_group_id;

  elsif p_action = 'reset' then
    update public.groups
      set is_approved = false,
          is_rejected = false,
          approved_by = null,
          review_notes = null,
          rejection_reason = null,
          updated_at = now()
    where id = p_group_id;
  else
    raise exception 'Invalid action';
  end if;
end;
$function$;

-- Restore original admin_set_group_approval
CREATE OR REPLACE FUNCTION public.admin_set_group_approval(p_group_id uuid, p_status text, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not public.is_admin_like() then
    raise exception 'Only Admin/Super Admin can change approval status';
  end if;

  if p_status not in ('approved','rejected') then
    raise exception 'Invalid status (approved|rejected only)';
  end if;

  update public.groups g
     set approval_status  = p_status,
         is_approved      = (p_status = 'approved'),
         is_rejected      = (p_status = 'rejected'),
         rejection_reason = case when p_status='rejected' then coalesce(p_reason,'') else null end,
         reviewed_by      = auth.uid(),
         reviewed_at      = now()
   where g.id = p_group_id;
end;
$function$;

-- Restore original admin_delete_group_post
CREATE OR REPLACE FUNCTION public.admin_delete_group_post(p_post_id uuid, p_admin_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_post record;
  v_group_id uuid;
  v_is_admin boolean;
  v_is_platform_admin boolean;
begin
  if auth.uid() is null then
    return jsonb_build_object('success', false, 'error', 'Not authenticated');
  end if;

  if p_admin_id is not null and p_admin_id <> auth.uid() then
    return jsonb_build_object(
      'success', false,
      'error', 'Unauthorized: admin identity mismatch',
      'code', 'IDENTITY_MISMATCH'
    );
  end if;

  select * into v_post
  from public.group_posts
  where id = p_post_id;

  if v_post is null then
    return jsonb_build_object('success', false, 'error', 'Post not found');
  end if;

  v_group_id := v_post.group_id;

  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and role in ('admin', 'super_admin')
  ) into v_is_platform_admin;

  if v_is_platform_admin then
    v_is_admin := true;
  else
    select exists (
      select 1 from public.group_memberships
      where group_id = v_group_id
        and user_id = auth.uid()
        and role in ('owner', 'admin')
        and status = 'approved'
    ) into v_is_admin;
  end if;

  if not v_is_admin then
    return jsonb_build_object(
      'success', false,
      'error', 'Only platform admins or group admins can delete posts',
      'code', 'NOT_ADMIN'
    );
  end if;

  update public.group_posts
  set deleted_at = now(),
      deleted_by = auth.uid(),
      updated_at = now()
  where id = p_post_id;

  insert into public.activity_logs (
    user_id, action, entity_type, entity_id, metadata
  ) values (
    auth.uid(),
    'admin_deleted_post',
    'group_post',
    p_post_id,
    jsonb_build_object(
      'group_id', v_group_id,
      'original_author_id', v_post.user_id,
      'deleted_at', now(),
      'reason', 'Admin moderation'
    )
  );

  return jsonb_build_object(
    'success', true,
    'message', 'Post deleted by admin',
    'post_id', p_post_id,
    'group_id', v_group_id
  );
exception when others then
  return jsonb_build_object('success', false, 'error', sqlerrm);
end;
$function$;

-- Restore original admin_update_mentor_status
CREATE OR REPLACE FUNCTION public.admin_update_mentor_status(p_user_id uuid, p_status text, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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

  select lower(role::text) into v_current_user_role
  from public.profiles
  where id = v_current_user_id;

  if v_current_user_role is null then
    raise exception 'profile_not_found';
  end if;

  if v_current_user_role not in ('admin', 'super_admin') then
    raise exception 'not_authorized';
  end if;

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

  update public.profiles
     set mentor_status = lower(p_status),
         is_mentor = (lower(p_status) = 'approved'),
         updated_at = now()
   where id = p_user_id;

  if not found then
    raise exception 'profile_not_found';
  end if;

  update public.mentors
     set status = lower(p_status),
         updated_at = now()
   where user_id = p_user_id;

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
    p_reason,
    jsonb_build_object('target_user_id', p_user_id, 'target_role', v_target_role)
  );
end;
$function$;

-- Restore original admin_update_mentee_status
CREATE OR REPLACE FUNCTION public.admin_update_mentee_status(p_user_id uuid, p_status text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
$function$;

-- Restore original admin_message_reports_paginated
CREATE OR REPLACE FUNCTION public.admin_message_reports_paginated(p_status text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, reporter_id uuid, reporter_name text, reporter_email text, message_id uuid, message_body text, message_sender_id uuid, message_created_at timestamp with time zone, thread_id uuid, reason text, details text, status text, resolved_by uuid, resolver_name text, resolution_notes text, created_at timestamp with time zone, resolved_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id UUID := auth.uid();
  rec RECORD;
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE profiles.id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR rec IN
    SELECT
      r.id AS r_id,
      r.reporter_id AS r_reporter_id,
      rp.full_name AS r_reporter_name,
      rp.email AS r_reporter_email,
      r.message_id AS r_message_id,
      LEFT(m.body, 200) AS r_message_body,
      m.sender_id AS r_message_sender_id,
      m.created_at AS r_message_created_at,
      r.thread_id AS r_thread_id,
      r.reason AS r_reason,
      r.details AS r_details,
      r.status AS r_status,
      r.resolved_by AS r_resolved_by,
      resp.full_name AS r_resolver_name,
      r.resolution_notes AS r_resolution_notes,
      r.created_at AS r_created_at,
      r.resolved_at AS r_resolved_at
    FROM public.reported_messages r
    LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
    LEFT JOIN public.dm_messages m ON m.id = r.message_id
    LEFT JOIN public.profiles resp ON resp.id = r.resolved_by
    WHERE
      (p_status IS NULL OR r.status = p_status)
      AND (
        p_search IS NULL
        OR r.reason ILIKE '%' || p_search || '%'
        OR r.details ILIKE '%' || p_search || '%'
        OR rp.full_name ILIKE '%' || p_search || '%'
        OR rp.email ILIKE '%' || p_search || '%'
      )
    ORDER BY r.created_at DESC
    LIMIT p_limit
    OFFSET p_offset
  LOOP
    id := rec.r_id;
    reporter_id := rec.r_reporter_id;
    reporter_name := rec.r_reporter_name;
    reporter_email := rec.r_reporter_email;
    message_id := rec.r_message_id;
    message_body := rec.r_message_body;
    message_sender_id := rec.r_message_sender_id;
    message_created_at := rec.r_message_created_at;
    thread_id := rec.r_thread_id;
    reason := rec.r_reason;
    details := rec.r_details;
    status := rec.r_status;
    resolved_by := rec.r_resolved_by;
    resolver_name := rec.r_resolver_name;
    resolution_notes := rec.r_resolution_notes;
    created_at := rec.r_created_at;
    resolved_at := rec.r_resolved_at;
    RETURN NEXT;
  END LOOP;
END;
$function$;

-- Restore original admin_resolve_message_report
CREATE OR REPLACE FUNCTION public.admin_resolve_message_report(p_report_id uuid, p_status text, p_notes text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id UUID := auth.uid();
  v_valid_statuses TEXT[] := ARRAY['under_review', 'resolved', 'dismissed'];
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  IF NOT (p_status = ANY(v_valid_statuses)) THEN
    RAISE EXCEPTION 'Invalid status. Must be one of: under_review, resolved, dismissed';
  END IF;

  UPDATE public.reported_messages
  SET
    status = p_status,
    resolved_by = v_admin_id,
    resolution_notes = p_notes,
    resolved_at = NOW(),
    updated_at = NOW()
  WHERE id = p_report_id;
END;
$function$;

-- Restore original admin_bulk_resolve_message_reports
CREATE OR REPLACE FUNCTION public.admin_bulk_resolve_message_reports(p_report_ids uuid[], p_status text, p_notes text DEFAULT NULL::text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id UUID := auth.uid();
  v_valid_statuses TEXT[] := ARRAY['under_review', 'resolved', 'dismissed'];
  v_count INTEGER := 0;
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  IF NOT (p_status = ANY(v_valid_statuses)) THEN
    RAISE EXCEPTION 'Invalid status. Must be one of: under_review, resolved, dismissed';
  END IF;

  UPDATE public.reported_messages
  SET
    status = p_status,
    resolved_by = v_admin_id,
    resolution_notes = COALESCE(p_notes, resolution_notes),
    resolved_at = NOW(),
    updated_at = NOW()
  WHERE id = ANY(p_report_ids)
    AND status IN ('open', 'under_review');

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$function$;

-- Restore original admin_export_message_reports
CREATE OR REPLACE FUNCTION public.admin_export_message_reports(p_status text DEFAULT NULL::text, p_search text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, reporter_email text, reporter_name text, reason text, details text, message_body text, message_sender_email text, status text, created_at timestamp with time zone, resolved_at timestamp with time zone, resolver_name text, resolution_notes text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id UUID := auth.uid();
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE profiles.id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    r.id,
    rp.email AS reporter_email,
    rp.full_name AS reporter_name,
    r.reason,
    r.details,
    LEFT(m.body, 500) AS message_body,
    sp.email AS message_sender_email,
    r.status,
    r.created_at,
    r.resolved_at,
    resp.full_name AS resolver_name,
    r.resolution_notes
  FROM public.reported_messages r
  LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
  LEFT JOIN public.dm_messages m ON m.id = r.message_id
  LEFT JOIN public.profiles sp ON sp.id = m.sender_id
  LEFT JOIN public.profiles resp ON resp.id = r.resolved_by
  WHERE
    (p_status IS NULL OR r.status = p_status)
    AND (
      p_search IS NULL
      OR r.reason ILIKE '%' || p_search || '%'
      OR r.details ILIKE '%' || p_search || '%'
      OR rp.full_name ILIKE '%' || p_search || '%'
      OR rp.email ILIKE '%' || p_search || '%'
    )
  ORDER BY r.created_at DESC;
END;
$function$;

-- Restore original admin_list_support_tickets
CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(p_status text DEFAULT NULL::text, p_module text DEFAULT NULL::text, p_severity text DEFAULT NULL::text, p_assigned_to uuid DEFAULT NULL::uuid, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS SETOF support_tickets
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
$function$;

-- Restore original admin_assign_support_ticket
CREATE OR REPLACE FUNCTION public.admin_assign_support_ticket(p_ticket_id uuid, p_assigned_to uuid DEFAULT NULL::uuid)
 RETURNS support_tickets
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
$function$;

-- Restore original admin_update_support_ticket_status
CREATE OR REPLACE FUNCTION public.admin_update_support_ticket_status(p_ticket_id uuid, p_new_status text, p_reason text DEFAULT NULL::text)
 RETURNS support_tickets
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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

  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    p_ticket_id, v_caller, v_old_status, p_new_status, p_reason
  );

  RETURN v_ticket;
END;
$function$;

COMMIT;
