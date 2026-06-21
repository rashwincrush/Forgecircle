-- Add audit logging for mentorship scheduling changes
-- Tracks schedule, reschedule, cancel actions with full audit trail

begin;

-- Create audit table for mentorship scheduling
CREATE TABLE IF NOT EXISTS public.mentorship_schedule_audit (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  mentorship_request_id UUID NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('schedule', 'reschedule', 'cancel', 'meeting_link_update')),
  old_scheduled_start_time TIMESTAMPTZ,
  new_scheduled_start_time TIMESTAMPTZ,
  old_scheduled_end_time TIMESTAMPTZ,
  new_scheduled_end_time TIMESTAMPTZ,
  old_meeting_link TEXT,
  new_meeting_link TEXT,
  performed_by UUID NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Add foreign key constraint
ALTER TABLE public.mentorship_schedule_audit DROP CONSTRAINT IF EXISTS mentorship_schedule_audit_request_fk, ADD CONSTRAINT mentorship_schedule_audit_request_fk FOREIGN KEY (mentorship_request_id)
  REFERENCES public.mentorship_requests(id)
  ON DELETE CASCADE;

ALTER TABLE public.mentorship_schedule_audit DROP CONSTRAINT IF EXISTS mentorship_schedule_audit_performed_by_fk, ADD CONSTRAINT mentorship_schedule_audit_performed_by_fk FOREIGN KEY (performed_by)
  REFERENCES public.profiles(id)
  ON DELETE SET NULL;

-- Add indexes for performance
CREATE INDEX IF NOT EXISTS idx_mentorship_schedule_audit_request_id
  ON public.mentorship_schedule_audit(mentorship_request_id);

CREATE INDEX IF NOT EXISTS idx_mentorship_schedule_audit_performed_by
  ON public.mentorship_schedule_audit(performed_by);

CREATE INDEX IF NOT EXISTS idx_mentorship_schedule_audit_created_at
  ON public.mentorship_schedule_audit(created_at DESC);

-- Add RLS policies
ALTER TABLE public.mentorship_schedule_audit ENABLE ROW LEVEL SECURITY;

-- Allow admins to view all audit logs
CREATE POLICY "admins_can_view_all_schedule_audit"
  ON public.mentorship_schedule_audit FOR SELECT
  TO authenticated
  USING (is_site_admin());

-- Allow mentor/mentee to view audit logs for their requests
CREATE POLICY "parties_can_view_own_schedule_audit"
  ON public.mentorship_schedule_audit FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.mentorship_requests mr
      WHERE mr.id = mentorship_schedule_audit.mentorship_request_id
      AND (mr.mentor_id = auth.uid() OR mr.mentee_id = auth.uid())
    )
  );

-- Only system can insert audit logs (via triggers/functions)
CREATE POLICY "system_can_insert_schedule_audit"
  ON public.mentorship_schedule_audit FOR INSERT
  TO authenticated
  WITH CHECK (false);

-- Add comments for documentation
COMMENT ON TABLE public.mentorship_schedule_audit IS 'Audit log for mentorship scheduling changes (schedule, reschedule, cancel, meeting link updates)';
COMMENT ON COLUMN public.mentorship_schedule_audit.action IS 'Type of action performed: schedule, reschedule, cancel, meeting_link_update';
COMMENT ON COLUMN public.mentorship_schedule_audit.performed_by IS 'User who performed the action';

-- Create trigger function to auto-log scheduling changes
CREATE OR REPLACE FUNCTION public.log_mentorship_schedule_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Log scheduling changes on mentorship_requests
  IF TG_OP = 'UPDATE' THEN
    -- Check if scheduled_start_time changed
    IF (OLD.scheduled_start_time IS DISTINCT FROM NEW.scheduled_start_time) OR
       (OLD.scheduled_end_time IS DISTINCT FROM NEW.scheduled_end_time) THEN
      INSERT INTO public.mentorship_schedule_audit (
        mentorship_request_id,
        action,
        old_scheduled_start_time,
        new_scheduled_start_time,
        old_scheduled_end_time,
        new_scheduled_end_time,
        performed_by
      ) VALUES (
        NEW.id,
        CASE
          WHEN OLD.scheduled_start_time IS NULL THEN 'schedule'
          ELSE 'reschedule'
        END,
        OLD.scheduled_start_time,
        NEW.scheduled_start_time,
        OLD.scheduled_end_time,
        NEW.scheduled_end_time,
        auth.uid()
      );
    END IF;

    -- Check if meeting link changed
    IF OLD.video_meeting_link IS DISTINCT FROM NEW.video_meeting_link THEN
      INSERT INTO public.mentorship_schedule_audit (
        mentorship_request_id,
        action,
        old_meeting_link,
        new_meeting_link,
        performed_by
      ) VALUES (
        NEW.id,
        'meeting_link_update',
        OLD.video_meeting_link,
        NEW.video_meeting_link,
        auth.uid()
      );
    END IF;

    -- Check if is_video_session_scheduled changed to false (cancel)
    IF OLD.is_video_session_scheduled = true AND NEW.is_video_session_scheduled = false THEN
      INSERT INTO public.mentorship_schedule_audit (
        mentorship_request_id,
        action,
        old_scheduled_start_time,
        new_scheduled_start_time,
        performed_by
      ) VALUES (
        NEW.id,
        'cancel',
        OLD.scheduled_start_time,
        NULL,
        auth.uid()
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

-- Create trigger on mentorship_requests
DROP TRIGGER IF EXISTS mentorship_schedule_audit_trigger ON public.mentorship_requests;
CREATE TRIGGER mentorship_schedule_audit_trigger
  AFTER UPDATE ON public.mentorship_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.log_mentorship_schedule_changes();

-- Grant permissions
GRANT SELECT ON public.mentorship_schedule_audit TO authenticated;
GRANT USAGE ON SCHEMA public TO authenticated;

commit;
