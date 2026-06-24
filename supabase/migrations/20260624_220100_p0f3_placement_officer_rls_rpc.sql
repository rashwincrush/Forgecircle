-- ============================================================================
-- P0F3: Add placement_officer to placement RLS policies and RPC guards
-- ============================================================================
--
-- Scope: This migration grants placement_officer scoped access to placement
-- tables and RPCs only. It does NOT grant access to admin modules, users,
-- settings, payments, exports, feature flags, security, integrations, or
-- unrelated private data.
--
-- Safe to run on: local development, non-production staging.
-- Do NOT run against production without explicit approval.
--
-- Depends on: 20260624_220000_p0f3_placement_officer_role.sql
--
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. Helper functions for placement_officer role checks
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.app_is_placement_officer_of(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_prev TEXT;
  v_result BOOLEAN;
  v_profile_role TEXT;
BEGIN
  v_prev := current_setting('row_security', true);
  perform set_config('row_security', 'off', true);

  -- Primary source: profiles.role
  SELECT p.role::text INTO v_profile_role
  FROM public.profiles p
  WHERE p.id = p_user_id;

  v_result := COALESCE(v_profile_role, '') = 'placement_officer';

  perform set_config('row_security', COALESCE(v_prev, 'on'), true);
  RETURN COALESCE(v_result, false);
EXCEPTION WHEN OTHERS THEN
  perform set_config('row_security', COALESCE(v_prev, 'on'), true);
  RAISE;
END
$$;

CREATE OR REPLACE FUNCTION public.fc_is_placement_officer()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT COALESCE(public.app_is_placement_officer_of(auth.uid()), false);
$$;

CREATE OR REPLACE FUNCTION public.fc_is_placement_officer(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT COALESCE(public.app_is_placement_officer_of(p_user_id), false);
$$;

-- Helper: returns true for any placement staff (admin, super_admin, or placement_officer)
CREATE OR REPLACE FUNCTION public.fc_is_placement_staff()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT (public.fc_is_admin() OR public.fc_is_super_admin() OR public.fc_is_placement_officer());
$$;

CREATE OR REPLACE FUNCTION public.fc_is_placement_staff(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT (public.fc_is_admin(p_user_id) OR public.fc_is_super_admin(p_user_id) OR public.fc_is_placement_officer(p_user_id));
$$;

-- ----------------------------------------------------------------------------
-- 2. Update placement RLS policies to include placement_officer
-- ----------------------------------------------------------------------------

-- placement_drives
DROP POLICY IF EXISTS "placement_drives_admin_all" ON public.placement_drives;
CREATE POLICY "placement_drives_admin_all" ON public.placement_drives
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  );

-- placement_eligibility_rules
DROP POLICY IF EXISTS "placement_eligibility_rules_admin_all" ON public.placement_eligibility_rules;
CREATE POLICY "placement_eligibility_rules_admin_all" ON public.placement_eligibility_rules
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  );

-- placement_eligibility_overrides
DROP POLICY IF EXISTS "placement_eligibility_overrides_admin_all" ON public.placement_eligibility_overrides;
CREATE POLICY "placement_eligibility_overrides_admin_all" ON public.placement_eligibility_overrides
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  );

-- student_placement_profiles
DROP POLICY IF EXISTS "student_placement_profiles_admin_all" ON public.student_placement_profiles;
CREATE POLICY "student_placement_profiles_admin_all" ON public.student_placement_profiles
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  );

-- companies placement CRM access
DROP POLICY IF EXISTS "companies_admin_crm_select" ON public.companies;
CREATE POLICY "companies_admin_crm_select" ON public.companies
  FOR SELECT TO authenticated
  USING (
    (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid())
      = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
  );

DROP POLICY IF EXISTS "companies_admin_crm_update" ON public.companies;
CREATE POLICY "companies_admin_crm_update" ON public.companies
  FOR UPDATE TO authenticated
  USING (
    (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid())
      = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
  )
  WITH CHECK (
    (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid())
      = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
  );

