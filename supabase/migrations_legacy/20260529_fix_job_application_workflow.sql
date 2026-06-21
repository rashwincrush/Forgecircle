-- ============================================================================
-- CRITICAL FIX: Complete Job Application Workflow
-- Date: 2026-05-29
-- Issue: Employer cannot add rejection reasons, upload offer letters, or add notes
-- ============================================================================

-- 1. Add missing columns to job_applications table
ALTER TABLE public.job_applications 
    ADD COLUMN IF NOT EXISTS rejection_reason TEXT,
    ADD COLUMN IF NOT EXISTS offer_letter_url TEXT,
    ADD COLUMN IF NOT EXISTS internal_notes TEXT,
    ADD COLUMN IF NOT EXISTS employer_rating INTEGER CHECK (employer_rating >= 1 AND employer_rating <= 5),
    ADD COLUMN IF NOT EXISTS tags TEXT[] DEFAULT '{}',
    ADD COLUMN IF NOT EXISTS interview_scheduled_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS interview_notes TEXT,
    ADD COLUMN IF NOT EXISTS last_status_changed_at TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS status_changed_by UUID REFERENCES public.profiles(id);

-- 1b. Add columns for messaging from application view
ALTER TABLE public.job_applications
    ADD COLUMN IF NOT EXISTS employer_message_sent_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS employer_message_content TEXT;

-- 2. Create index for faster application lookups
CREATE INDEX IF NOT EXISTS idx_job_applications_rejection_reason 
    ON public.job_applications(id) 
    WHERE rejection_reason IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_job_applications_offer_letter 
    ON public.job_applications(id) 
    WHERE offer_letter_url IS NOT NULL;

-- 3. Create storage bucket for offer letters if not exists
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'offer-letters',
    'offer-letters',
    false,
    10485760, -- 10MB limit
    ARRAY['application/pdf', 'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document']
)
ON CONFLICT (id) DO NOTHING;

-- 4. Set up RLS policies for offer-letters bucket
-- Enable RLS on storage.objects for the bucket
-- ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
-- NOTE: storage.objects is owned by supabase_storage_admin; RLS is already enabled by default.

-- Policy: Employers can upload offer letters for their job applications
CREATE POLICY "Employers can upload offer letters for their applications"
    ON storage.objects
    FOR INSERT
    TO authenticated
    WITH CHECK (
        bucket_id = 'offer-letters' AND
        EXISTS (
            SELECT 1 FROM public.job_applications ja
            JOIN public.jobs j ON ja.job_id = j.id
            WHERE ja.id::text = (storage.filename(name))::uuid::text
            AND j.posted_by = auth.uid()
        )
    );

-- Policy: Employers can view offer letters for their applications
CREATE POLICY "Employers can view offer letters for their applications"
    ON storage.objects
    FOR SELECT
    TO authenticated
    USING (
        bucket_id = 'offer-letters' AND
        EXISTS (
            SELECT 1 FROM public.job_applications ja
            JOIN public.jobs j ON ja.job_id = j.id
            WHERE ja.id::text = (storage.filename(name))::uuid::text
            AND j.posted_by = auth.uid()
        )
    );

-- Policy: Applicants can view their own offer letters
CREATE POLICY "Applicants can view their own offer letters"
    ON storage.objects
    FOR SELECT
    TO authenticated
    USING (
        bucket_id = 'offer-letters' AND
        EXISTS (
            SELECT 1 FROM public.job_applications
            WHERE id::text = (storage.filename(name))::uuid::text
            AND applicant_id = auth.uid()
        )
    );

-- Policy: Admins can manage all offer letters
CREATE POLICY "Admins can manage all offer letters"
    ON storage.objects
    FOR ALL
    TO authenticated
    USING (
        bucket_id = 'offer-letters' AND
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE id = auth.uid()
            AND role IN ('admin', 'super_admin')
        )
    );

