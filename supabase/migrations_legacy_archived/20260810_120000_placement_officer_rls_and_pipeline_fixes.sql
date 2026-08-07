-- ============================================================================
-- Migration: placement_officer_rls_and_pipeline_fixes
-- Date: 2026-08-10
-- RCA: Placement Officer Logical Flow Audit + Workflow Pipeline Audit
--
-- Root Cause 1: Permission Layer Divergence
--   The 'placement_drives.manage' permission was added to the placement_officer
--   role catalog but never wired into 3 RLS policy sets and 1 RPC auth check.
--
-- Root Cause 2: Pipeline State Machine Bypass
--   Three RPCs modify placement_status without going through the centralized
--   transition validator, allowing invalid state transitions.
--
-- Fixes:
--   FIX-1 (P0-WF1): update_placement_drive_status auth → fc_is_placement_admin
--   FIX-2 (P0-WF2): withdraw_application → also set placement_status
--   FIX-3 (P0-WF3): create_placement_offer → add pre-status check
--   FIX-4 (P0-1):  RLS on placement_eligibility_rules → add placement_drives.manage
--   FIX-5 (P0-2):  RLS on jobs → add placement_drives.manage for drive-linked ops
--   FIX-6 (P0-3):  RLS on student_placement_profiles → student self-service policy
--   FIX-7 (P1-WF3): withdraw_placement_offer → guard against hired applications
--   FIX-8 (P3-WF3): trigger to auto-update jobs.placement_status when drive closes
-- ============================================================================

-- ============================================================================
-- FIX-1 (P0-WF1): update_placement_drive_status — fix auth check
-- ============================================================================
-- RCA: Uses require_admin_or_service_role() which checks is_admin_like()
-- (platform.tenants.manage OR tenant.members.manage OR tenant.content.moderate).
-- Placement officers have placement_drives.manage, NOT any of those three.
-- All other placement RPCs correctly use fc_is_placement_admin().
-- This was the ONLY placement RPC using the wrong auth check.

