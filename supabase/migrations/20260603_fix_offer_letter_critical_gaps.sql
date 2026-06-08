-- ============================================================================
-- CRITICAL FIX: Offer Letter End-to-End Flow Gaps
-- Date: 2026-06-03
-- Priority: P0 - Critical for production readiness
-- 
-- Issues Fixed:
-- 1. Missing employer notification when candidate responds to offer
-- 2. Architectural inconsistency: send_offer_letter doesn't insert into offer_letters table
-- 3. Storage bucket configuration mismatch (3MB/PDF vs 10MB/PDF+DOC+DOCX)
-- 4. Missing admin override in offer_letters RLS policies
-- 5. Missing storage DELETE policy for employers
-- 6. Missing centralized signed URL generation RPC
-- ============================================================================

-- ============================================================================
-- FIX 1: Add employer notification to respond_to_offer RPC
-- ============================================================================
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
    ol.employer_id,
    ol.job_id,
    j.title
  INTO v_offer_id, v_current_offer_status, v_employer_id, v_job_id, v_job_title
  FROM public.offer_letters ol
  JOIN public.jobs j ON j.id = ol.job_id
  WHERE ol.application_id = p_application_id
    AND ol.applicant_id = v_user_id
  ORDER BY ol.created_at DESC
  LIMIT 1;
  
  IF v_offer_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer letter not found');
  END IF;
  
  -- Check if offer is still pending (not already accepted/declined)
  IF v_current_offer_status IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer has already been responded to');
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
  
  -- CRITICAL FIX: Send notification to employer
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

GRANT EXECUTE ON FUNCTION public.respond_to_offer(UUID, TEXT) TO authenticated;

-- ============================================================================
-- FIX 2: Fix architectural inconsistency - make send_offer_letter insert into offer_letters table
-- ============================================================================
CREATE OR REPLACE FUNCTION public.send_offer_letter(
  p_application_id UUID,
  p_file_path TEXT,
  p_file_name TEXT,
  p_notes TEXT DEFAULT NULL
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

  -- CRITICAL FIX: Insert into offer_letters table for consistency
  INSERT INTO public.offer_letters (
    application_id,
    job_id,
    employer_id,
    applicant_id,
    file_path,
    file_name,
    notes,
    status,
    sent_at
  ) VALUES (
    p_application_id,
    v_job_id,
    v_user_id,
    v_applicant_id,
    p_file_path,
    p_file_name,
    p_notes,
    'sent',
    NOW()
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
    'An employer has sent you an offer letter.',
    '/my-applications',
    jsonb_build_object(
      'application_id', p_application_id,
      'job_id', v_job_id,
      'file_name', p_file_name,
      'offer_id', v_offer_id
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
      'offer_id', v_offer_id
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

GRANT EXECUTE ON FUNCTION public.send_offer_letter(UUID, TEXT, TEXT, TEXT) TO authenticated;

-- ============================================================================
-- FIX 3: Update storage bucket configuration (10MB, PDF+DOC+DOCX)
-- ============================================================================
UPDATE storage.buckets 
SET 
  file_size_limit = 10485760, -- 10MB (was 3MB)
  allowed_mime_types = ARRAY[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
  ]
WHERE id = 'offer-letters';

-- ============================================================================
-- FIX 4: Add admin override to offer_letters RLS policies
-- ============================================================================

-- Drop existing policies to recreate with admin override
DROP POLICY IF EXISTS "offer_letters_insert_employer" ON public.offer_letters;
DROP POLICY IF EXISTS "offer_letters_read_applicant" ON public.offer_letters;
DROP POLICY IF EXISTS "offer_letters_read_employer" ON public.offer_letters;
DROP POLICY IF EXISTS "offer_letters_update_employer" ON public.offer_letters;

-- Recreate INSERT policy with admin override
CREATE POLICY "offer_letters_insert_employer"
  ON public.offer_letters
  FOR INSERT
  TO authenticated
  WITH CHECK (
    employer_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('admin', 'super_admin')
    )
  );

-- Recreate SELECT for applicant with admin override
CREATE POLICY "offer_letters_read_applicant"
  ON public.offer_letters
  FOR SELECT
  TO authenticated
  USING (
    applicant_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('admin', 'super_admin')
    )
  );

-- Recreate SELECT for employer with admin override
CREATE POLICY "offer_letters_read_employer"
  ON public.offer_letters
  FOR SELECT
  TO authenticated
  USING (
    employer_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('admin', 'super_admin')
    )
  );

