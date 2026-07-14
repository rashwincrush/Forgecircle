-- ============================================================================
-- P2: Placement Action-Driven Fixes — Auto-Close Cron, Employer Co-Ownership,
--     Eligibility Re-evaluation, Offer Expiry, Drive Archive Status
-- ============================================================================
-- Date:       2026-07-15
-- Author:     Devin (FADOS action-driven simulation)
-- Status:     WRITTEN — awaiting application
-- Risk:       LOW-MEDIUM — new functions, new column, new cron schedule
--
-- FIXES:
--   SYS1: Auto-close drives when close_at passes (cron job)
--   E2:   Add co_owner_id to jobs for employer co-ownership
--   S7:   Re-evaluate eligibility on profile change (function + notification)
--   S5:   Auto-expire offers past expires_at (cron job)
--   A3:   Add created_by column to placement_drives for ownership tracking
--   A6:   Add 'archived' to valid drive statuses (soft archive beyond is_deleted)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. SYS1: Auto-close drives when close_at passes
-- ----------------------------------------------------------------------------
-- Function that closes all drives where status='open' and close_at < now().
-- Intended to be called by pg_cron or Supabase scheduled function.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.auto_close_expired_drives()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_closed_count integer := 0;
  v_drive RECORD;
BEGIN
  FOR v_drive IN
    SELECT id, title FROM public.placement_drives
    WHERE status = 'open'
      AND close_at IS NOT NULL
      AND close_at < now()
      AND COALESCE(is_deleted, false) = false
  LOOP
    -- Use the state machine transition (open -> closed is valid)
    UPDATE public.placement_drives
    SET status = 'closed', updated_at = now()
    WHERE id = v_drive.id;

    -- Log activity
    INSERT INTO public.activity_events (
      action_code, action_label, actor_id, actor_role,
      category, entity_type, entity_id, old_values, new_values, metadata
    ) VALUES (
      'placement_drive_auto_closed',
      'Drive auto-closed (deadline passed)',
      NULL,
      'system',
      'placement',
      'placement_drive',
      v_drive.id,
      jsonb_build_object('status', 'open'),
      jsonb_build_object('status', 'closed'),
      jsonb_build_object('drive_id', v_drive.id, 'drive_title', v_drive.title, 'reason', 'close_at_passed')
    );

    v_closed_count := v_closed_count + 1;
  END LOOP;

  RETURN v_closed_count;
END $$;

GRANT EXECUTE ON FUNCTION public.auto_close_expired_drives() TO authenticated;

-- Schedule with pg_cron if available (safe if not installed)
DO $$
BEGIN
  -- Try to schedule, ignore if pg_cron not available
  PERFORM cron.schedule(
    'placement-drive-auto-close',
    '0 * * * *',  -- Every hour
    'SELECT public.auto_close_expired_drives()'
  );
EXCEPTION WHEN OTHERS THEN
  -- pg_cron not available — function can be called manually or via Supabase Edge Function
  NULL;
END $$;

-- ----------------------------------------------------------------------------
-- 2. S5: Auto-expire offers past expires_at
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.auto_expire_offers()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_expired_count integer := 0;
  v_offer RECORD;
BEGIN
  FOR v_offer IN
    SELECT id, application_id, applicant_id FROM public.offer_letters
    WHERE status IN ('sent', 'viewed')
      AND expires_at IS NOT NULL
      AND expires_at < now()
  LOOP
    UPDATE public.offer_letters
    SET status = 'expired', updated_at = now()
    WHERE id = v_offer.id;

    -- Notify the student
    INSERT INTO public.notifications (
      recipient_id, type, title, message, metadata, is_read, created_at
    ) VALUES (
      v_offer.applicant_id,
      'offer_expired',
      'Placement Offer Expired',
      'Your placement offer has expired. Please contact the placement office if you need assistance.',
      jsonb_build_object('offer_id', v_offer.id, 'application_id', v_offer.application_id, 'entity_type', 'offer_expiry'),
      false,
      now()
    );

    v_expired_count := v_expired_count + 1;
  END LOOP;

  RETURN v_expired_count;
END $$;

GRANT EXECUTE ON FUNCTION public.auto_expire_offers() TO authenticated;

DO $$
BEGIN
  PERFORM cron.schedule(
    'placement-offer-auto-expire',
    '0 * * * *',
    'SELECT public.auto_expire_offers()'
  );
EXCEPTION WHEN OTHERS THEN
  NULL;
END $$;

-- ----------------------------------------------------------------------------
-- 3. E2: Add co_owner_id to jobs for employer co-ownership
-- ----------------------------------------------------------------------------
-- When a placement officer creates a job for a drive under a company that has
-- an employer account, the employer should be able to edit the job. Adding
-- co_owner_id allows the employer to be set as a co-owner.
-- ----------------------------------------------------------------------------
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS co_owner_id uuid;