CREATE OR REPLACE FUNCTION public.update_placement_drive_status(p_drive_id uuid, p_new_status text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_old_status text;
  v_tenant uuid := current_tenant_id();
begin
  -- FIX-1: Use fc_is_placement_admin() (includes placement_officer) instead of
  -- require_admin_or_service_role() (only checks is_admin_like — excludes PO).
  PERFORM require_feature_flag('placements_enabled');
  IF NOT fc_is_placement_admin() THEN
    RAISE EXCEPTION 'Placement admin access required'
      USING ERRCODE = '42501';
  END IF;

  SELECT status INTO v_old_status
    FROM placement_drives
    WHERE id = p_drive_id
      AND tenant_id = v_tenant
    FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Placement drive not found: %', p_drive_id
      USING ERRCODE = 'P0002';
  END IF;

  IF NOT is_valid_drive_status_transition(v_old_status, p_new_status) THEN
    RAISE EXCEPTION 'Invalid drive status transition from % to %',
      v_old_status, p_new_status
      USING ERRCODE = '23514';
  END IF;

  UPDATE placement_drives
    SET status = p_new_status,
        updated_at = now()
    WHERE id = p_drive_id
      AND tenant_id = v_tenant;
end;
$function$;

-- ============================================================================
-- FIX-2 (P0-WF2): withdraw_application — also set placement_status
-- ============================================================================
-- RCA: Sets status = 'withdrawn' but NOT placement_status = 'withdrawn'.
-- The entire placement pipeline reads placement_status, so withdrawn
-- applications remain visible as active to students, POs, and the
-- duplicate-application check in apply_to_placement_drive_secure.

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

  -- FIX-2: Set BOTH status and placement_status when the application is linked
  -- to a placement drive. The placement pipeline reads placement_status.
  UPDATE job_applications
  SET status = 'withdrawn',
      placement_status = CASE WHEN placement_drive_id IS NOT NULL THEN 'withdrawn' ELSE placement_status END,
      updated_at = now()
  WHERE id = p_application_id AND tenant_id = v_tenant;

  -- Log activity for placement withdrawals
  IF v_app.placement_drive_id IS NOT NULL THEN
    INSERT INTO activity_events (
      action_code, action_label, actor_id, actor_role, category,
      entity_type, entity_id, old_values, new_values, metadata, tenant_id
    )
    SELECT
      'placement_application_withdrawn',
      'Student withdrew placement application',
      v_user_id,
      p.primary_role::text,
      'placement',
      'job_application',
      p_application_id,
      jsonb_build_object('placement_status', v_app.placement_status, 'status', v_app.status),
      jsonb_build_object('placement_status', 'withdrawn', 'status', 'withdrawn'),
      jsonb_build_object('application_id', p_application_id, 'drive_id', v_app.placement_drive_id, 'reason', p_reason),
      v_tenant
    FROM profiles p
    WHERE p.id = v_user_id AND p.tenant_id = v_tenant;
  END IF;

  RETURN jsonb_build_object('success', true, 'message', 'Application withdrawn');
END;
$function$;

-- ============================================================================
-- FIX-3 (P0-WF3): create_placement_offer — add pre-status transition check
-- ============================================================================
-- RCA: Directly sets placement_status = 'offered' without checking the current
-- status. Offers could be created for applications in 'applied', 'rejected',
-- or 'withdrawn' status, bypassing the entire screening pipeline.

CREATE OR REPLACE FUNCTION public.create_placement_offer(
  p_application_id uuid,
  p_file_path text DEFAULT NULL::text,
  p_file_name text DEFAULT NULL::text,
  p_notes text DEFAULT NULL::text,
  p_ctc numeric DEFAULT NULL::numeric,
  p_role text DEFAULT NULL::text,
  p_location text DEFAULT NULL::text,
  p_joining_date date DEFAULT NULL::date,
  p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_job_id UUID;
  v_applicant_id UUID;
  v_drive_id UUID;
  v_employer_id UUID;
  v_offer_id UUID;
  v_existing_offer_id UUID;
  v_current_placement_status TEXT;
  v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_is_admin := fc_is_placement_admin(v_user_id);

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  -- Lock the application row and fetch current status
  SELECT ja.job_id, ja.applicant_id, ja.placement_drive_id, ja.placement_status
  INTO v_job_id, v_applicant_id, v_drive_id, v_current_placement_status
  FROM job_applications ja
  WHERE ja.id = p_application_id AND ja.tenant_id = v_tenant
  FOR UPDATE;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  -- FIX-3: Validate that the application is in a valid state to receive an offer.
  -- Offers should only be created from 'shortlisted' or 'interview_completed'.
  -- This prevents bypassing the screening → interview pipeline.
  IF v_current_placement_status NOT IN ('shortlisted', 'interview_completed', 'offered') THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'Offer can only be created for shortlisted or interview-completed applications (current status: ' || v_current_placement_status || ')'
    );
  END IF;

  -- If already offered, return early (idempotent)
  IF v_current_placement_status = 'offered' THEN
    SELECT id INTO v_existing_offer_id
    FROM offer_letters
    WHERE application_id = p_application_id
      AND offer_source = 'placement_admin'
      AND status IN ('sent', 'viewed', 'accepted')
      AND tenant_id = v_tenant;

    IF v_existing_offer_id IS NOT NULL THEN
      RETURN jsonb_build_object('success', false, 'error', 'An active placement offer already exists for this application', 'existing_offer_id', v_existing_offer_id);
    END IF;
  END IF;

  IF v_drive_id IS NULL THEN
    SELECT j.placement_drive_id INTO v_drive_id
    FROM jobs j WHERE j.id = v_job_id AND j.tenant_id = v_tenant;
  END IF;

  IF v_drive_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application is not linked to a placement drive');
  END IF;

  SELECT id INTO v_existing_offer_id
  FROM offer_letters
  WHERE application_id = p_application_id
    AND offer_source = 'placement_admin'
    AND status IN ('sent', 'viewed', 'accepted')
    AND tenant_id = v_tenant;

  IF v_existing_offer_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'An active placement offer already exists for this application', 'existing_offer_id', v_existing_offer_id);
  END IF;

  SELECT COALESCE(j.posted_by, j.created_by) INTO v_employer_id
  FROM jobs j WHERE j.id = v_job_id AND j.tenant_id = v_tenant;

  BEGIN
    INSERT INTO offer_letters (
      job_id, application_id, employer_id, applicant_id,
      file_path, file_name, notes, status, sent_at, expires_at,
      offer_source, ctc, role, location, joining_date, tenant_id
    ) VALUES (
      v_job_id, p_application_id, v_employer_id, v_applicant_id,
      COALESCE(p_file_path, ''), COALESCE(p_file_name, 'Placement Offer'),
      p_notes, 'sent', now(), p_expires_at,
      'placement_admin', p_ctc, p_role, p_location, p_joining_date, v_tenant
    ) RETURNING id INTO v_offer_id;

    UPDATE job_applications
    SET placement_status = 'offered', offered_at = now(), updated_at = now()
    WHERE id = p_application_id AND tenant_id = v_tenant;

    INSERT INTO activity_events (
      action_code, action_label, actor_id, actor_role,
      category, entity_type, entity_id, old_values, new_values, metadata, tenant_id
    )
    SELECT
      'placement_offer_created',
      'Created placement offer',
      v_user_id,
      p.primary_role::text,
      'placement',
      'job_application',
      p_application_id,
      jsonb_build_object('placement_status', v_current_placement_status),
      jsonb_build_object('offer_id', v_offer_id, 'status', 'sent', 'placement_status', 'offered'),
      jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'drive_id', v_drive_id, 'ctc', p_ctc, 'role', p_role),
      v_tenant
    FROM profiles p WHERE p.id = v_user_id AND p.tenant_id = v_tenant;

  EXCEPTION WHEN OTHERS THEN
    RAISE;
  END;

  RETURN jsonb_build_object('success', true, 'offer_id', v_offer_id);
