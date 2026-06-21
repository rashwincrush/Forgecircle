-- ============================================================================
-- Batch 1B: Job Portal Backend Lifecycle Fixes
-- Date: 2026-06-12
-- Scope:
--   1. Offer expiration enforcement (expire_expired_offers)
--   2. Notification preference helper (should_send_notification)
--   3. Job closure/pausing trigger (trg_jobs_lifecycle_notifications)
--   4. Application withdrawal notification completeness
--   5. Update existing triggers to respect notification preferences
--   6. Expand notifications type constraint for new types
-- ============================================================================

begin;

-- ============================================================================
-- 0. EXPAND NOTIFICATIONS TYPE CONSTRAINT (for new types introduced in 1B)
-- ============================================================================

ALTER TABLE public.notifications
DROP CONSTRAINT IF EXISTS chk_notifications_type;

ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS chk_notifications_type, ADD CONSTRAINT chk_notifications_type CHECK (type = ANY (ARRAY[
  -- Core
  'system'::text, 'message'::text, 'new_message'::text,
  'connection'::text, 'connection_request'::text, 'connection_accepted'::text,
  -- Events
  'event'::text, 'event_created'::text, 'event_published'::text, 'event_updated'::text, 'event_reminder'::text,
  -- Jobs
  'job'::text, 'job_posted'::text, 'job_approved'::text, 'job_applied'::text,
  'job_application'::text, 'job_application_status_change'::text,
  'job_delete_request'::text, 'job_approval'::text,
  'job_disabled'::text, 'job_reactivated'::text,
  -- Applications / offers
  'application'::text, 'application_status'::text, 'application_withdrawn'::text,
  'offer_letter_received'::text, 'offer_withdrawn'::text, 'job_offer_response'::text,
  'offer_expired'::text,
  -- Mentorship
  'mentorship'::text, 'mentorship_request'::text, 'mentorship_accepted'::text,
  'mentorship_request_accepted'::text, 'mentorship_request_rejected'::text, 'mentorship_request_expired'::text,
  'mentorship_request_created'::text, 'mentorship_request_confirmation'::text, 'mentorship_request_cancelled_by_user'::text,
  'mentorship_relationship_started'::text, 'mentorship_relationship_completed'::text, 'mentorship_relationship_terminated'::text,
  'mentorship_capacity_full'::text,
  -- Groups
  'group'::text, 'group_join_request'::text, 'group_join_approved'::text, 'group_join_rejected'::text,
  'group_membership_approved'::text, 'group_membership_rejected'::text,
  'group_admin_risk'::text, 'group_invite_received'::text, 'group_invite_accepted'::text,
  'group_approved'::text, 'group_rejected'::text, 'group_deleted'::text,
  -- Content moderation
  'content_approved'::text, 'content_rejected'::text,
  -- Misc
  'resume'::text, 'alert'::text
]));

-- ============================================================================
-- 1. OFFER EXPIRATION
-- ============================================================================

-- Add 'expired' to offer_letters status constraint
ALTER TABLE public.offer_letters
DROP CONSTRAINT IF EXISTS offer_letters_status_check;

ALTER TABLE public.offer_letters DROP CONSTRAINT IF EXISTS offer_letters_status_check, ADD CONSTRAINT offer_letters_status_check CHECK (status IN ('draft', 'sent', 'viewed', 'accepted', 'declined', 'withdrawn', 'expired'));

-- ============================================================================
-- 1a. expire_expired_offers() — idempotent cron-compatible function
-- ============================================================================

CREATE OR REPLACE FUNCTION public.expire_expired_offers()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_count integer := 0;
    v_offer record;
BEGIN
    FOR v_offer IN
        SELECT ol.id,
               ol.applicant_id,
               ol.employer_id,
               ol.job_id,
               j.title
          FROM public.offer_letters ol
          JOIN public.jobs j ON ol.job_id = j.id
         WHERE ol.status IN ('sent', 'viewed')
           AND ol.expires_at IS NOT NULL
           AND ol.expires_at <= NOW()
      FOR UPDATE OF ol
    LOOP
        UPDATE public.offer_letters
           SET status = 'expired',
               updated_at = NOW()
         WHERE id = v_offer.id;

        -- Notify applicant if preference allows
        IF public.should_send_notification(v_offer.applicant_id, 'offer_expired') THEN
            BEGIN
                INSERT INTO public.notifications (
                    recipient_id, type, title, message, link, metadata, created_at
                ) VALUES (
                    v_offer.applicant_id,
                    'offer_expired',
                    'Offer Expired',
                    COALESCE(v_offer.title, 'A position') || ': an offer you received has expired.',
                    '/my-applications',
                    jsonb_build_object(
                        'offer_id', v_offer.id,
                        'job_id', v_offer.job_id,
                        'entity_type', 'offer_letter'
                    ),
                    NOW()
                );
            EXCEPTION WHEN OTHERS THEN
                NULL;
            END;
        END IF;

        -- Audit log
        INSERT INTO public.activity_logs (
            profile_id, action, entity_type, entity_id, details, created_at
        ) VALUES (
            v_offer.employer_id,
            'expire_offer',
            'offer_letter',
            v_offer.id::text,
            jsonb_build_object(
                'job_id', v_offer.job_id,
                'applicant_id', v_offer.applicant_id
            ),
            NOW()
        );

        v_count := v_count + 1;
    END LOOP;

    RETURN v_count;
