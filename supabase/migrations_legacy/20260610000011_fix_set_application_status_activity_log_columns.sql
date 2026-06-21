-- FIX: set_application_status() writes wrong activity_logs columns
--
-- Root Cause:
--   After admin authorization and notification insertion were fixed,
--   set_application_status() still failed with:
--     column "user_id" of relation "activity_logs" does not exist
--
--   public.activity_logs schema uses:
--     profile_id uuid
--     entity_id  text
--
--   The RPC attempted to insert:
--     user_id uuid
--     entity_id uuid
--
-- Fix:
--   Change activity log insert from user_id to profile_id and cast
--   application id to text.

begin;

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

commit;