END;
$function$;

-- ============================================================================
-- FIX-4 (P0-1): RLS on placement_eligibility_rules — add placement_drives.manage
-- ============================================================================
-- RCA: INSERT/UPDATE/DELETE policies only allow tenant.members.manage.
-- Placement officers have placement_drives.manage, not tenant.members.manage.
-- They cannot create/edit/delete eligibility rules — core workflow broken.

-- Drop and recreate the three write policies with placement_drives.manage added.
DROP POLICY IF EXISTS placement_eligibility_rules_default_insert ON public.placement_eligibility_rules;
DROP POLICY IF EXISTS placement_eligibility_rules_default_update ON public.placement_eligibility_rules;
DROP POLICY IF EXISTS placement_eligibility_rules_default_delete ON public.placement_eligibility_rules;

CREATE POLICY placement_eligibility_rules_default_insert
  ON public.placement_eligibility_rules FOR INSERT
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
  );

CREATE POLICY placement_eligibility_rules_default_update
  ON public.placement_eligibility_rules FOR UPDATE
  USING (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
  )
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
  );

CREATE POLICY placement_eligibility_rules_default_delete
  ON public.placement_eligibility_rules FOR DELETE
  USING (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
  );

-- ============================================================================
-- FIX-5 (P0-2): RLS on jobs — add placement_drives.manage for drive-linked ops
-- ============================================================================
-- RCA: INSERT/UPDATE policies only allow tenant.members.manage.
-- Placement officers need to create jobs for drives and link/unlink jobs.
-- The placement_drives.manage permission covers drive-linked job operations.
-- We scope the additional permission to jobs that have a placement_drive_id
-- to prevent placement officers from modifying non-placement jobs.

DROP POLICY IF EXISTS jobs_default_insert ON public.jobs;
DROP POLICY IF EXISTS jobs_default_update ON public.jobs;

CREATE POLICY jobs_default_insert
  ON public.jobs FOR INSERT
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR (has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
        AND placement_drive_id IS NOT NULL)
  );

CREATE POLICY jobs_default_update
  ON public.jobs FOR UPDATE
  USING (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR (has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
        AND placement_drive_id IS NOT NULL)
  )
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR (has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
        AND placement_drive_id IS NOT NULL)
  );

-- ============================================================================
-- FIX-6 (P0-3): RLS on student_placement_profiles — student self-service
-- ============================================================================
-- RCA: INSERT/UPDATE/DELETE only allow tenant.members.manage.
-- Students have no admin permission, so they cannot upsert their own placement
-- profile (CGPA, skills, certifications). The entire student placement profile
-- feature is broken for students.
-- Fix: Add student self-service policies (profile_id = auth.uid()) for INSERT
-- and UPDATE. DELETE remains admin-only (students can clear data but not delete).

DROP POLICY IF EXISTS student_placement_profiles_default_insert ON public.student_placement_profiles;
DROP POLICY IF EXISTS student_placement_profiles_default_update ON public.student_placement_profiles;

CREATE POLICY student_placement_profiles_default_insert
  ON public.student_placement_profiles FOR INSERT
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
    OR profile_id = auth.uid()
  );

CREATE POLICY student_placement_profiles_default_update
  ON public.student_placement_profiles FOR UPDATE
  USING (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
    OR profile_id = auth.uid()
  )
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage'::text)
    OR has_tenant_permission(tenant_id, 'placement_drives.manage'::text)
    OR profile_id = auth.uid()
  );

-- ============================================================================
-- FIX-7 (P1-WF3): withdraw_placement_offer — guard against hired applications
-- ============================================================================
-- RCA: Sets placement_status = 'withdrawn' without checking if the application
-- is already 'hired' (offer accepted). Withdrawing an offer for a hired
-- application would lose the hiring record.
-- The RPC already checks offer.status IN ('accepted', 'declined') and blocks,
-- but this is defense-in-depth at the application level too.

