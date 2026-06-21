-- ============================================================================
-- FEATURE: Offer Withdrawal and Expiration
-- Date: 2026-06-03
-- Priority: P2 - Medium priority feature enhancements
--
-- Features Added:
-- 1. Offer withdrawal mechanism for employers (withdrawn status)
-- 2. Offer expiration (expires_at column with time-limited offers)
-- 3. withdraw_offer RPC function
-- 4. Updated trigger to handle withdrawn status
-- 5. Index for expires_at column for performance
-- ============================================================================

-- ============================================================================
-- STEP 1: Add 'withdrawn' status to offer_letters CHECK constraint
-- ============================================================================

-- Drop existing CHECK constraint
ALTER TABLE public.offer_letters 
DROP CONSTRAINT IF EXISTS offer_letters_status_check;

-- Recreate CHECK constraint with 'withdrawn' status
ALTER TABLE public.offer_letters DROP CONSTRAINT IF EXISTS offer_letters_status_check, ADD CONSTRAINT offer_letters_status_check CHECK (status IN ('draft', 'sent', 'viewed', 'accepted', 'declined', 'withdrawn'));

-- ============================================================================
-- STEP 2: Add expires_at column to offer_letters table
-- ============================================================================

-- Add expires_at column (nullable for backward compatibility)
ALTER TABLE public.offer_letters 
ADD COLUMN IF NOT EXISTS expires_at TIMESTAMPTZ;

-- Add comment to document the column
COMMENT ON COLUMN public.offer_letters.expires_at IS 
'Timestamp when the offer expires. If NULL, offer does not expire. 
Employers can set expiration when sending offer letters. Expired offers cannot be accepted.';

-- ============================================================================
-- STEP 3: Add index for expires_at column
-- ============================================================================

-- Create index for expired offer queries
CREATE INDEX IF NOT EXISTS idx_offer_letters_expires_at 
  ON public.offer_letters(expires_at) 
  WHERE expires_at IS NOT NULL;

-- Create composite index for active offers (not expired, not withdrawn/accepted/declined)
-- Note: Cannot use NOW() in index predicate (not IMMUTABLE)
-- Application will filter by expires_at > NOW() in queries
CREATE INDEX IF NOT EXISTS idx_offer_letters_active_offers 
  ON public.offer_letters(employer_id, status, created_at DESC) 
  WHERE status IN ('sent', 'viewed');

-- ============================================================================
-- STEP 4: Update sync_offer_status_to_application trigger for withdrawn status
-- ============================================================================

-- Drop existing trigger
DROP TRIGGER IF EXISTS trigger_sync_offer_status ON public.offer_letters;

-- Recreate trigger function with withdrawn status handling
CREATE OR REPLACE FUNCTION public.sync_offer_status_to_application()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  -- Placement-admin offers manage their own placement_status via respond_to_placement_offer.
  -- Do not sync them to job_applications.status to avoid overwriting placement_status
  -- and to prevent the prevent_withdraw_after_offer trigger from rolling back the transaction.
  IF NEW.offer_source = 'placement_admin' THEN
    RETURN NEW;
  END IF;

  -- Sync status changes to job_applications for employer offers
  IF NEW.status IN ('accepted', 'declined', 'withdrawn') AND (OLD.status IS DISTINCT FROM NEW.status) THEN
    UPDATE public.job_applications
    SET status = CASE 
        WHEN NEW.status = 'accepted' THEN 'hired'
        WHEN NEW.status = 'declined' THEN 'withdrawn'
        WHEN NEW.status = 'withdrawn' THEN 'rejected'
      END,
      updated_at = NOW()
    WHERE id = NEW.application_id;
  END IF;
  
  RETURN NEW;
END;
$$;

-- Recreate trigger
CREATE TRIGGER trigger_sync_offer_status
  AFTER UPDATE OF status ON public.offer_letters
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_offer_status_to_application();