END;
$function$;

-- ============================================================================
-- 2. NOTIFICATION PREFERENCE HELPER
-- ============================================================================
-- Self-contained: does not depend on notification_preference_overhaul functions.
-- If should_send_via_channel exists, delegates to it. Otherwise falls back to
-- direct preference lookup.

CREATE OR REPLACE FUNCTION public.should_send_notification(
    p_user_id uuid,
    p_type text
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $function$
DECLARE
    v_enabled boolean;
    v_category text;
BEGIN
    -- 1. Delegate to should_send_via_channel if available (preference overhaul)
    BEGIN
        RETURN public.should_send_via_channel(p_user_id, p_type, 'in_app');
    EXCEPTION WHEN undefined_function THEN
        NULL;
    END;

    -- 2. Try to map type to category if map_notification_type_to_category exists
    BEGIN
        v_category := public.map_notification_type_to_category(p_type)::text;
    EXCEPTION WHEN undefined_function OR invalid_text_representation THEN
        v_category := NULL;
    END;

    -- 3. Check category-level preference (only if category column exists)
    IF v_category IS NOT NULL THEN
        BEGIN
            SELECT in_app_enabled INTO v_enabled
            FROM public.notification_preferences
            WHERE user_id = p_user_id
              AND category = v_category::notification_category
            LIMIT 1;
            IF FOUND THEN RETURN v_enabled; END IF;
        EXCEPTION WHEN undefined_column THEN
            NULL;
        END;
    END IF;

    -- 4. Check type-level preference
    SELECT in_app_enabled INTO v_enabled
    FROM public.notification_preferences
    WHERE user_id = p_user_id
      AND notification_type = p_type
    LIMIT 1;

    IF FOUND THEN RETURN v_enabled; END IF;

    -- 5. Default: allow in-app notifications
    RETURN true;
END;
$function$;

-- ============================================================================
-- 3. JOB LIFECYCLE NOTIFICATIONS (is_active / status changes)
-- ============================================================================
-- New trigger + function. Handles job disabled, paused, reactivated, status changes.
-- Dedup: skips when admin disables on behalf because disable_job_secure() already
-- sends an admin-disable notification to the owner.

CREATE OR REPLACE FUNCTION public.trg_jobs_lifecycle_notifications()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_owner_id uuid;
    v_current_user uuid;
    v_is_admin boolean;
    v_is_owner boolean;
    v_title text;
    v_message text;
    v_notification_type text;
BEGIN
    v_owner_id := COALESCE(new.created_by, new.posted_by, new.user_id);
    IF v_owner_id IS NULL THEN
        RETURN new;
    END IF;

    v_current_user := auth.uid();
    v_is_admin := COALESCE(public.fc_is_admin(), false)
               OR COALESCE(public.fc_is_super_admin(), false)
               OR COALESCE(public.is_site_admin(), false);
    v_is_owner := (v_owner_id = v_current_user);

    ----------------------------------------------------------------------
    -- is_active changed: disabled/paused or reactivated
    ----------------------------------------------------------------------
    IF new.is_active IS DISTINCT FROM old.is_active THEN
        -- Dedup: disable_job_secure() already notifies owner when admin disables.
        -- Only skip if admin (not owner) performed the disable.
        IF old.is_active = true AND new.is_active = false
           AND NOT v_is_owner AND v_is_admin THEN
            RETURN new;
        END IF;

        IF new.is_active = false THEN
            v_title := 'Job Disabled';
            v_message := COALESCE(new.title, 'Your job') || ' has been disabled.';
            v_notification_type := 'job_disabled';
        ELSE
            v_title := 'Job Reactivated';
            v_message := COALESCE(new.title, 'Your job') || ' has been reactivated.';
            v_notification_type := 'job_reactivated';
        END IF;

        IF public.should_send_notification(v_owner_id, v_notification_type) THEN
            BEGIN
                INSERT INTO public.notifications (
                    title, message, type, module,
                    recipient_id, subject_user_id, metadata
                ) VALUES (
                    v_title, v_message, v_notification_type, 'jobs',
                    v_owner_id, null,
                    jsonb_build_object(
                        'entity_id', new.id::text,
                        'entity_type', 'job',
                        'status', COALESCE(new.status::text, 'unknown'),
                        'original_type', v_notification_type
                    )
                );
            EXCEPTION WHEN OTHERS THEN
                NULL;
            END;
        END IF;
    END IF;

    ----------------------------------------------------------------------
    -- status changed (and is_active did not change)
    ----------------------------------------------------------------------
    IF new.status IS DISTINCT FROM old.status
       AND new.is_active IS NOT DISTINCT FROM old.is_active THEN
        v_title := 'Job Status Updated';
        v_message := COALESCE(new.title, 'Your job') || ' status changed to ' || COALESCE(new.status, 'updated') || '.';
        v_notification_type := 'job';

        IF public.should_send_notification(v_owner_id, v_notification_type) THEN
            BEGIN
                INSERT INTO public.notifications (
                    title, message, type, module,
                    recipient_id, subject_user_id, metadata
                ) VALUES (
                    v_title, v_message, v_notification_type, 'jobs',
                    v_owner_id, null,
                    jsonb_build_object(
                        'entity_id', new.id::text,
                        'entity_type', 'job',
                        'status', COALESCE(new.status::text, 'unknown'),
                        'original_type', 'job_status_change'
                    )
                );
            EXCEPTION WHEN OTHERS THEN
                NULL;
            END;
        END IF;
    END IF;

    RETURN new;
END;
$function$;

-- Drop and recreate trigger on is_active + status
DROP TRIGGER IF EXISTS trg_jobs_lifecycle_notifications ON public.jobs;

CREATE TRIGGER trg_jobs_lifecycle_notifications
  AFTER UPDATE OF is_active, status ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_jobs_lifecycle_notifications();

-- ============================================================================
-- 4. UPDATE EXISTING trg_jobs_notifications TO RESPECT PREFERENCES
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_jobs_notifications()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_owner_id uuid;
    v_title    text;
    v_message  text;
BEGIN
    v_owner_id := COALESCE(new.created_by, new.posted_by, new.user_id);

    ----------------------------------------------------------------------
    -- Case A: New job inserted → notify owner (job_posted)
    ----------------------------------------------------------------------
    IF tg_op = 'INSERT' THEN
        IF v_owner_id IS NULL THEN
            RETURN new;
        END IF;

        IF NOT public.should_send_notification(v_owner_id, 'job_posted') THEN
            RETURN new;
        END IF;

        v_title := 'Job posted';
        v_message := COALESCE(new.title, 'Your job') || ' has been created and is pending review.';

        BEGIN
            INSERT INTO public.notifications (
                title, message, type, module,
                recipient_id, subject_user_id, metadata
            ) VALUES (
                v_title, v_message, 'job_posted', 'jobs',
                v_owner_id, null,
                jsonb_build_object(
                    'entity_id', new.id::text,
                    'entity_type', 'job',
                    'status', COALESCE(new.approval_status::text, 'pending'),
                    'original_type', 'job_posted'
                )
            );
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;

        -- Also notify admins that a new job has been posted and is pending review
        BEGIN
            PERFORM public.notify_admin(
                'alert', 'New job posted',
                COALESCE(new.title, 'New job') || ' was posted and is pending review.',
                '/admin/jobs', 'info', 'job', new.id, true,
                jsonb_build_object(
                    'status', COALESCE(new.approval_status::text, 'pending'),
                    'original_type', 'job_posted'
                )
            );
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;

        RETURN new;
    END IF;

    ----------------------------------------------------------------------
    -- Case B: approval_status changed → notify owner
    ----------------------------------------------------------------------
    IF tg_op = 'UPDATE' AND new.approval_status IS DISTINCT FROM old.approval_status THEN
        IF v_owner_id IS NULL THEN
            RETURN new;
        END IF;

        IF new.approval_status = 'approved' THEN
            IF NOT public.should_send_notification(v_owner_id, 'job_approved') THEN
                RETURN new;
            END IF;

            v_title := 'Job approved';
            v_message := COALESCE(new.title, 'Your job') || ' has been approved and is now visible to candidates.';

            BEGIN
                INSERT INTO public.notifications (
                    title, message, type, module,
                    recipient_id, subject_user_id, metadata
                ) VALUES (
                    v_title, v_message, 'job_approved', 'jobs',
                    v_owner_id, null,
                    jsonb_build_object(
                        'entity_id', new.id::text,
                        'entity_type', 'job',
                        'status', new.approval_status::text,
                        'original_type', 'job_approved'
                    )
                );
            EXCEPTION WHEN OTHERS THEN
                NULL;
            END;

        ELSIF new.approval_status = 'rejected' THEN
            IF NOT public.should_send_notification(v_owner_id, 'job') THEN
                RETURN new;
            END IF;

            v_title := 'Job rejected';
            v_message := COALESCE(new.title, 'Your job') || ' has been rejected by an administrator.';

            BEGIN
                INSERT INTO public.notifications (
                    title, message, type, module,
                    recipient_id, subject_user_id, metadata
                ) VALUES (
                    v_title, v_message, 'job', 'jobs',
                    v_owner_id, null,
                    jsonb_build_object(
                        'entity_id', new.id::text,
                        'entity_type', 'job',
                        'status', new.approval_status::text,
                        'original_type', 'job_approval'
                    )
                );
            EXCEPTION WHEN OTHERS THEN
                NULL;
            END;

        ELSE
            -- Other approval_status transitions (e.g. back to pending)
            IF NOT public.should_send_notification(v_owner_id, 'job') THEN
                RETURN new;
            END IF;

            v_title := 'Job status updated';
            v_message := COALESCE(new.title, 'Your job') || ' approval status changed.';

            BEGIN
                INSERT INTO public.notifications (
                    title, message, type, module,
                    recipient_id, subject_user_id, metadata
                ) VALUES (
                    v_title, v_message, 'job', 'jobs',
                    v_owner_id, null,
                    jsonb_build_object(
                        'entity_id', new.id::text,
                        'entity_type', 'job',
                        'status', new.approval_status::text,
                        'original_type', 'job_approval'
                    )
                );
            EXCEPTION WHEN OTHERS THEN
                NULL;
            END;
        END IF;
    END IF;

    RETURN new;
END;
$function$;

-- ============================================================================
-- 5. UPDATE EXISTING trg_job_applications_notifications TO RESPECT PREFERENCES
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_job_applications_notifications()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $function$
DECLARE
    v_job          public.jobs%rowtype;
    v_owner_id     uuid;
    v_title        text;
    v_message      text;
BEGIN
    -- Guard: job_id must be present
    IF (tg_op = 'INSERT' OR tg_op = 'UPDATE') AND new.job_id IS NULL THEN
        RETURN new;
    END IF;

    -- Load job row once
    SELECT * INTO v_job
    FROM public.jobs
    WHERE id = COALESCE(new.job_id, old.job_id);

    IF NOT FOUND THEN
        RETURN new;
    END IF;

    v_owner_id := COALESCE(v_job.created_by, v_job.posted_by, v_job.user_id);

    ------------------------------------------------------------------------
    -- Case A: New application submitted → notify job owner (job_applied)
    ------------------------------------------------------------------------
    IF tg_op = 'INSERT' THEN
        IF v_owner_id IS NULL OR v_owner_id = new.applicant_id THEN
            RETURN new;
        END IF;

        IF NOT public.should_send_notification(v_owner_id, 'job_applied') THEN
            RETURN new;
        END IF;

        v_title := 'New application received';
        v_message := COALESCE(v_job.title, 'Your job') || ' received a new application.';

        BEGIN
            INSERT INTO public.notifications (
                title, message, type, module,
                recipient_id, subject_user_id, metadata
            ) VALUES (
                v_title, v_message, 'job_applied', 'jobs',
                v_owner_id, new.applicant_id,
                jsonb_build_object(
                    'entity_id', new.job_id::text,
                    'entity_type', 'job',
                    'status', new.status,
                    'original_type', 'job_applied'
                )
            );
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;

        RETURN new;
    END IF;

    ------------------------------------------------------------------------
    -- Case B: Application status changed → notify applicant (application_status)
    -- This also covers withdrawal (status -> 'withdrawn') which notifies the
    -- applicant. The employer was already notified by withdraw_application().
    ------------------------------------------------------------------------
    IF tg_op = 'UPDATE' AND new.status IS DISTINCT FROM old.status THEN
        IF new.applicant_id IS NULL THEN
            RETURN new;
        END IF;

        IF NOT public.should_send_notification(new.applicant_id, 'application_status') THEN
            RETURN new;
        END IF;

        v_title := 'Application status updated';
        v_message := 'Your application''s status is now ' || COALESCE(new.status, 'updated') || '.';

        BEGIN
            INSERT INTO public.notifications (
                title, message, type, module,
                recipient_id, subject_user_id, metadata
            ) VALUES (
                v_title, v_message, 'application_status', 'jobs',
                new.applicant_id, null,
                jsonb_build_object(
                    'entity_id', new.job_id::text,
                    'entity_type', 'job',
                    'status', new.status,
                    'original_type', 'application_status'
                )
            );
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END IF;

    RETURN new;
END;
$function$;

-- ============================================================================
-- 6. GRANTS
-- ============================================================================

GRANT EXECUTE ON FUNCTION public.expire_expired_offers() TO authenticated;
GRANT EXECUTE ON FUNCTION public.should_send_notification(uuid, text) TO authenticated;

commit;
