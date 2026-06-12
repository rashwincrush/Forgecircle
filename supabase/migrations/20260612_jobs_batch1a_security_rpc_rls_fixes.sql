-- Batch 1A: Job Portal Security, RPC, and RLS Fixes
-- Date: 2026-06-12
-- Scope:
--   1. Add disable_job_secure() RPC to replace unsafe frontend direct writes
--   2. Fix can_view_applications() ownership gap (missing created_by / user_id)
--   3. Add application status transition validation in set_application_status()
--   4. Fix set_application_status_basic() to use updated can_view_applications()
--   5. Remove companies_legacy_open_access RLS policy if still present
--   6. Tighten resume storage INSERT policy to enforce owner = auth.uid()

begin;

-- ============================================================================
-- 1. disable_job_secure() RPC
-- ============================================================================
-- Replaces unsafe frontend direct writes:
--   await supabase.from('jobs').update({ is_active: false }).eq('id', job.id)

CREATE OR REPLACE FUNCTION public.disable_job_secure(
  p_job_id uuid,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_job record;
  v_is_owner boolean;
  v_is_admin boolean;
BEGIN
  -- Auth check
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  -- Blocked / rejected / inactive user check
  IF public.is_user_blocked(v_user_id) THEN
    RAISE EXCEPTION 'User is blocked and cannot modify jobs'
      USING ERRCODE = '42501';
  END IF;

  IF public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Rejected profile cannot modify jobs'
      USING ERRCODE = '42501';
  END IF;

  IF public.app_profile_is_deleted_or_inactive() THEN
    RAISE EXCEPTION 'Inactive or deleted profile cannot modify jobs'
      USING ERRCODE = '42501';
  END IF;

  -- Fetch job with ownership fields
  SELECT id, posted_by, created_by, user_id, title, company_name
    INTO v_job
    FROM public.jobs
   WHERE id = p_job_id;

  IF v_job.id IS NULL THEN
    RAISE EXCEPTION 'Job not found'
      USING ERRCODE = 'P0001';
  END IF;

  -- Ownership: check posted_by, created_by, or user_id
  v_is_owner := (
    v_job.posted_by = v_user_id
    OR v_job.created_by = v_user_id
    OR v_job.user_id = v_user_id
  );

  -- Admin check
  v_is_admin := public.fc_is_admin() OR public.fc_is_super_admin() OR public.is_site_admin();

  IF NOT v_is_owner AND NOT v_is_admin THEN
    RAISE EXCEPTION 'You do not have permission to disable this job'
      USING ERRCODE = '42501';
  END IF;

  -- Perform the disable
  UPDATE public.jobs
     SET is_active = false,
         status = 'closed',
         updated_at = NOW()
   WHERE id = p_job_id;

  -- Audit log
  INSERT INTO public.activity_logs (
    profile_id,
    action,
    entity_type,
    entity_id,
    details,
    created_at
  ) VALUES (
    v_user_id,
    'disable_job',
    'job',
    p_job_id::text,
    jsonb_build_object(
      'reason', p_reason,
      'was_owner', v_is_owner,
      'was_admin', v_is_admin,
      'previous_state', jsonb_build_object('is_active', true)
    ),
    NOW()
  );

  -- Notification to job owner (if admin disabled on behalf)
  IF v_is_admin AND NOT v_is_owner AND v_job.posted_by IS NOT NULL THEN
    INSERT INTO public.notifications (
      recipient_id,
      type,
      title,
      message,
      link,
      metadata,
      created_at
    ) VALUES (
      v_job.posted_by,
      'job',
      'Job Disabled',
      format('Your job "%s" has been disabled%s', v_job.title, COALESCE(' by an administrator: ' || p_reason, '')),
      '/jobs',
      jsonb_build_object('job_id', p_job_id, 'entity_type', 'job', 'status', 'disabled', 'original_type', 'job_disabled'),
      NOW()
    );
  END IF;
END;
$function$;


-- ============================================================================
-- 2. Fix can_view_applications() ownership gap
-- ============================================================================
-- Previously only checked posted_by; now checks posted_by, created_by, user_id.
-- Switches from is_admin() to fc_is_admin() for consistency with other policies.

CREATE OR REPLACE FUNCTION public.can_view_applications(p_job_id uuid)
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
      AND (
        j.posted_by = auth.uid()
        OR j.created_by = auth.uid()
        OR j.user_id = auth.uid()
        OR public.fc_is_admin()
        OR public.fc_is_super_admin()
        OR public.is_site_admin()
      )
  );
$function$;


-- ============================================================================
-- 3. Application status transition validation
-- ============================================================================
-- Enforces a canonical transition matrix inside set_application_status().
-- Admins/super_admins can override ONLY if explicitly needed; for now all
-- callers including admins must respect the matrix to prevent accidental
-- invalid lifecycle jumps.

