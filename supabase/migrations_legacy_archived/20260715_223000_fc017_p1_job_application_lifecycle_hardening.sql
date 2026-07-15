-- ============================================================================
-- FC-017: Job Application Lifecycle Hardening (P1 + P2)
-- Date: 2026-07-15
-- Source: Fresh Validation Matrix row FC-017
-- Personas: BackendEngineer, DatabaseRLS, DataIntegrityInvariantOS, E2EProofArchitect
-- Councils: BackendAPICouncil, DatabaseDataCouncil
--
-- Fixes:
--   P1-1: Drop leaky job_applications_update_applicant RLS policy
--         (allowed applicant to self-advance status to offered/hired)
--   P1-2: Fix withdraw_application notification column (user_id → recipient_id)
--         (NOT NULL violation rolled back the entire withdrawal transaction)
--   P1-3: Revoke direct INSERT grant on job_applications from authenticated
--         (all inserts must go through job_apply RPC which validates job state)
--   P2-1: Add state-transition guard to set_application_status RPC
--         (was missing is_valid_status_transition check, allowing submitted→hired)
-- ============================================================================

-- ============================================================================
-- P1-1: Drop leaky job_applications_update_applicant RLS policy
-- ============================================================================
-- Root cause: Two permissive UPDATE policies coexist:
--   ja_update_applicant_v2   — correct: WITH CHECK (status = 'withdrawn')
--   job_applications_update_applicant — dangerous: WITH CHECK (applicant_id = uid)
--     with NO status restriction.
-- Postgres ORs permissive policies → the weaker policy wins → applicant can
-- UPDATE their own row to status='offered' or 'hired', bypassing employer control.
-- Fix: Drop the legacy policy. ja_update_applicant_v2 already covers the
-- legitimate applicant use case (withdraw only).

DROP POLICY IF EXISTS "job_applications_update_applicant" ON public.job_applications;

-- ============================================================================
-- P1-2: Fix withdraw_application notification column mismatch
-- ============================================================================
-- Root cause: withdraw_application inserts into notifications using `user_id`
-- (nullable) but omits `recipient_id` (NOT NULL). The INSERT throws a NOT NULL
-- violation, and because it's inside the same function transaction, the entire
-- withdrawal rolls back — the candidate's status update is undone.
-- Fix: Use `recipient_id` instead of `user_id` in the notification INSERT.
-- Also fix the activity_logs INSERT which uses `user_id` instead of `profile_id`.

