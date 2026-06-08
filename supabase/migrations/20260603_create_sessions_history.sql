-- Create sessions_history table for completed mentorship sessions with feedback
-- This table stores historical data about completed sessions including feedback, notes, and topics discussed

begin;

-- Create sessions_history table
CREATE TABLE IF NOT EXISTS public.sessions_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  mentorship_request_id UUID NOT NULL REFERENCES public.mentorship_requests(id) ON DELETE CASCADE,
  mentor_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  mentee_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  
  -- Session details
  scheduled_start_time TIMESTAMPTZ NOT NULL,
  scheduled_end_time TIMESTAMPTZ NOT NULL,
  actual_start_time TIMESTAMPTZ,
  actual_end_time TIMESTAMPTZ,
  duration_minutes INTEGER NOT NULL,
  meeting_url TEXT,
  
  -- Session content
  session_notes TEXT,
  topics_discussed TEXT[],
  preparation_materials TEXT,
  
  -- Feedback from mentor
  mentor_feedback TEXT,
  mentor_rating INTEGER CHECK (mentor_rating >= 1 AND mentor_rating <= 5),
  mentor_feedback_topics TEXT[],
  
  -- Feedback from mentee
  mentee_feedback TEXT,
  mentee_rating INTEGER CHECK (mentee_rating >= 1 AND mentee_rating <= 5),
  mentee_feedback_topics TEXT[],
  
  -- Session status
  session_status TEXT NOT NULL DEFAULT 'completed' CHECK (session_status IN ('completed', 'cancelled', 'no_show')),
  completion_reason TEXT,
  
  -- Metadata
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  completed_at TIMESTAMPTZ DEFAULT now(),
  completed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL
);

-- Add comments for documentation
COMMENT ON TABLE public.sessions_history IS 'Historical record of completed mentorship sessions with feedback and notes';
COMMENT ON COLUMN public.sessions_history.mentorship_request_id IS 'Reference to the original mentorship request';
COMMENT ON COLUMN public.sessions_history.mentor_id IS 'The mentor who conducted the session';
COMMENT ON COLUMN public.sessions_history.mentee_id IS 'The mentee who participated in the session';
COMMENT ON COLUMN public.sessions_history.scheduled_start_time IS 'Originally scheduled start time';
COMMENT ON COLUMN public.sessions_history.scheduled_end_time IS 'Originally scheduled end time';
COMMENT ON COLUMN public.sessions_history.actual_start_time IS 'Actual time the session started (if different from scheduled)';
COMMENT ON COLUMN public.sessions_history.actual_end_time IS 'Actual time the session ended (if different from scheduled)';
COMMENT ON COLUMN public.sessions_history.duration_minutes IS 'Duration of the session in minutes';
COMMENT ON COLUMN public.sessions_history.meeting_url IS 'Meeting link used (Google Meet, Zoom, Teams, etc.)';
COMMENT ON COLUMN public.sessions_history.session_notes IS 'Notes about the session (topics, preparation, etc.)';
COMMENT ON COLUMN public.sessions_history.topics_discussed IS 'Array of topics discussed during the session';
COMMENT ON COLUMN public.sessions_history.preparation_materials IS 'Links or references to preparation materials';
COMMENT ON COLUMN public.sessions_history.mentor_feedback IS 'Feedback provided by the mentor';
COMMENT ON COLUMN public.sessions_history.mentor_rating IS 'Rating provided by the mentor (1-5)';
COMMENT ON COLUMN public.sessions_history.mentor_feedback_topics IS 'Specific topics mentioned in mentor feedback';
COMMENT ON COLUMN public.sessions_history.mentee_feedback IS 'Feedback provided by the mentee';
COMMENT ON COLUMN public.sessions_history.mentee_rating IS 'Rating provided by the mentee (1-5)';
COMMENT ON COLUMN public.sessions_history.mentee_feedback_topics IS 'Specific topics mentioned in mentee feedback';
COMMENT ON COLUMN public.sessions_history.session_status IS 'Status of the session: completed, cancelled, or no_show';
COMMENT ON COLUMN public.sessions_history.completion_reason IS 'Reason for session status (e.g., cancelled by mentor, mentee no-show)';
COMMENT ON COLUMN public.sessions_history.completed_at IS 'When the session was marked as completed';
COMMENT ON COLUMN public.sessions_history.completed_by IS 'User who marked the session as completed';

-- Create indexes for common queries
CREATE INDEX IF NOT EXISTS idx_sessions_history_mentor_id ON public.sessions_history(mentor_id);
CREATE INDEX IF NOT EXISTS idx_sessions_history_mentee_id ON public.sessions_history(mentee_id);
CREATE INDEX IF NOT EXISTS idx_sessions_history_request_id ON public.sessions_history(mentorship_request_id);
CREATE INDEX IF NOT EXISTS idx_sessions_history_completed_at ON public.sessions_history(completed_at DESC);
CREATE INDEX IF NOT EXISTS idx_sessions_history_mentor_rating ON public.sessions_history(mentor_rating) WHERE mentor_rating IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_sessions_history_mentee_rating ON public.sessions_history(mentee_rating) WHERE mentee_rating IS NOT NULL;

-- Enable RLS
ALTER TABLE public.sessions_history ENABLE ROW LEVEL SECURITY;

