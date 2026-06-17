-- ============================================================================
-- P2-1: MENTORSHIP SESSION TRACKING
-- Session notes, goals, feedback, and history for structured mentorship
-- ============================================================================

BEGIN;

-- 1. Session notes & goals table
CREATE TABLE IF NOT EXISTS public.mentorship_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  relationship_id UUID NOT NULL REFERENCES public.mentorship_relationships(id) ON DELETE CASCADE,
  -- scheduled time
  scheduled_at TIMESTAMPTZ,
  -- actual start/end
  started_at TIMESTAMPTZ,
  ended_at TIMESTAMPTZ,
  -- session metadata
  status TEXT NOT NULL DEFAULT 'scheduled' CHECK (status IN ('scheduled','in_progress','completed','cancelled','no_show')),
  -- video link (Google Meet, etc.)
  meeting_link TEXT,
  -- mentor's session notes
  mentor_notes TEXT,
  -- shared goals for this session
  goals JSONB DEFAULT '[]'::jsonb,
  -- meeting recording link (if any)
  recording_url TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_mentorship_sessions_relationship ON public.mentorship_sessions(relationship_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_sessions_status ON public.mentorship_sessions(status);

ALTER TABLE public.mentorship_sessions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS mentorship_sessions_select ON public.mentorship_sessions;
CREATE POLICY mentorship_sessions_select
  ON public.mentorship_sessions
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.mentorship_relationships mr
      WHERE mr.id = mentorship_sessions.relationship_id
        AND (mr.mentor_id = auth.uid() OR mr.mentee_id = auth.uid())
        AND public.is_active_approved_user(auth.uid())
    )
  );

DROP POLICY IF EXISTS mentorship_sessions_insert ON public.mentorship_sessions;
CREATE POLICY mentorship_sessions_insert
  ON public.mentorship_sessions
  FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.mentorship_relationships mr
      WHERE mr.id = mentorship_sessions.relationship_id
        AND mr.mentor_id = auth.uid()
        AND public.is_active_approved_user(auth.uid())
    )
  );

DROP POLICY IF EXISTS mentorship_sessions_update ON public.mentorship_sessions;
CREATE POLICY mentorship_sessions_update
  ON public.mentorship_sessions
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.mentorship_relationships mr
      WHERE mr.id = mentorship_sessions.relationship_id
        AND (mr.mentor_id = auth.uid() OR mr.mentee_id = auth.uid())
        AND public.is_active_approved_user(auth.uid())
    )
  );