DROP POLICY IF EXISTS "companies_select_admin" ON public.companies;
CREATE POLICY "companies_select_admin" ON public.companies
  FOR SELECT TO authenticated
  USING (public.app_is_admin() OR public.fc_is_placement_officer());

DROP POLICY IF EXISTS "companies_update_admin" ON public.companies;
CREATE POLICY "companies_update_admin" ON public.companies
  FOR UPDATE TO authenticated
  USING (public.app_is_admin() OR public.fc_is_placement_officer())
  WITH CHECK (public.app_is_admin() OR public.fc_is_placement_officer());

DROP POLICY IF EXISTS "companies_delete_admin" ON public.companies;
CREATE POLICY "companies_delete_admin" ON public.companies
  FOR DELETE TO authenticated
  USING (public.app_is_admin() OR public.fc_is_placement_officer());

-- job_applications placement admin update
DROP POLICY IF EXISTS "job_applications_admin_placement_update" ON public.job_applications;
CREATE POLICY "job_applications_admin_placement_update" ON public.job_applications
  FOR UPDATE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  );

-- ----------------------------------------------------------------------------
-- 3. Update placement RPC guards to include placement_officer
-- ----------------------------------------------------------------------------

-- Helper to centralize admin/placement_officer check
CREATE OR REPLACE FUNCTION public.fc_is_placement_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT (
    public.fc_is_admin() OR public.fc_is_super_admin() OR public.fc_is_placement_officer()
  );
$$;