CREATE OR REPLACE FUNCTION public.is_valid_status_transition(
  p_old_status text,
  p_new_status text
)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $function$
SELECT CASE
  -- Terminal states: no further forward movement (except admin reopen, not allowed here)
  WHEN p_old_status = 'withdrawn'  THEN false
  WHEN p_old_status = 'rejected'   THEN false
  WHEN p_old_status = 'hired'      THEN false

  -- Valid forward transitions
  WHEN p_old_status = 'submitted'     AND p_new_status IN ('under_review', 'rejected', 'withdrawn')            THEN true
  WHEN p_old_status = 'under_review'  AND p_new_status IN ('shortlisted', 'rejected', 'withdrawn')             THEN true
  WHEN p_old_status = 'shortlisted'   AND p_new_status IN ('interviewing', 'rejected', 'withdrawn')              THEN true
  WHEN p_old_status = 'interviewing'  AND p_new_status IN ('offered', 'rejected', 'withdrawn')                  THEN true
  WHEN p_old_status = 'offered'       AND p_new_status IN ('hired', 'rejected', 'withdrawn')                    THEN true

  -- Same-status updates are allowed (e.g., re-saving notes)
  WHEN p_old_status = p_new_status THEN true

  -- Everything else is invalid
  ELSE false
END;
$function$;


-- ============================================================================
-- 4. Update set_application_status() with transition validation
--    and broader ownership check (posted_by / created_by / user_id)
-- ============================================================================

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
    v_job_poster UUID;
    v_job_created_by UUID;
    v_job_user_id UUID;
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
    v_is_owner boolean;
    v_is_admin boolean;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    SELECT
      ja.applicant_id,
      j.id,
      j.posted_by,
      j.created_by,
      j.user_id,
      ja.status
    INTO
      v_applicant_id,
      v_job_id,
      v_job_poster,
      v_job_created_by,
      v_job_user_id,
      v_old_status
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    -- Ownership check
    v_is_owner := (
      v_job_poster = v_user_id
      OR v_job_created_by = v_user_id
      OR v_job_user_id = v_user_id
    );

    v_is_admin := public.fc_is_admin() OR public.fc_is_super_admin() OR public.is_site_admin();

    IF NOT v_is_owner AND NOT v_is_admin THEN
        RAISE EXCEPTION 'Not authorized';
    END IF;

    -- Transition validation
    IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
        RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_status;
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

    -- Notification (skip for submitted/applied self-updates)
    IF p_status NOT IN ('submitted', 'applied') THEN
        INSERT INTO public.notifications (
            user_id, type, title, message, link, metadata, created_at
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
$function$;


-- ============================================================================
-- 5. Update set_application_status_basic() to use fixed can_view_applications()
-- ============================================================================

CREATE OR REPLACE FUNCTION public.set_application_status_basic(
  p_application_id uuid,
  p_status text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_job_id uuid;
  v_old_status text;
BEGIN
  -- Fetch job_id and current status for this application
  SELECT job_id, status
    INTO v_job_id, v_old_status
    FROM public.job_applications
   WHERE id = p_application_id;

  IF v_job_id IS NULL THEN
    RAISE EXCEPTION 'Application not found for id: %', p_application_id;
  END IF;

  -- Use the updated helper to check if current user can manage applications for this job
  IF NOT public.can_view_applications(v_job_id) THEN
    RAISE EXCEPTION 'You are not allowed to update applications for this job';
  END IF;

  -- Validate transition
  IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
    RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_status;
  END IF;

  UPDATE public.job_applications
     SET status     = p_status,
         updated_at = NOW()
   WHERE id = p_application_id;
END;
$function$;


-- ============================================================================
-- 6. Remove companies_legacy_open_access if it still exists
-- ============================================================================
-- Two earlier migrations already dropped this, but schema.sql still carries it
-- because it is a static dump. This ensures the policy is gone regardless.

DROP POLICY IF EXISTS "companies_legacy_open_access" ON public.companies;


-- ============================================================================
-- 7. Tighten resume storage INSERT policy to require owner = auth.uid()
-- ============================================================================
-- The old policy allowed any authenticated user to upload. The owner column
-- is automatically set to auth.uid() by Supabase on authenticated uploads,
-- so enforcing owner = auth.uid() is safe and preserves existing behavior
-- for legitimate uploads via the authenticated client.

DROP POLICY IF EXISTS "Anyone can upload resumes" ON storage.objects;

CREATE POLICY "resumes_insert_owner_only"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'resumes'
  AND auth.uid() = owner
);

commit;