-- ============================================================================
-- STEP 5: Create withdraw_offer RPC function
-- ============================================================================

CREATE OR REPLACE FUNCTION public.withdraw_offer(
  p_offer_id UUID,
  p_reason TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer_status TEXT;
  v_employer_id UUID;
  v_applicant_id UUID;
  v_job_id UUID;
  v_job_title TEXT;
  v_application_id UUID;
BEGIN
  -- Validate authentication
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Get offer details with authorization check
  SELECT 
    ol.status,
    ol.employer_id,
    ol.applicant_id,
    ol.job_id,
    ol.application_id,
    j.title
  INTO v_offer_status, v_employer_id, v_applicant_id, v_job_id, v_application_id, v_job_title
  FROM public.offer_letters ol
  JOIN public.jobs j ON j.id = ol.job_id
  WHERE ol.id = p_offer_id;

  -- Validate offer exists
  IF v_offer_status IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer letter not found');
  END IF;

  -- Validate user is employer or admin
  IF v_employer_id != v_user_id AND NOT public.is_site_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized. Only the employer can withdraw their offers.');
  END IF;

  -- Validate offer can be withdrawn (not already finalized)
  IF v_offer_status IN ('accepted', 'declined', 'withdrawn') THEN
    RETURN jsonb_build_object(
      'success', false, 
      'error', 'Offer cannot be withdrawn. Current status: ' || v_offer_status
    );
  END IF;

  -- Update offer status to withdrawn
  UPDATE public.offer_letters
  SET 
    status = 'withdrawn',
    notes = COALESCE(p_reason, notes),
    updated_at = NOW()
  WHERE id = p_offer_id;

  -- Send notification to applicant
  INSERT INTO public.notifications (
    user_id,
    type,
    title,
    message,
    link,
    metadata,
    created_at
  ) VALUES (
    v_applicant_id,
    'offer_withdrawn',
    'Offer Withdrawn: ' || COALESCE(v_job_title, 'Position'),
    CASE 
      WHEN p_reason IS NOT NULL THEN 
        'The employer has withdrawn their offer. Reason: ' || p_reason
      ELSE 
        'The employer has withdrawn their offer.'
    END,
    '/my-applications',
    jsonb_build_object(
      'offer_id', p_offer_id,
      'application_id', v_application_id,
      'job_id', v_job_id,
      'reason', p_reason
    ),
    NOW()
  );

  -- Log activity
  INSERT INTO public.activity_logs (
    user_id,
    action,
    entity_type,
    entity_id,
    details,
    created_at
  ) VALUES (
    v_user_id,
    'withdraw_offer',
    'offer_letter',
    p_offer_id,
    jsonb_build_object(
      'application_id', v_application_id,
      'job_id', v_job_id,
      'applicant_id', v_applicant_id,
      'reason', p_reason
    ),
    NOW()
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Offer withdrawn successfully',
    'offer_id', p_offer_id,
    'application_id', v_application_id
  );
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.withdraw_offer(UUID, TEXT) TO authenticated;

-- ============================================================================
-- STEP 6: Update send_offer_letter to support optional expires_at
-- ============================================================================

-- Drop existing function
DROP FUNCTION IF EXISTS public.send_offer_letter(UUID, TEXT, TEXT, TEXT);

-- Recreate with expires_at parameter
CREATE OR REPLACE FUNCTION public.send_offer_letter(
  p_application_id UUID,
  p_file_path TEXT,
  p_file_name TEXT,
  p_notes TEXT DEFAULT NULL,
  p_expires_at TIMESTAMPTZ DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_job_poster UUID;
  v_user_id UUID := auth.uid();
  v_applicant_id UUID;
  v_job_id UUID;
  v_job_title TEXT;
  v_offer_id UUID;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Get application details
  SELECT ja.applicant_id, j.id, j.posted_by, j.title
  INTO v_applicant_id, v_job_id, v_job_poster, v_job_title
  FROM public.job_applications ja
  JOIN public.jobs j ON ja.job_id = j.id
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
  END IF;

  -- Validate expires_at is in the future if provided
  IF p_expires_at IS NOT NULL AND p_expires_at <= NOW() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Expiration time must be in the future');
  END IF;

  -- Update application with offer letter URL and change status to 'offered'
  UPDATE public.job_applications
  SET 
    offer_letter_url = p_file_path,
    status = 'offered',
    internal_notes = COALESCE(p_notes, internal_notes),
    last_status_changed_at = NOW(),
    status_changed_by = v_user_id,
    updated_at = NOW()
  WHERE id = p_application_id;

  -- Insert into offer_letters table with expires_at
  INSERT INTO public.offer_letters (
    application_id,
    job_id,
    employer_id,
    applicant_id,
    file_path,
    file_name,
    notes,
    status,
    sent_at,
    expires_at
  ) VALUES (
    p_application_id,
    v_job_id,
    v_user_id,
    v_applicant_id,
    p_file_path,
    p_file_name,
    p_notes,
    'sent',
    NOW(),
    p_expires_at
  )
  RETURNING id INTO v_offer_id;

  -- Create notification for applicant
  INSERT INTO public.notifications (
    user_id,
    type,
    title,
    message,
    link,
    metadata,
    created_at
  ) VALUES (
    v_applicant_id,
    'offer_letter_received',
    'Offer Letter Available!',
    CASE 
      WHEN p_expires_at IS NOT NULL THEN 
        'An employer has sent you an offer letter. Please respond by ' || to_char(p_expires_at, 'Mon DD, YYYY at HH:MI AM')
      ELSE 
        'An employer has sent you an offer letter.'
    END,
    '/my-applications',
    jsonb_build_object(
      'application_id', p_application_id,
      'job_id', v_job_id,
      'file_name', p_file_name,
      'offer_id', v_offer_id,
      'expires_at', p_expires_at
    ),
    NOW()
  );

  -- Log activity
  INSERT INTO public.activity_logs (
    user_id,
    action,
    entity_type,
    entity_id,
    details,
    created_at
  ) VALUES (
    v_user_id,
    'send_offer_letter',
    'job_application',
    p_application_id,
    jsonb_build_object(
      'job_id', v_job_id,
      'applicant_id', v_applicant_id,
      'file_name', p_file_name,
      'offer_id', v_offer_id,
      'expires_at', p_expires_at
    ),
    NOW()
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Offer letter sent successfully',
    'application_id', p_application_id,
    'offer_id', v_offer_id
  );

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.send_offer_letter(UUID, TEXT, TEXT, TEXT, TIMESTAMPTZ) TO authenticated;

-- ============================================================================
-- STEP 7: Update respond_to_offer to check expiration
-- ============================================================================

-- Drop existing function
DROP FUNCTION IF EXISTS public.respond_to_offer(UUID, TEXT);

-- Recreate with expiration check
CREATE OR REPLACE FUNCTION public.respond_to_offer(
  p_application_id UUID,
  p_response TEXT  -- 'accepted' or 'declined'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID;
  v_offer_id UUID;
  v_current_offer_status TEXT;
  v_expires_at TIMESTAMPTZ;
  v_new_job_status TEXT;
  v_employer_id UUID;
  v_job_id UUID;
  v_job_title TEXT;
BEGIN
  v_user_id := auth.uid();
  
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;
  
  -- Validate response value
  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;
  
  -- Get the offer letter for this applicant with employer and job details
  SELECT 
    ol.id, 
    ol.status, 
    ol.expires_at,
    ol.employer_id,
    ol.job_id,
    j.title
  INTO v_offer_id, v_current_offer_status, v_expires_at, v_employer_id, v_job_id, v_job_title
  FROM public.offer_letters ol
  JOIN public.jobs j ON j.id = ol.job_id
  WHERE ol.application_id = p_application_id
    AND ol.applicant_id = v_user_id
  ORDER BY ol.created_at DESC
  LIMIT 1;
  
  IF v_offer_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer letter not found');
  END IF;
  
  -- Check if offer is still pending (not already accepted/declined/withdrawn)
  IF v_current_offer_status IN ('accepted', 'declined', 'withdrawn') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer has already been responded to or withdrawn');
  END IF;
  
  -- Check if offer has expired
  IF v_expires_at IS NOT NULL AND v_expires_at < NOW() THEN
    RETURN jsonb_build_object('success', false, 'error', 'This offer has expired on ' || to_char(v_expires_at, 'Mon DD, YYYY at HH:MI AM'));
  END IF;
  
  -- Update offer letter status
  UPDATE public.offer_letters
  SET status = p_response,
      updated_at = now()
  WHERE id = v_offer_id;
  
  -- Update job application status based on response
  v_new_job_status := CASE 
    WHEN p_response = 'accepted' THEN 'hired'
    ELSE 'withdrawn'
  END;
  
  UPDATE public.job_applications
  SET status = v_new_job_status,
      updated_at = now()
  WHERE id = p_application_id
  AND applicant_id = v_user_id;
  
  -- Send notification to employer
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
    'job_offer_response',
    'Offer ' || CASE p_response WHEN 'accepted' THEN 'Accepted' ELSE 'Declined' END || ': ' || COALESCE(v_job_title, 'Position'),
    CASE 
      WHEN p_response = 'accepted' THEN 'The applicant has accepted your offer!'
      ELSE 'The applicant has declined your offer.'
    END,
    '/jobs/' || v_job_id || '/applications',
    jsonb_build_object(
      'offer_id', v_offer_id,
      'application_id', p_application_id,
      'job_id', v_job_id,
      'response', p_response
    ),
    NOW()
  );
  
  -- Log activity
  INSERT INTO public.activity_logs (
    user_id,
    action,
    entity_type,
    entity_id,
    details,
    created_at
  ) VALUES (
    v_user_id,
    'offer_' || p_response,
    'job_application',
    p_application_id,
    jsonb_build_object(
      'offer_id', v_offer_id,
      'job_id', v_job_id,
      'employer_id', v_employer_id
    ),
    NOW()
  );
  
  RETURN jsonb_build_object(
    'success', true,
    'message', CASE 
      WHEN p_response = 'accepted' THEN 'Offer accepted successfully'
      ELSE 'Offer declined'
    END,
    'new_status', v_new_job_status
  );
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.respond_to_offer(UUID, TEXT) TO authenticated;

-- ============================================================================
-- VALIDATION QUERIES (run after migration to verify)
-- ============================================================================

-- 1. Verify CHECK constraint includes 'withdrawn':
-- SELECT pg_get_constraintdef(oid) FROM pg_constraint 
-- WHERE conrelid = 'public.offer_letters'::regclass AND conname = 'offer_letters_status_check';

-- 2. Verify expires_at column exists:
-- SELECT column_name, data_type FROM information_schema.columns 
-- WHERE table_name = 'offer_letters' AND column_name = 'expires_at';

-- 3. Verify indexes exist:
-- SELECT indexname FROM pg_indexes WHERE tablename = 'offer_letters' AND indexname LIKE '%expires%';

-- 4. Verify withdraw_offer function exists:
-- SELECT proname FROM pg_proc WHERE proname = 'withdraw_offer' AND pronamespace = 'public'::regnamespace;

-- 5. Test withdraw_offer:
-- SELECT public.withdraw_offer('offer_uuid', 'Budget constraints');

-- 6. Test send_offer_letter with expiration:
-- SELECT public.send_offer_letter('app_uuid', 'path', 'file.pdf', 'notes', NOW() + INTERVAL '7 days');

-- ============================================================================
-- Migration complete
-- Offer withdrawal and expiration features are now available
-- ============================================================================
