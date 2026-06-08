-- Migration: Fix job and email_queue schema drift
-- 
-- This migration fixes two critical schema drift issues:
-- 1. public.jobs does NOT have employer_id column. It uses posted_by, user_id, created_by.
--    Functions were referencing j.employer_id which doesn't exist.
-- 2. public.email_queue uses to_email and template_data, NOT recipient/recipient_email/variables.
--    Functions were using old column names that don't exist.
--
-- This migration:
-- - Replaces employer_id references with COALESCE(posted_by, user_id, created_by)
-- - Replaces recipient/recipient_email with to_email
-- - Replaces variables with template_data
-- - Wraps email_queue inserts in EXCEPTION blocks to prevent blocking core operations
-- - Does NOT drop triggers or functions
-- - Preserves all SECURITY DEFINER and search_path settings

-- ============================================================================
-- FIX 1: notify_admins_new_job - Fix employer_id and email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.notify_admins_new_job()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_employer_id uuid;
  employer_record RECORD;
  admin_record RECORD;
BEGIN
  -- public.jobs does not have employer_id. Use posted_by, user_id, or created_by.
  v_employer_id := COALESCE(NEW.posted_by, NEW.user_id, NEW.created_by);

  SELECT company_name, email
  INTO employer_record
  FROM public.profiles
  WHERE id = v_employer_id;

  FOR admin_record IN
    SELECT email
    FROM public.profiles
    WHERE role IN ('admin', 'super_admin')
      AND email IS NOT NULL
  LOOP
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient and variables
      INSERT INTO public.email_queue (template_key, to_email, template_data)
      VALUES (
        'admin_job_alert',
        admin_record.email,
        jsonb_build_object(
          'job_title', NEW.title,
          'employer_name', COALESCE(employer_record.company_name, 'An employer'),
          'job_id', NEW.id::text
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block job creation
      NULL;
    END;
  END LOOP;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 2: notify_job_approved - Fix employer_id and email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.notify_job_approved()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_employer_id uuid;
  employer_record RECORD;
BEGIN
  IF OLD.approval_status = NEW.approval_status OR NEW.approval_status != 'approved' THEN
    RETURN NEW;
  END IF;

  -- public.jobs does not have employer_id. Use posted_by, user_id, or created_by.
  v_employer_id := COALESCE(NEW.posted_by, NEW.user_id, NEW.created_by);

  SELECT email, first_name
  INTO employer_record
  FROM public.profiles
  WHERE id = v_employer_id;

  IF employer_record.email IS NOT NULL THEN
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient and variables
      INSERT INTO public.email_queue (template_key, to_email, template_data)
      VALUES (
        'job_approved',
        employer_record.email,
        jsonb_build_object(
          'job_title', NEW.title,
          'job_id', NEW.id::text,
          'first_name', COALESCE(employer_record.first_name, 'there')
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block job approval
      NULL;
    END;
  END IF;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 3: notify_job_rejected - Fix employer_id and email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.notify_job_rejected()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_employer_id uuid;
  employer_record RECORD;
BEGIN
  IF OLD.approval_status = NEW.approval_status OR NEW.approval_status != 'rejected' THEN
    RETURN NEW;
  END IF;

  -- public.jobs does not have employer_id. Use posted_by, user_id, or created_by.
  v_employer_id := COALESCE(NEW.posted_by, NEW.user_id, NEW.created_by);

  SELECT email, first_name
  INTO employer_record
  FROM public.profiles
  WHERE id = v_employer_id;

  IF employer_record.email IS NOT NULL THEN
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient and variables
      INSERT INTO public.email_queue (template_key, to_email, template_data)
      VALUES (
        'job_rejected',
        employer_record.email,
        jsonb_build_object(
          'job_title', NEW.title,
          'first_name', COALESCE(employer_record.first_name, 'there')
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block job rejection
      NULL;
    END;
  END IF;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 4: notify_employer_job_application - Fix employer_id and email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.notify_employer_job_application()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  job_record RECORD;
  applicant_record RECORD;
  v_employer_id uuid;
BEGIN
  -- Get job details - public.jobs does not have employer_id
  -- Use posted_by, user_id, or created_by to find employer profile
  v_employer_id := COALESCE(NEW.posted_by, NEW.user_id, NEW.created_by);
  
  SELECT j.id, j.title, p.email as employer_email, p.first_name as employer_name
  INTO job_record
  FROM jobs j
  JOIN profiles p ON p.id = v_employer_id
  WHERE j.id = NEW.job_id;

  -- Get applicant details
  SELECT first_name, last_name, email
  INTO applicant_record
  FROM profiles
  WHERE id = NEW.applicant_id;

  -- Only queue email if employer email exists and different from applicant
  IF job_record.employer_email IS NOT NULL AND job_record.employer_email != applicant_record.email THEN
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient and variables
      INSERT INTO email_queue (template_key, to_email, template_data)
      VALUES (
        'job_application_received',
        job_record.employer_email,
        jsonb_build_object(
          'job_title', job_record.title,
          'job_id', job_record.id::text,
          'applicant_name', COALESCE(applicant_record.first_name || ' ' || applicant_record.last_name, 'Someone'),
          'applicant_email', applicant_record.email
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block application submission
      NULL;
    END;
  END IF;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 5: notify_employer_of_application - Fix employer_id reference
-- ============================================================================
CREATE OR REPLACE FUNCTION public.notify_employer_of_application()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  job_record RECORD;
  applicant_record RECORD;
  employer_email TEXT;
  payload JSONB;
  v_employer_id uuid;
BEGIN
  -- Get job details with employer email - public.jobs does not have employer_id
  -- Use posted_by, user_id, or created_by to find employer profile
  v_employer_id := COALESCE(NEW.posted_by, NEW.user_id, NEW.created_by);
  
  SELECT j.id, j.title, p.email, p.first_name, p.last_name
  INTO job_record
  FROM jobs j
  JOIN profiles p ON p.id = v_employer_id
  WHERE j.id = NEW.job_id;

  -- Get applicant details
  SELECT first_name, last_name, email
  INTO applicant_record
  FROM profiles
  WHERE id = NEW.applicant_id;

  -- Only proceed if we have employer email and it's not the applicant applying to their own job
  IF job_record.email IS NOT NULL AND job_record.email != applicant_record.email THEN
    -- Build payload for edge function
    payload := jsonb_build_object(
      'job_id', NEW.job_id,
      'application_id', NEW.id,
      'applicant_id', NEW.applicant_id
    );

    -- Call the edge function using pg_net (requires pg_net extension)
    BEGIN
      PERFORM net.http_post(
        url := 'https://your-project.supabase.co/functions/v1/send-job-notification',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'Authorization', 'Bearer ' || current_setting('app.settings.service_role_key', true)
        ),
        body := payload
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block application submission
      NULL;
    END;
  END IF;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 6: trg_fn_notify_admins_new_job - Fix email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.trg_fn_notify_admins_new_job()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  admin_record RECORD;
  job_poster_name TEXT;
  company_name TEXT;
  job_poster_email TEXT;
  v_employer_id uuid;
BEGIN
  -- Get job poster info - public.jobs does not have employer_id
  -- Use posted_by, user_id, or created_by to find employer profile
  v_employer_id := COALESCE(NEW.posted_by, NEW.user_id, NEW.created_by);
  
  SELECT 
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, 'Unknown'),
    COALESCE(p.company_name, 'Unknown Company'),
    u.email
  INTO job_poster_name, company_name, job_poster_email
  FROM public.profiles p
  LEFT JOIN auth.users u ON u.id = p.id
  WHERE p.id = v_employer_id;

  -- Queue emails to all active admins
  FOR admin_record IN 
    SELECT p.email, p.full_name 
    FROM public.profiles p
    WHERE p.role IN ('admin', 'super_admin')
      AND p.approval_status = 'approved'
      AND p.email IS NOT NULL
  LOOP
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient_email and variables
      INSERT INTO public.email_queue (
        template_key,
        to_email,
        template_data,
        status
      ) VALUES (
        'jobs_admin_new_pending',
        admin_record.email,
        jsonb_build_object(
          'job_title', NEW.title,
          'company_name', COALESCE(company_name, NEW.company_name, 'Unknown'),
          'employer_name', job_poster_name,
          'employer_email', job_poster_email,
          'posted_at', NEW.created_at::text,
          'admin_url', 'https://circle.forgeash.in/admin/jobs'
        ),
        'pending'
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block job creation
      NULL;
    END;
  END LOOP;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 7: trg_fn_notify_admins_new_event - Fix email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.trg_fn_notify_admins_new_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  admin_record RECORD;
  organizer_name TEXT;
  organizer_email TEXT;
BEGIN
  -- Get organizer info
  SELECT 
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, 'Unknown'),
    u.email
  INTO organizer_name, organizer_email
  FROM public.profiles p
  LEFT JOIN auth.users u ON u.id = p.id
  WHERE p.id = NEW.organizer_id;

  -- Queue emails to all active admins
  FOR admin_record IN 
    SELECT p.email, p.full_name 
    FROM public.profiles p
    WHERE p.role IN ('admin', 'super_admin')
      AND p.approval_status = 'approved'
      AND p.email IS NOT NULL
  LOOP
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient_email and variables
      INSERT INTO public.email_queue (
        template_key,
        to_email,
        template_data,
        status
      ) VALUES (
        'events_admin_new_pending',
        admin_record.email,
        jsonb_build_object(
          'event_title', NEW.title,
          'organizer_name', organizer_name,
          'organizer_email', organizer_email,
          'event_date', COALESCE(NEW.start_date::text, 'TBD'),
          'event_location', COALESCE(NEW.venue, NEW.location, 'TBD'),
          'submitted_at', NEW.created_at::text,
          'admin_url', 'https://circle.forgeash.in/admin/events'
        ),
        'pending'
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block event creation
      NULL;
    END;
  END LOOP;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 8: notify_mentor_request - Fix email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.notify_mentor_request()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  mentor_record RECORD;
  mentee_record RECORD;
BEGIN
  -- Get mentor details
  SELECT email, first_name
  INTO mentor_record
  FROM profiles
  WHERE id = NEW.mentor_id;

  -- Get mentee details
  SELECT first_name, last_name
  INTO mentee_record
  FROM profiles
  WHERE id = NEW.mentee_id;

  IF mentor_record.email IS NOT NULL THEN
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient and variables
      INSERT INTO email_queue (template_key, to_email, template_data)
      VALUES (
        'mentorship_request',
        mentor_record.email,
        jsonb_build_object(
          'mentor_name', COALESCE(mentor_record.first_name, 'there'),
          'mentee_name', COALESCE(mentee_record.first_name || ' ' || mentee_record.last_name, 'Someone'),
          'request_id', NEW.id::text
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block mentorship request
      NULL;
    END;
  END IF;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 9: notify_admins_new_mentor - Fix email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.notify_admins_new_mentor()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  applicant_record RECORD;
  admin_record RECORD;
BEGIN
  -- Only trigger if status is 'pending'
  IF NEW.status != 'pending' THEN
    RETURN NEW;
  END IF;

  -- Get applicant details
  SELECT first_name, last_name
  INTO applicant_record
  FROM profiles
  WHERE id = NEW.alumni_id;

  -- Notify all admins
  FOR admin_record IN 
    SELECT email 
    FROM profiles 
    WHERE role IN ('admin', 'super_admin') AND email IS NOT NULL
  LOOP
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient and variables
      INSERT INTO email_queue (template_key, to_email, template_data)
      VALUES (
        'admin_mentor_alert',
        admin_record.email,
        jsonb_build_object(
          'applicant_name', COALESCE(applicant_record.first_name || ' ' || applicant_record.last_name, 'Someone')
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block mentorship request
      NULL;
    END;
  END LOOP;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 10: trg_fn_notify_mentor_new_request - Fix email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.trg_fn_notify_mentor_new_request()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  mentee_record RECORD;
  mentor_record RECORD;
BEGIN
  -- Get mentee info
  SELECT 
    u.email,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, 'Unknown') as name,
    p.bio,
    p.job_title
  INTO mentee_record
  FROM public.profiles p
  LEFT JOIN auth.users u ON u.id = p.id
  WHERE p.id = NEW.mentee_id;

  -- Get mentor info
  SELECT 
    u.email,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, 'Mentor') as name
  INTO mentor_record
  FROM public.profiles p
  LEFT JOIN auth.users u ON u.id = p.id
  WHERE p.id = NEW.mentor_id;

  -- Only proceed if we have mentor email
  IF mentor_record.email IS NOT NULL THEN
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient_email and variables
      INSERT INTO public.email_queue (
        template_key,
        to_email,
        template_data,
        status
      ) VALUES (
        'mentorship_request',
        mentor_record.email,
        jsonb_build_object(
          'mentor_name', mentor_record.name,
          'mentee_name', mentee_record.name,
          'mentee_bio', COALESCE(mentee_record.bio, 'No bio provided'),
          'mentee_goals', COALESCE(NEW.goals, 'Not specified'),
          'request_message', COALESCE(NEW.message, 'No message provided'),
          'requests_url', 'https://circle.forgeash.in/mentorship'
        ),
        'pending'
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block mentorship request
      NULL;
    END;
  END IF;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 11: notify_applicant_status_change - Fix email_queue columns
-- ============================================================================
CREATE OR REPLACE FUNCTION public.notify_applicant_status_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  job_record RECORD;
  applicant_record RECORD;
  template_key TEXT;
BEGIN
  -- Only trigger if status changed
  IF OLD.status = NEW.status THEN
    RETURN NEW;
  END IF;

  -- Get job details
  SELECT title, id
  INTO job_record
  FROM jobs
  WHERE id = NEW.job_id;

  -- Get applicant details
  SELECT email, first_name
  INTO applicant_record
  FROM profiles
  WHERE id = NEW.applicant_id;

  -- Determine template based on status
  IF NEW.status = 'approved' OR NEW.status = 'accepted' THEN
    template_key := 'application_status_update';
  ELSIF NEW.status = 'rejected' THEN
    template_key := 'application_status_update';
  ELSE
    template_key := 'application_status_update';
  END IF;

  IF applicant_record.email IS NOT NULL THEN
    BEGIN
      -- email_queue uses to_email and template_data, NOT recipient and variables
      INSERT INTO email_queue (template_key, to_email, template_data)
      VALUES (
        template_key,
        applicant_record.email,
        jsonb_build_object(
          'job_title', job_record.title,
          'job_id', job_record.id::text,
          'status', NEW.status,
          'first_name', COALESCE(applicant_record.first_name, 'there')
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block status change
      NULL;
    END;
  END IF;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- FIX 12: process_email_queue - Fix email_queue column references
-- ============================================================================
CREATE OR REPLACE FUNCTION public.process_email_queue(p_queue_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(queue_id uuid, recipient text, template_key text, sent boolean, error text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_queue RECORD;
  v_project_url text := 'https://your-project.supabase.co';
BEGIN
  -- Process specific queue item or all pending
  FOR v_queue IN 
    -- email_queue uses to_email and template_data, NOT recipient and variables
    SELECT q.id, q.to_email as recipient, q.template_key, q.template_data as variables
    FROM public.email_queue q
    WHERE q.status = 'pending'
    AND (p_queue_id IS NULL OR q.id = p_queue_id)
    ORDER BY q.created_at
    LIMIT 10
  LOOP
    BEGIN
      -- Mark as processing
      UPDATE public.email_queue 
      SET status = 'processing', attempts = attempts + 1
      WHERE id = v_queue.id;

      -- Call Edge Function via pg_net (async)
      PERFORM net.http_post(
        url := v_project_url || '/functions/v1/send-templated-email',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'Authorization', 'Bearer ' || current_setting('app.settings.SERVICE_ROLE_KEY', true)
        ),
        body := jsonb_build_object(
          'template_key', v_queue.template_key,
          'to', v_queue.recipient,
          'variables', v_queue.variables
        )
      );

      -- Mark as sent (optimistic)
      UPDATE public.email_queue 
      SET status = 'sent', processed_at = now()
      WHERE id = v_queue.id;

      queue_id := v_queue.id;
      recipient := v_queue.recipient;
      template_key := v_queue.template_key;
      sent := true;
      error := null;
      RETURN NEXT;
      
    EXCEPTION WHEN OTHERS THEN
      -- Mark as failed
      UPDATE public.email_queue 
      SET status = 'failed', error_message = SQLERRM
      WHERE id = v_queue.id;

      queue_id := v_queue.id;
      recipient := v_queue.recipient;
      template_key := v_queue.template_key;
      sent := false;
      error := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$function$;