CREATE OR REPLACE FUNCTION public.withdraw_placement_offer(p_offer_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_offer RECORD;
  v_job_title TEXT;
  v_company_name TEXT;
  v_app_placement_status TEXT;
BEGIN
  PERFORM require_feature_flag('placements_enabled');
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;
  v_is_admin := fc_is_placement_admin(v_user_id);
  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT ol.id, ol.application_id, ol.job_id, ol.status, ol.applicant_id
  INTO v_offer
  FROM offer_letters ol
  WHERE ol.id = p_offer_id
    AND ol.offer_source = 'placement_admin'
    AND ol.tenant_id = current_tenant_id();

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found');
  END IF;
  IF v_offer.status IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot withdraw an offer that has already been responded to');
  END IF;

  -- FIX-7: Defense-in-depth — check application status before withdrawing.
  -- If the application is already 'hired', do not allow offer withdrawal.
  SELECT ja.placement_status INTO v_app_placement_status
  FROM job_applications ja
  WHERE ja.id = v_offer.application_id AND ja.tenant_id = current_tenant_id();

  IF v_app_placement_status = 'hired' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot withdraw offer — applicant has already been hired');
  END IF;

  SELECT j.title, j.company_name INTO v_job_title, v_company_name
  FROM jobs j WHERE j.id = v_offer.job_id AND j.tenant_id = current_tenant_id();

  UPDATE offer_letters
  SET status = 'withdrawn', updated_at = now()
  WHERE id = p_offer_id AND tenant_id = current_tenant_id();

  UPDATE job_applications
  SET placement_status = 'withdrawn', updated_at = now()
  WHERE id = v_offer.application_id AND tenant_id = current_tenant_id();

  INSERT INTO activity_events (
    action_code, action_label, actor_id, actor_role, category,
    entity_type, entity_id, old_values, new_values, metadata, tenant_id
  )
  SELECT
    'placement_offer_withdrawn',
    'Admin withdrew placement offer',
    v_user_id,
    p.primary_role::text,
    'placement',
    'job_application',
    v_offer.application_id,
    jsonb_build_object('status', v_offer.status, 'placement_status', v_app_placement_status),
    jsonb_build_object('status', 'withdrawn', 'placement_status', 'withdrawn'),
    jsonb_build_object('offer_id', p_offer_id),
    current_tenant_id()
  FROM profiles p
  WHERE p.id = v_user_id AND p.tenant_id = current_tenant_id();

  IF v_offer.applicant_id IS NOT NULL THEN
    INSERT INTO notifications (recipient_id, type, title, message, link, metadata, is_read, created_at, tenant_id)
    VALUES (
      v_offer.applicant_id,
      'offer_letter_received',
      'Placement Offer Withdrawn',
      COALESCE(
        'The placement offer for "' || v_job_title || '"' ||
        CASE WHEN v_company_name IS NOT NULL THEN ' at ' || v_company_name ELSE '' END ||
        ' has been withdrawn. Please contact the placement office for more details.',
        'A placement offer has been withdrawn. Please contact the placement office for more details.'
      ),
      '/placement/status',
      jsonb_build_object('offer_id', p_offer_id, 'application_id', v_offer.application_id, 'action', 'withdrawn'),
      false,
      now(),
      current_tenant_id()
    );
  END IF;

  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn');
END;
$function$;

-- ============================================================================
-- FIX-8 (P3-WF3): Trigger to auto-update jobs.placement_status when drive closes
-- ============================================================================
-- RCA: When a drive is closed/cancelled, linked jobs still show
-- placement_status = 'drive_open'. Students may try to apply through the job
-- board. This trigger auto-updates linked jobs when the drive status changes.

CREATE OR REPLACE FUNCTION public.trg_fn_sync_drive_job_placement_status()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  -- Only act when status changed
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    IF NEW.status IN ('closed', 'cancelled') THEN
      -- Drive closed/cancelled → mark linked jobs as drive_closed
      UPDATE jobs
      SET placement_status = 'drive_closed', updated_at = now()
      WHERE placement_drive_id = NEW.id
        AND tenant_id = NEW.tenant_id
        AND placement_status = 'drive_open';
    ELSIF NEW.status = 'open' THEN
      -- Drive reopened → mark linked jobs back to drive_open
      UPDATE jobs
      SET placement_status = 'drive_open', updated_at = now()
      WHERE placement_drive_id = NEW.id
        AND tenant_id = NEW.tenant_id
        AND placement_status = 'drive_closed';
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_sync_drive_job_placement_status ON public.placement_drives;

CREATE TRIGGER trg_sync_drive_job_placement_status
  AFTER UPDATE OF status ON public.placement_drives
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_fn_sync_drive_job_placement_status();

-- ============================================================================
-- Verification queries (run after apply to confirm)
-- ============================================================================

-- End of migration
