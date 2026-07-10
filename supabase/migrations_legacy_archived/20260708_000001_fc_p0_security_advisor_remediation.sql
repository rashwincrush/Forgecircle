-- FC-P0 Security Advisor Remediation
-- Fixes: 2 SECURITY DEFINER views, 1 permissive cookie consent policy,
--        6 mutable search_path functions, 6 RLS-no-policy tables
-- Date: 2026-07-08
-- Mode: Fix (approved by Ashwin)

BEGIN;

-- ============================================================
-- 1. SECURITY DEFINER views → SECURITY INVOKER
-- ============================================================

-- 1a. directory_profiles_public
DROP VIEW IF EXISTS public.directory_profiles_public;
CREATE VIEW public.directory_profiles_public WITH (security_invoker = true) AS
 SELECT dp.id,
    dp.first_name,
    dp.last_name,
    dp.full_name,
    dp.graduation_year,
    dp.degree_program,
    dp.department,
    dp.current_job_title,
    dp.company_name,
    dp.location,
    dp.location_city,
    dp.location_country,
    dp.avatar_url,
    dp.role,
    NULL::profile_approval_status AS approval_status,
    NULL::boolean AS is_active,
    NULL::boolean AS is_deleted,
    NULL::boolean AS show_in_directory,
    COALESCE(p.graduation_year, p.expected_graduation_year, p.batch_year) AS batch_year,
    p.about,
    p.education,
    p.work_experience,
    p.skills,
    p.achievements,
    p.interests,
    p.languages,
    p.degree_code,
    p.department_id
   FROM (directory_profiles_base dp
     JOIN profiles p ON ((p.id = dp.id)))
  WHERE ((COALESCE(dp.is_deleted, false) = false) AND (COALESCE(dp.is_active, true) = true) AND (COALESCE(dp.show_in_directory, true) = true) AND (dp.approval_status = 'approved'::profile_approval_status) AND (dp.role <> 'employer'::app_role_enum));

