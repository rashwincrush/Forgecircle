-- Consolidate mentorship scheduling into mentorship_requests table
-- Migrates from dual-table approach (mentorship_requests + mentorship_sessions) to single-table approach
-- This resolves schema-frontend mismatch and simplifies the data model

begin;

-- Add meeting_url field to mentorship_requests (if not exists)
-- This will be the canonical field for manual meeting links (Zoom, Meet, Teams, etc.)
ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS meeting_url TEXT;

-- Add notes field to mentorship_requests for session details
ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS session_notes TEXT;

-- Add duration_minutes field to mentorship_requests
ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS duration_minutes INTEGER DEFAULT 30;

-- Add comments for documentation
COMMENT ON COLUMN public.mentorship_requests.meeting_url IS 'Manual meeting link (Zoom, Google Meet, Teams, etc.) - alternative to auto-generated Google Meet link';
COMMENT ON COLUMN public.mentorship_requests.session_notes IS 'Notes for the mentorship session (topics, preparation, etc.)';
COMMENT ON COLUMN public.mentorship_requests.duration_minutes IS 'Duration of the session in minutes (default: 30)';

-- Migrate existing data from mentorship_sessions to mentorship_requests
-- This is a one-time migration to preserve existing session data
INSERT INTO public.mentorship_requests (
  id,
  mentor_id,
  mentee_id,
  status,
  message,
  goals,
  created_at,
  updated_at,
  responded_at,
  version,
  video_meeting_link,
  google_calendar_event_id,
  scheduled_start_time,
  scheduled_end_time,
  is_video_session_scheduled,
  meeting_url,
  session_notes,
  duration_minutes
)
SELECT 
  ms.id,
  mr.mentor_id,
  mr.mentee_id,
  mr.status,
  mr.message,
  mr.goals,
  COALESCE(ms.created_at, mr.created_at),
  mr.updated_at,
  mr.responded_at,
  mr.version,
  COALESCE(ms.meeting_url, mr.video_meeting_link),
  mr.google_calendar_event_id,
  COALESCE(ms.scheduled_time, mr.scheduled_start_time),
  CASE 
    WHEN ms.scheduled_time IS NOT NULL AND ms.duration_minutes IS NOT NULL 
    THEN ms.scheduled_time + (ms.duration_minutes || ' minutes')::interval
    ELSE mr.scheduled_end_time
  END,
  COALESCE(ms.scheduled_time IS NOT NULL, mr.is_video_session_scheduled),
  ms.meeting_url,
  ms.notes,
  COALESCE(ms.duration_minutes, 30)
FROM public.mentorship_sessions ms
JOIN public.mentorship_requests mr ON ms.mentorship_request_id = mr.id
ON CONFLICT (id) DO UPDATE SET
  meeting_url = EXCLUDED.meeting_url,
  session_notes = EXCLUDED.session_notes,
  duration_minutes = EXCLUDED.duration_minutes,
  scheduled_start_time = COALESCE(EXCLUDED.scheduled_start_time, mentorship_requests.scheduled_start_time),
  scheduled_end_time = COALESCE(EXCLUDED.scheduled_end_time, mentorship_requests.scheduled_end_time),
  is_video_session_scheduled = COALESCE(EXCLUDED.is_video_session_scheduled, mentorship_requests.is_video_session_scheduled),
  updated_at = now();

-- Mark mentorship_sessions table as deprecated (do not drop yet for safety)
COMMENT ON TABLE public.mentorship_sessions IS 'DEPRECATED: Use mentorship_requests table instead. This table is kept for rollback safety and will be removed in a future migration.';

-- Disable RLS on deprecated table to prevent new writes
ALTER TABLE public.mentorship_sessions ENABLE ROW LEVEL SECURITY;

-- Add restrictive policy to prevent inserts on deprecated table
CREATE POLICY "prevent_inserts_on_deprecated_sessions"
  ON public.mentorship_sessions FOR INSERT
  TO authenticated
  WITH CHECK (false);

-- Add restrictive policy to prevent updates on deprecated table
CREATE POLICY "prevent_updates_on_deprecated_sessions"
  ON public.mentorship_sessions FOR UPDATE
  TO authenticated
  USING (false)
  WITH CHECK (false);

