-- ============================================================
-- Migration: Employer/Job Feature Flag Gates
-- Date: 2026-08-06 18:00
-- Purpose: Add require_feature_flag checks to ALL job/employer/company RPCs
--          so features don't break when customized packages are created.
--          Also: remove require_plan_tier from job alerts (mandatory in base),
--          fix alumni_directory_public to exclude employers,
--          clean employer role of alumni features,
--          add missing feature flags,
--          add job_alerts + job_applications to Alumni Connect base,
--          create Employer Portal add-on package.
-- ============================================================

-- ============================================================
-- PART 1: Add missing feature flags
-- ============================================================

INSERT INTO feature_flags (key, enabled) VALUES
  ('privacy_center_pro_enabled', true),
  ('event_feedback_enabled', true)
ON CONFLICT (key) DO NOTHING;

-- ============================================================
-- PART 2: Add feature flag checks to RPCs missing them
-- ============================================================

-- 2a. job_apply() — add jobs_enabled + job_applications_enabled
CREATE OR REPLACE FUNCTION public.job_apply(p_job_id uuid, p_resume_path text, p_cover_letter text DEFAULT NULL::text)
 RETURNS job_applications
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_user_id uuid := auth.uid(); v_job record; v_existing job_applications; v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('jobs_enabled');
  PERFORM require_feature_flag('job_applications_enabled');

  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  SELECT * INTO v_job FROM jobs WHERE id = p_job_id AND is_approved = true AND is_active = true AND tenant_id = v_tenant;
  IF NOT FOUND THEN RAISE EXCEPTION 'Job not found or not active' USING ERRCODE = 'P0002'; END IF;
  SELECT * INTO v_existing FROM job_applications WHERE job_id = p_job_id AND applicant_id = v_user_id AND tenant_id = v_tenant;
  IF FOUND THEN RAISE EXCEPTION 'Already applied to this job' USING ERRCODE = '23505'; END IF;
  INSERT INTO job_applications (job_id, applicant_id, resume_path, cover_letter, status, tenant_id) VALUES (p_job_id, v_user_id, p_resume_path, p_cover_letter, 'pending', v_tenant) RETURNING * INTO v_existing;
  RETURN v_existing;
END;
$function$;