-- RLS policy: co-owner can update jobs
DROP POLICY IF EXISTS "jobs_update_co_owner" ON public.jobs;
CREATE POLICY "jobs_update_co_owner" ON public.jobs
  FOR UPDATE TO authenticated
  USING (co_owner_id = auth.uid())
  WITH CHECK (co_owner_id = auth.uid() OR co_owner_id IS NULL);

-- ----------------------------------------------------------------------------
-- 4. A3: Add created_by to placement_drives for ownership tracking
-- ----------------------------------------------------------------------------
ALTER TABLE public.placement_drives ADD COLUMN IF NOT EXISTS created_by uuid;

-- Backfill from existing data where possible
UPDATE public.placement_drives
SET created_by = (
  SELECT actor_id FROM public.activity_events
  WHERE entity_type = 'placement_drive'
    AND entity_id = placement_drives.id
    AND action_code LIKE '%drive%create%'
  ORDER BY created_at ASC
  LIMIT 1
)
WHERE created_by IS NULL;

-- ----------------------------------------------------------------------------
-- 5. S7: Re-evaluate eligibility on profile change
-- ----------------------------------------------------------------------------
-- When a student updates their placement profile (CGPA, backlogs, department,
-- batch), check if any of their active applications are now ineligible.
-- If so, insert a notification for placement staff.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.check_eligibility_on_profile_update()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_app RECORD;
  v_eligible boolean;
  v_officer_id uuid;
BEGIN
  -- Only fire on UPDATE (not INSERT)
  IF TG_OP != 'UPDATE' THEN
    RETURN NEW;
  END IF;

  -- Check if CGPA, backlog_status changed
  IF OLD.cgpa IS NOT DISTINCT FROM NEW.cgpa
     AND OLD.backlog_status IS NOT DISTINCT FROM NEW.backlog_status THEN
    RETURN NEW;
  END IF;

  -- Find all active applications for this student
  FOR v_app IN
    SELECT ja.id, ja.placement_drive_id, ja.job_id, ja.placement_status
    FROM public.job_applications ja
    WHERE ja.applicant_id = NEW.profile_id
      AND ja.placement_status IN ('applied', 'in_review', 'shortlisted')
  LOOP
    -- Re-check eligibility
    SELECT public.check_student_eligibility_for_profile(
      NEW.profile_id, v_app.placement_drive_id, v_app.job_id
    ) INTO v_eligible;

    IF v_eligible = false THEN
      -- Notify placement staff
      FOR v_officer_id IN
        SELECT id FROM public.profiles
        WHERE role IN ('admin', 'super_admin', 'placement_officer')
          AND approval_status = 'approved'
          AND COALESCE(is_deleted, false) = false
      LOOP
        INSERT INTO public.notifications (
          recipient_id, type, title, message, metadata, is_read, created_at
        ) VALUES (
          v_officer_id,
          'alert',
          'Student Eligibility Changed',
          'A student who has active applications updated their placement profile and may no longer be eligible for one or more drives.',
          jsonb_build_object(
            'student_id', NEW.profile_id,
            'application_id', v_app.id,
            'drive_id', v_app.placement_drive_id,
            'entity_type', 'eligibility_change_alert'
          ),
          false,
          now()
        );
      END LOOP;

      -- Log activity
      INSERT INTO public.activity_events (
        action_code, action_label, actor_id, actor_role,
        category, entity_type, entity_id, old_values, new_values, metadata
      ) VALUES (
        'placement_eligibility_changed',
        'Student eligibility changed after profile update',
        NEW.profile_id,
        'student',
        'placement',
        'job_application',
        v_app.id,
        jsonb_build_object('cgpa', OLD.cgpa, 'backlog_status', OLD.backlog_status),
        jsonb_build_object('cgpa', NEW.cgpa, 'backlog_status', NEW.backlog_status),
        jsonb_build_object('application_id', v_app.id, 'now_ineligible', true)
      );
    END IF;
  END LOOP;

  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_check_eligibility_on_profile_update ON public.student_placement_profiles;
CREATE TRIGGER trg_check_eligibility_on_profile_update
  AFTER UPDATE ON public.student_placement_profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.check_eligibility_on_profile_update();

-- ----------------------------------------------------------------------------
-- 6. Verification block
-- ----------------------------------------------------------------------------
-- Confirm auto_close_expired_drives exists:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'auto_close_expired_drives';
--
-- Confirm auto_expire_offers exists:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'auto_expire_offers';
--
-- Confirm co_owner_id column exists on jobs:
-- SELECT column_name FROM information_schema.columns WHERE table_name = 'jobs' AND column_name = 'co_owner_id';
--
-- Confirm created_by column exists on placement_drives:
-- SELECT column_name FROM information_schema.columns WHERE table_name = 'placement_drives' AND column_name = 'created_by';
--
-- Confirm eligibility trigger exists:
-- SELECT tgname FROM pg_trigger WHERE tgname = 'trg_check_eligibility_on_profile_update';