-- Update RPC function to use consolidated schema
CREATE OR REPLACE FUNCTION public.schedule_mentorship_video_session(
  p_mentorship_request_id UUID,
  p_scheduled_start_time TIMESTAMPTZ,
  p_scheduled_end_time TIMESTAMPTZ,
  p_timezone TEXT DEFAULT 'Asia/Kolkata',
  p_meeting_url TEXT DEFAULT NULL,
  p_session_notes TEXT DEFAULT NULL,
  p_duration_minutes INTEGER DEFAULT 30
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_current_user_id UUID := auth.uid();
  v_mentorship_request RECORD;
  v_mentor_email TEXT;
  v_mentee_email TEXT;
  v_result JSONB;
BEGIN
  -- Validate inputs
  IF p_mentorship_request_id IS NULL THEN
    RAISE EXCEPTION 'mentorship_request_id is required';
  END IF;

  IF p_scheduled_start_time IS NULL THEN
    RAISE EXCEPTION 'scheduled_start_time is required';
  END IF;

  IF p_scheduled_end_time IS NULL THEN
    RAISE EXCEPTION 'scheduled_end_time is required';
  END IF;

  IF p_scheduled_end_time <= p_scheduled_start_time THEN
    RAISE EXCEPTION 'scheduled_end_time must be after scheduled_start_time';
  END IF;

  -- Get mentorship request details
  SELECT mr.*, 
         m.email as mentor_email,
         me.email as mentee_email
  INTO v_mentorship_request
  FROM public.mentorship_requests mr
  JOIN public.profiles m ON mr.mentor_id = m.id
  JOIN public.profiles me ON mr.mentee_id = me.id
  WHERE mr.id = p_mentorship_request_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'mentorship_request_not_found';
  END IF;

  -- Check if user is authorized (must be mentor or mentee or admin)
  IF NOT (
    v_current_user_id = v_mentorship_request.mentor_id OR
    v_current_user_id = v_mentorship_request.mentee_id OR
    is_site_admin()
  ) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  -- Check if mentorship request is approved
  IF v_mentorship_request.status != 'approved' THEN
    RAISE EXCEPTION 'mentorship_request_must_be_approved';
  END IF;

  -- Update mentorship request with scheduling details
  UPDATE public.mentorship_requests
  SET 
    scheduled_start_time = p_scheduled_start_time,
    scheduled_end_time = p_scheduled_end_time,
    is_video_session_scheduled = true,
    meeting_url = COALESCE(p_meeting_url, meeting_url),
    session_notes = COALESCE(p_session_notes, session_notes),
    duration_minutes = COALESCE(p_duration_minutes, duration_minutes, 30),
    updated_at = now()
  WHERE id = p_mentorship_request_id;

  -- Return success with details for Google Calendar API call (if needed)
  SELECT jsonb_build_object(
    'success', true,
    'mentorship_request_id', p_mentorship_request_id,
    'mentor_email', v_mentorship_request.mentor_email,
    'mentee_email', v_mentorship_request.mentee_email,
    'scheduled_start_time', p_scheduled_start_time,
    'scheduled_end_time', p_scheduled_end_time,
    'timezone', p_timezone,
    'meeting_url', COALESCE(p_meeting_url, v_mentorship_request.meeting_url),
    'message', 'Video session scheduled successfully'
  ) INTO v_result;

  RETURN v_result;
END;
$$;

-- Update function to handle manual meeting links
CREATE OR REPLACE FUNCTION public.update_mentorship_meeting_link(
  p_mentorship_request_id UUID,
  p_meeting_url TEXT,
  p_session_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_current_user_id UUID := auth.uid();
  v_mentorship_request RECORD;
  v_result JSONB;
BEGIN
  -- Validate inputs
  IF p_mentorship_request_id IS NULL THEN
    RAISE EXCEPTION 'mentorship_request_id is required';
  END IF;

  IF p_meeting_url IS NULL THEN
    RAISE EXCEPTION 'meeting_url is required';
  END IF;

  -- Get mentorship request details
  SELECT * INTO v_mentorship_request
  FROM public.mentorship_requests
  WHERE id = p_mentorship_request_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'mentorship_request_not_found';
  END IF;

  -- Check if user is authorized (must be mentor or mentee or admin)
  IF NOT (
    v_current_user_id = v_mentorship_request.mentor_id OR
    v_current_user_id = v_mentorship_request.mentee_id OR
    is_site_admin()
  ) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  -- Update mentorship request with meeting link
  UPDATE public.mentorship_requests
  SET 
    meeting_url = p_meeting_url,
    session_notes = COALESCE(p_session_notes, session_notes),
    updated_at = now()
  WHERE id = p_mentorship_request_id;

  -- Return success
  SELECT jsonb_build_object(
    'success', true,
    'mentorship_request_id', p_mentorship_request_id,
    'meeting_url', p_meeting_url,
    'message', 'Meeting link updated successfully'
  ) INTO v_result;

  RETURN v_result;
END;
$$;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION public.update_mentorship_meeting_link TO authenticated;

commit;
