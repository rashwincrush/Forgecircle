-- Add withdraw_application RPC for candidates to withdraw their job applications
-- This allows candidates to withdraw from any stage: submitted, under_review, shortlisted, interviewing, offered

-- ============================================================================
-- 1. Create withdraw_application function
-- ============================================================================
CREATE OR REPLACE FUNCTION public.withdraw_application(
  p_application_id UUID,
  p_reason TEXT DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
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
    j.posted_by,
    j.user_id,
    j.created_by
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
  v_employer_id := COALESCE(v_application.posted_by, v_application.user_id, v_application.created_by);

  -- Update status to withdrawn
  UPDATE public.job_applications
  SET 
    status = 'withdrawn',
    updated_at = NOW(),
    last_status_changed_at = NOW(),
    status_changed_by = v_uid
  WHERE id = p_application_id;

  -- Send notification to employer
  IF v_employer_id IS NOT NULL AND v_employer_id != v_uid THEN
    INSERT INTO public.notifications (
      user_id,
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

  -- Log activity
  INSERT INTO public.activity_logs (
    user_id,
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

-- ============================================================================
-- 2. Grant execute permissions
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.withdraw_application(UUID, TEXT) TO authenticated;

-- ============================================================================
-- 3. Add comment
-- ============================================================================
COMMENT ON FUNCTION public.withdraw_application IS 
  'Allows a candidate to withdraw their job application at any stage (submitted, under_review, shortlisted, interviewing, offered). 
   Sends notification to employer and logs activity. 
   Cannot withdraw rejected or hired applications.';