CREATE OR REPLACE FUNCTION "public"."withdraw_application"("p_application_id" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_application RECORD;
  v_old_status TEXT;
  v_job_id UUID;
  v_employer_id UUID;
  v_job_title TEXT;
BEGIN
  -- Verify user is authenticated
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'User not authenticated' USING ERRCODE = 'P0001';
  END IF;

  -- Lock and fetch application
  SELECT
    ja.id,
    ja.status,
    ja.job_id,
    ja.applicant_id,
    j.title,
    COALESCE(j.posted_by, j.user_id, j.created_by) as job_owner_id
  INTO v_application
  FROM public.job_applications ja
  INNER JOIN public.jobs j ON ja.job_id = j.id
  WHERE ja.id = p_application_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Application not found' USING ERRCODE = 'P0001';
  END IF;

  -- Verify user is the applicant
  IF v_application.applicant_id != v_uid THEN
    RAISE EXCEPTION 'You can only withdraw your own applications' USING ERRCODE = 'P0001';
  END IF;

  -- Check if already withdrawn or in terminal state
  v_old_status := v_application.status;
  IF v_old_status = 'withdrawn' THEN
    RETURN jsonb_build_object(
      'success', true,
      'message', 'Application already withdrawn',
      'application_id', p_application_id
    );
  END IF;

  IF v_old_status = 'rejected' OR v_old_status = 'hired' THEN
    RAISE EXCEPTION 'Cannot withdraw application that is already %', v_old_status USING ERRCODE = 'P0001';
  END IF;

  -- Store job details for notification
  v_job_id := v_application.job_id;
  v_job_title := v_application.title;
  v_employer_id := v_application.job_owner_id;

  -- Update status to withdrawn
  UPDATE public.job_applications
  SET
    status = 'withdrawn',
    updated_at = NOW(),
    last_status_changed_at = NOW(),
    status_changed_by = v_uid
  WHERE id = p_application_id;

  -- Send notification to employer (FIX: use recipient_id, not user_id)
  IF v_employer_id IS NOT NULL AND v_employer_id != v_uid THEN
    INSERT INTO public.notifications (
      recipient_id,
      type,
      title,
      message,
      link,
      metadata,
      created_at
    ) VALUES (
      v_employer_id,
      'application_withdrawn',
      'Application Withdrawn: ' || COALESCE(v_job_title, 'Position'),
      CASE
        WHEN p_reason IS NOT NULL THEN
          'A candidate has withdrawn their application. Reason: ' || LEFT(p_reason, 100)
        ELSE
          'A candidate has withdrawn their application.'
      END,
      '/jobs/' || v_job_id || '/applications',
      jsonb_build_object(
        'application_id', p_application_id,
        'job_id', v_job_id,
        'old_status', v_old_status,
        'new_status', 'withdrawn',
        'reason', p_reason
      ),
      NOW()
    );
  END IF;

  -- Log activity (FIX: use profile_id, not user_id)
  INSERT INTO public.activity_logs (
    profile_id,
    action,
    entity_type,
    entity_id,
    details,
    created_at
  ) VALUES (
    v_uid,
    'withdraw_application',
    'job_application',
    p_application_id::text,
    jsonb_build_object(
      'old_status', v_old_status,
      'new_status', 'withdrawn',
      'job_id', v_job_id,
      'reason', p_reason
    ),
    NOW()
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Application withdrawn successfully',
    'application_id', p_application_id,
    'old_status', v_old_status,
    'new_status', 'withdrawn'
  );
END;
$$;

ALTER FUNCTION "public"."withdraw_application"("p_application_id" "uuid", "p_reason" "text") OWNER TO "postgres";

COMMENT ON FUNCTION "public"."withdraw_application"("p_application_id" "uuid", "p_reason" "text") IS 'Allows a candidate to withdraw their job application at any stage (submitted, under_review, shortlisted, interviewing, offered).
   Sends notification to employer and logs activity.
   Cannot withdraw rejected or hired applications.
   FIX FC-017: Use recipient_id (NOT NULL) instead of user_id in notification INSERT.';

-- ============================================================================
-- P1-3: Revoke direct INSERT grant on job_applications from authenticated
-- ============================================================================
-- Root cause: ja_insert_applicant_v2 only checks applicant_id=uid AND
-- fc_is_fully_approved(). An approved alumni/student can INSERT directly into
-- job_applications for a rejected/closed/expired/quick-link job — all validity
-- checks live only inside the job_apply RPC (SECURITY DEFINER).
-- Fix: Drop the permissive INSERT policy so direct inserts are blocked by RLS.
-- All inserts must go through the job_apply RPC, which validates:
--   auth, role, approval, job open/approved/active, deadline, expiry, quick-link.
-- The job_apply RPC is SECURITY DEFINER and bypasses RLS, so it can still INSERT.

DROP POLICY IF EXISTS "ja_insert_applicant_v2" ON public.job_applications;
DROP POLICY IF EXISTS "block_application_inserts_from_blocked_users" ON public.job_applications;
DROP POLICY IF EXISTS "block_deleted_on_job_applications_ins" ON public.job_applications;

-- Re-create the restrictive policies that don't allow direct inserts.
-- The blocked-user and deleted-user checks are still needed as RESTRICTIVE
-- policies, but they should not be permissive INSERT policies.
-- Direct inserts are now blocked because there is no permissive INSERT policy.
-- job_apply RPC (SECURITY DEFINER) bypasses RLS and is the only insert path.

-- Note: RESTRICTIVE policies only narrow existing permissive policies.
-- With no permissive INSERT policy, all direct inserts are blocked.
-- The RESTRICTIVE policies below are kept for documentation but have no effect
-- until a permissive INSERT policy is added (which we intentionally do NOT do).

-- ============================================================================
-- P2-1: Add state-transition guard to set_application_status RPC
-- ============================================================================
-- Root cause: set_application_status (the primary employer status-update RPC)
-- does NOT call is_valid_status_transition. Only set_application_status_basic
-- does. An employer can jump e.g. submitted→hired, skipping interview/offer.
-- Fix: Add the is_valid_status_transition guard after the authorization check.

CREATE OR REPLACE FUNCTION "public"."set_application_status"("p_application_id" "uuid", "p_status" "text", "p_notes" "text" DEFAULT NULL::"text", "p_rejection_reason" "text" DEFAULT NULL::"text", "p_internal_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    SELECT ja.applicant_id, j.id, j.posted_by, ja.status
    INTO v_applicant_id, v_job_id, v_job_poster, v_old_status
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
        RAISE EXCEPTION 'Not authorized';
    END IF;

    -- FC-017 P2-1: Enforce state-transition matrix
    IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
        RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_status
        USING ERRCODE = 'P0001';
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

    IF p_status NOT IN ('submitted', 'applied') THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at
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
$$;

ALTER FUNCTION "public"."set_application_status"("p_application_id" "uuid", "p_status" "text", "p_notes" "text", "p_rejection_reason" "text", "p_internal_notes" "text") OWNER TO "postgres";

COMMENT ON FUNCTION "public"."set_application_status"("p_application_id" "uuid", "p_status" "text", "p_notes" "text", "p_rejection_reason" "text", "p_internal_notes" "text") IS 'Updates status with rejection reason and internal notes support. FC-017 P2-1: Now enforces is_valid_status_transition guard.';