-- 2b. set_application_status() — add jobs_enabled + job_applications_enabled
CREATE OR REPLACE FUNCTION public.set_application_status(p_application_id uuid, p_status text, p_notes text DEFAULT NULL::text, p_rejection_reason text DEFAULT NULL::text, p_internal_notes text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
    v_job_title TEXT;
BEGIN
    PERFORM require_feature_flag('jobs_enabled');
    PERFORM require_feature_flag('job_applications_enabled');

    IF v_user_id IS NULL THEN RAISE EXCEPTION 'Not authenticated'; END IF;
    SELECT ja.applicant_id, j.id, ja.status, j.title INTO v_applicant_id, v_job_id, v_old_status, v_job_title
    FROM job_applications ja JOIN jobs j ON ja.job_id = j.id AND j.tenant_id = current_tenant_id()
    WHERE ja.id = p_application_id AND ja.tenant_id = current_tenant_id();
    IF v_job_id IS NULL THEN RAISE EXCEPTION 'Application not found'; END IF;
    IF NOT app_can_manage_job_applications(v_job_id, v_user_id) AND NOT is_site_admin() THEN RAISE EXCEPTION 'Not authorized'; END IF;
    IF NOT is_valid_status_transition(v_old_status, p_status) THEN RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_status USING ERRCODE = 'P0001'; END IF;
    IF p_status = v_old_status THEN RETURN; END IF;
    UPDATE job_applications SET status = p_status, rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END, internal_notes = COALESCE(p_internal_notes, internal_notes), last_status_changed_at = NOW(), status_changed_by = v_user_id, updated_at = NOW() WHERE id = p_application_id AND tenant_id = current_tenant_id();
    IF p_status NOT IN ('submitted', 'applied') AND v_applicant_id IS NOT NULL THEN
        INSERT INTO notifications (recipient_id, type, title, message, link, metadata, created_at, tenant_id) VALUES (v_applicant_id, 'job_application_status_change', 'Application Status Updated', format('Status: %s', p_status), '/my-applications', jsonb_build_object('application_id', p_application_id, 'new_status', p_status, 'has_rejection_reason', p_rejection_reason IS NOT NULL), NOW(), current_tenant_id());
    END IF;
    INSERT INTO activity_logs (profile_id, action, entity_type, entity_id, details, created_at, tenant_id) VALUES (v_user_id, 'update_application_status', 'job_application', p_application_id::text, jsonb_build_object('old_status', v_old_status, 'new_status', p_status), NOW(), current_tenant_id());
    INSERT INTO job_application_audit (application_id, job_id, applicant_id, actor_id, actor_role, source, old_status, new_status, reason, metadata, tenant_id) VALUES (p_application_id, v_job_id, v_applicant_id, v_user_id, COALESCE(get_user_role(v_user_id), 'employer'), 'employer_single', v_old_status, p_status, COALESCE(p_rejection_reason, p_notes), jsonb_build_object('job_title', v_job_title, 'has_rejection_reason', p_rejection_reason IS NOT NULL, 'has_internal_notes', p_internal_notes IS NOT NULL), current_tenant_id());
END;
$function$;

-- 2c. withdraw_application() — add jobs_enabled + job_applications_enabled
CREATE OR REPLACE FUNCTION public.withdraw_application(p_application_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_app record;
  v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('jobs_enabled');
  PERFORM require_feature_flag('job_applications_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT * INTO v_app FROM job_applications
  WHERE id = p_application_id
    AND applicant_id = v_user_id
    AND tenant_id = v_tenant;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  UPDATE job_applications
  SET status = 'withdrawn', updated_at = now()
  WHERE id = p_application_id AND tenant_id = v_tenant;

  RETURN jsonb_build_object('success', true, 'message', 'Application withdrawn');
END;
$function$;

-- 2d. bulk_set_application_status() — add jobs_enabled + job_applications_enabled
CREATE OR REPLACE FUNCTION public.bulk_set_application_status(p_application_ids uuid[], p_status text, p_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_user_id UUID := auth.uid();
    v_app_id UUID; v_job_id UUID; v_applicant_id UUID; v_old_status TEXT; v_job_title TEXT;
    v_succeeded_ids UUID[] := '{}'; v_failed_ids UUID[] := '{}'; v_failed_errors TEXT[] := '{}';
    v_success_count INT := 0; v_fail_count INT := 0;
BEGIN
    PERFORM require_feature_flag('jobs_enabled');
    PERFORM require_feature_flag('job_applications_enabled');

    IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated', 'succeeded_count', 0, 'failed_count', 0); END IF;
    IF p_status NOT IN ('submitted', 'under_review', 'shortlisted', 'interviewing', 'offered', 'hired', 'rejected', 'withdrawn') THEN RETURN jsonb_build_object('success', false, 'error', 'Invalid status value', 'succeeded_count', 0, 'failed_count', COALESCE(array_length(p_application_ids, 1), 0)); END IF;
    IF array_length(p_application_ids, 1) IS NULL OR array_length(p_application_ids, 1) = 0 THEN RETURN jsonb_build_object('success', true, 'message', 'No applications to update', 'succeeded_count', 0, 'failed_count', 0, 'succeeded_ids', v_succeeded_ids, 'failed_ids', v_failed_ids); END IF;
    FOREACH v_app_id IN ARRAY p_application_ids LOOP
      BEGIN
        SELECT ja.job_id, ja.applicant_id, ja.status, j.title INTO v_job_id, v_applicant_id, v_old_status, v_job_title
        FROM job_applications ja JOIN jobs j ON j.id = ja.job_id AND j.tenant_id = current_tenant_id()
        WHERE ja.id = v_app_id AND ja.tenant_id = current_tenant_id();
        IF v_job_id IS NULL THEN v_failed_ids := array_append(v_failed_ids, v_app_id); v_failed_errors := array_append(v_failed_errors, 'Application not found'); v_fail_count := v_fail_count + 1; CONTINUE; END IF;
        IF NOT app_can_manage_job_applications(v_job_id, v_user_id) THEN v_failed_ids := array_append(v_failed_ids, v_app_id); v_failed_errors := array_append(v_failed_errors, 'Not authorized to update this application'); v_fail_count := v_fail_count + 1; CONTINUE; END IF;
        IF NOT is_valid_status_transition(v_old_status, p_status) THEN v_failed_ids := array_append(v_failed_ids, v_app_id); v_failed_errors := array_append(v_failed_errors, format('Invalid status transition from %s to %s', v_old_status, p_status)); v_fail_count := v_fail_count + 1; CONTINUE; END IF;
        IF p_status = v_old_status THEN v_succeeded_ids := array_append(v_succeeded_ids, v_app_id); v_success_count := v_success_count + 1; CONTINUE; END IF;
        UPDATE job_applications SET status = p_status, updated_at = now(), last_status_changed_at = now(), status_changed_by = v_user_id WHERE id = v_app_id AND tenant_id = current_tenant_id();
        IF p_status NOT IN ('submitted', 'applied') AND v_applicant_id IS NOT NULL THEN
          INSERT INTO notifications (recipient_id, type, title, message, link, metadata, created_at, tenant_id) VALUES (v_applicant_id, 'job_application_status_change', 'Application Status Updated', format('Status: %s', p_status), '/my-applications', jsonb_build_object('application_id', v_app_id, 'new_status', p_status, 'job_id', v_job_id, 'bulk_update', true), NOW(), current_tenant_id());
        END IF;
        INSERT INTO activity_logs (profile_id, action, entity_type, entity_id, details, created_at, tenant_id) VALUES (v_user_id, 'bulk_update_application_status', 'job_application', v_app_id::text, jsonb_build_object('old_status', v_old_status, 'new_status', p_status, 'job_id', v_job_id, 'bulk_update', true), NOW(), current_tenant_id());
        INSERT INTO job_application_audit (application_id, job_id, applicant_id, actor_id, actor_role, source, old_status, new_status, reason, metadata, tenant_id) VALUES (v_app_id, v_job_id, v_applicant_id, v_user_id, COALESCE(get_user_role(v_user_id), 'employer'), 'employer_bulk', v_old_status, p_status, p_notes, jsonb_build_object('bulk_update', true, 'job_title', v_job_title), current_tenant_id());
        v_succeeded_ids := array_append(v_succeeded_ids, v_app_id); v_success_count := v_success_count + 1;
      EXCEPTION WHEN OTHERS THEN v_failed_ids := array_append(v_failed_ids, v_app_id); v_failed_errors := array_append(v_failed_errors, SQLERRM); v_fail_count := v_fail_count + 1; END;
    END LOOP;
    RETURN jsonb_build_object('success', true, 'succeeded_count', v_success_count, 'failed_count', v_fail_count, 'succeeded_ids', v_succeeded_ids, 'failed_ids', v_failed_ids, 'failed_errors', v_failed_errors);
END;
$function$;

-- 2e. set_admin_job_application_status() — add jobs_enabled + job_applications_enabled
CREATE OR REPLACE FUNCTION public.set_admin_job_application_status(p_application_id uuid, p_status text, p_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id uuid := auth.uid();
  v_current_status text;
BEGIN
  PERFORM require_feature_flag('jobs_enabled');
  PERFORM require_feature_flag('job_applications_enabled');

  -- Admin check
  IF NOT public.is_admin_like(v_caller_id) THEN
    RAISE EXCEPTION 'Unauthorized: Admin access required' USING ERRCODE = '42501';
  END IF;

  -- Get current status
  SELECT status INTO v_current_status FROM public.job_applications WHERE id = p_application_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  -- Update status
  UPDATE public.job_applications
  SET status = p_status,
      notes = COALESCE(p_notes, notes),
      updated_at = now()
  WHERE id = p_application_id;

  -- Log to audit
  INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by, tenant_id)
  SELECT 'job_applications', p_application_id, 'UPDATE',
         jsonb_build_object('old_status', v_current_status, 'new_status', p_status, 'notes', p_notes),
         v_caller_id, COALESCE(current_tenant_id(), '00000000-0000-0000-0000-000000000001')
  WHERE EXISTS (SELECT 1 FROM public.job_applications WHERE id = p_application_id);

  RETURN jsonb_build_object('success', true);
END;
$function$;

-- 2f. get_applications_for_job_v2() — convert SQL→plpgsql, add jobs_enabled + applicant_tracking
CREATE OR REPLACE FUNCTION public.get_applications_for_job_v2(p_job_id uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, applicant_id uuid, job_id uuid, status text, created_at timestamp with time zone, applicant_name text, applicant_email text, resume_url text, rejection_reason text, employer_internal_notes text, total_count bigint, placement_status text, placement_drive_id uuid)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  PERFORM require_feature_flag('jobs_enabled');
  PERFORM require_feature_flag('applicant_tracking');

  RETURN QUERY
  WITH role_name AS (
    SELECT COALESCE(
      NULLIF(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
      NULLIF(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
      'alumni'
    ) AS r
  ),
  owner_ok AS (
    SELECT 1
    FROM jobs j, role_name rn
    WHERE j.id = p_job_id
      AND j.tenant_id = current_tenant_id()
      AND (
        rn.r IN ('admin','super_admin','placement_officer')
        OR j.created_by = auth.uid()
        OR j.posted_by = auth.uid()
        OR j.user_id = auth.uid()
      )
  ),
  base AS (
    SELECT
      a.id, a.applicant_id, a.job_id, a.status, a.created_at, a.resume_url,
      a.rejection_reason,
      a.employer_internal_notes,
      a.placement_status,
      a.placement_drive_id,
      COALESCE(p.full_name, concat_ws(' ', p.first_name, p.last_name)) AS applicant_name,
      p.email AS applicant_email_raw
    FROM job_applications a
    JOIN owner_ok ok ON true
    JOIN profiles p ON p.id = a.applicant_id AND p.tenant_id = current_tenant_id()
    WHERE a.job_id = p_job_id
      AND a.tenant_id = current_tenant_id()
  ),
  total AS (
    SELECT count(*) AS cnt FROM base
  )
  SELECT
    b.id,
    b.applicant_id,
    b.job_id,
    b.status,
    b.created_at,
    b.applicant_name,
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.applicant_email_raw END AS applicant_email,
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.resume_url END AS resume_url,
    b.rejection_reason,
    b.employer_internal_notes,
    t.cnt AS total_count,
    b.placement_status,
    b.placement_drive_id
  FROM base b
  CROSS JOIN total t
  ORDER BY b.created_at DESC
  LIMIT p_limit
  OFFSET p_offset;
END;
$function$;

-- 2g. toggle_job_bookmark() — add jobs_enabled
CREATE OR REPLACE FUNCTION public.toggle_job_bookmark(p_job_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_exists boolean;
  v_count integer;
  v_max_bookmarks integer := 3;
  v_tenant_id uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('jobs_enabled');

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM job_bookmarks
    WHERE user_id = auth.uid() AND job_id = p_job_id AND tenant_id = v_tenant_id
  ) INTO v_exists;

  IF v_exists THEN
    DELETE FROM job_bookmarks
    WHERE user_id = auth.uid() AND job_id = p_job_id AND tenant_id = v_tenant_id;
    RETURN FALSE;
  ELSE
    SELECT count(*) INTO v_count
    FROM job_bookmarks
    WHERE user_id = auth.uid() AND tenant_id = v_tenant_id;

    IF v_count >= v_max_bookmarks THEN
      RAISE EXCEPTION 'Bookmark limit reached. You can only bookmark up to % jobs.', v_max_bookmarks
        USING ERRCODE = 'P0003';
    END IF;

    INSERT INTO job_bookmarks(user_id, job_id, tenant_id)
    VALUES (auth.uid(), p_job_id, v_tenant_id)
    ON CONFLICT (job_id, user_id) DO NOTHING;

    RETURN TRUE;
  END IF;
END;
$function$;

-- 2h. toggle_job_visibility() — add jobs_enabled
CREATE OR REPLACE FUNCTION public.toggle_job_visibility(p_job_id uuid, p_is_active boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_is_owner boolean;
  v_existing_job jobs%ROWTYPE;
BEGIN
  PERFORM require_feature_flag('jobs_enabled');

  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  SELECT * INTO v_existing_job FROM jobs WHERE id = p_job_id;
  IF v_existing_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  v_is_admin := fc_is_admin();
  v_is_owner := (v_existing_job.posted_by = v_user_id OR v_existing_job.created_by = v_user_id OR v_existing_job.user_id = v_user_id);

  IF NOT v_is_admin AND NOT v_is_owner THEN
    RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to modify this job');
  END IF;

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
$function$;

-- 2i. disable_job_secure() — add jobs_enabled
CREATE OR REPLACE FUNCTION public.disable_job_secure(p_job_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_owner UUID;
  v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('jobs_enabled');

  SELECT COALESCE(posted_by, created_by) INTO v_owner
  FROM jobs
  WHERE id = p_job_id
    AND tenant_id = v_tenant;

  IF v_owner IS NULL THEN RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0001'; END IF;
  IF v_owner <> auth.uid() AND NOT app_is_admin_of(auth.uid()) THEN RAISE EXCEPTION 'Not authorized to disable this job' USING ERRCODE = '42501'; END IF;
  UPDATE jobs SET status = 'closed', updated_at = NOW(), disable_reason = p_reason
  WHERE id = p_job_id
    AND tenant_id = v_tenant;
END;
$function$;

-- 2j. admin_delete_job() — add jobs_enabled
CREATE OR REPLACE FUNCTION public.admin_delete_job(p_job_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_tenant uuid := current_tenant_id();
  v_job_title text;
BEGIN
  PERFORM require_feature_flag('jobs_enabled');

  IF NOT check_admin_rate_limit('admin_delete_job', 20, 60) THEN
    RAISE EXCEPTION 'Rate limit exceeded for admin actions. Please slow down.' USING ERRCODE = '42901';
  END IF;
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501'; END IF;
  IF NOT app_is_admin_of(auth.uid()) AND NOT is_platform_admin() THEN
    RAISE EXCEPTION 'Admin access required to delete jobs' USING ERRCODE = '42501';
  END IF;
  IF is_data_action_blocked() THEN
    RAISE EXCEPTION 'Data actions blocked for support agents' USING ERRCODE = '42501';
  END IF;
  SELECT job_title INTO v_job_title FROM jobs WHERE id = p_job_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0002'; END IF;
  DELETE FROM jobs WHERE id = p_job_id;
  INSERT INTO admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (auth.uid(), 'delete_job', 'job', p_job_id, 'Admin deleted job',
    jsonb_build_object('job_title', v_job_title), v_tenant);
END;
$function$;

-- 2k. ensure_employer_company() — add companies_enabled
CREATE OR REPLACE FUNCTION public.ensure_employer_company()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_actor_id  uuid;
  v_company_id uuid;
  v_name       text;
  v_logo       text;
  v_email      text;
  v_role       text;
BEGIN
  PERFORM require_feature_flag('companies_enabled');

  v_actor_id := auth.uid();

  IF v_actor_id IS NULL THEN
    RAISE EXCEPTION 'ensure_employer_company() requires an authenticated user (auth.uid() is null).';
  END IF;

  SELECT p.primary_role::text INTO v_role FROM profiles p WHERE p.id = v_actor_id;
  IF v_role IS NULL OR v_role <> 'employer' THEN
    RAISE EXCEPTION 'ensure_employer_company() requires employer role. Caller role: %', COALESCE(v_role, 'null');
  END IF;

  SELECT p.company_name, p.avatar_url, p.email
  INTO v_name, v_logo, v_email
  FROM profiles p
  WHERE p.id = v_actor_id;

  SELECT id INTO v_company_id FROM companies WHERE created_by = v_actor_id ORDER BY created_at LIMIT 1;

  IF v_company_id IS NULL THEN
    IF v_name IS NULL OR btrim(v_name) = '' THEN
      IF v_email IS NOT NULL AND btrim(v_email) <> '' THEN
        v_name := split_part(v_email, '@', 1);
      ELSE
        RAISE EXCEPTION 'Cannot determine company name: profile.company_name is null and profile.email is null for user %', v_actor_id;
      END IF;
    END IF;

    IF v_name IS NULL OR btrim(v_name) = '' THEN
      RAISE EXCEPTION 'Company name cannot be null or empty for user %', v_actor_id;
    END IF;

    INSERT INTO companies(name, logo_url, created_by)
    VALUES (v_name, v_logo, v_actor_id)
    RETURNING id INTO v_company_id;
  ELSE
    IF v_logo IS NOT NULL AND btrim(v_logo) <> '' THEN
      UPDATE companies SET logo_url = COALESCE(logo_url, v_logo) WHERE id = v_company_id;
    END IF;
  END IF;

  RETURN v_company_id;
END;
$function$;

-- 2l. add_company_team_member() — add companies_enabled
CREATE OR REPLACE FUNCTION public.add_company_team_member(p_company_id uuid, p_user_email text, p_role text DEFAULT 'member'::text, p_permissions jsonb DEFAULT '{"edit_jobs": false, "view_jobs": true, "view_applications": true, "manage_applications": false}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_role TEXT;
  v_target_user_id UUID;
  v_company_id UUID;
  v_result JSONB;
  v_tenant_id uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('companies_enabled');

  IF p_role NOT IN ('owner', 'admin', 'member', 'viewer') THEN
    RAISE EXCEPTION 'Invalid role: %', p_role;
  END IF;

  SELECT ctm.company_id, ctm.role INTO v_company_id, v_caller_role
  FROM company_team_members ctm
  WHERE ctm.user_id = v_caller_id AND ctm.is_active = true AND ctm.tenant_id = v_tenant_id
  LIMIT 1;

  IF v_company_id IS NULL THEN
    RAISE EXCEPTION 'You are not a member of any company team';
  END IF;

  IF v_caller_role NOT IN ('owner', 'admin') THEN
    RAISE EXCEPTION 'Only company owners and admins can add team members';
  END IF;

  IF p_company_id IS NOT NULL AND p_company_id != v_company_id THEN
    RAISE EXCEPTION 'You can only add members to your own company';
  END IF;

  SELECT id INTO v_target_user_id
  FROM profiles
  WHERE email = lower(p_user_email) AND tenant_id = v_tenant_id;

  IF v_target_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'User not found with that email');
  END IF;

  IF EXISTS (
    SELECT 1 FROM company_team_members
    WHERE company_id = v_company_id AND user_id = v_target_user_id AND tenant_id = v_tenant_id
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'User is already a team member');
  END IF;

  INSERT INTO company_team_members (
    company_id, user_id, role, permissions, invited_by, joined_at, tenant_id
  ) VALUES (
    v_company_id, v_target_user_id, p_role, p_permissions, v_caller_id, now(), v_tenant_id
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Team member added successfully',
    'user_id', v_target_user_id
  );
END;
$function$;

-- 2m. save_employer_pipeline_stages() — add companies_enabled + job_portal_ats
CREATE OR REPLACE FUNCTION public.save_employer_pipeline_stages(p_company_id uuid, p_stages jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_user_id uuid := auth.uid(); v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('companies_enabled');
  PERFORM require_feature_flag('job_portal_ats');

  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF;
  IF NOT EXISTS (SELECT 1 FROM companies c WHERE c.id = p_company_id AND c.tenant_id = v_tenant) THEN RETURN jsonb_build_object('success', false, 'error', 'Company not found in your tenant'); END IF;
  DELETE FROM employer_pipeline_stages WHERE company_id = p_company_id AND tenant_id = v_tenant;
  INSERT INTO employer_pipeline_stages (company_id, stages, tenant_id) VALUES (p_company_id, p_stages, v_tenant);
  RETURN jsonb_build_object('success', true, 'company_id', p_company_id);
END;
$function$;

-- 2n. request_connection_for_job() — add jobs_enabled
CREATE OR REPLACE FUNCTION public.request_connection_for_job(p_job_id uuid)
 RETURNS TABLE(connection_id uuid, status text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_owner uuid;
  v_id uuid;
  v_status text;
  v_tenant uuid := current_tenant_id();
begin
  PERFORM require_feature_flag('jobs_enabled');

  if auth.uid() is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  select j.posted_by
  into v_owner
  from jobs j
  where j.id = p_job_id
    and j.tenant_id = v_tenant;

  if v_owner is null or v_owner = auth.uid() then
    raise exception 'Invalid or self connection' using errcode = 'P0001';
  end if;

  insert into connections as c (requester_id, recipient_id, status, tenant_id)
  values (auth.uid(), v_owner, 'pending', v_tenant)
  on conflict do nothing
  returning c.id, c.status into v_id, v_status;

  if v_id is null then
    select c.id, c.status
    into v_id, v_status
    from connections c
    where c.requester_id = auth.uid()
      and c.recipient_id = v_owner
      and c.tenant_id = v_tenant
    limit 1;
  end if;

  return query select v_id, v_status;
end;
$function$;

-- 2o. delete_job_alert() — add job_alerts_enabled
CREATE OR REPLACE FUNCTION public.delete_job_alert(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  PERFORM require_feature_flag('job_alerts_enabled');
  DELETE FROM job_alerts WHERE id = p_id AND user_id = auth.uid();
END;
$function$;

-- ============================================================
-- PART 3: Add conditional employer_jobs_enabled check to job create/update
-- ============================================================

-- 3a. create_job_validated() — add conditional employer_jobs_enabled for non-admins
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
  -- FC-P0-1B: feature-flag gate
  PERFORM require_feature_flag('jobs_enabled');

  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  v_tenant_id := current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'No active tenant selected');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM tenant_memberships
    WHERE user_id = v_user_id AND tenant_id = v_tenant_id AND is_active = true
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'You are not an active member of the selected tenant');
  END IF;

  IF is_user_blocked(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked');
  END IF;

  v_is_admin := fc_is_admin();
  v_is_employer_approved := fc_is_employer_approved(v_user_id);

  IF NOT v_is_admin AND NOT v_is_employer_approved THEN
    RETURN jsonb_build_object('success', false, 'error', 'You must be an approved employer to post jobs');
  END IF;

  -- Employers (non-admins) need the employer_jobs_enabled flag
  IF NOT v_is_admin THEN
    PERFORM require_feature_flag('employer_jobs_enabled');
  END IF;

  IF NOT check_job_posting_rate_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Maximum 10 jobs per day.');
  END IF;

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

  v_company_id_str := trim(p_job_data->>'company_id');
  IF v_company_id_str IS NOT NULL AND v_company_id_str != '' THEN
    BEGIN
      v_company_id := v_company_id_str::uuid;
    EXCEPTION WHEN OTHERS THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid company ID');
    END;

    IF NOT EXISTS (
      SELECT 1 FROM companies
      WHERE id = v_company_id AND tenant_id = v_tenant_id
    ) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Company not found in selected tenant');
    END IF;
  END IF;

  v_location := trim(p_job_data->>'location');
  v_job_type := lower(trim(p_job_data->>'job_type'));
  v_description := trim(p_job_data->>'description');
  v_requirements := trim(p_job_data->>'requirements');
  v_salary_range := trim(p_job_data->>'salary_range');

  v_salary_min := (p_job_data->>'salary_min')::bigint;
  v_salary_max := (p_job_data->>'salary_max')::bigint;

  IF v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary');
  END IF;

  v_application_url := trim(p_job_data->>'application_url');
  IF v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT is_safe_url(v_application_url) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:');
    END IF;
  END IF;

  BEGIN
    v_deadline := (p_job_data->>'deadline')::timestamptz;
  EXCEPTION WHEN OTHERS THEN
    v_deadline := NULL;
  END;

  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"'))
    INTO v_skills
    FROM jsonb_array_elements_text(p_job_data->'skills') elem
    WHERE trim(elem) != '';
  END IF;

  v_contact_name := trim(p_job_data->>'contact_name');
  v_contact_email := trim(p_job_data->>'contact_email');
  v_contact_phone := trim(p_job_data->>'contact_phone');
  v_logo_url := trim(p_job_data->>'logo_url');

  IF v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format');
    END IF;
  END IF;

  INSERT INTO jobs (
    title, company_name, company_id, location, job_type, description, requirements,
    salary_range, salary_min, salary_max, application_url, deadline,
    application_deadline, skills, contact_name, contact_email, contact_phone,
    logo_url, posted_by, created_by, tenant_id, is_active, is_approved, status
  ) VALUES (
    v_title, v_company_name, v_company_id, v_location, v_job_type, v_description, v_requirements,
    v_salary_range, v_salary_min, v_salary_max, v_application_url, v_deadline,
    v_deadline, v_skills, v_contact_name, v_contact_email, v_contact_phone,
    v_logo_url, v_user_id, v_user_id, v_tenant_id, true,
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
$function$;

-- 3b. update_job_validated() — add conditional employer_jobs_enabled for non-admins
CREATE OR REPLACE FUNCTION public.update_job_validated(p_job_id uuid, p_job_data jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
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
  -- FC-P0-1B: feature-flag gate
  PERFORM require_feature_flag('jobs_enabled');

  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  IF is_user_blocked(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked');
  END IF;

  SELECT * INTO v_existing_job FROM jobs WHERE id = p_job_id;
  IF v_existing_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  v_tenant_id := current_tenant_id();

  IF NOT fc_tenant_visible(v_existing_job.tenant_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found or access denied');
  END IF;

  v_is_admin := fc_is_admin();
  v_is_owner := (v_existing_job.posted_by = v_user_id OR v_existing_job.created_by = v_user_id OR v_existing_job.user_id = v_user_id);

  IF NOT v_is_admin AND NOT v_is_owner THEN
    RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to edit this job');
  END IF;

  -- Employers (non-admins) need the employer_jobs_enabled flag
  IF NOT v_is_admin THEN
    PERFORM require_feature_flag('employer_jobs_enabled');
  END IF;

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

  v_salary_min := CASE WHEN p_job_data ? 'salary_min' THEN (p_job_data->>'salary_min')::bigint ELSE v_existing_job.salary_min END;
  v_salary_max := CASE WHEN p_job_data ? 'salary_max' THEN (p_job_data->>'salary_max')::bigint ELSE v_existing_job.salary_max END;

  IF v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary');
  END IF;

  v_application_url := CASE WHEN p_job_data ? 'application_url' THEN trim(p_job_data->>'application_url') ELSE v_existing_job.application_url END;
  IF v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT is_safe_url(v_application_url) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:');
    END IF;
  END IF;

  IF p_job_data ? 'deadline' THEN
    BEGIN
      v_deadline := (p_job_data->>'deadline')::timestamptz;
    EXCEPTION WHEN OTHERS THEN
      v_deadline := v_existing_job.deadline;
    END;
  ELSE
    v_deadline := v_existing_job.deadline;
  END IF;

  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"'))
    INTO v_skills
    FROM jsonb_array_elements_text(p_job_data->'skills') elem
    WHERE trim(elem) != '';
  ELSE
    v_skills := v_existing_job.skills;
  END IF;

  v_contact_name := CASE WHEN p_job_data ? 'contact_name' THEN trim(p_job_data->>'contact_name') ELSE v_existing_job.contact_name END;
  v_contact_email := CASE WHEN p_job_data ? 'contact_email' THEN trim(p_job_data->>'contact_email') ELSE v_existing_job.contact_email END;
  v_contact_phone := CASE WHEN p_job_data ? 'contact_phone' THEN trim(p_job_data->>'contact_phone') ELSE v_existing_job.contact_phone END;
  v_logo_url := CASE WHEN p_job_data ? 'logo_url' THEN trim(p_job_data->>'logo_url') ELSE v_existing_job.logo_url END;

  IF v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format');
    END IF;
  END IF;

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
$function$;

-- ============================================================
-- PART 4: Remove require_plan_tier from job alert functions
--         (job alerts is mandatory in Alumni Connect base package)
-- ============================================================

-- 4a. create_job_alert() — remove require_plan_tier
CREATE OR REPLACE FUNCTION public.create_job_alert(p_alert_name text, p_keywords text[], p_location text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_min_salary integer DEFAULT NULL::integer, p_max_salary integer DEFAULT NULL::integer, p_frequency text DEFAULT 'weekly'::text, p_is_active boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_result UUID;
BEGIN
  PERFORM require_feature_flag('job_alerts_enabled');

  IF (SELECT COUNT(*) FROM job_alerts WHERE user_id = v_user_id AND tenant_id = current_tenant_id()) >= 10 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Maximum 10 job alerts allowed. Delete an existing alert first.');
  END IF;
  INSERT INTO job_alerts (user_id, alert_name, keywords, location, job_type, experience_level, min_salary, max_salary, frequency, is_active, tenant_id)
  VALUES (v_user_id, p_alert_name, p_keywords, p_location, p_job_type, p_experience_level, p_min_salary, p_max_salary, p_frequency, p_is_active, current_tenant_id())
  RETURNING id INTO v_result;
  RETURN jsonb_build_object('success', true, 'alert_id', v_result);
END;
$function$;

-- 4b. update_job_alert() — remove require_plan_tier
CREATE OR REPLACE FUNCTION public.update_job_alert(p_id uuid, p_alert_name text DEFAULT NULL::text, p_keywords text[] DEFAULT NULL::text[], p_location text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_min_salary integer DEFAULT NULL::integer, p_max_salary integer DEFAULT NULL::integer, p_frequency text DEFAULT NULL::text, p_is_active boolean DEFAULT NULL::boolean)
 RETURNS SETOF job_alerts
 LANGUAGE plpgsql
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  PERFORM require_feature_flag('job_alerts_enabled');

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
$function$;

-- ============================================================
-- PART 5: Fix alumni_directory_public view — exclude employers
-- ============================================================

CREATE OR REPLACE VIEW public.alumni_directory_public AS
 SELECT id,
    first_name,
    last_name,
    full_name,
    avatar_url,
    graduation_year,
    degree_program,
    department,
    current_job_title,
    company_name,
    location,
    location_city,
    location_country,
    primary_role AS role,
    bio,
    about,
    headline,
    linkedin_url,
    twitter_url,
    website_url,
    achievements,
    interests,
    skills,
    social_links,
    languages,
    batch_year,
    batch,
    is_mentor,
    is_available_for_mentorship,
    mentor_topics,
    mentorship_topics,
    is_verified,
    verified,
    verified_at,
    created_at,
    updated_at,
    last_seen,
    is_online,
    privacy_level,
    plan,
    CASE primary_role
        WHEN 'alumni'::text THEN 1
        WHEN 'student'::text THEN 2
        ELSE 3
    END AS role_priority
   FROM profiles p
  WHERE COALESCE(is_deleted, false) = false
    AND COALESCE(is_active, true) = true
    AND COALESCE(show_in_directory, true) = true
    AND approval_status = 'approved'::profile_approval_status
    AND primary_role = ANY (ARRAY['alumni'::text, 'student'::text])
    AND tenant_id = current_tenant_id();

-- ============================================================
-- PART 6: Clean up employer role — remove alumni community features
-- ============================================================

DELETE FROM feature_role_permissions
WHERE role = 'employer'
  AND feature_key IN (
    'alumni_directory',
    'alumni_job_posting_for_students',
    'alumni_student_mentorship',
    'mentorship',
    'groups_chapters',
    'groups_enabled',
    'news',
    'news_enabled',
    'job_portal_referral',
    'placement_drives',
    'placement_reports',
    'batch_eligibility',
    'cross_module_analytics'
  );

-- ============================================================
-- PART 7: Add job_alerts_enabled + job_applications_enabled
--         to Alumni Connect base package
-- ============================================================

INSERT INTO package_features (package_id, feature_key)
SELECT p.id, f.feature_key
FROM packages p
CROSS JOIN (VALUES
  ('job_alerts_enabled'),
  ('job_applications_enabled')
) AS f(feature_key)
WHERE p.package_key = 'alumni_connect'
  AND p.is_active = true
  AND NOT EXISTS (
    SELECT 1 FROM package_features pf
    WHERE pf.package_id = p.id AND pf.feature_key = f.feature_key
  );

-- ============================================================
-- PART 8: Create Employer Portal add-on package
-- ============================================================

INSERT INTO packages (
  package_key, display_name, description, package_type,
  tier_order, price_monthly_cents, price_annual_cents, currency,
  is_active, is_custom, is_public, is_default, metadata
) VALUES (
  'employer_portal',
  'Employer Portal',
  'Employer company profiles, job posting with admin approval, and applicant management. Employers can only see and contact applicants who applied to their jobs.',
  'addon',
  5,
  99900,  -- ₹999/month
  999000,  -- ₹9,990/year
  'INR',
  true,
  false,
  true,
  false,
  '{"max_employers": 10}'::jsonb
)
ON CONFLICT (package_key) DO NOTHING;

-- Add features to Employer Portal add-on
INSERT INTO package_features (package_id, feature_key)
SELECT p.id, f.feature_key
FROM packages p
CROSS JOIN (VALUES
  ('employer_jobs_enabled'),
  ('companies_enabled'),
  ('job_portal_ats'),
  ('applicant_tracking'),
  ('job_applications_enabled')
) AS f(feature_key)
WHERE p.package_key = 'employer_portal'
  AND p.is_active = true
  AND NOT EXISTS (
    SELECT 1 FROM package_features pf
    WHERE pf.package_id = p.id AND pf.feature_key = f.feature_key
  );

-- ============================================================
-- PART 9: Add employer role features for the Employer Portal add-on
--         (keep only employer-relevant features)
-- ============================================================

-- Ensure employer role has the right features for the Employer Portal
INSERT INTO feature_role_permissions (feature_key, role, permission_key)
SELECT feature_key, 'employer', 'view'
FROM (VALUES
  ('employer_jobs_enabled'),
  ('companies_enabled'),
  ('job_portal_ats'),
  ('applicant_tracking'),
  ('job_applications_enabled')
) AS f(feature_key)
WHERE NOT EXISTS (
  SELECT 1 FROM feature_role_permissions frp
  WHERE frp.feature_key = f.feature_key AND frp.role = 'employer'
);

-- ============================================================
-- VERIFICATION QUERIES (run after migration to confirm)
-- ============================================================
-- SELECT key, enabled FROM feature_flags WHERE key IN ('privacy_center_pro_enabled','event_feedback_enabled');
-- SELECT pg_get_viewdef('public.alumni_directory_public'::regclass, true);
-- SELECT feature_key, permission_key FROM feature_role_permissions WHERE role = 'employer' ORDER BY feature_key;
-- SELECT p.package_key, p.display_name, p.package_type, p.price_monthly_cents, p.currency FROM packages p WHERE p.package_key = 'employer_portal';
-- SELECT p.package_key, pf.feature_key FROM packages p JOIN package_features pf ON pf.package_id = p.id WHERE p.package_key IN ('alumni_connect','employer_portal') ORDER BY p.package_key, pf.feature_key;