-- RLS Policies: Users can see their own session history
CREATE POLICY "users_can_view_own_sessions_history"
  ON public.sessions_history FOR SELECT
  TO authenticated
  USING (
    mentor_id = auth.uid() OR
    mentee_id = auth.uid() OR
    is_site_admin()
  );

-- RLS Policies: Users can insert their own session completions
CREATE POLICY "users_can_insert_own_sessions_history"
  ON public.sessions_history FOR INSERT
  TO authenticated
  WITH CHECK (
    mentor_id = auth.uid() OR
    mentee_id = auth.uid() OR
    is_site_admin()
  );

-- RLS Policies: Users can update their own feedback
CREATE POLICY "users_can_update_own_sessions_history"
  ON public.sessions_history FOR UPDATE
  TO authenticated
  USING (
    mentor_id = auth.uid() OR
    mentee_id = auth.uid() OR
    is_site_admin()
  )
  WITH CHECK (
    mentor_id = auth.uid() OR
    mentee_id = auth.uid() OR
    is_site_admin()
  );

-- Function to create a session history record from a mentorship request
CREATE OR REPLACE FUNCTION public.create_session_history_from_request(
  p_mentorship_request_id UUID,
  p_session_status TEXT DEFAULT 'completed',
  p_completion_reason TEXT DEFAULT NULL,
  p_actual_start_time TIMESTAMPTZ DEFAULT NULL,
  p_actual_end_time TIMESTAMPTZ DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_request RECORD;
  v_session_history_id UUID;
BEGIN
  -- Get the mentorship request details
  SELECT * INTO v_request
  FROM public.mentorship_requests
  WHERE id = p_mentorship_request_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'mentorship_request_not_found';
  END IF;
  
  -- Validate that the request is approved and scheduled
  IF v_request.status != 'accepted' THEN
    RAISE EXCEPTION 'mentorship_request_must_be_accepted';
  END IF;
  
  IF NOT v_request.is_video_session_scheduled THEN
    RAISE EXCEPTION 'mentorship_request_must_be_scheduled';
  END IF;
  
  -- Create the session history record
  INSERT INTO public.sessions_history (
    mentorship_request_id,
    mentor_id,
    mentee_id,
    scheduled_start_time,
    scheduled_end_time,
    actual_start_time,
    actual_end_time,
    duration_minutes,
    meeting_url,
    session_notes,
    session_status,
    completion_reason,
    completed_by
  ) VALUES (
    p_mentorship_request_id,
    v_request.mentor_id,
    v_request.mentee_id,
    v_request.scheduled_start_time,
    v_request.scheduled_end_time,
    COALESCE(p_actual_start_time, v_request.scheduled_start_time),
    COALESCE(p_actual_end_time, v_request.scheduled_end_time),
    COALESCE(v_request.duration_minutes, 30),
    v_request.meeting_url,
    v_request.session_notes,
    p_session_status,
    p_completion_reason,
    auth.uid()
  ) RETURNING id INTO v_session_history_id;
  
  RETURN v_session_history_id;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.create_session_history_from_request TO authenticated;

-- Function to update session feedback
CREATE OR REPLACE FUNCTION public.update_session_feedback(
  p_session_history_id UUID,
  p_mentor_feedback TEXT DEFAULT NULL,
  p_mentor_rating INTEGER DEFAULT NULL,
  p_mentor_feedback_topics TEXT[] DEFAULT NULL,
  p_mentee_feedback TEXT DEFAULT NULL,
  p_mentee_rating INTEGER DEFAULT NULL,
  p_mentee_feedback_topics TEXT[] DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_session RECORD;
  v_current_user_id UUID := auth.uid();
  v_result JSONB;
BEGIN
  -- Get the session history record
  SELECT * INTO v_session
  FROM public.sessions_history
  WHERE id = p_session_history_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'session_history_not_found';
  END IF;
  
  -- Check authorization
  IF NOT (
    v_current_user_id = v_session.mentor_id OR
    v_current_user_id = v_session.mentee_id OR
    is_site_admin()
  ) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;
  
  -- Update feedback based on user role
  IF v_current_user_id = v_session.mentor_id THEN
    UPDATE public.sessions_history
    SET 
      mentor_feedback = COALESCE(p_mentor_feedback, mentor_feedback),
      mentor_rating = COALESCE(p_mentor_rating, mentor_rating),
      mentor_feedback_topics = COALESCE(p_mentor_feedback_topics, mentor_feedback_topics),
      updated_at = now()
    WHERE id = p_session_history_id;
  ELSIF v_current_user_id = v_session.mentee_id THEN
    UPDATE public.sessions_history
    SET 
      mentee_feedback = COALESCE(p_mentee_feedback, mentee_feedback),
      mentee_rating = COALESCE(p_mentee_rating, mentee_rating),
      mentee_feedback_topics = COALESCE(p_mentee_feedback_topics, mentee_feedback_topics),
      updated_at = now()
    WHERE id = p_session_history_id;
  END IF;
  
  -- Return success
  SELECT jsonb_build_object(
    'success', true,
    'session_history_id', p_session_history_id,
    'message', 'Feedback updated successfully'
  ) INTO v_result;
  
  RETURN v_result;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.update_session_feedback TO authenticated;

commit;
