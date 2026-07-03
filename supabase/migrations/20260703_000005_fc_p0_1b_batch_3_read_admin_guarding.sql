-- ============================================================================
-- FC-P0-1B Batch 3: Read/Admin RPC Guarding + Information-Leakage Closure
-- Description: Adds feature-flag guards to read/admin RPCs and direct table
--              exposure paths discovered after Batch 1, Batch 2, and Batch 2X.
-- Date: 2026-07-03
-- Scope: Non-production ForgeCircle project only
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Feature-flag leakage closure
-- ---------------------------------------------------------------------------

-- Helper: identify feature flags that should not be exposed to ordinary users
CREATE OR REPLACE FUNCTION public.is_internal_feature_flag(p_key text)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public'
AS $$
  SELECT p_key = ANY (ARRAY[
    'admin_console_enabled',
    'outcome_evidence_center_enabled',
    'advanced_analytics_enabled',
    'analytics_enabled',
    'ai_features_enabled',
    'mentor_match_ai_enabled',
    'audit_siem_export_enabled',
    'data_export_enabled',
    'export_control_enabled',
    'export_rate_limit_enabled',
    'export_daily_limit_super_admin',
    'saml_sso_enabled',
    'scim_provisioning_enabled',
    'sso_enabled',
    'subprocessor_registry_enabled',
    'mock_payments_enabled',
    'payments_mock_mode_enabled',
    'multi_tenant_enabled',
    'breach_workflow_enabled',
    'daily_security_health_report_enabled',
    'consent_management_enabled',
    'cookie_consent_enabled',
    'gdpr_rights_enabled',
    'privacy_center_enabled',
    'retention_policy_enabled',
    'ip_rate_limiting_enabled',
    'api_versioning_enabled',
    'foreign_donations_enabled',
    'tax_benefit_enabled',
    'white_label_enabled',
    'custom_branding_enabled',
    'provider_payments_enabled',
    'payment_provider_enabled',
    'placement_module_enabled',
    'alumni_giving_mock_mode_enabled',
    'alumni_giving_analytics_export_enabled',
    'alumni_giving_audit_siem_export_enabled',
    'support_assistant_enabled',
    'auth_enabled',
    'health_check_enabled',
    'profiles_enabled'
  ]);
$$;

-- get_feature_flags: return all flags to admins/super_admins; filter internal
-- flags for ordinary authenticated users.
CREATE OR REPLACE FUNCTION public.get_feature_flags()
RETURNS TABLE(key text, enabled boolean)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF public.app_is_admin() THEN
    RETURN QUERY SELECT ff.key, ff.enabled FROM public.feature_flags ff;
  ELSE
    RETURN QUERY
    SELECT ff.key, ff.enabled
    FROM public.feature_flags ff
    WHERE NOT public.is_internal_feature_flag(ff.key);
  END IF;
END;
$$;

-- Restrict direct SELECT on feature_flags to admin/super_admin only.
-- The get_feature_flags RPC remains the normal read path for all users.
DROP POLICY IF EXISTS feature_flags_read_all_authenticated ON public.feature_flags;
CREATE POLICY feature_flags_read_admin_only
  ON public.feature_flags
  FOR SELECT
  TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

-- ---------------------------------------------------------------------------
-- 2. Directory RPC guards
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
  p_search text,
  p_limit integer,
  p_offset integer
)
RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, approval_status text, is_active boolean, is_deleted boolean, show_in_directory boolean, total_count bigint)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  -- FC-P0-1B: directory module flag guard
  SELECT public.require_feature_flag('directory_enabled');
  SELECT * FROM public.get_directory_profiles_secure(p_search, p_limit, p_offset, 'name', 'asc');
$$;

CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
  p_search text,
  p_limit integer,
  p_offset integer,
  p_sort_field text,
  p_sort_dir text
)
RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, approval_status text, is_active boolean, is_deleted boolean, show_in_directory boolean, total_count bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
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
  -- FC-P0-1B: directory module flag guard
  PERFORM public.require_feature_flag('directory_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.get_directory_profiles()
RETURNS SETOF directory_profiles_base
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_role     text    := public.get_user_role();
  v_is_admin boolean := public.app_is_admin();
BEGIN
  -- FC-P0-1B: directory module flag guard
  PERFORM public.require_feature_flag('directory_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.get_directory_profiles(
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS SETOF directory_profiles_base
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  -- FC-P0-1B: directory module flag guard
  SELECT public.require_feature_flag('directory_enabled');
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
$$;

CREATE OR REPLACE FUNCTION public.get_directory_profiles_search(
  p_search text,
  p_limit integer,
  p_offset integer
)
RETURNS SETOF directory_profiles_base
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_role     text    := public.get_user_role();
  v_is_admin boolean := public.app_is_admin();
BEGIN
  -- FC-P0-1B: directory module flag guard
  PERFORM public.require_feature_flag('directory_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.get_directory_profiles_advanced(
  p_search text,
  p_graduation_year integer DEFAULT NULL::integer,
  p_department text DEFAULT NULL::text,
  p_degree_program text DEFAULT NULL::text,
  p_current_job_title text DEFAULT NULL::text,
  p_company_name text DEFAULT NULL::text,
  p_location text DEFAULT NULL::text,
  p_skills text[] DEFAULT NULL::text[],
  p_industry text DEFAULT NULL::text,
  p_limit integer DEFAULT 24,
  p_offset integer DEFAULT 0,
  p_sort_field text DEFAULT 'name'::text,
  p_sort_dir text DEFAULT 'asc'::text
)
RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, skills text[], industry text, total_count bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_role text := public.get_user_role();
  v_sort_f text := lower(coalesce(nullif(p_sort_field,''),'name'));
  v_sort_d text := case when lower(p_sort_dir) in ('asc','desc') then lower(p_sort_dir) else 'asc' end;
  v_search text := nullif(trim(coalesce(p_search,'')),'');
BEGIN
  -- FC-P0-1B: directory module flag guard
  PERFORM public.require_feature_flag('directory_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.get_directory_cards(
  p_search text,
  p_limit integer,
  p_offset integer
)
RETURNS TABLE(id uuid, full_name text, graduation_year integer, degree_program text, department text, current_title text, company_name text, location text, avatar_url text, role app_role_enum, is_employer boolean, connection_status text, connection_pending_side text, is_available_for_mentorship boolean, mentor_status text, mentor_expertise text[], mentor_preferences jsonb)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  -- FC-P0-1B: directory module flag guard
  SELECT public.require_feature_flag('directory_enabled');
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
$$;

CREATE OR REPLACE FUNCTION public.get_directory_profile(p_id uuid)
RETURNS TABLE(id uuid, first_name text, last_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, avatar_url text, is_employer boolean)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  -- FC-P0-1B: directory module flag guard
  SELECT public.require_feature_flag('directory_enabled');
  SELECT p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
         p.department, p.current_job_title, p.company_name, p.location,
         p.avatar_url, (p.role = 'employer') AS is_employer
  FROM public.profiles p
  WHERE p.id = p_id
    AND coalesce(p.is_deleted, false) = false
    AND coalesce(p.show_in_directory, true) = true
    AND p.approval_status = 'approved'
    AND p.is_active = true;
$$;

CREATE OR REPLACE FUNCTION public.get_directory_plan_features()
RETURNS TABLE(feature_key text, enabled boolean)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  -- FC-P0-1B: directory module flag guard
  SELECT public.require_feature_flag('directory_enabled');
  SELECT key::text, enabled FROM public.feature_flags WHERE key LIKE 'directory_%';
$$;

-- ---------------------------------------------------------------------------
-- 3. Messaging direct-write guards (DB-side bypass closure)
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.trg_block_dm_message_when_disabled()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags
    WHERE key = 'messaging_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Direct messaging is not enabled';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_block_dm_message_when_disabled ON public.dm_messages;
CREATE TRIGGER trg_block_dm_message_when_disabled
  BEFORE INSERT ON public.dm_messages
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_block_dm_message_when_disabled();

CREATE OR REPLACE FUNCTION public.trg_block_dm_thread_when_disabled()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags
    WHERE key = 'messaging_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Direct messaging is not enabled';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_block_dm_thread_when_disabled ON public.dm_threads;
CREATE TRIGGER trg_block_dm_thread_when_disabled
  BEFORE INSERT ON public.dm_threads
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_block_dm_thread_when_disabled();

-- ---------------------------------------------------------------------------
-- 4. Notification read guards
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_notifications_paginated(
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_is_read boolean DEFAULT NULL::boolean
)
RETURNS SETOF bell_notifications
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  -- FC-P0-1B: notifications module flag guard
  PERFORM public.require_feature_flag('notifications_enabled');

  RETURN QUERY
  SELECT *
  FROM public.bell_notifications
  WHERE recipient_id = auth.uid()
    AND (p_is_read is null or is_read = p_is_read)
  ORDER BY created_at desc
  LIMIT least(p_limit, 12)
  OFFSET p_offset;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_unread_notification_count()
RETURNS bigint
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  -- FC-P0-1B: notifications module flag guard
  PERFORM public.require_feature_flag('notifications_enabled');

  RETURN (
    SELECT count(*)
    FROM public.bell_notifications
    WHERE recipient_id = auth.uid()
      AND is_read = false
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 5. Admin RPC module guards (only where module mapping is clear)
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.admin_set_job_approval(
  p_job_id uuid,
  p_approved boolean,
  p_rejected boolean DEFAULT false
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  -- FC-P0-1B: jobs module flag guard
  PERFORM public.require_feature_flag('jobs_enabled');
  PERFORM public.admin_set_job_approval(p_job_id, p_approved, p_rejected, NULL::text);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_set_job_approval(
  p_job_id uuid,
  p_approved boolean,
  p_rejected boolean DEFAULT false,
  p_reason text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_uid        uuid := auth.uid();
  v_role       text := get_user_role(v_uid);
  v_old_status public.approval_status;
  v_new_status public.approval_status;
BEGIN
  -- FC-P0-1B: jobs module flag guard
  PERFORM public.require_feature_flag('jobs_enabled');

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
  ELSIF p_rejected AND NOT p_approved THEN
    v_new_status := 'rejected';
  ELSE
    v_new_status := v_old_status;
  END IF;

  UPDATE public.jobs
  SET approval_status = v_new_status,
      is_approved = (v_new_status = 'approved'),
      is_rejected = (v_new_status = 'rejected'),
      rejection_reason = CASE WHEN v_new_status = 'rejected' THEN p_reason ELSE NULL END,
      reviewed_by = v_uid,
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_job_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) VALUES (
    v_uid,
    CASE WHEN p_approved THEN 'approve_job' WHEN p_rejected THEN 'reject_job' ELSE 'review_job' END,
    'job',
    p_job_id,
    CASE WHEN p_approved THEN 'Admin approved job' WHEN p_rejected THEN 'Admin rejected job' ELSE 'Admin reviewed job' END,
    jsonb_build_object(
      'previous_status', v_old_status::text,
      'new_status', v_new_status::text,
      'reason', p_reason
    )
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_delete_job(p_job_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
declare
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_job record;
begin
  -- FC-P0-1B: jobs module flag guard
  PERFORM public.require_feature_flag('jobs_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.admin_delete_event(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
declare
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
begin
  -- FC-P0-1B: events module flag guard
  PERFORM public.require_feature_flag('events_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.admin_moderate_group(
  p_group_id uuid,
  p_action text,
  p_reason text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_is_platform_admin boolean;
  v_is_super_admin    boolean;
  v_creator_id        uuid;
  v_group_name        text;
BEGIN
  -- FC-P0-1B: groups module flag guard
  PERFORM public.require_feature_flag('groups_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.admin_review_group(
  p_group_id uuid,
  p_action text,
  p_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
begin
  -- FC-P0-1B: groups module flag guard
  PERFORM public.require_feature_flag('groups_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.admin_set_group_approval(
  p_group_id uuid,
  p_status text,
  p_reason text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
begin
  -- FC-P0-1B: groups module flag guard
  PERFORM public.require_feature_flag('groups_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.admin_delete_group_post(
  p_post_id uuid,
  p_admin_id uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
declare
  v_post record;
  v_group_id uuid;
  v_is_admin boolean;
  v_is_platform_admin boolean;
begin
  -- FC-P0-1B: groups module flag guard
  PERFORM public.require_feature_flag('groups_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.admin_update_mentor_status(
  p_user_id uuid,
  p_status text,
  p_reason text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
declare
  v_current_user_id uuid := auth.uid();
  v_current_user_role text;
  v_target_role text;
  v_old_mentor_status text;
begin
  -- FC-P0-1B: mentorship module flag guard
  PERFORM public.require_feature_flag('mentorship_enabled');

  if p_user_id is null then
    raise exception 'p_user_id is required';
  end if;

  if p_status is null or p_status = '' then
    raise exception 'p_status is required';
  end if;

  if v_current_user_id is null then
    raise exception 'not_authenticated';
  end if;

  select role into v_current_user_role from public.profiles where id = v_current_user_id;
  select role into v_target_role from public.profiles where id = p_user_id;

  if v_current_user_role not in ('admin', 'super_admin') then
    raise exception 'not_authorized';
  end if;

  select lower(coalesce(mentor_status, ''))
  into v_old_mentor_status
  from public.profiles
  where id = p_user_id;

  update public.profiles
     set mentor_status = lower(p_status),
         updated_at = now()
   where id = p_user_id;

  if not found then
    raise exception 'profile_not_found';
  end if;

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
    jsonb_build_object('target_user_id', p_user_id, 'reason', p_reason)
  );
end;
$$;

CREATE OR REPLACE FUNCTION public.admin_update_mentee_status(
  p_user_id uuid,
  p_status text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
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
  -- FC-P0-1B: mentorship module flag guard
  PERFORM public.require_feature_flag('mentorship_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.admin_message_reports_paginated(
  p_status text DEFAULT NULL::text,
  p_search text DEFAULT NULL::text,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(id uuid, reporter_id uuid, reporter_name text, reporter_email text, message_id uuid, message_body text, message_sender_id uuid, message_created_at timestamp with time zone, thread_id uuid, reason text, details text, status text, resolved_by uuid, resolver_name text, resolution_notes text, created_at timestamp with time zone, resolved_at timestamp with time zone)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
BEGIN
  -- FC-P0-1B: messaging module flag guard
  PERFORM public.require_feature_flag('messaging_enabled');

  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    r.id,
    r.reporter_id,
    rp.full_name AS reporter_name,
    rp.email AS reporter_email,
    r.message_id,
    m.body AS message_body,
    m.sender_id AS message_sender_id,
    m.created_at AS message_created_at,
    m.thread_id,
    r.reason,
    r.details,
    r.status,
    r.resolved_by,
    ap.full_name AS resolver_name,
    r.resolution_notes,
    r.created_at,
    r.resolved_at
  FROM public.reported_messages r
  JOIN public.dm_messages m ON m.id = r.message_id
  LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
  LEFT JOIN public.profiles ap ON ap.id = r.resolved_by
  WHERE (p_status IS NULL OR r.status = p_status)
    AND (
      p_search IS NULL OR p_search = ''
      OR rp.full_name ILIKE '%' || p_search || '%'
      OR rp.email ILIKE '%' || p_search || '%'
      OR m.body ILIKE '%' || p_search || '%'
      OR r.reason ILIKE '%' || p_search || '%'
    )
  ORDER BY r.created_at DESC
  LIMIT p_limit OFFSET p_offset;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_resolve_message_report(
  p_report_id uuid,
  p_status text,
  p_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
BEGIN
  -- FC-P0-1B: messaging module flag guard
  PERFORM public.require_feature_flag('messaging_enabled');

  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  UPDATE public.reported_messages
  SET status = p_status,
      resolved_by = v_admin_id,
      resolution_notes = p_notes,
      resolved_at = NOW(),
      updated_at = NOW()
  WHERE id = p_report_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_bulk_resolve_message_reports(
  p_report_ids uuid[],
  p_status text,
  p_notes text DEFAULT NULL::text
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_valid_statuses TEXT[] := ARRAY['under_review', 'resolved', 'dismissed'];
  v_count INTEGER := 0;
BEGIN
  -- FC-P0-1B: messaging module flag guard
  PERFORM public.require_feature_flag('messaging_enabled');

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
$$;

CREATE OR REPLACE FUNCTION public.admin_export_message_reports(
  p_status text DEFAULT NULL::text,
  p_search text DEFAULT NULL::text
)
RETURNS TABLE(id uuid, reporter_email text, reporter_name text, reason text, details text, message_body text, message_sender_email text, status text, created_at timestamp with time zone, resolved_at timestamp with time zone, resolver_name text, resolution_notes text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
BEGIN
  -- FC-P0-1B: messaging module flag guard
  PERFORM public.require_feature_flag('messaging_enabled');

  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_admin_id AND role IN ('admin', 'super_admin')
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
    m.body AS message_body,
    sp.email AS message_sender_email,
    r.status,
    r.created_at,
    r.resolved_at,
    ap.full_name AS resolver_name,
    r.resolution_notes
  FROM public.reported_messages r
  JOIN public.dm_messages m ON m.id = r.message_id
  LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
  LEFT JOIN public.profiles sp ON sp.id = m.sender_id
  LEFT JOIN public.profiles ap ON ap.id = r.resolved_by
  WHERE (p_status IS NULL OR r.status = p_status)
    AND (
      p_search IS NULL OR p_search = ''
      OR rp.full_name ILIKE '%' || p_search || '%'
      OR rp.email ILIKE '%' || p_search || '%'
      OR m.body ILIKE '%' || p_search || '%'
      OR r.reason ILIKE '%' || p_search || '%'
    )
  ORDER BY r.created_at DESC;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(
  p_status text DEFAULT NULL::text,
  p_module text DEFAULT NULL::text,
  p_severity text DEFAULT NULL::text,
  p_assigned_to uuid DEFAULT NULL::uuid,
  p_search text DEFAULT NULL::text,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS SETOF support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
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

  -- FC-P0-1B: admin console flag guard (support tickets are part of admin console)
  PERFORM public.require_feature_flag('admin_console_enabled');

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

CREATE OR REPLACE FUNCTION public.admin_assign_support_ticket(
  p_ticket_id uuid,
  p_assigned_to uuid DEFAULT NULL::uuid
)
RETURNS support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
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

  -- FC-P0-1B: admin console flag guard
  PERFORM public.require_feature_flag('admin_console_enabled');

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

CREATE OR REPLACE FUNCTION public.admin_update_support_ticket_status(
  p_ticket_id uuid,
  p_new_status text,
  p_reason text DEFAULT NULL::text
)
RETURNS support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_is_admin boolean;
  v_ticket public.support_tickets;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: admin only' USING ERRCODE = '42501';
  END IF;

  -- FC-P0-1B: admin console flag guard
  PERFORM public.require_feature_flag('admin_console_enabled');

  UPDATE public.support_tickets
  SET status = p_new_status,
      resolution_notes = COALESCE(p_reason, resolution_notes),
      updated_at = now()
  WHERE id = p_ticket_id
  RETURNING * INTO v_ticket;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_ticket;
END;
$$;

-- Re-apply EXECUTE grants for replaced functions
GRANT EXECUTE ON FUNCTION public.get_feature_flags() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_secure(text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_secure(text, integer, integer, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles(integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_search(text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_advanced(text, integer, text, text, text, text, text, text[], text, integer, integer, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_cards(text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profile(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_plan_features() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_notifications_paginated(integer, integer, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_unread_notification_count() TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_delete_job(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_delete_event(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_moderate_group(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_review_group(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_set_group_approval(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_delete_group_post(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_update_mentee_status(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_message_reports_paginated(text, text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_resolve_message_report(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_bulk_resolve_message_reports(uuid[], text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_export_message_reports(text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_list_support_tickets(text, text, text, uuid, text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_assign_support_ticket(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_update_support_ticket_status(uuid, text, text) TO authenticated;

COMMIT;