-- 1b. v_jobs_feed_inr
DROP VIEW IF EXISTS public.v_jobs_feed_inr;
CREATE VIEW public.v_jobs_feed_inr WITH (security_invoker = true) AS
 SELECT j.id,
    j.title,
    j.created_at,
    j.updated_at,
    j.location,
    j.job_type,
    j.experience_level,
    j.salary_min,
    j.salary_max,
    COALESCE(j.application_deadline, j.deadline) AS application_deadline,
    COALESCE(j.is_active, true) AS is_active,
    j.is_approved,
    j.application_url,
    NULL::text AS source_type,
    j.company_id,
    COALESCE(c.name, j.company_name) AS company_name,
    COALESCE(j.logo_url, c.logo_url) AS company_logo_url,
    COALESCE(a.applicant_count, (0)::bigint) AS applicant_count,
        CASE
            WHEN ((j.salary_min IS NOT NULL) AND (j.salary_max IS NOT NULL)) THEN ((to_char(j.salary_min, 'FM999,999,999'::text) || ' - '::text) || to_char(j.salary_max, 'FM999,999,999'::text))
            WHEN (j.salary_min IS NOT NULL) THEN ('From '::text || to_char(j.salary_min, 'FM999,999,999'::text))
            WHEN (j.salary_max IS NOT NULL) THEN ('Up to '::text || to_char(j.salary_max, 'FM999,999,999'::text))
            ELSE NULL::text
        END AS salary_range,
        CASE
            WHEN ((j.salary_min IS NOT NULL) AND (j.salary_max IS NOT NULL)) THEN ((('₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)) || ' – ₹'::text) || to_char(j.salary_max, 'FM999,999,999'::text))
            WHEN (j.salary_min IS NOT NULL) THEN ('From ₹'::text || to_char(j.salary_min, 'FM999,999,999'::text))
            WHEN (j.salary_max IS NOT NULL) THEN ('Up to ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text))
            ELSE NULL::text
        END AS salary_display,
        CASE
            WHEN ((j.salary_min IS NOT NULL) AND (j.salary_max IS NOT NULL)) THEN ((('₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)) || ' – ₹'::text) || to_char(j.salary_max, 'FM999,999,999'::text))
            WHEN (j.salary_min IS NOT NULL) THEN ('From ₹'::text || to_char(j.salary_min, 'FM999,999,999'::text))
            WHEN (j.salary_max IS NOT NULL) THEN ('Up to ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text))
            ELSE NULL::text
        END AS salary_display_inr,
    j.description,
    j.placement_drive_id,
    pd.title AS placement_drive_title
   FROM (((jobs j
     LEFT JOIN companies c ON ((c.id = j.company_id)))
     LEFT JOIN placement_drives pd ON ((pd.id = j.placement_drive_id)))
     LEFT JOIN ( SELECT job_applications.job_id,
            count(*) AS applicant_count
           FROM job_applications
          GROUP BY job_applications.job_id) a ON ((a.job_id = j.id)))
  WHERE (COALESCE(j.is_active, true) AND ((j.status IS NULL) OR (j.status = 'active'::text)) AND ((j.open_at IS NULL) OR (j.open_at <= now())) AND ((j.close_at IS NULL) OR (j.close_at >= now())) AND ((j.placement_drive_id IS NULL) OR (j.placement_visibility = 'all'::text)));

-- ============================================================
-- 2. Tighten cookie_consent_logs INSERT policy
-- ============================================================
DROP POLICY IF EXISTS cookie_consent_logs_insert ON public.cookie_consent_logs;
CREATE POLICY cookie_consent_logs_insert ON public.cookie_consent_logs
  FOR INSERT
  TO authenticated, anon
  WITH CHECK (
    (user_id = auth.uid())
    OR (auth.uid() IS NULL AND user_id IS NULL)
  );

-- ============================================================
-- 3. Lock search_path on 6 mutable functions
-- ============================================================

-- 3a. map_notification_type_to_category
CREATE OR REPLACE FUNCTION public.map_notification_type_to_category(p_type text)
RETURNS notification_category
LANGUAGE sql
IMMUTABLE
SET search_path = public, pg_temp
AS $function$
  SELECT CASE p_type
    WHEN 'profile_approval' THEN 'admin_system'::notification_category
    WHEN 'job_approval' THEN 'jobs_applications'::notification_category
    WHEN 'event_approval' THEN 'events'::notification_category
    WHEN 'mentor_approval' THEN 'mentorship'::notification_category
    WHEN 'group_approval' THEN 'groups'::notification_category
    WHEN 'security_alert' THEN 'account_security'::notification_category
    WHEN 'new_message' THEN 'messages'::notification_category
    WHEN 'connection_request' THEN 'connections'::notification_category
    WHEN 'job_application' THEN 'jobs_applications'::notification_category
    WHEN 'event_reminder' THEN 'events'::notification_category
    WHEN 'mentorship_request' THEN 'mentorship'::notification_category
    WHEN 'group_invite' THEN 'groups'::notification_category
    ELSE 'admin_system'::notification_category
  END;
$function$;

-- 3b. prevent_activity_logs_mutation
CREATE OR REPLACE FUNCTION public.prevent_activity_logs_mutation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Audit log records cannot be deleted (immutability policy)';
  END IF;
  IF TG_OP = 'UPDATE' THEN
    RAISE EXCEPTION 'Audit log records cannot be modified (immutability policy)';
  END IF;
  RETURN NEW;
END;
$function$;

-- 3c. set_dashboard_preferences_updated_at
CREATE OR REPLACE FUNCTION public.set_dashboard_preferences_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $function$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$function$;

-- 3d. touch_sso_config_updated_at
CREATE OR REPLACE FUNCTION public.touch_sso_config_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

-- 3e. trg_news_comments_touch
CREATE OR REPLACE FUNCTION public.trg_news_comments_touch()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

-- 3f. update_application_status
CREATE OR REPLACE FUNCTION public.update_application_status(
  p_application_id uuid,
  p_new_status text,
  p_rejection_reason text DEFAULT NULL::text,
  p_internal_notes text DEFAULT NULL::text,
  p_interview_scheduled_at timestamp with time zone DEFAULT NULL::timestamp with time zone,
  p_interview_notes text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_user_id UUID := auth.uid();
    v_old_status TEXT;
    v_application RECORD;
BEGIN
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    SELECT ja.*, j.posted_by, j.title as job_title
    INTO v_application
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_application.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Application not found');
    END IF;

    v_old_status := v_application.status;

    IF v_application.posted_by != v_user_id AND NOT public.is_site_admin() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
    END IF;

    IF p_new_status = v_old_status THEN
        RETURN jsonb_build_object('success', true, 'message', 'Status unchanged');
    END IF;

    IF NOT public.is_valid_status_transition(v_old_status, p_new_status) THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', format('Invalid status transition from %s to %s', v_old_status, p_new_status)
        );
    END IF;

    UPDATE public.job_applications
    SET
        status = p_new_status,
        rejection_reason = CASE WHEN p_new_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        interview_scheduled_at = p_interview_scheduled_at,
        interview_notes = p_interview_notes,
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id;

    INSERT INTO public.notifications (
        recipient_id, type, title, message, link, metadata, created_at
    ) VALUES (
        v_application.applicant_id,
        'job_application_status_change',
        'Job Application Update',
        format('Your application status has been updated to: %s', p_new_status),
        format('/jobs/%s', v_application.job_id),
        jsonb_build_object(
            'application_id', p_application_id,
            'old_status', v_old_status,
            'new_status', p_new_status,
            'job_id', v_application.job_id,
            'has_rejection_reason', p_rejection_reason IS NOT NULL
        ),
        NOW()
    );

    INSERT INTO public.activity_logs (
        profile_id, action, entity_type, entity_id, details, created_at
    ) VALUES (
        v_user_id,
        'update_job_application_status',
        'job_application',
        p_application_id::text,
        jsonb_build_object(
            'old_status', v_old_status,
            'new_status', p_new_status,
            'job_id', v_application.job_id
        ),
        NOW()
    );

    RETURN jsonb_build_object(
        'success', true,
        'message', 'Application status updated successfully',
        'application_id', p_application_id,
        'new_status', p_new_status
    );

EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

-- ============================================================
-- 4. Add RLS policies to 6 no-policy tables
-- ============================================================

-- 4a. demo_patch_backup_feature_flags_20260622 (backup table — admin read only)
CREATE POLICY demo_patch_backup_feature_flags_admin_read
  ON public.demo_patch_backup_feature_flags_20260622
  FOR SELECT TO authenticated
  USING (public.is_site_admin());

-- 4b. demo_patch_backup_groups_20260622 (backup table — admin read only)
CREATE POLICY demo_patch_backup_groups_admin_read
  ON public.demo_patch_backup_groups_20260622
  FOR SELECT TO authenticated
  USING (public.is_site_admin());

-- 4c. environment_marker (config — admin read only)
CREATE POLICY environment_marker_admin_read
  ON public.environment_marker
  FOR SELECT TO authenticated
  USING (public.is_site_admin());

-- 4d. notification_provider_configs (config — admin read only)
CREATE POLICY notification_provider_configs_admin_read
  ON public.notification_provider_configs
  FOR SELECT TO authenticated
  USING (public.is_site_admin());

-- 4e. tenant_feature_flags (admin read only; user reads own tenant flags via app layer)
CREATE POLICY tenant_feature_flags_admin_read
  ON public.tenant_feature_flags
  FOR SELECT TO authenticated
  USING (public.is_site_admin());

CREATE POLICY tenant_feature_flags_admin_write
  ON public.tenant_feature_flags
  FOR ALL TO authenticated
  USING (public.is_site_admin())
  WITH CHECK (public.is_site_admin());

-- 4f. tenant_memberships (admin read; user reads own membership)
CREATE POLICY tenant_memberships_admin_read
  ON public.tenant_memberships
  FOR SELECT TO authenticated
  USING (public.is_site_admin() OR user_id = auth.uid());

CREATE POLICY tenant_memberships_admin_write
  ON public.tenant_memberships
  FOR ALL TO authenticated
  USING (public.is_site_admin())
  WITH CHECK (public.is_site_admin());

-- ============================================================
-- 5. Update misleading DEPRECATED/LEGACY comments on tables
--    still actively used by frontend
-- ============================================================
COMMENT ON TABLE public.mentorship_sessions IS 'Active: still queried by frontend (SessionsCalendar, MentorSettings, CreateSessionModal, MentorshipSessionHistory). Do NOT drop without migrating frontend first.';
COMMENT ON TABLE public.mentorship_messages IS 'Active: still used by MentorSettings for session link insertion. Do NOT drop without migrating frontend first.';
COMMENT ON TABLE public.mentorships IS 'Legacy: replaced by mentorship_requests + mentorship_relationships. Verify no live references before dropping.';

COMMIT;