CREATE OR REPLACE FUNCTION public.fc_is_placement_admin(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT (
    public.fc_is_admin(p_user_id) OR public.fc_is_super_admin(p_user_id) OR public.fc_is_placement_officer(p_user_id)
  );
$$;

-- schedule_interview
CREATE OR REPLACE FUNCTION public.schedule_interview(
  p_application_id UUID,
  p_scheduled_at TIMESTAMPTZ,
  p_round INTEGER DEFAULT 1,
  p_notes TEXT DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin BOOLEAN;
BEGIN
  v_is_admin := public.fc_is_placement_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Insufficient privileges';
  END IF;

  UPDATE public.job_applications
  SET interview_scheduled_at = p_scheduled_at,
      interview_round = p_round,
      interview_notes = p_notes,
      placement_status = COALESCE(NULLIF(placement_status, ''), 'shortlisted'),
      updated_at = now()
  WHERE id = p_application_id;
END
$$;

-- record_interview_feedback
CREATE OR REPLACE FUNCTION public.record_interview_feedback(
  p_application_id UUID,
  p_feedback TEXT,
  p_outcome TEXT,
  p_round INTEGER DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin BOOLEAN;
BEGIN
  v_is_admin := public.fc_is_placement_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Insufficient privileges';
  END IF;

  UPDATE public.job_applications
  SET interview_feedback = COALESCE(interview_feedback, '{}'::jsonb)
    || jsonb_build_object(
      COALESCE(p_round::text, 'final'),
      jsonb_build_object('feedback', p_feedback, 'outcome', p_outcome, 'recorded_at', now())
    ),
    placement_status = CASE
      WHEN lower(p_outcome) IN ('selected', 'passed', 'approved') THEN 'interviewed'
      WHEN lower(p_outcome) IN ('rejected', 'failed') THEN 'rejected'
      ELSE placement_status
    END,
    updated_at = now()
  WHERE id = p_application_id;
END
$$;

-- withdraw_placement_offer
CREATE OR REPLACE FUNCTION public.withdraw_placement_offer(p_offer_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin BOOLEAN;
  v_offer RECORD;
BEGIN
  v_is_admin := public.fc_is_placement_admin();
  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Insufficient privileges');
  END IF;

  SELECT id, application_id, status INTO v_offer
  FROM public.offer_letters
  WHERE id = p_offer_id AND offer_source = 'placement_admin';

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found');
  END IF;

  UPDATE public.offer_letters
  SET status = 'withdrawn', updated_at = now()
  WHERE id = p_offer_id;

  UPDATE public.job_applications
  SET placement_status = 'offer_withdrawn', updated_at = now()
  WHERE id = v_offer.application_id;

  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn');
END
$$;

-- update_application_pipeline_status
CREATE OR REPLACE FUNCTION public.update_application_pipeline_status(
  p_application_id UUID,
  p_new_status TEXT,
  p_notes TEXT DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin BOOLEAN;
BEGIN
  v_is_admin := public.fc_is_placement_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Insufficient privileges';
  END IF;

  UPDATE public.job_applications
  SET placement_status = p_new_status,
      placement_notes = COALESCE(placement_notes, '') || E'\n' || p_notes,
      updated_at = now()
  WHERE id = p_application_id;
END
$$;

-- get_drive_applicants
CREATE OR REPLACE FUNCTION public.get_drive_applicants(p_drive_id UUID)
RETURNS TABLE(
  application_id UUID, job_id UUID, job_title TEXT, applicant_id UUID,
  applicant_email TEXT, applicant_name TEXT, applicant_department TEXT,
  applicant_batch TEXT, cgpa NUMERIC, backlog_status TEXT, placement_status TEXT,
  placement_notes TEXT, shortlisted_at TIMESTAMPTZ, interview_scheduled_at TIMESTAMPTZ,
  interview_round INTEGER, interview_feedback JSONB, is_eligible BOOLEAN, created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin BOOLEAN;
BEGIN
  v_is_admin := public.fc_is_placement_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Insufficient privileges';
  END IF;

  RETURN QUERY
  SELECT
    ja.id AS application_id,
    j.id AS job_id,
    j.title AS job_title,
    p.id AS applicant_id,
    p.email AS applicant_email,
    p.full_name AS applicant_name,
    p.degree_code AS applicant_department,
    p.graduation_year::text AS applicant_batch,
    spp.cgpa,
    spp.backlog_status,
    ja.placement_status,
    ja.placement_notes,
    ja.shortlisted_at,
    ja.interview_scheduled_at,
    ja.interview_round,
    ja.interview_feedback,
    public.check_student_eligibility_for_profile(p.id, p_drive_id, j.id) AS is_eligible,
    ja.created_at
  FROM public.job_applications ja
  JOIN public.jobs j ON j.id = ja.job_id
  JOIN public.profiles p ON p.id = ja.applicant_id
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  WHERE j.placement_drive_id = p_drive_id
    AND p.role = ANY (ARRAY['student'::text, 'alumni'::text]::public.app_role_enum[])
    AND p.approval_status = 'approved'::public.profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  ORDER BY p.email;
END
$$;

-- get_eligible_students_for_drive
CREATE OR REPLACE FUNCTION public.get_eligible_students_for_drive(
  p_drive_id UUID,
  p_job_id UUID DEFAULT NULL
)
RETURNS TABLE(profile_id UUID, email TEXT, full_name TEXT, department TEXT, batch TEXT, cgpa NUMERIC, backlog_status TEXT, is_eligible BOOLEAN)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin BOOLEAN;
BEGIN
  v_is_admin := public.fc_is_placement_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Insufficient privileges';
  END IF;

  RETURN QUERY
  SELECT
    p.id AS profile_id,
    p.email,
    p.full_name,
    p.degree_code AS department,
    p.graduation_year::text AS batch,
    spp.cgpa,
    spp.backlog_status,
    public.check_student_eligibility_for_profile(p.id, p_drive_id, p_job_id) AS is_eligible
  FROM public.profiles p
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::public.app_role_enum[])
    AND p.approval_status = 'approved'::public.profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  ORDER BY p.email;
END
$$;

-- get_placement_drive_summary
CREATE OR REPLACE FUNCTION public.get_placement_drive_summary(p_placement_drive_id UUID)
RETURNS TABLE(total_jobs BIGINT, total_applications BIGINT, total_shortlisted BIGINT, total_offers BIGINT, total_hired BIGINT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin BOOLEAN;
BEGIN
  v_is_admin := public.fc_is_placement_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Insufficient privileges';
  END IF;

  RETURN QUERY
  SELECT
    COUNT(DISTINCT j.id) AS total_jobs,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status IN ('shortlisted', 'interviewed', 'offer_made', 'hired')) AS total_shortlisted,
    COUNT(DISTINCT ol.id) FILTER (WHERE ol.offer_source = 'placement_admin') AS total_offers,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.placement_drives pd
  LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
  LEFT JOIN public.job_applications ja ON ja.job_id = j.id
  LEFT JOIN public.offer_letters ol ON ol.application_id = ja.id AND ol.offer_source = 'placement_admin'
  WHERE pd.id = p_placement_drive_id;
END
$$;

-- create_placement_offer
CREATE OR REPLACE FUNCTION public.create_placement_offer(
  p_application_id UUID,
  p_file_path TEXT DEFAULT NULL,
  p_file_name TEXT DEFAULT NULL,
  p_notes TEXT DEFAULT NULL,
  p_ctc NUMERIC DEFAULT NULL,
  p_role TEXT DEFAULT NULL,
  p_location TEXT DEFAULT NULL,
  p_joining_date DATE DEFAULT NULL,
  p_expires_at TIMESTAMPTZ DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin BOOLEAN;
  v_application RECORD;
  v_offer_id UUID;
BEGIN
  v_is_admin := public.fc_is_placement_admin();
  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Insufficient privileges');
  END IF;

  SELECT id, job_id, applicant_id INTO v_application
  FROM public.job_applications
  WHERE id = p_application_id;

  IF v_application.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  INSERT INTO public.offer_letters (
    application_id, job_id, applicant_id, file_path, file_name, notes,
    ctc, role, location, joining_date, expires_at, status, offer_source, created_at, updated_at
  ) VALUES (
    v_application.id, v_application.job_id, v_application.applicant_id,
    p_file_path, p_file_name, p_notes, p_ctc, p_role, p_location,
    p_joining_date, p_expires_at, 'sent', 'placement_admin', now(), now()
  )
  RETURNING id INTO v_offer_id;

  UPDATE public.job_applications
  SET placement_status = 'offer_made', updated_at = now()
  WHERE id = p_application_id;

  RETURN jsonb_build_object('success', true, 'offer_id', v_offer_id);
END
$$;

-- ----------------------------------------------------------------------------
-- 4. Clean the dead placement_officer reference in the GDPR export function
-- ----------------------------------------------------------------------------
--
-- The request_export function references 'placement_officer' but the role
-- did not exist in the enum. Now that it exists, placement_officer must NOT
-- be granted export privileges. Keep the guard restricted to admin/super_admin.
--

CREATE OR REPLACE FUNCTION public.request_export(
  p_module TEXT,
  p_scope TEXT,
  p_filters JSONB DEFAULT NULL,
  p_reason TEXT DEFAULT NULL,
  p_format TEXT DEFAULT 'csv'
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
  v_request_id UUID;
  v_is_full_export BOOLEAN;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);

  IF v_role NOT IN ('admin', 'super_admin') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Insufficient privileges');
  END IF;

  v_is_full_export := lower(p_module) = 'profiles' AND lower(p_scope) IN ('all', 'full', 'contact_database');

  IF v_is_full_export AND v_role != 'super_admin' THEN
    INSERT INTO public.export_audit_logs (
      actor_id, actor_role, action, module, export_scope, filters, reason, approval_status
    ) VALUES (
      v_user_id, v_role, 'denied', p_module, p_scope, p_filters, p_reason, 'rejected'
    );
    RETURN jsonb_build_object('success', false, 'error', 'Full contact database export requires Super Admin approval');
  END IF;

  INSERT INTO public.export_requests (
    requester_id, requester_role, module, scope, reason, filters, status
  ) VALUES (
    v_user_id, v_role, p_module, p_scope, p_reason, p_filters, 'pending'
  )
  RETURNING id INTO v_request_id;

  INSERT INTO public.export_audit_logs (
    actor_id, actor_role, action, module, export_scope, filters, reason, approval_status
  ) VALUES (
    v_user_id, v_role, 'requested', p_module, p_scope, p_filters, p_reason, 'pending'
  );

  RETURN jsonb_build_object('success', true, 'request_id', v_request_id);
END
$$;

COMMIT;