-- 5. Create function to update application status with tracking
CREATE OR REPLACE FUNCTION public.update_job_application_status(
    p_application_id UUID,
    p_new_status TEXT,
    p_rejection_reason TEXT DEFAULT NULL,
    p_internal_notes TEXT DEFAULT NULL,
    p_interview_scheduled_at TIMESTAMPTZ DEFAULT NULL,
    p_interview_notes TEXT DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
    v_application public.job_applications%ROWTYPE;
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
    v_old_status TEXT;
BEGIN
    -- Verify user is authenticated
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    -- Get application details
    SELECT ja.* INTO v_application
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_application IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Application not found');
    END IF;

    SELECT j.posted_by INTO v_job_poster
    FROM public.jobs j
    WHERE j.id = v_application.job_id;

    v_old_status := v_application.status;

    -- Verify user is authorized (job poster or admin)
    IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authorized to update this application');
    END IF;

    -- Validate rejection reason is provided when status is 'rejected'
    IF p_new_status = 'rejected' AND (p_rejection_reason IS NULL OR trim(p_rejection_reason) = '') THEN
        RETURN jsonb_build_object('success', false, 'error', 'Rejection reason is required when rejecting an application');
    END IF;

    -- Update the application
    UPDATE public.job_applications
    SET 
        status = p_new_status,
        rejection_reason = CASE WHEN p_new_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        interview_scheduled_at = p_interview_scheduled_at,
        interview_notes = p_interview_notes,
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id;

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
        v_application.applicant_id,
        'job_application_status_change',
        'Job Application Update',
        format('Your application status has been updated to: %s', p_new_status),
        format('/jobs/%s', v_application.job_id),
        jsonb_build_object(
            'application_id', p_application_id,
            'old_status', v_old_status,
            'new_status', p_new_status,
            'job_id', v_application.job_id,
            'has_rejection_reason', p_rejection_reason IS NOT NULL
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
        'update_job_application_status',
        'job_application',
        p_application_id,
        jsonb_build_object(
            'old_status', v_old_status,
            'new_status', p_new_status,
            'job_id', v_application.job_id
        ),
        NOW()
    );

    RETURN jsonb_build_object(
        'success', true,
        'message', 'Application status updated successfully',
        'application_id', p_application_id,
        'new_status', p_new_status
    );

EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

-- 6. Create function to upload offer letter
CREATE OR REPLACE FUNCTION public.attach_offer_letter(
    p_application_id UUID,
    p_offer_letter_url TEXT
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
BEGIN
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    -- Verify job ownership
    SELECT j.posted_by INTO v_job_poster
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_poster IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Application not found');
    END IF;

    IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
    END IF;

    -- Only allow offer letter when status is 'offered' or 'hired'
    UPDATE public.job_applications
    SET 
        offer_letter_url = p_offer_letter_url,
        updated_at = NOW()
    WHERE id = p_application_id
    AND status IN ('offered', 'hired');

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'error', 'Can only attach offer letter when status is offered or hired');
    END IF;

    -- Notify applicant
    INSERT INTO public.notifications (
        user_id,
        type,
        title,
        message,
        link,
        created_at
    )
    SELECT 
        applicant_id,
        'offer_letter_attached',
        'Offer Letter Available',
        'An offer letter has been attached to your application',
        format('/my-applications'),
        NOW()
    FROM public.job_applications
    WHERE id = p_application_id;

    RETURN jsonb_build_object('success', true, 'message', 'Offer letter attached successfully');

EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

-- 7. Create RPC to get application details for employer (with all new fields)
CREATE OR REPLACE FUNCTION public.get_application_details_for_employer(p_application_id UUID)
RETURNS TABLE (
    id UUID,
    job_id UUID,
    job_title TEXT,
    applicant_id UUID,
    applicant_name TEXT,
    applicant_email TEXT,
    status TEXT,
    rejection_reason TEXT,
    offer_letter_url TEXT,
    internal_notes TEXT,
    employer_rating INTEGER,
    tags TEXT[],
    interview_scheduled_at TIMESTAMPTZ,
    interview_notes TEXT,
    resume_url TEXT,
    cover_letter TEXT,
    applied_at TIMESTAMPTZ,
    last_status_changed_at TIMESTAMPTZ,
    can_message BOOLEAN
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
    v_user_id UUID := auth.uid();
BEGIN
    RETURN QUERY
    SELECT 
        ja.id,
        ja.job_id,
        j.title as job_title,
        ja.applicant_id,
        p.full_name as applicant_name,
        p.email as applicant_email,
        ja.status,
        ja.rejection_reason,
        ja.offer_letter_url,
        ja.internal_notes,
        ja.employer_rating,
        ja.tags,
        ja.interview_scheduled_at,
        ja.interview_notes,
        ja.resume_url,
        ja.cover_letter,
        ja.created_at as applied_at,
        ja.last_status_changed_at,
        EXISTS (
            SELECT 1 FROM public.connections c
            WHERE (c.requester_id = v_user_id AND c.addressee_id = ja.applicant_id)
            OR (c.requester_id = ja.applicant_id AND c.addressee_id = v_user_id)
        ) OR public.is_site_admin() as can_message
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    JOIN public.profiles p ON ja.applicant_id = p.id
    WHERE ja.id = p_application_id
    AND (j.posted_by = v_user_id OR public.is_site_admin());
END;
$$;

-- 8. Add comment to document the migration
COMMENT ON FUNCTION public.update_job_application_status(UUID, TEXT, TEXT, TEXT, TIMESTAMPTZ, TEXT) IS 
    'Updates job application status with full tracking including rejection reason, offer letter, and interview scheduling';

-- 9. Grant execute permissions
-- 9. Create send_offer_letter function (matches frontend expectations)
CREATE OR REPLACE FUNCTION public.send_offer_letter(
    p_application_id UUID,
    p_file_path TEXT,
    p_file_name TEXT,
    p_notes TEXT DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
BEGIN
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    -- Get application details
    SELECT ja.applicant_id, j.id, j.posted_by
    INTO v_applicant_id, v_job_id, v_job_poster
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
        'An employer has sent you an offer letter. View it in your applications.',
        '/my-applications',
        jsonb_build_object(
            'application_id', p_application_id,
            'job_id', v_job_id,
            'file_name', p_file_name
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
            'file_name', p_file_name
        ),
        NOW()
    );

    RETURN jsonb_build_object(
        'success', true,
        'message', 'Offer letter sent successfully',
        'application_id', p_application_id
    );

EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

-- 10. Update existing set_application_status function to support rejection reasons and internal notes
CREATE OR REPLACE FUNCTION public.set_application_status(
    p_application_id UUID,
    p_status TEXT,
    p_notes TEXT DEFAULT NULL,
    p_rejection_reason TEXT DEFAULT NULL,
    p_internal_notes TEXT DEFAULT NULL
) RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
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

    -- Get application details
    SELECT ja.applicant_id, j.id, j.posted_by, ja.status
    INTO v_applicant_id, v_job_id, v_job_poster, v_old_status
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    -- Verify authorization
    IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
        RAISE EXCEPTION 'Not authorized to update this application';
    END IF;

    -- Update application with all new fields
    UPDATE public.job_applications
    SET 
        status = p_status,
        rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id;

    -- Create notification for applicant (except for certain status changes)
    IF p_status NOT IN ('submitted', 'applied') THEN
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
            'job_application_status_change',
            'Application Status Updated',
            format('Your application status has been updated to: %s', p_status),
            '/my-applications',
            jsonb_build_object(
                'application_id', p_application_id,
                'job_id', v_job_id,
                'old_status', v_old_status,
                'new_status', p_status,
                'has_rejection_reason', p_rejection_reason IS NOT NULL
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
        v_user_id,
        'update_application_status',
        'job_application',
        p_application_id,
        jsonb_build_object(
            'old_status', v_old_status,
            'new_status', p_status,
            'job_id', v_job_id,
            'has_rejection_reason', p_rejection_reason IS NOT NULL,
            'has_internal_notes', p_internal_notes IS NOT NULL
        ),
        NOW()
    );

EXCEPTION WHEN OTHERS THEN
    RAISE;
END;
$$;

-- 11. Create function to send message to applicant from job application view
CREATE OR REPLACE FUNCTION public.send_message_to_applicant(
    p_application_id UUID,
    p_message_content TEXT
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_thread_id UUID;
BEGIN
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    -- Get application details
    SELECT ja.applicant_id, j.id, j.posted_by
    INTO v_applicant_id, v_job_id, v_job_poster
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Application not found');
    END IF;

    IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
    END IF;

    -- Find or create DM thread between employer and applicant
    SELECT id INTO v_thread_id
    FROM public.dm_threads
    WHERE (user1_id = v_user_id AND user2_id = v_applicant_id)
       OR (user1_id = v_applicant_id AND user2_id = v_user_id)
    LIMIT 1;

    IF v_thread_id IS NULL THEN
        -- Create new thread
        INSERT INTO public.dm_threads (user1_id, user2_id, created_at, updated_at)
        VALUES (v_user_id, v_applicant_id, NOW(), NOW())
        RETURNING id INTO v_thread_id;
    END IF;

    -- Insert message
    INSERT INTO public.dm_messages (
        thread_id,
        sender_id,
        content,
        created_at,
        is_read
    ) VALUES (
        v_thread_id,
        v_user_id,
        p_message_content,
        NOW(),
        false
    );

    -- Update thread timestamp
    UPDATE public.dm_threads 
    SET updated_at = NOW() 
    WHERE id = v_thread_id;

    -- Update application record
    UPDATE public.job_applications
    SET 
        employer_message_sent_at = NOW(),
        employer_message_content = p_message_content,
        updated_at = NOW()
    WHERE id = p_application_id;

    -- Create notification for applicant
    INSERT INTO public.notifications (
        user_id,
        type,
        title,
        message,
        link,
        created_at
    ) VALUES (
        v_applicant_id,
        'new_message',
        'New Message from Employer',
        'You have received a message regarding your job application',
        format('/messages?thread=%s', v_thread_id),
        NOW()
    );

    RETURN jsonb_build_object(
        'success', true,
        'message', 'Message sent successfully',
        'thread_id', v_thread_id
    );

EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

-- 12. Add comments
COMMENT ON FUNCTION public.send_offer_letter(UUID, TEXT, TEXT, TEXT) IS 
    'Sends offer letter to applicant and updates application status to offered';
COMMENT ON FUNCTION public.set_application_status(UUID, TEXT, TEXT, TEXT, TEXT) IS 
    'Updates job application status with optional rejection reason and internal notes';
COMMENT ON FUNCTION public.send_message_to_applicant(UUID, TEXT) IS 
    'Sends direct message to applicant from job application view, creates DM thread if needed';

GRANT EXECUTE ON FUNCTION public.update_job_application_status(UUID, TEXT, TEXT, TEXT, TIMESTAMPTZ, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.attach_offer_letter(UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_application_details_for_employer(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.send_offer_letter(UUID, TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_application_status(UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.send_message_to_applicant(UUID, TEXT) TO authenticated;

-- ============================================================================
-- Migration complete - Job application workflow now supports:
-- - Rejection reasons (required when rejecting)
-- - Offer letter uploads
-- - Internal notes for employers
-- - Interview scheduling
-- - Employer ratings and tags
-- - Automatic notifications to applicants
-- - Direct messaging to applicants from application view
-- ============================================================================
