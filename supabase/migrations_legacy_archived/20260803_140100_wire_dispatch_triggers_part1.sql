-- ============================================================================
-- Migration: wire_dispatch_triggers_part1
-- Created: 2026-08-03
-- Purpose: Create triggers on public.connections, public.jobs, and
--          public.job_applications that call dispatch_notification()
--          instead of the old direct INSERT into notifications.
--          This fixes the schema split issue where triggers were only
--          on public_legacy tables.
-- ============================================================================

-- ============================================================================
-- 1. CONNECTIONS — connection_request (INSERT) + connection_accepted (UPDATE)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_connection()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_requester_name TEXT;
BEGIN
  -- INSERT: new connection request → notify recipient
  IF TG_OP = 'INSERT' THEN
    SELECT COALESCE(first_name || ' ' || last_name, email) INTO v_requester_name
    FROM public.profiles WHERE id = new.requester_id;

    PERFORM public.dispatch_notification(
      p_recipient_id := new.recipient_id,
      p_type := 'connection_request',
      p_title := 'New connection request',
      p_message := COALESCE(v_requester_name, 'Someone') || ' wants to connect with you',
      p_link := '/connections',
      p_metadata := jsonb_build_object(
        'entity_id', new.id::text,
        'entity_type', 'connection',
        'requester_id', new.requester_id::text,
        'requester_name', v_requester_name
      ),
      p_idempotency_key := 'conn_req_' || new.id::text,
      p_sender_id := new.requester_id
    );
    RETURN new;
  END IF;

  -- UPDATE: status changed to accepted → notify requester
  IF TG_OP = 'UPDATE' AND new.status IS DISTINCT FROM old.status AND new.status = 'accepted' THEN
    PERFORM public.dispatch_notification(
      p_recipient_id := new.requester_id,
      p_type := 'connection_accepted',
      p_title := 'Connection accepted',
      p_message := 'Your connection request has been accepted',
      p_link := '/connections',
      p_metadata := jsonb_build_object(
        'entity_id', new.id::text,
        'entity_type', 'connection',
        'recipient_id', new.recipient_id::text
      ),
      p_idempotency_key := 'conn_acc_' || new.id::text,
      p_sender_id := new.recipient_id
    );
  END IF;

  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_connection ON public.connections;
CREATE TRIGGER trg_dispatch_connection
  AFTER INSERT OR UPDATE OF status ON public.connections
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_connection();

-- ============================================================================
-- 2. JOBS — job_posted (INSERT) + job_approved/job_rejected (UPDATE approval_status)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_jobs()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_admin_count INT;
  v_admin RECORD;
BEGIN
  -- INSERT: new job posted → notify admins
  IF TG_OP = 'INSERT' THEN
    -- Notify all admin-like users
    FOR v_admin IN
      SELECT p.id FROM public.profiles p WHERE public.is_admin_like(p.id)
    LOOP
      PERFORM public.dispatch_notification(
        p_recipient_id := v_admin.id,
        p_type := 'job_posted',
        p_title := 'New job pending approval',
        p_message := 'A new job "' || COALESCE(new.title, 'Untitled') || '" is pending approval',
        p_link := '/admin/jobs',
        p_metadata := jsonb_build_object(
          'job_id', new.id::text,
          'job_title', new.title,
          'employer_id', new.user_id::text
        ),
        p_idempotency_key := 'job_posted_' || new.id::text || '_' || v_admin.id::text,
        p_sender_id := new.user_id
      );
    END LOOP;
    RETURN new;
  END IF;

  -- UPDATE: approval_status changed → notify employer
  IF TG_OP = 'UPDATE' AND new.approval_status IS DISTINCT FROM old.approval_status THEN
    IF new.approval_status = 'approved' THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := new.user_id,
        p_type := 'job_approved',
        p_title := 'Job approved',
        p_message := 'Your job "' || COALESCE(new.title, 'Untitled') || '" has been approved',
        p_link := '/jobs/' || new.id::text,
        p_metadata := jsonb_build_object('job_id', new.id::text, 'job_title', new.title),
        p_idempotency_key := 'job_approved_' || new.id::text
      );
    ELSIF new.approval_status = 'rejected' THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := new.user_id,
        p_type := 'job_rejected',
        p_title := 'Job rejected',
        p_message := 'Your job "' || COALESCE(new.title, 'Untitled') || '" has been rejected',
        p_link := '/jobs/' || new.id::text,
        p_metadata := jsonb_build_object('job_id', new.id::text, 'job_title', new.title),
        p_idempotency_key := 'job_rejected_' || new.id::text
      );
    END IF;
  END IF;

  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_jobs ON public.jobs;
CREATE TRIGGER trg_dispatch_jobs
  AFTER INSERT OR UPDATE OF approval_status ON public.jobs
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_jobs();

-- ============================================================================
-- 3. JOB_APPLICATIONS — job_applied (INSERT) + application_status (UPDATE status)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_job_applications()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_job RECORD;
  v_applicant_name TEXT;
BEGIN
  -- INSERT: new application → notify employer
  IF TG_OP = 'INSERT' THEN
    SELECT title, user_id INTO v_job FROM public.jobs WHERE id = new.job_id;
    SELECT COALESCE(first_name || ' ' || last_name, email) INTO v_applicant_name
    FROM public.profiles WHERE id = new.applicant_id;

    -- Notify employer
    IF v_job.user_id IS NOT NULL THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := v_job.user_id,
        p_type := 'job_application',
        p_title := 'New job application',
        p_message := COALESCE(v_applicant_name, 'Someone') || ' applied to "' || COALESCE(v_job.title, 'your job') || '"',
        p_link := '/jobs/' || new.job_id::text,
        p_metadata := jsonb_build_object(
          'job_id', new.job_id::text,
          'application_id', new.id::text,
          'applicant_id', new.applicant_id::text,
          'applicant_name', v_applicant_name,
          'job_title', v_job.title
        ),
        p_idempotency_key := 'job_app_' || new.id::text,
        p_sender_id := new.applicant_id
      );
    END IF;

    -- Notify applicant (confirmation)
    PERFORM public.dispatch_notification(
      p_recipient_id := new.applicant_id,
      p_type := 'job_applied',
      p_title := 'Application submitted',
      p_message := 'You applied to "' || COALESCE(v_job.title, 'a job') || '"',
      p_link := '/jobs/' || new.job_id::text,
      p_metadata := jsonb_build_object(
        'job_id', new.job_id::text,
        'application_id', new.id::text,
        'job_title', v_job.title
      ),
      p_idempotency_key := 'job_app_confirm_' || new.id::text
    );
    RETURN new;
  END IF;

  -- UPDATE: status changed → notify applicant
  IF TG_OP = 'UPDATE' AND new.status IS DISTINCT FROM old.status THEN
    SELECT title INTO v_job.title FROM public.jobs WHERE id = new.job_id;

    PERFORM public.dispatch_notification(
      p_recipient_id := new.applicant_id,
      p_type := 'application_status',
      p_title := 'Application status updated',
      p_message := 'Your application for "' || COALESCE(v_job.title, 'a job') || '" is now: ' || new.status,
      p_link := '/jobs/' || new.job_id::text,
      p_metadata := jsonb_build_object(
        'job_id', new.job_id::text,
        'application_id', new.id::text,
        'status', new.status,
        'job_title', v_job.title
      ),
      p_idempotency_key := 'job_app_status_' || new.id::text || '_' || new.status
    );
  END IF;

  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_job_applications ON public.job_applications;
CREATE TRIGGER trg_dispatch_job_applications
  AFTER INSERT OR UPDATE OF status ON public.job_applications
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_job_applications();