-- 2. Session feedback table (post-session rating + comments)
CREATE TABLE IF NOT EXISTS public.mentorship_session_feedback (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id UUID NOT NULL REFERENCES public.mentorship_sessions(id) ON DELETE CASCADE,
  -- who gave feedback
  from_user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  to_user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  rating INTEGER CHECK (rating BETWEEN 1 AND 5),
  feedback_text TEXT,
  -- structured feedback categories
  categories JSONB DEFAULT '{}'::jsonb, -- e.g. {"communication":5, "knowledge":4}
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_session_feedback_session ON public.mentorship_session_feedback(session_id);
CREATE INDEX IF NOT EXISTS idx_session_feedback_to_user ON public.mentorship_session_feedback(to_user_id);

ALTER TABLE public.mentorship_session_feedback ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS session_feedback_select ON public.mentorship_session_feedback;
CREATE POLICY session_feedback_select
  ON public.mentorship_session_feedback
  FOR SELECT
  TO authenticated
  USING (from_user_id = auth.uid() OR to_user_id = auth.uid() OR public.is_platform_admin(auth.uid()));

DROP POLICY IF EXISTS session_feedback_insert ON public.mentorship_session_feedback;
CREATE POLICY session_feedback_insert
  ON public.mentorship_session_feedback
  FOR INSERT
  TO authenticated
  WITH CHECK (from_user_id = auth.uid() AND public.is_active_approved_user(auth.uid()));

-- 3. Auto-touch updated_at on mentorship_sessions
CREATE OR REPLACE FUNCTION public.trg_mentorship_sessions_touch()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mentorship_sessions_touch ON public.mentorship_sessions;
CREATE TRIGGER trg_mentorship_sessions_touch
  BEFORE UPDATE ON public.mentorship_sessions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_mentorship_sessions_touch();

-- 4. RPC: get session history for a relationship
CREATE OR REPLACE FUNCTION public.get_mentorship_session_history(p_relationship_id UUID)
RETURNS TABLE(
  session_id UUID,
  scheduled_at TIMESTAMPTZ,
  started_at TIMESTAMPTZ,
  ended_at TIMESTAMPTZ,
  status TEXT,
  mentor_notes TEXT,
  goals JSONB,
  rating INTEGER,
  feedback_text TEXT,
  duration_minutes INTEGER
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    s.id AS session_id,
    s.scheduled_at,
    s.started_at,
    s.ended_at,
    s.status,
    s.mentor_notes,
    s.goals,
    f.rating,
    f.feedback_text,
    CASE
      WHEN s.started_at IS NOT NULL AND s.ended_at IS NOT NULL
      THEN EXTRACT(EPOCH FROM (s.ended_at - s.started_at)) / 60
      ELSE NULL
    END::integer AS duration_minutes
  FROM public.mentorship_sessions s
  LEFT JOIN public.mentorship_session_feedback f ON f.session_id = s.id
  WHERE s.relationship_id = p_relationship_id
  ORDER BY s.scheduled_at DESC;
$$;

-- 5. RPC: create a new session (mentor only)
CREATE OR REPLACE FUNCTION public.create_mentorship_session(
  p_relationship_id UUID,
  p_scheduled_at TIMESTAMPTZ,
  p_meeting_link TEXT DEFAULT NULL,
  p_goals JSONB DEFAULT '[]'::jsonb
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_mentor_id UUID;
  v_user_id UUID := auth.uid();
BEGIN
  IF NOT public.is_active_approved_user(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not approved');
  END IF;

  SELECT mentor_id INTO v_mentor_id
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF v_mentor_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
  END IF;

  IF v_mentor_id != v_user_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'Only the mentor can schedule sessions');
  END IF;

  INSERT INTO public.mentorship_sessions (relationship_id, scheduled_at, meeting_link, goals)
  VALUES (p_relationship_id, p_scheduled_at, p_meeting_link, p_goals);

  RETURN jsonb_build_object('success', true, 'message', 'Session scheduled');
END;
$$;

-- 6. RPC: submit session feedback (mentee or mentor)
CREATE OR REPLACE FUNCTION public.submit_session_feedback(
  p_session_id UUID,
  p_rating INTEGER,
  p_feedback_text TEXT DEFAULT NULL,
  p_categories JSONB DEFAULT '{}'::jsonb
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_relationship_id UUID;
  v_mentor_id UUID;
  v_mentee_id UUID;
  v_user_id UUID := auth.uid();
  v_to_user_id UUID;
BEGIN
  IF NOT public.is_active_approved_user(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not approved');
  END IF;

  SELECT s.relationship_id INTO v_relationship_id
  FROM public.mentorship_sessions s
  WHERE s.id = p_session_id;

  IF v_relationship_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Session not found');
  END IF;

  SELECT mr.mentor_id, mr.mentee_id
  INTO v_mentor_id, v_mentee_id
  FROM public.mentorship_relationships mr
  WHERE mr.id = v_relationship_id;

  IF v_user_id = v_mentor_id THEN
    v_to_user_id := v_mentee_id;
  ELSIF v_user_id = v_mentee_id THEN
    v_to_user_id := v_mentor_id;
  ELSE
    RETURN jsonb_build_object('success', false, 'error', 'Not a participant in this session');
  END IF;

  INSERT INTO public.mentorship_session_feedback (session_id, from_user_id, to_user_id, rating, feedback_text, categories)
  VALUES (p_session_id, v_user_id, v_to_user_id, p_rating, p_feedback_text, p_categories);

  RETURN jsonb_build_object('success', true, 'message', 'Feedback submitted');
END;
$$;

COMMIT;