-- Recreate UPDATE policy with admin override
CREATE POLICY "offer_letters_update_employer"
  ON public.offer_letters
  FOR UPDATE
  TO authenticated
  USING (
    employer_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('admin', 'super_admin')
    )
  )
  WITH CHECK (
    employer_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('admin', 'super_admin')
    )
  );

-- ============================================================================
-- FIX 5: Add storage DELETE policy for employers
-- ============================================================================
CREATE POLICY "offer_letters_delete_employer"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'offer-letters'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- ============================================================================
-- FIX 6: Create centralized signed URL generation RPC
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_offer_letter_signed_url(p_file_path TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_folder_name TEXT[];
  v_employer_id UUID;
  v_applicant_id UUID;
  v_is_authorized BOOLEAN := false;
  v_signed_url TEXT;
BEGIN
  -- Validate user is authenticated
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  -- Extract folder structure: {employer_id}/{application_id}/{filename}
  v_folder_name := storage.foldername(p_file_path);
  
  -- Check if user is admin
  IF EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_user_id AND role IN ('admin', 'super_admin')
  ) THEN
    v_is_authorized := true;
  ELSE
    -- Check if user is the employer (folder[1])
    IF v_folder_name[1] = v_user_id::text THEN
      v_is_authorized := true;
    ELSE
      -- Check if user is the applicant via offer_letters table
      -- Extract application_id from folder[2]
      BEGIN
        SELECT applicant_id INTO v_applicant_id
        FROM public.offer_letters
        WHERE application_id = v_folder_name[2]::uuid
          AND file_path = p_file_path
        LIMIT 1;
        
        IF v_applicant_id = v_user_id THEN
          v_is_authorized := true;
        END IF;
      EXCEPTION WHEN OTHERS THEN
        -- Invalid UUID or other error, deny access
        v_is_authorized := false;
      END;
    END IF;
  END IF;
  
  IF NOT v_is_authorized THEN
    RETURN jsonb_build_object('success', false, 'error', 'Access denied');
  END IF;

  -- Generate signed URL (valid for 1 hour)
  -- Note: This uses the storage.generate_signed_url function internally
  -- We query the storage.objects table to trigger RLS, then generate URL
  SELECT 
    (
      SELECT signed_url 
      FROM storage.generate_signed_url(
        bucket_id := 'offer-letters',
        object_name := p_file_path,
        expires_in := 3600
      )
    ) INTO v_signed_url
  FROM storage.objects
  WHERE bucket_id = 'offer-letters' AND name = p_file_path;
  
  IF v_signed_url IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'File not found or could not generate signed URL');
  END IF;
  
  RETURN jsonb_build_object(
    'success', true,
    'signedUrl', v_signed_url,
    'expiresIn', 3600
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_offer_letter_signed_url(TEXT) TO authenticated;

-- ============================================================================
-- Validation Queries (for verification after migration)
-- ============================================================================
-- 1. Verify respond_to_offer has notification logic:
-- SELECT prosrc FROM pg_proc WHERE proname = 'respond_to_offer' AND pronamespace = 'public'::regnamespace;
-- Should contain INSERT INTO public.notifications with type='job_offer_response'

-- 2. Verify send_offer_letter inserts into offer_letters:
-- SELECT prosrc FROM pg_proc WHERE proname = 'send_offer_letter' AND pronamespace = 'public'::regnamespace;
-- Should contain INSERT INTO public.offer_letters

-- 3. Verify storage bucket configuration:
-- SELECT * FROM storage.buckets WHERE id = 'offer-letters';
-- Should show file_size_limit = 10485760 and allowed_mime_types includes PDF, DOC, DOCX

-- 4. Verify RLS policies have admin override:
-- SELECT * FROM pg_policies WHERE tablename = 'offer_letters';
-- All policies should have EXISTS check for admin/super_admin roles

-- 5. Verify storage DELETE policy exists:
-- SELECT * FROM pg_policies WHERE tablename = 'objects' AND schemaname = 'storage' AND policyname LIKE '%offer%';
-- Should include offer_letters_delete_employer

-- 6. Verify signed URL RPC exists:
-- SELECT proname FROM pg_proc WHERE proname = 'get_offer_letter_signed_url' AND pronamespace = 'public'::regnamespace;
-- Should return the function name

-- ============================================================================
-- Migration complete
-- All P0 and P1 gaps in offer letter flow have been addressed
-- ============================================================================
