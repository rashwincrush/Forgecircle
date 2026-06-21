-- Gate: ACTIVITY_LOGS_AND_JOB_LEAD_POLICY_FOUNDATION_GATE
-- Purpose:
--   1. Close remaining activity_logs contract mismatches.
--   2. Add minimal job-lead attribution/model fields.
--   3. Enforce employer-owned-only application management at RPC layer.

begin;

ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS shared_by_profile_id uuid REFERENCES public.profiles(id),
  ADD COLUMN IF NOT EXISTS raw_job_text text,
  ADD COLUMN IF NOT EXISTS job_origin text NOT NULL DEFAULT 'employer_posted',
  ADD COLUMN IF NOT EXISTS employer_owner_id uuid REFERENCES public.profiles(id),
  ADD COLUMN IF NOT EXISTS application_management_enabled boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS external_apply_url text,
  ADD COLUMN IF NOT EXISTS archived_at timestamptz,
  ADD COLUMN IF NOT EXISTS archived_by uuid REFERENCES public.profiles(id);

ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_job_origin_chk;
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_job_origin_chk, ADD CONSTRAINT jobs_job_origin_chk CHECK (job_origin IN ('employer_posted','alumni_shared','admin_shared'));

ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_application_management_origin_chk;
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_application_management_origin_chk, ADD CONSTRAINT jobs_application_management_origin_chk CHECK ((job_origin = 'employer_posted') OR (application_management_enabled = false));

CREATE OR REPLACE FUNCTION public.app_can_manage_job_applications(
  p_job_id uuid,
  p_user_id uuid DEFAULT auth.uid()
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.jobs j
    WHERE j.id = p_job_id
      AND COALESCE(j.job_origin, 'employer_posted') = 'employer_posted'
      AND COALESCE(j.application_management_enabled, true) = true
      AND (
        j.employer_owner_id = p_user_id
        OR j.posted_by = p_user_id
        OR j.created_by = p_user_id
        OR j.user_id = p_user_id
        OR EXISTS (
          SELECT 1
          FROM public.companies c
          WHERE c.id = j.company_id
            AND c.created_by = p_user_id
        )
      )
      AND EXISTS (
        SELECT 1
        FROM public.profiles p
        WHERE p.id = p_user_id
          AND p.role = 'employer'
          AND p.approval_status = 'approved'
          AND COALESCE(p.is_deleted, false) = false
          AND COALESCE(p.is_active, true) = true
      )
  );
$function$;

-- SECURITY DEFINER fixes for FORCE RLS helper pattern.
CREATE OR REPLACE FUNCTION public.fc_is_employer_approved(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = COALESCE(p_user_id, auth.uid())
      AND p.role = 'employer'
      AND p.approval_status = 'approved'
  );
$function$;

CREATE OR REPLACE FUNCTION public.is_employer_user(p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = p_user_id
      AND p.role = 'employer'
  );
$function$;

-- Core application status RPC: employer-owner only.
CREATE OR REPLACE FUNCTION public.set_application_status(
  p_application_id uuid,
  p_status text,
  p_notes text DEFAULT NULL::text,
  p_rejection_reason text DEFAULT NULL::text,
  p_internal_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_applicant_id uuid;
  v_job_id uuid;
  v_old_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT ja.applicant_id, ja.job_id, ja.status
    INTO v_applicant_id, v_job_id, v_old_status
  FROM public.job_applications ja
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RAISE EXCEPTION 'Application not found';
  END IF;

  IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN
    RAISE EXCEPTION 'Not authorized';
  END IF;

  IF p_status NOT IN ('submitted','under_review','shortlisted','interviewing','offered','hired','rejected','withdrawn') THEN
    RAISE EXCEPTION 'Invalid status value';
  END IF;

  UPDATE public.job_applications
     SET status = p_status,
         rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
         internal_notes = COALESCE(p_internal_notes, internal_notes),
         last_status_changed_at = now(),
         status_changed_by = v_user_id,
         updated_at = now()
   WHERE id = p_application_id;

  IF p_status NOT IN ('submitted', 'applied') THEN
    INSERT INTO public.notifications (user_id, type, title, message, link, metadata, created_at)
    VALUES (
      v_applicant_id,
      'job_application_status_change',
      'Application Status Updated',
      format('Status: %s', p_status),
      '/my-applications',
      jsonb_build_object('application_id', p_application_id, 'new_status', p_status, 'has_rejection_reason', p_rejection_reason IS NOT NULL),
      now()
    );
  END IF;

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (
    v_user_id,
    'update_application_status',
    'job_application',
    p_application_id::text,
    jsonb_build_object('old_status', v_old_status, 'new_status', p_status),
    now()
  );
END;
$function$;

-- Legacy helper fixes: profile_id + text entity_id.
CREATE OR REPLACE FUNCTION public.end_impersonation(p_session_token text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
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
  VALUES (
    v_admin_id,
    'impersonation_ended',
    'admin_impersonation_session',
    v_session_id::text,
    jsonb_build_object('target_user_id', v_target_user_id),
    now()
  );

  RETURN jsonb_build_object('success', true, 'message', 'Impersonation session ended');
END;
$function$;

commit;
