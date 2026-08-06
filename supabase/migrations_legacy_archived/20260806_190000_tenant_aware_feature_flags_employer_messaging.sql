-- ============================================================
-- Migration: Tenant-Aware Feature Flag Gates + Employer Messaging Restriction
-- Date: 2026-08-06 19:00
-- Purpose: Fix 6 issues found in reverse audit:
--   1. require_feature_flag only checks global — create require_tenant_feature
--   2. Package gaps — add missing features to Placements & Complete Campus
--   3. Employer cold outreach — block employer→alumni messaging without application
--   4. require_plan_tier in messaging — remove
--   5. placements_enabled not tenant-gated — fix
--   6. send_message_to_applicant missing flag check — add
-- ============================================================

-- ============================================================
-- PART 1: Create require_tenant_feature function
--         Checks: global flag → tenant override → tenant entitlements
--         Platform admins bypass tenant checks
-- ============================================================

CREATE OR REPLACE FUNCTION public.require_tenant_feature(p_key text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_tenant_id uuid := current_tenant_id();
  v_global_enabled boolean;
  v_tenant_override_enabled boolean;
  v_has_override boolean := false;
  v_is_catalogued boolean;
  v_is_entitled boolean;
BEGIN
  -- 1. Check global flag
  SELECT enabled INTO v_global_enabled FROM feature_flags WHERE key = p_key;
  IF v_global_enabled IS NOT true THEN
    RAISE EXCEPTION 'Feature % is not enabled', p_key;
  END IF;

  -- 2. Platform admins bypass tenant checks
  IF is_platform_admin(auth.uid()) THEN
    RETURN;
  END IF;

  -- 3. If no tenant context, only global check matters
  IF v_tenant_id IS NULL THEN
    RETURN;
  END IF;

  -- 4. Check tenant_feature_flags for explicit override
  SELECT enabled INTO v_tenant_override_enabled
  FROM tenant_feature_flags
  WHERE tenant_id = v_tenant_id AND flag_key = p_key AND overrides_global = true;

  IF FOUND THEN
    v_has_override := true;
    -- If there's an explicit tenant override, it takes precedence
    IF v_tenant_override_enabled IS NOT true THEN
      RAISE EXCEPTION 'Feature % is disabled for this tenant', p_key;
    END IF;
    RETURN;  -- Explicit override enabled → allow
  END IF;

  -- 5. Check if feature is catalogued (catalogued features need package entitlement)
  SELECT EXISTS (SELECT 1 FROM feature_catalog WHERE feature_key = p_key) INTO v_is_catalogued;

  IF v_is_catalogued THEN
    -- Check tenant entitlements (is this feature in the tenant's active package?)
    SELECT EXISTS (
      SELECT 1
      FROM tenant_entitlements te
      JOIN package_features pf ON pf.package_id = te.package_id
      WHERE te.tenant_id = v_tenant_id
        AND te.is_active = true
        AND (te.expires_at IS NULL OR te.expires_at > now())
        AND pf.feature_key = p_key
        AND pf.is_included = true
    ) INTO v_is_entitled;

    IF NOT v_is_entitled THEN
      RAISE EXCEPTION 'Feature % is not included in your current package', p_key;
    END IF;
  END IF;
END;
$function$;

-- ============================================================
-- PART 2: Fix package gaps — add missing features to Placements & Complete Campus
-- ============================================================

INSERT INTO package_features (package_id, feature_key)
SELECT p.id, f.feature_key
FROM packages p
CROSS JOIN (VALUES
  ('employer_jobs_enabled'),
  ('job_applications_enabled'),
  ('job_alerts_enabled')
) AS f(feature_key)
WHERE p.package_key IN ('placements', 'complete_campus')
  AND p.is_active = true
  AND NOT EXISTS (
    SELECT 1 FROM package_features pf
    WHERE pf.package_id = p.id AND pf.feature_key = f.feature_key
  );

-- ============================================================
-- PART 3: Replace require_feature_flag with require_tenant_feature
--         in ALL job/employer/company RPCs
-- ============================================================

-- 3a. job_apply()
CREATE OR REPLACE FUNCTION public.job_apply(p_job_id uuid, p_resume_path text, p_cover_letter text DEFAULT NULL::text)
 RETURNS job_applications
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_user_id uuid := auth.uid(); v_job record; v_existing job_applications; v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  PERFORM require_tenant_feature('job_applications_enabled');
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  SELECT * INTO v_job FROM jobs WHERE id = p_job_id AND is_approved = true AND is_active = true AND tenant_id = v_tenant;
  IF NOT FOUND THEN RAISE EXCEPTION 'Job not found or not active' USING ERRCODE = 'P0002'; END IF;
  SELECT * INTO v_existing FROM job_applications WHERE job_id = p_job_id AND applicant_id = v_user_id AND tenant_id = v_tenant;
  IF FOUND THEN RAISE EXCEPTION 'Already applied to this job' USING ERRCODE = '23505'; END IF;
  INSERT INTO job_applications (job_id, applicant_id, resume_path, cover_letter, status, tenant_id) VALUES (p_job_id, v_user_id, p_resume_path, p_cover_letter, 'pending', v_tenant) RETURNING * INTO v_existing;
  RETURN v_existing;
END;
$function$;

-- 3b. set_application_status()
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
    PERFORM require_tenant_feature('jobs_enabled');
    PERFORM require_tenant_feature('job_applications_enabled');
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

-- 3c. withdraw_application()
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
  PERFORM require_tenant_feature('jobs_enabled');
  PERFORM require_tenant_feature('job_applications_enabled');
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;
  SELECT * INTO v_app FROM job_applications
  WHERE id = p_application_id AND applicant_id = v_user_id AND tenant_id = v_tenant;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;
  UPDATE job_applications SET status = 'withdrawn', updated_at = now() WHERE id = p_application_id AND tenant_id = v_tenant;
  RETURN jsonb_build_object('success', true, 'message', 'Application withdrawn');
END;
$function$;

-- 3d. bulk_set_application_status()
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
    PERFORM require_tenant_feature('jobs_enabled');
    PERFORM require_tenant_feature('job_applications_enabled');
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

-- 3e. set_admin_job_application_status()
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
  PERFORM require_tenant_feature('jobs_enabled');
  PERFORM require_tenant_feature('job_applications_enabled');
  IF NOT public.is_admin_like(v_caller_id) THEN
    RAISE EXCEPTION 'Unauthorized: Admin access required' USING ERRCODE = '42501';
  END IF;
  SELECT status INTO v_current_status FROM public.job_applications WHERE id = p_application_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;
  UPDATE public.job_applications SET status = p_status, notes = COALESCE(p_notes, notes), updated_at = now() WHERE id = p_application_id;
  INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by, tenant_id)
  SELECT 'job_applications', p_application_id, 'UPDATE',
         jsonb_build_object('old_status', v_current_status, 'new_status', p_status, 'notes', p_notes),
         v_caller_id, COALESCE(current_tenant_id(), '00000000-0000-0000-0000-000000000001')
  WHERE EXISTS (SELECT 1 FROM public.job_applications WHERE id = p_application_id);
  RETURN jsonb_build_object('success', true);
END;
$function$;

-- 3f. get_applications_for_job_v2()
CREATE OR REPLACE FUNCTION public.get_applications_for_job_v2(p_job_id uuid, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, applicant_id uuid, job_id uuid, status text, created_at timestamp with time zone, applicant_name text, applicant_email text, resume_url text, rejection_reason text, employer_internal_notes text, total_count bigint, placement_status text, placement_drive_id uuid)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  PERFORM require_tenant_feature('applicant_tracking');
  RETURN QUERY
  WITH role_name AS (
    SELECT COALESCE(
      NULLIF(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
      NULLIF(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
      'alumni'
    ) AS r
  ),
  owner_ok AS (
    SELECT 1 FROM jobs j, role_name rn
    WHERE j.id = p_job_id AND j.tenant_id = current_tenant_id()
      AND (rn.r IN ('admin','super_admin','placement_officer') OR j.created_by = auth.uid() OR j.posted_by = auth.uid() OR j.user_id = auth.uid())
  ),
  base AS (
    SELECT a.id, a.applicant_id, a.job_id, a.status, a.created_at, a.resume_url,
      a.rejection_reason, a.employer_internal_notes, a.placement_status, a.placement_drive_id,
      COALESCE(p.full_name, concat_ws(' ', p.first_name, p.last_name)) AS applicant_name,
      p.email AS applicant_email_raw
    FROM job_applications a JOIN owner_ok ok ON true
    JOIN profiles p ON p.id = a.applicant_id AND p.tenant_id = current_tenant_id()
    WHERE a.job_id = p_job_id AND a.tenant_id = current_tenant_id()
  ),
  total AS (SELECT count(*) AS cnt FROM base)
  SELECT b.id, b.applicant_id, b.job_id, b.status, b.created_at, b.applicant_name,
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.applicant_email_raw END AS applicant_email,
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.resume_url END AS resume_url,
    b.rejection_reason, b.employer_internal_notes, t.cnt AS total_count, b.placement_status, b.placement_drive_id
  FROM base b CROSS JOIN total t
  ORDER BY b.created_at DESC LIMIT p_limit OFFSET p_offset;
END;
$function$;

-- 3g. toggle_job_bookmark()
CREATE OR REPLACE FUNCTION public.toggle_job_bookmark(p_job_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_exists boolean; v_count integer; v_max_bookmarks integer := 3; v_tenant_id uuid := current_tenant_id();
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  SELECT EXISTS (SELECT 1 FROM job_bookmarks WHERE user_id = auth.uid() AND job_id = p_job_id AND tenant_id = v_tenant_id) INTO v_exists;
  IF v_exists THEN
    DELETE FROM job_bookmarks WHERE user_id = auth.uid() AND job_id = p_job_id AND tenant_id = v_tenant_id;
    RETURN FALSE;
  ELSE
    SELECT count(*) INTO v_count FROM job_bookmarks WHERE user_id = auth.uid() AND tenant_id = v_tenant_id;
    IF v_count >= v_max_bookmarks THEN RAISE EXCEPTION 'Bookmark limit reached. You can only bookmark up to % jobs.', v_max_bookmarks USING ERRCODE = 'P0003'; END IF;
    INSERT INTO job_bookmarks(user_id, job_id, tenant_id) VALUES (auth.uid(), p_job_id, v_tenant_id) ON CONFLICT (job_id, user_id) DO NOTHING;
    RETURN TRUE;
  END IF;
END;
$function$;

-- 3h. toggle_job_visibility()
CREATE OR REPLACE FUNCTION public.toggle_job_visibility(p_job_id uuid, p_is_active boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_user_id uuid; v_is_admin boolean; v_is_owner boolean; v_existing_job jobs%ROWTYPE;
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Authentication required'); END IF;
  SELECT * INTO v_existing_job FROM jobs WHERE id = p_job_id;
  IF v_existing_job.id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Job not found'); END IF;
  v_is_admin := fc_is_admin();
  v_is_owner := (v_existing_job.posted_by = v_user_id OR v_existing_job.created_by = v_user_id OR v_existing_job.user_id = v_user_id);
  IF NOT v_is_admin AND NOT v_is_owner THEN RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to modify this job'); END IF;
  IF p_is_active = true AND v_existing_job.is_rejected = true THEN RETURN jsonb_build_object('success', false, 'error', 'Cannot resume a rejected job'); END IF;
  UPDATE jobs SET is_active = p_is_active, updated_at = now() WHERE id = p_job_id;
  RETURN jsonb_build_object('success', true, 'is_active', p_is_active, 'message', CASE WHEN p_is_active THEN 'Job resumed' ELSE 'Job paused' END);
END;
$function$;

-- 3i. disable_job_secure()
CREATE OR REPLACE FUNCTION public.disable_job_secure(p_job_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_owner UUID; v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  SELECT COALESCE(posted_by, created_by) INTO v_owner FROM jobs WHERE id = p_job_id AND tenant_id = v_tenant;
  IF v_owner IS NULL THEN RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0001'; END IF;
  IF v_owner <> auth.uid() AND NOT app_is_admin_of(auth.uid()) THEN RAISE EXCEPTION 'Not authorized to disable this job' USING ERRCODE = '42501'; END IF;
  UPDATE jobs SET status = 'closed', updated_at = NOW(), disable_reason = p_reason WHERE id = p_job_id AND tenant_id = v_tenant;
END;
$function$;

-- 3j. admin_delete_job()
CREATE OR REPLACE FUNCTION public.admin_delete_job(p_job_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_tenant uuid := current_tenant_id(); v_job_title text;
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  IF NOT check_admin_rate_limit('admin_delete_job', 20, 60) THEN RAISE EXCEPTION 'Rate limit exceeded for admin actions. Please slow down.' USING ERRCODE = '42901'; END IF;
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501'; END IF;
  IF NOT app_is_admin_of(auth.uid()) AND NOT is_platform_admin() THEN RAISE EXCEPTION 'Admin access required to delete jobs' USING ERRCODE = '42501'; END IF;
  IF is_data_action_blocked() THEN RAISE EXCEPTION 'Data actions blocked for support agents' USING ERRCODE = '42501'; END IF;
  SELECT job_title INTO v_job_title FROM jobs WHERE id = p_job_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0002'; END IF;
  DELETE FROM jobs WHERE id = p_job_id;
  INSERT INTO admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (auth.uid(), 'delete_job', 'job', p_job_id, 'Admin deleted job', jsonb_build_object('job_title', v_job_title), v_tenant);
END;
$function$;

-- 3k. admin_set_job_approval() — both overloads
CREATE OR REPLACE FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  PERFORM admin_set_job_approval(p_job_id, p_approved, p_rejected, NULL::text);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean DEFAULT false, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_uid        uuid := auth.uid();
  v_role       text := get_user_role(v_uid);
  v_old_status approval_status;
  v_new_status approval_status;
  v_tenant     uuid := current_tenant_id();
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  IF v_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Not allowed' USING errcode = '42501';
  END IF;
  IF p_approved AND p_rejected THEN
    RAISE EXCEPTION 'Job cannot be both approved and rejected';
  END IF;
  SELECT approval_status INTO v_old_status FROM jobs
  WHERE id = p_job_id AND (tenant_id = v_tenant OR is_platform_admin()) FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Job not found' USING errcode = 'P0001'; END IF;
  IF p_approved AND NOT p_rejected THEN v_new_status := 'approved';
  ELSIF p_rejected AND NOT p_approved THEN v_new_status := 'rejected';
  ELSE v_new_status := v_old_status; END IF;
  UPDATE jobs SET approval_status = v_new_status, is_approved = (v_new_status = 'approved'),
      is_rejected = (v_new_status = 'rejected'),
      rejection_reason = CASE WHEN v_new_status = 'rejected' THEN p_reason ELSE NULL END,
      reviewed_by = v_uid, reviewed_at = now(), updated_at = now()
  WHERE id = p_job_id AND (tenant_id = v_tenant OR is_platform_admin());
  INSERT INTO admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (v_uid, CASE WHEN p_approved THEN 'approve_job' WHEN p_rejected THEN 'reject_job' ELSE 'review_job' END,
    'job', p_job_id, CASE WHEN p_approved THEN 'Admin approved job' WHEN p_rejected THEN 'Admin rejected job' ELSE 'Admin reviewed job' END,
    jsonb_build_object('previous_status', v_old_status::text, 'new_status', v_new_status::text, 'reason', p_reason), v_tenant);
END;
$function$;

-- 3l. ensure_employer_company()
CREATE OR REPLACE FUNCTION public.ensure_employer_company()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_actor_id uuid; v_company_id uuid; v_name text; v_logo text; v_email text; v_role text;
BEGIN
  PERFORM require_tenant_feature('companies_enabled');
  v_actor_id := auth.uid();
  IF v_actor_id IS NULL THEN RAISE EXCEPTION 'ensure_employer_company() requires an authenticated user (auth.uid() is null).'; END IF;
  SELECT p.primary_role::text INTO v_role FROM profiles p WHERE p.id = v_actor_id;
  IF v_role IS NULL OR v_role <> 'employer' THEN RAISE EXCEPTION 'ensure_employer_company() requires employer role. Caller role: %', COALESCE(v_role, 'null'); END IF;
  SELECT p.company_name, p.avatar_url, p.email INTO v_name, v_logo, v_email FROM profiles p WHERE p.id = v_actor_id;
  SELECT id INTO v_company_id FROM companies WHERE created_by = v_actor_id ORDER BY created_at LIMIT 1;
  IF v_company_id IS NULL THEN
    IF v_name IS NULL OR btrim(v_name) = '' THEN
      IF v_email IS NOT NULL AND btrim(v_email) <> '' THEN v_name := split_part(v_email, '@', 1);
      ELSE RAISE EXCEPTION 'Cannot determine company name: profile.company_name is null and profile.email is null for user %', v_actor_id; END IF;
    END IF;
    IF v_name IS NULL OR btrim(v_name) = '' THEN RAISE EXCEPTION 'Company name cannot be null or empty for user %', v_actor_id; END IF;
    INSERT INTO companies(name, logo_url, created_by) VALUES (v_name, v_logo, v_actor_id) RETURNING id INTO v_company_id;
  ELSE
    IF v_logo IS NOT NULL AND btrim(v_logo) <> '' THEN UPDATE companies SET logo_url = COALESCE(logo_url, v_logo) WHERE id = v_company_id; END IF;
  END IF;
  RETURN v_company_id;
END;
$function$;

-- 3m. add_company_team_member()
CREATE OR REPLACE FUNCTION public.add_company_team_member(p_company_id uuid, p_user_email text, p_role text DEFAULT 'member'::text, p_permissions jsonb DEFAULT '{"edit_jobs": false, "view_jobs": true, "view_applications": true, "manage_applications": false}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_caller_id UUID := auth.uid(); v_caller_role TEXT; v_target_user_id UUID; v_company_id UUID; v_result JSONB; v_tenant_id uuid := current_tenant_id();
BEGIN
  PERFORM require_tenant_feature('companies_enabled');
  IF p_role NOT IN ('owner', 'admin', 'member', 'viewer') THEN RAISE EXCEPTION 'Invalid role: %', p_role; END IF;
  SELECT ctm.company_id, ctm.role INTO v_company_id, v_caller_role FROM company_team_members ctm WHERE ctm.user_id = v_caller_id AND ctm.is_active = true AND ctm.tenant_id = v_tenant_id LIMIT 1;
  IF v_company_id IS NULL THEN RAISE EXCEPTION 'You are not a member of any company team'; END IF;
  IF v_caller_role NOT IN ('owner', 'admin') THEN RAISE EXCEPTION 'Only company owners and admins can add team members'; END IF;
  IF p_company_id IS NOT NULL AND p_company_id != v_company_id THEN RAISE EXCEPTION 'You can only add members to your own company'; END IF;
  SELECT id INTO v_target_user_id FROM profiles WHERE email = lower(p_user_email) AND tenant_id = v_tenant_id;
  IF v_target_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'User not found with that email'); END IF;
  IF EXISTS (SELECT 1 FROM company_team_members WHERE company_id = v_company_id AND user_id = v_target_user_id AND tenant_id = v_tenant_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'User is already a team member');
  END IF;
  INSERT INTO company_team_members (company_id, user_id, role, permissions, invited_by, joined_at, tenant_id)
  VALUES (v_company_id, v_target_user_id, p_role, p_permissions, v_caller_id, now(), v_tenant_id);
  RETURN jsonb_build_object('success', true, 'message', 'Team member added successfully', 'user_id', v_target_user_id);
END;
$function$;

-- 3n. save_employer_pipeline_stages()
CREATE OR REPLACE FUNCTION public.save_employer_pipeline_stages(p_company_id uuid, p_stages jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_user_id uuid := auth.uid(); v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_tenant_feature('companies_enabled');
  PERFORM require_tenant_feature('job_portal_ats');
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF;
  IF NOT EXISTS (SELECT 1 FROM companies c WHERE c.id = p_company_id AND c.tenant_id = v_tenant) THEN RETURN jsonb_build_object('success', false, 'error', 'Company not found in your tenant'); END IF;
  DELETE FROM employer_pipeline_stages WHERE company_id = p_company_id AND tenant_id = v_tenant;
  INSERT INTO employer_pipeline_stages (company_id, stages, tenant_id) VALUES (p_company_id, p_stages, v_tenant);
  RETURN jsonb_build_object('success', true, 'company_id', p_company_id);
END;
$function$;

-- 3o. request_connection_for_job()
CREATE OR REPLACE FUNCTION public.request_connection_for_job(p_job_id uuid)
 RETURNS TABLE(connection_id uuid, status text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare v_owner uuid; v_id uuid; v_status text; v_tenant uuid := current_tenant_id();
begin
  PERFORM require_tenant_feature('jobs_enabled');
  if auth.uid() is null then raise exception 'unauthorized' using errcode = '42501'; end if;
  select j.posted_by into v_owner from jobs j where j.id = p_job_id and j.tenant_id = v_tenant;
  if v_owner is null or v_owner = auth.uid() then raise exception 'Invalid or self connection' using errcode = 'P0001'; end if;
  insert into connections as c (requester_id, recipient_id, status, tenant_id)
  values (auth.uid(), v_owner, 'pending', v_tenant) on conflict do nothing
  returning c.id, c.status into v_id, v_status;
  if v_id is null then
    select c.id, c.status into v_id, v_status from connections c
    where c.requester_id = auth.uid() and c.recipient_id = v_owner and c.tenant_id = v_tenant limit 1;
  end if;
  return query select v_id, v_status;
end;
$function$;

-- 3p. delete_job_alert()
CREATE OR REPLACE FUNCTION public.delete_job_alert(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  PERFORM require_tenant_feature('job_alerts_enabled');
  DELETE FROM job_alerts WHERE id = p_id AND user_id = auth.uid();
END;
$function$;

-- 3q. create_job_alert() — use require_tenant_feature, no tier gate
CREATE OR REPLACE FUNCTION public.create_job_alert(p_alert_name text, p_keywords text[], p_location text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_min_salary integer DEFAULT NULL::integer, p_max_salary integer DEFAULT NULL::integer, p_frequency text DEFAULT 'weekly'::text, p_is_active boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE v_user_id UUID := auth.uid(); v_result UUID;
BEGIN
  PERFORM require_tenant_feature('job_alerts_enabled');
  IF (SELECT COUNT(*) FROM job_alerts WHERE user_id = v_user_id AND tenant_id = current_tenant_id()) >= 10 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Maximum 10 job alerts allowed. Delete an existing alert first.');
  END IF;
  INSERT INTO job_alerts (user_id, alert_name, keywords, location, job_type, experience_level, min_salary, max_salary, frequency, is_active, tenant_id)
  VALUES (v_user_id, p_alert_name, p_keywords, p_location, p_job_type, p_experience_level, p_min_salary, p_max_salary, p_frequency, p_is_active, current_tenant_id())
  RETURNING id INTO v_result;
  RETURN jsonb_build_object('success', true, 'alert_id', v_result);
END;
$function$;

-- 3r. update_job_alert() — use require_tenant_feature, no tier gate
CREATE OR REPLACE FUNCTION public.update_job_alert(p_id uuid, p_alert_name text DEFAULT NULL::text, p_keywords text[] DEFAULT NULL::text[], p_location text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_min_salary integer DEFAULT NULL::integer, p_max_salary integer DEFAULT NULL::integer, p_frequency text DEFAULT NULL::text, p_is_active boolean DEFAULT NULL::boolean)
 RETURNS SETOF job_alerts
 LANGUAGE plpgsql
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  PERFORM require_tenant_feature('job_alerts_enabled');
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

-- 3s. create_job_validated() — use require_tenant_feature + conditional employer_jobs_enabled
CREATE OR REPLACE FUNCTION public.create_job_validated(p_job_data jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid; v_tenant_id uuid; v_company_id_str text; v_company_id uuid;
  v_is_admin boolean; v_is_employer_approved boolean; v_job_id uuid;
  v_title text; v_company_name text; v_location text; v_job_type text;
  v_description text; v_requirements text; v_salary_range text;
  v_salary_min bigint; v_salary_max bigint; v_application_url text;
  v_deadline timestamptz; v_skills text[]; v_contact_name text;
  v_contact_email text; v_contact_phone text; v_logo_url text;
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Authentication required'); END IF;
  v_tenant_id := current_tenant_id();
  IF v_tenant_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'No active tenant selected'); END IF;
  IF NOT EXISTS (SELECT 1 FROM tenant_memberships WHERE user_id = v_user_id AND tenant_id = v_tenant_id AND is_active = true) THEN
    RETURN jsonb_build_object('success', false, 'error', 'You are not an active member of the selected tenant'); END IF;
  IF is_user_blocked(v_user_id) THEN RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked'); END IF;
  v_is_admin := fc_is_admin();
  v_is_employer_approved := fc_is_employer_approved(v_user_id);
  IF NOT v_is_admin AND NOT v_is_employer_approved THEN
    RETURN jsonb_build_object('success', false, 'error', 'You must be an approved employer to post jobs'); END IF;
  -- Employers (non-admins) need the employer_jobs_enabled flag (tenant-gated)
  IF NOT v_is_admin THEN PERFORM require_tenant_feature('employer_jobs_enabled'); END IF;
  IF NOT check_job_posting_rate_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Maximum 10 jobs per day.'); END IF;
  v_title := trim(p_job_data->>'title');
  IF v_title IS NULL OR v_title = '' THEN RETURN jsonb_build_object('success', false, 'error', 'Job title is required'); END IF;
  IF length(v_title) > 200 THEN RETURN jsonb_build_object('success', false, 'error', 'Job title must be 200 characters or less'); END IF;
  v_company_name := trim(p_job_data->>'company_name');
  IF v_company_name IS NOT NULL AND length(v_company_name) > 100 THEN v_company_name := left(v_company_name, 100); END IF;
  v_company_id_str := trim(p_job_data->>'company_id');
  IF v_company_id_str IS NOT NULL AND v_company_id_str != '' THEN
    BEGIN v_company_id := v_company_id_str::uuid; EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('success', false, 'error', 'Invalid company ID'); END;
    IF NOT EXISTS (SELECT 1 FROM companies WHERE id = v_company_id AND tenant_id = v_tenant_id) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Company not found in selected tenant'); END IF;
  END IF;
  v_location := trim(p_job_data->>'location');
  v_job_type := lower(trim(p_job_data->>'job_type'));
  v_description := trim(p_job_data->>'description');
  v_requirements := trim(p_job_data->>'requirements');
  v_salary_range := trim(p_job_data->>'salary_range');
  v_salary_min := (p_job_data->>'salary_min')::bigint;
  v_salary_max := (p_job_data->>'salary_max')::bigint;
  IF v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary'); END IF;
  v_application_url := trim(p_job_data->>'application_url');
  IF v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT is_safe_url(v_application_url) THEN RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:'); END IF;
  END IF;
  BEGIN v_deadline := (p_job_data->>'deadline')::timestamptz; EXCEPTION WHEN OTHERS THEN v_deadline := NULL; END;
  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"')) INTO v_skills FROM jsonb_array_elements_text(p_job_data->'skills') elem WHERE trim(elem) != '';
  END IF;
  v_contact_name := trim(p_job_data->>'contact_name');
  v_contact_email := trim(p_job_data->>'contact_email');
  v_contact_phone := trim(p_job_data->>'contact_phone');
  v_logo_url := trim(p_job_data->>'logo_url');
  IF v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format'); END IF;
  END IF;
  INSERT INTO jobs (title, company_name, company_id, location, job_type, description, requirements,
    salary_range, salary_min, salary_max, application_url, deadline, application_deadline, skills,
    contact_name, contact_email, contact_phone, logo_url, posted_by, created_by, tenant_id, is_active, is_approved, status)
  VALUES (v_title, v_company_name, v_company_id, v_location, v_job_type, v_description, v_requirements,
    v_salary_range, v_salary_min, v_salary_max, v_application_url, v_deadline, v_deadline, v_skills,
    v_contact_name, v_contact_email, v_contact_phone, v_logo_url, v_user_id, v_user_id, v_tenant_id, true,
    CASE WHEN v_is_admin THEN true ELSE false END, CASE WHEN v_is_admin THEN 'active' ELSE 'draft' END)
  RETURNING id INTO v_job_id;
  RETURN jsonb_build_object('success', true, 'job_id', v_job_id,
    'message', CASE WHEN v_is_admin THEN 'Job published successfully' ELSE 'Job submitted for approval' END);
EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

-- 3t. update_job_validated() — use require_tenant_feature + conditional employer_jobs_enabled
CREATE OR REPLACE FUNCTION public.update_job_validated(p_job_id uuid, p_job_data jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid; v_tenant_id uuid; v_is_admin boolean; v_is_owner boolean;
  v_existing_job jobs%ROWTYPE; v_title text; v_company_name text; v_location text;
  v_job_type text; v_description text; v_requirements text; v_salary_range text;
  v_salary_min bigint; v_salary_max bigint; v_application_url text; v_deadline timestamptz;
  v_skills text[]; v_contact_name text; v_contact_email text; v_contact_phone text; v_logo_url text;
BEGIN
  PERFORM require_tenant_feature('jobs_enabled');
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Authentication required'); END IF;
  IF is_user_blocked(v_user_id) THEN RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked'); END IF;
  SELECT * INTO v_existing_job FROM jobs WHERE id = p_job_id;
  IF v_existing_job.id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Job not found'); END IF;
  v_tenant_id := current_tenant_id();
  IF NOT fc_tenant_visible(v_existing_job.tenant_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found or access denied'); END IF;
  v_is_admin := fc_is_admin();
  v_is_owner := (v_existing_job.posted_by = v_user_id OR v_existing_job.created_by = v_user_id OR v_existing_job.user_id = v_user_id);
  IF NOT v_is_admin AND NOT v_is_owner THEN
    RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to edit this job'); END IF;
  -- Employers (non-admins) need the employer_jobs_enabled flag (tenant-gated)
  IF NOT v_is_admin THEN PERFORM require_tenant_feature('employer_jobs_enabled'); END IF;
  v_title := COALESCE(NULLIF(trim(p_job_data->>'title'), ''), v_existing_job.title);
  IF length(v_title) > 200 THEN RETURN jsonb_build_object('success', false, 'error', 'Job title must be 200 characters or less'); END IF;
  v_company_name := CASE WHEN p_job_data ? 'company_name' THEN trim(p_job_data->>'company_name') ELSE v_existing_job.company_name END;
  IF v_company_name IS NOT NULL AND length(v_company_name) > 100 THEN v_company_name := left(v_company_name, 100); END IF;
  v_location := CASE WHEN p_job_data ? 'location' THEN trim(p_job_data->>'location') ELSE v_existing_job.location END;
  v_job_type := CASE WHEN p_job_data ? 'job_type' THEN lower(trim(p_job_data->>'job_type')) ELSE v_existing_job.job_type END;
  v_description := CASE WHEN p_job_data ? 'description' THEN trim(p_job_data->>'description') ELSE v_existing_job.description END;
  v_requirements := CASE WHEN p_job_data ? 'requirements' THEN trim(p_job_data->>'requirements') ELSE v_existing_job.requirements END;
  v_salary_range := CASE WHEN p_job_data ? 'salary_range' THEN trim(p_job_data->>'salary_range') ELSE v_existing_job.salary_range END;
  v_salary_min := CASE WHEN p_job_data ? 'salary_min' THEN (p_job_data->>'salary_min')::bigint ELSE v_existing_job.salary_min END;
  v_salary_max := CASE WHEN p_job_data ? 'salary_max' THEN (p_job_data->>'salary_max')::bigint ELSE v_existing_job.salary_max END;
  IF v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary'); END IF;
  v_application_url := CASE WHEN p_job_data ? 'application_url' THEN trim(p_job_data->>'application_url') ELSE v_existing_job.application_url END;
  IF v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT is_safe_url(v_application_url) THEN RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:'); END IF;
  END IF;
  IF p_job_data ? 'deadline' THEN
    BEGIN v_deadline := (p_job_data->>'deadline')::timestamptz; EXCEPTION WHEN OTHERS THEN v_deadline := v_existing_job.deadline; END;
  ELSE v_deadline := v_existing_job.deadline; END IF;
  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"')) INTO v_skills FROM jsonb_array_elements_text(p_job_data->'skills') elem WHERE trim(elem) != '';
  ELSE v_skills := v_existing_job.skills; END IF;
  v_contact_name := CASE WHEN p_job_data ? 'contact_name' THEN trim(p_job_data->>'contact_name') ELSE v_existing_job.contact_name END;
  v_contact_email := CASE WHEN p_job_data ? 'contact_email' THEN trim(p_job_data->>'contact_email') ELSE v_existing_job.contact_email END;
  v_contact_phone := CASE WHEN p_job_data ? 'contact_phone' THEN trim(p_job_data->>'contact_phone') ELSE v_existing_job.contact_phone END;
  v_logo_url := CASE WHEN p_job_data ? 'logo_url' THEN trim(p_job_data->>'logo_url') ELSE v_existing_job.logo_url END;
  IF v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format'); END IF;
  END IF;
  UPDATE jobs SET title = v_title, company_name = v_company_name, location = v_location, job_type = v_job_type,
    description = v_description, requirements = v_requirements, salary_range = v_salary_range,
    salary_min = v_salary_min, salary_max = v_salary_max, application_url = v_application_url,
    deadline = v_deadline, application_deadline = v_deadline, skills = v_skills,
    contact_name = v_contact_name, contact_email = v_contact_email, contact_phone = v_contact_phone,
    logo_url = v_logo_url, updated_at = now() WHERE id = p_job_id;
  RETURN jsonb_build_object('success', true, 'job_id', p_job_id, 'message', 'Job updated successfully');
EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

-- ============================================================
-- PART 4: Fix update_application_pipeline_status — use require_tenant_feature
-- ============================================================

CREATE OR REPLACE FUNCTION public.update_application_pipeline_status(p_application_id uuid, p_new_status text, p_notes text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
  v_old_status text;
  v_allowed boolean := false;
  v_shortlisted_at timestamp with time zone := NULL;
  v_now timestamp with time zone := now();
BEGIN
  PERFORM require_tenant_feature('placements_enabled');

  v_is_admin := fc_is_placement_admin();

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  IF p_application_id IS NULL THEN
    RAISE EXCEPTION 'Application ID is required';
  END IF;

  SELECT ja.placement_status INTO v_old_status
  FROM job_applications ja
  WHERE ja.id = p_application_id
    AND ja.tenant_id = current_tenant_id()
  FOR UPDATE;

  IF v_old_status IS NULL THEN
    RAISE EXCEPTION 'Application not found';
  END IF;

  IF v_old_status = p_new_status THEN
    RETURN;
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

  UPDATE job_applications
  SET
    placement_status = p_new_status,
    placement_notes = CASE
      WHEN p_notes IS NOT NULL THEN p_notes
      ELSE placement_notes
    END,
    shortlisted_at = COALESCE(v_shortlisted_at, shortlisted_at),
    updated_at = v_now
  WHERE id = p_application_id
    AND tenant_id = current_tenant_id();

  INSERT INTO activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, old_values, new_values, metadata
  )
  SELECT
    'placement_pipeline_status_update',
    'Updated application pipeline status',
    auth.uid(),
    p.primary_role::text,
    'placement',
    'job_application',
    p_application_id,
    jsonb_build_object('placement_status', v_old_status),
    jsonb_build_object('placement_status', p_new_status, 'notes', p_notes),
    jsonb_build_object('application_id', p_application_id)
  FROM profiles p
  WHERE p.id = auth.uid()
    AND p.tenant_id = current_tenant_id();
END $function$;

-- ============================================================
-- PART 5: Add employer messaging restriction
--         Employers can only connect with/message alumni/students
--         who have applied to one of their jobs
-- ============================================================

-- 5a. request_connection() — add employer→alumni/student restriction
CREATE OR REPLACE FUNCTION public.request_connection(p_recipient uuid)
 RETURNS TABLE(connection_id uuid, status text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_id uuid;
  v_status text;
  v_tenant uuid := current_tenant_id();
  v_caller_role text;
  v_recipient_role text;
begin
  if auth.uid() is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  if p_recipient is null or p_recipient = auth.uid() then
    raise exception 'Invalid or self connection' using errcode = 'P0001';
  end if;

  if not exists (
    select 1 from profiles p
    where p.id = p_recipient
      and p.tenant_id = v_tenant
      and coalesce(p.is_deleted, false) = false
  ) then
    raise exception 'Recipient not found' using errcode = 'P0002';
  end if;

  -- Employer restriction: can only connect with alumni/students who applied to their jobs
  select p.primary_role::text into v_caller_role from profiles p where p.id = auth.uid();
  select p.primary_role::text into v_recipient_role from profiles p where p.id = p_recipient;

  if v_caller_role = 'employer' and v_recipient_role in ('alumni', 'student') then
    if not exists (
      select 1 from job_applications ja
      join jobs j on j.id = ja.job_id
      where j.posted_by = auth.uid()
        and ja.applicant_id = p_recipient
        and ja.tenant_id = v_tenant
    ) then
      raise exception 'Employers can only connect with alumni/students who have applied to their jobs' using errcode = '42501';
    end if;
  end if;

  insert into connections as c (requester_id, recipient_id, status, tenant_id)
  values (auth.uid(), p_recipient, 'pending', v_tenant)
  on conflict do nothing
  returning c.id, c.status into v_id, v_status;

  if v_id is null then
    select c.id, c.status into v_id, v_status
    from connections c
    where c.requester_id = auth.uid()
      and c.recipient_id = p_recipient
      and c.tenant_id = v_tenant
    limit 1;
  end if;

  return query select v_id, v_status;
end;
$function$;

-- 5b. ensure_dm_thread_with() — remove tier gate, add employer→alumni/student restriction
CREATE OR REPLACE FUNCTION public.ensure_dm_thread_with(p_other uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_me     uuid := auth.uid();
  v_thread uuid;
  v_tenant_id uuid := current_tenant_id();
  v_caller_role text;
  v_recipient_role text;
BEGIN
  PERFORM require_tenant_feature('messaging_enabled');

  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  -- Employer restriction: can only DM alumni/students who applied to their jobs
  SELECT p.primary_role::text INTO v_caller_role FROM profiles p WHERE p.id = v_me;
  SELECT p.primary_role::text INTO v_recipient_role FROM profiles p WHERE p.id = p_other;

  IF v_caller_role = 'employer' AND v_recipient_role IN ('alumni', 'student') THEN
    IF NOT EXISTS (
      SELECT 1 FROM job_applications ja
      JOIN jobs j ON j.id = ja.job_id
      WHERE j.posted_by = v_me
        AND ja.applicant_id = p_other
        AND ja.tenant_id = v_tenant_id
    ) THEN
      RAISE EXCEPTION 'Employers can only message alumni/students who have applied to their jobs' USING ERRCODE = '42501';
    END IF;
  END IF;

  v_thread := get_or_create_dm_thread(v_me, p_other);

  INSERT INTO dm_participants(thread_id, user_id, tenant_id)
  VALUES (v_thread, v_me, v_tenant_id)
  ON CONFLICT (thread_id, user_id) DO NOTHING;

  INSERT INTO dm_participants(thread_id, user_id, tenant_id)
  VALUES (v_thread, p_other, v_tenant_id)
  ON CONFLICT (thread_id, user_id) DO NOTHING;

  RETURN v_thread;
END;
$function$;

-- 5c. ensure_dm_thread_with() overload (context version)
CREATE OR REPLACE FUNCTION public.ensure_dm_thread_with(p_other_user_id uuid, p_context_type text, p_context_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_thread_id uuid;
BEGIN
  v_thread_id := ensure_dm_thread_with(p_other_user_id);
  RETURN v_thread_id;
END;
$function$;

-- 5d. send_dm_message() — remove tier gate, use require_tenant_feature
CREATE OR REPLACE FUNCTION public.send_dm_message(p_thread_id uuid, p_body text, p_client_id text DEFAULT NULL::text, p_meta jsonb DEFAULT '{}'::jsonb)
 RETURNS dm_messages
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v         dm_messages;
  v_user_a  uuid;
  v_user_b  uuid;
  v_other   uuid;
  v_role    text;
  v_recent_count int;
  v_tenant_id uuid := current_tenant_id();
BEGIN
  PERFORM require_tenant_feature('messaging_enabled');

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_role FROM profiles WHERE id = auth.uid();

  IF NOT fc_is_fully_approved(auth.uid()) THEN
    RAISE EXCEPTION 'User not approved for messaging';
  END IF;

  SELECT count(*) INTO v_recent_count
  FROM dm_messages
  WHERE sender_id = auth.uid()
    AND created_at > now() - interval '5 minutes'
    AND tenant_id = v_tenant_id;

  IF v_recent_count >= 20 THEN
    RAISE EXCEPTION 'Rate limit exceeded: maximum 20 messages per 5 minutes' USING ERRCODE = '42901';
  END IF;

  SELECT t.user_a, t.user_b INTO v_user_a, v_user_b
  FROM dm_threads t WHERE t.id = p_thread_id AND t.tenant_id = v_tenant_id;

  IF v_user_a IS NULL THEN RAISE EXCEPTION 'Thread not found'; END IF;
  IF auth.uid() NOT IN (v_user_a, v_user_b) THEN RAISE EXCEPTION 'Not a participant'; END IF;

  v_other := CASE WHEN auth.uid() = v_user_a THEN v_user_b ELSE v_user_a END;

  IF NOT are_connected(auth.uid(), v_other) THEN
    RAISE EXCEPTION 'Not connected';
  END IF;

  INSERT INTO dm_messages (thread_id, sender_id, body, client_id, metadata, tenant_id)
  VALUES (p_thread_id, auth.uid(), p_body, p_client_id, p_meta, v_tenant_id)
  ON CONFLICT (thread_id, sender_id, client_id)
  DO UPDATE SET body = EXCLUDED.body, metadata = EXCLUDED.metadata, tenant_id = v_tenant_id
  RETURNING * INTO v;

  RETURN v;
END;
$function$;

-- 5e. send_dm_message() overload
CREATE OR REPLACE FUNCTION public.send_dm_message(p_thread_id uuid, p_content text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v dm_messages;
BEGIN
  v := send_dm_message(p_thread_id, p_content, NULL::text, '{}'::jsonb);
  RETURN v.id;
END;
$function$;

-- ============================================================
-- PART 6: Add feature flag check to send_message_to_applicant
-- ============================================================

CREATE OR REPLACE FUNCTION public.send_message_to_applicant(p_application_id uuid, p_message_content text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_thread_id UUID;
BEGIN
    PERFORM require_tenant_feature('jobs_enabled');
    PERFORM require_tenant_feature('job_applications_enabled');

    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    SELECT ja.applicant_id, j.id, j.posted_by
    INTO v_applicant_id, v_job_id, v_job_poster
    FROM job_applications ja
    JOIN jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id
      AND ja.tenant_id = current_tenant_id()
      AND j.tenant_id = current_tenant_id();

    IF v_job_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Application not found');
    END IF;

    IF v_job_poster != v_user_id AND NOT is_site_admin() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
    END IF;

    SELECT id INTO v_thread_id
    FROM dm_threads
    WHERE ((user1_id = v_user_id AND user2_id = v_applicant_id)
       OR (user1_id = v_applicant_id AND user2_id = v_user_id))
      AND tenant_id = current_tenant_id()
    LIMIT 1;

    IF v_thread_id IS NULL THEN
        INSERT INTO dm_threads (user1_id, user2_id, created_at, updated_at)
        VALUES (v_user_id, v_applicant_id, NOW(), NOW())
        RETURNING id INTO v_thread_id;
    END IF;

    INSERT INTO dm_messages (thread_id, sender_id, content, created_at, is_read)
    VALUES (v_thread_id, v_user_id, p_message_content, NOW(), false);

    UPDATE dm_threads SET updated_at = NOW() WHERE id = v_thread_id AND tenant_id = current_tenant_id();

    UPDATE job_applications
    SET employer_message_sent_at = NOW(), employer_message_content = p_message_content, updated_at = NOW()
    WHERE id = p_application_id
      AND tenant_id = current_tenant_id();

    INSERT INTO notifications (
        user_id, type, title, message, link, created_at
    ) VALUES (
        v_applicant_id,
        'new_message',
        'New Message from Employer',
        'Message about your job application',
        format('/messages?thread=%s', v_thread_id),
        NOW()
    );

    RETURN jsonb_build_object('success', true, 'message', 'Message sent', 'thread_id', v_thread_id);

EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

-- ============================================================
-- VERIFICATION QUERIES
-- ============================================================
-- SELECT pg_get_functiondef('public.require_tenant_feature(text)'::regprocedure);
-- SELECT proname, (pg_get_functiondef(oid) LIKE '%require_tenant_feature%') AS uses_tenant_check FROM pg_proc WHERE pronamespace = 'public'::regnamespace AND proname IN ('job_apply','send_dm_message','ensure_dm_thread_with','request_connection','update_application_pipeline_status','send_message_to_applicant');
-- SELECT p.package_key, pf.feature_key FROM packages p JOIN package_features pf ON pf.package_id = p.id WHERE pf.feature_key IN ('employer_jobs_enabled','job_applications_enabled','job_alerts_enabled') ORDER BY p.package_key, pf.feature_key;
