-- CIRCLE-20 mentorship RPC compatibility patch.
-- Creates the functions and helper tables that the existing frontend expects.

BEGIN;

-- ============================================================================
-- Helper table: user_blocks (used by user_block RPC)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.user_blocks (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    blocker_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    blocked_user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    reason text,
    created_at timestamptz DEFAULT now(),
    tenant_id uuid NOT NULL DEFAULT public.current_tenant_id(),
    CONSTRAINT user_blocks_no_self_block CHECK (blocker_id <> blocked_user_id),
    UNIQUE (blocker_id, blocked_user_id)
);

ALTER TABLE public.user_blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_blocks FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_user_blocks_blocker_id ON public.user_blocks(blocker_id);
CREATE INDEX IF NOT EXISTS idx_user_blocks_blocked_user_id ON public.user_blocks(blocked_user_id);
CREATE INDEX IF NOT EXISTS idx_user_blocks_tenant_id ON public.user_blocks(tenant_id);

DROP POLICY IF EXISTS user_blocks_tenant_isolation ON public.user_blocks;
CREATE POLICY user_blocks_tenant_isolation ON public.user_blocks
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS user_blocks_own ON public.user_blocks;
CREATE POLICY user_blocks_own ON public.user_blocks
  FOR ALL TO authenticated
  USING (blocker_id = ( SELECT auth.uid() AS uid) OR public.is_admin_like(( SELECT auth.uid() AS uid)))
  WITH CHECK (blocker_id = ( SELECT auth.uid() AS uid) OR public.is_admin_like(( SELECT auth.uid() AS uid)));

REVOKE ALL ON public.user_blocks FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.user_blocks TO authenticated;

-- Add a session_notes column to mentorship_requests for the scheduler RPCs
ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS session_notes text;

-- ============================================================================
-- save_mentor_profile
-- ============================================================================
CREATE OR REPLACE FUNCTION public.save_mentor_profile(
    p_mentoring_capacity_hours_per_month integer DEFAULT NULL,
    p_expertise text[] DEFAULT '{}',
    p_mentoring_preferences jsonb DEFAULT '{}'::jsonb,
    p_mentoring_experience_years integer DEFAULT NULL,
    p_mentoring_statement text DEFAULT NULL,
    p_max_mentees integer DEFAULT NULL,
    p_mentoring_experience_description text DEFAULT NULL
)
RETURNS public.mentors
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_role text;
    v_status text;
    v_row public.mentors;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT role INTO v_role FROM public.profiles WHERE id = v_user_id;

    -- Admins are auto-approved; everyone else goes pending
    IF v_role IN ('admin', 'super_admin') THEN
        v_status := 'approved';
    ELSE
        v_status := 'pending';
    END IF;

    -- Upsert mentor record
    INSERT INTO public.mentors (
        user_id,
        status,
        expertise,
        mentoring_experience_years,
        max_mentees,
        mentoring_capacity_hours_per_month,
        mentoring_preferences,
        mentoring_statement,
        mentoring_experience_description
    ) VALUES (
        v_user_id,
        v_status,
        COALESCE(p_expertise, '{}'),
        p_mentoring_experience_years,
        COALESCE(p_max_mentees, 5),
        p_mentoring_capacity_hours_per_month,
        COALESCE(p_mentoring_preferences, '{}'),
        p_mentoring_statement,
        p_mentoring_experience_description
    )
    ON CONFLICT (user_id) DO UPDATE SET
        status = EXCLUDED.status,
        expertise = EXCLUDED.expertise,
        mentoring_experience_years = EXCLUDED.mentoring_experience_years,
        max_mentees = EXCLUDED.max_mentees,
        mentoring_capacity_hours_per_month = EXCLUDED.mentoring_capacity_hours_per_month,
        mentoring_preferences = EXCLUDED.mentoring_preferences,
        mentoring_statement = EXCLUDED.mentoring_statement,
        mentoring_experience_description = EXCLUDED.mentoring_experience_description,
        updated_at = now()
    RETURNING * INTO v_row;

    -- Mark the user as willing to mentor
    UPDATE public.profiles
       SET is_available_for_mentorship = true,
           updated_at = now()
     WHERE id = v_user_id;

    RETURN v_row;
END;
$$;

-- ============================================================================
-- get_mentors_for_current_mentee
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_mentors_for_current_mentee(
    p_limit integer DEFAULT 50,
    p_offset integer DEFAULT 0
)
RETURNS SETOF public.v_mentors_public
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
    SELECT *
    FROM public.v_mentors_public
    ORDER BY created_at DESC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
$$;

-- ============================================================================
-- mentorship_request_create
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_request_create(
    p_mentor_id uuid,
    p_message text DEFAULT NULL,
    p_goals text DEFAULT NULL
)
RETURNS public.mentorship_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_mentee_id uuid := auth.uid();
    v_active_count int;
    v_max_mentees int;
    v_existing public.mentorship_requests;
    v_row public.mentorship_requests;
BEGIN
    IF v_mentee_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    IF p_mentor_id = v_mentee_id THEN
        RAISE EXCEPTION 'Cannot request mentorship from yourself';
    END IF;

    -- Mentor must exist and be approved
    IF NOT EXISTS (
        SELECT 1 FROM public.mentors m
        JOIN public.profiles p ON p.id = m.user_id
        WHERE m.user_id = p_mentor_id AND m.status = 'approved'
    ) THEN
        RAISE EXCEPTION 'Mentor not available';
    END IF;

    -- Duplicate pending request guard
    SELECT * INTO v_existing
      FROM public.mentorship_requests
     WHERE mentor_id = p_mentor_id
       AND mentee_id = v_mentee_id
       AND status = 'pending'
     LIMIT 1;

    IF v_existing.id IS NOT NULL THEN
        RETURN v_existing;
    END IF;

    -- Capacity guard
    SELECT COALESCE(m.max_mentees, 5),
           (SELECT count(*)::int FROM public.mentorship_relationships r
            WHERE r.mentor_id = p_mentor_id AND r.status = 'active')
      INTO v_max_mentees, v_active_count
      FROM public.mentors m
     WHERE m.user_id = p_mentor_id;

    IF v_max_mentees > 0 AND v_active_count >= v_max_mentees THEN
        RAISE EXCEPTION 'Mentor has reached maximum mentee capacity';
    END IF;

    INSERT INTO public.mentorship_requests (
        mentor_id, mentee_id, status, message, goals
    ) VALUES (
        p_mentor_id, v_mentee_id, 'pending', p_message, p_goals
    )
    RETURNING * INTO v_row;

    RETURN v_row;
END;
$$;

-- ============================================================================
-- mentorship_request_respond_v2
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_request_respond_v2(
    p_request_id uuid,
    p_action text,
    p_reason text DEFAULT NULL
)
RETURNS public.mentorship_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_request public.mentorship_requests;
    v_rel_id uuid;
    v_thread_id uuid;
    v_other_id uuid;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT * INTO v_request
      FROM public.mentorship_requests
     WHERE id = p_request_id;

    IF v_request.id IS NULL THEN
        RAISE EXCEPTION 'Mentorship request not found';
    END IF;

    IF v_request.mentor_id <> v_user_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only the mentor can respond to this request' USING ERRCODE = 'insufficient_privilege';
    END IF;

    IF p_action = 'accepted' THEN
        -- Create active relationship
        INSERT INTO public.mentorship_relationships (
            mentor_id, mentee_id, status, mentorship_request_id
        ) VALUES (
            v_request.mentor_id, v_request.mentee_id, 'active', v_request.id
        )
        RETURNING id INTO v_rel_id;

        -- Ensure a DM thread exists for the pair
        BEGIN
            SELECT t.id INTO v_thread_id
            FROM public.dm_threads t
            JOIN public.dm_participants p1 ON p1.thread_id = t.id AND p1.user_id = v_request.mentor_id
            JOIN public.dm_participants p2 ON p2.thread_id = t.id AND p2.user_id = v_request.mentee_id
            WHERE t.tenant_id = public.current_tenant_id()
            LIMIT 1;

            IF v_thread_id IS NULL THEN
                INSERT INTO public.dm_threads (tenant_id, created_by)
                VALUES (public.current_tenant_id(), v_request.mentor_id)
                RETURNING id INTO v_thread_id;

                INSERT INTO public.dm_participants (thread_id, user_id)
                VALUES (v_thread_id, v_request.mentor_id)
                ON CONFLICT (thread_id, user_id) DO NOTHING;

                INSERT INTO public.dm_participants (thread_id, user_id)
                VALUES (v_thread_id, v_request.mentee_id)
                ON CONFLICT (thread_id, user_id) DO NOTHING;
            END IF;

            UPDATE public.mentorship_relationships
               SET dm_thread_id = v_thread_id
             WHERE id = v_rel_id;
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;

        UPDATE public.mentorship_requests
           SET status = 'accepted',
               responded_by = v_user_id,
               response_at = now(),
               response_reason = p_reason,
               relationship_id = v_rel_id,
               updated_at = now()
         WHERE id = p_request_id
         RETURNING * INTO v_request;

    ELSIF p_action = 'rejected' THEN
        UPDATE public.mentorship_requests
           SET status = 'rejected',
               responded_by = v_user_id,
               response_at = now(),
               response_reason = p_reason,
               updated_at = now()
         WHERE id = p_request_id
         RETURNING * INTO v_request;
    ELSE
        RAISE EXCEPTION 'Invalid action. Use accepted or rejected';
    END IF;

    RETURN v_request;
END;
$$;

-- ============================================================================
-- mentorship_request_cancel
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_request_cancel(
    p_request_id uuid
)
RETURNS public.mentorship_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_request public.mentorship_requests;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT * INTO v_request
      FROM public.mentorship_requests
     WHERE id = p_request_id;

    IF v_request.id IS NULL THEN
        RAISE EXCEPTION 'Request not found';
    END IF;

    IF v_request.mentee_id <> v_user_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only the mentee can cancel this request' USING ERRCODE = 'insufficient_privilege';
    END IF;

    UPDATE public.mentorship_requests
       SET status = 'cancelled',
           responded_by = v_user_id,
           response_at = now(),
           updated_at = now()
     WHERE id = p_request_id
     RETURNING * INTO v_request;

    RETURN v_request;
END;
$$;

-- ============================================================================
-- cancel_mentorship_session
-- ============================================================================
CREATE OR REPLACE FUNCTION public.cancel_mentorship_session(
    p_request_id uuid,
    p_reason text DEFAULT NULL
)
RETURNS public.mentorship_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_request public.mentorship_requests;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT * INTO v_request
      FROM public.mentorship_requests
     WHERE id = p_request_id;

    IF v_request.id IS NULL THEN
        RAISE EXCEPTION 'Request not found';
    END IF;

    IF v_request.mentor_id <> v_user_id AND v_request.mentee_id <> v_user_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only participants can cancel this session' USING ERRCODE = 'insufficient_privilege';
    END IF;

    UPDATE public.mentorship_requests
       SET is_video_session_scheduled = false,
           scheduled_start_time = NULL,
           scheduled_end_time = NULL,
           video_meeting_link = NULL,
           session_notes = COALESCE(p_reason, session_notes),
           updated_at = now()
     WHERE id = p_request_id
     RETURNING * INTO v_request;

    RETURN v_request;
END;
$$;

-- ============================================================================
-- mentorship_toggle_availability
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_toggle_availability(
    p_next boolean
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    UPDATE public.profiles
       SET is_available_for_mentorship = p_next,
           updated_at = now()
     WHERE id = v_user_id;

    RETURN p_next;
END;
$$;

-- ============================================================================
-- admin_force_mentor_unavailable
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_force_mentor_unavailable(
    p_user_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_current_user_id uuid := auth.uid();
    v_role text;
BEGIN
    IF v_current_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT COALESCE(auth.jwt()->'app_metadata'->>'role', auth.jwt()->>'role', role)
      INTO v_role
      FROM public.profiles
     WHERE id = v_current_user_id;

    IF v_role NOT IN ('admin', 'super_admin') THEN
        RAISE EXCEPTION 'Forbidden: admin role required' USING ERRCODE = 'insufficient_privilege';
    END IF;

    UPDATE public.profiles
       SET is_available_for_mentorship = false,
           updated_at = now()
     WHERE id = p_user_id;
END;
$$;

-- ============================================================================
-- mentorship_end_all_between
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_end_all_between(
    p_user_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    UPDATE public.mentorship_relationships
       SET status = 'terminated_by_user',
           end_date = now(),
           end_reason = 'Terminated by user via mentorship_end_all_between',
           updated_at = now()
     WHERE status = 'active'
       AND (mentor_id = v_user_id AND mentee_id = p_user_id
            OR mentor_id = p_user_id AND mentee_id = v_user_id);

    RETURN true;
END;
$$;

-- ============================================================================
-- mentorship_full_disconnect
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_full_disconnect(
    p_user_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    PERFORM public.mentorship_end_all_between(p_user_id);

    UPDATE public.mentorship_requests
       SET status = 'cancelled',
           response_at = now(),
           response_reason = 'Disconnected via mentorship_full_disconnect',
           updated_at = now()
     WHERE status = 'pending'
       AND (mentor_id = v_user_id AND mentee_id = p_user_id
            OR mentor_id = p_user_id AND mentee_id = v_user_id);

    RETURN true;
END;
$$;

-- ============================================================================
-- mentorship_relationship_end
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_relationship_end(
    p_relationship_id uuid,
    p_reason text DEFAULT NULL
)
RETURNS public.mentorship_relationships
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_rel public.mentorship_relationships;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT * INTO v_rel
      FROM public.mentorship_relationships
     WHERE id = p_relationship_id;

    IF v_rel.id IS NULL THEN
        RAISE EXCEPTION 'Relationship not found';
    END IF;

    IF v_rel.mentor_id <> v_user_id AND v_rel.mentee_id <> v_user_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only participants can end this relationship' USING ERRCODE = 'insufficient_privilege';
    END IF;

    UPDATE public.mentorship_relationships
       SET status = 'terminated_by_user',
           end_date = now(),
           end_reason = p_reason,
           updated_at = now()
     WHERE id = p_relationship_id
     RETURNING * INTO v_rel;

    RETURN v_rel;
END;
$$;

-- ============================================================================
-- mentorship_open_chat
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_open_chat(
    p_mentor_id uuid,
    p_mentee_id uuid
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_other_id uuid;
    v_thread_id uuid;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    IF v_user_id <> p_mentor_id AND v_user_id <> p_mentee_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only participants can open this chat' USING ERRCODE = 'insufficient_privilege';
    END IF;

    v_other_id := CASE WHEN v_user_id = p_mentor_id THEN p_mentee_id ELSE p_mentor_id END;
    v_thread_id := public.ensure_dm_thread_with(v_other_id);

    -- Link thread to active relationship if one exists
    UPDATE public.mentorship_relationships
       SET dm_thread_id = v_thread_id,
           updated_at = now()
     WHERE mentor_id = p_mentor_id
       AND mentee_id = p_mentee_id
       AND status = 'active'
       AND dm_thread_id IS NULL;

    RETURN v_thread_id;
END;
$$;

-- ============================================================================
-- user_block
-- ============================================================================
CREATE OR REPLACE FUNCTION public.user_block(
    p_other_user_id uuid,
    p_reason text DEFAULT NULL
)
RETURNS public.user_blocks
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_block public.user_blocks;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    PERFORM public.mentorship_full_disconnect(p_other_user_id);

    INSERT INTO public.user_blocks (
        blocker_id, blocked_user_id, reason
    ) VALUES (
        v_user_id, p_other_user_id, p_reason
    )
    ON CONFLICT (blocker_id, blocked_user_id) DO UPDATE SET
        reason = EXCLUDED.reason,
        created_at = now()
    RETURNING * INTO v_block;

    RETURN v_block;
END;
$$;

-- ============================================================================
-- schedule_mentorship_video_session
-- ============================================================================
CREATE OR REPLACE FUNCTION public.schedule_mentorship_video_session(
    p_mentorship_request_id uuid,
    p_scheduled_start_time timestamptz,
    p_scheduled_end_time timestamptz,
    p_timezone text DEFAULT 'Asia/Kolkata',
    p_meeting_url text DEFAULT NULL,
    p_session_notes text DEFAULT NULL,
    p_duration_minutes integer DEFAULT NULL
)
RETURNS public.mentorship_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_request public.mentorship_requests;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT * INTO v_request
      FROM public.mentorship_requests
     WHERE id = p_mentorship_request_id;

    IF v_request.id IS NULL THEN
        RAISE EXCEPTION 'Request not found';
    END IF;

    IF v_request.mentor_id <> v_user_id AND v_request.mentee_id <> v_user_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only participants can schedule this session' USING ERRCODE = 'insufficient_privilege';
    END IF;

    UPDATE public.mentorship_requests
       SET scheduled_start_time = p_scheduled_start_time,
           scheduled_end_time = p_scheduled_end_time,
           is_video_session_scheduled = true,
           video_meeting_link = COALESCE(p_meeting_url, video_meeting_link),
           session_notes = COALESCE(p_session_notes, session_notes),
           updated_at = now()
     WHERE id = p_mentorship_request_id
     RETURNING * INTO v_request;

    RETURN v_request;
END;
$$;

-- ============================================================================
-- update_mentorship_meeting_link
-- ============================================================================
CREATE OR REPLACE FUNCTION public.update_mentorship_meeting_link(
    p_mentorship_request_id uuid,
    p_meeting_url text,
    p_session_notes text DEFAULT NULL
)
RETURNS public.mentorship_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_request public.mentorship_requests;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT * INTO v_request
      FROM public.mentorship_requests
     WHERE id = p_mentorship_request_id;

    IF v_request.id IS NULL THEN
        RAISE EXCEPTION 'Request not found';
    END IF;

    IF v_request.mentor_id <> v_user_id AND v_request.mentee_id <> v_user_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only participants can update this session' USING ERRCODE = 'insufficient_privilege';
    END IF;

    UPDATE public.mentorship_requests
       SET video_meeting_link = p_meeting_url,
           session_notes = COALESCE(p_session_notes, session_notes),
           updated_at = now()
     WHERE id = p_mentorship_request_id
     RETURNING * INTO v_request;

    RETURN v_request;
END;
$$;

-- ============================================================================
-- mentorship_export_user_data
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_export_user_data(
    p_user_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_target uuid := COALESCE(p_user_id, auth.uid());
    v_current uuid := auth.uid();
BEGIN
    IF v_current IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    IF v_target <> v_current AND NOT public.is_admin_like(v_current) THEN
        RAISE EXCEPTION 'Can only export your own data' USING ERRCODE = 'insufficient_privilege';
    END IF;

    RETURN jsonb_build_object(
        'user_id', v_target,
        'requests', (SELECT COALESCE(jsonb_agg(to_jsonb(r)), '[]'::jsonb) FROM public.mentorship_requests r WHERE r.mentor_id = v_target OR r.mentee_id = v_target),
        'relationships', (SELECT COALESCE(jsonb_agg(to_jsonb(r)), '[]'::jsonb) FROM public.mentorship_relationships r WHERE r.mentor_id = v_target OR r.mentee_id = v_target),
        'sessions', (SELECT COALESCE(jsonb_agg(to_jsonb(s)), '[]'::jsonb) FROM public.mentorship_sessions s WHERE s.created_by = v_target)
    );
END;
$$;

-- ============================================================================
-- get_mentorship_session_history
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_mentorship_session_history(
    p_relationship_id uuid
)
RETURNS TABLE (
    session_id uuid,
    scheduled_at timestamptz,
    started_at timestamptz,
    ended_at timestamptz,
    status text,
    mentor_notes text,
    mentee_notes text,
    goals text[],
    duration_minutes integer,
    rating integer,
    feedback_text text,
    topics_covered text[],
    outcome text
)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
    SELECT
        s.id AS session_id,
        s.session_date AS scheduled_at,
        s.session_date AS started_at,
        s.session_date + (s.duration_minutes || ' minutes')::interval AS ended_at,
        CASE
            WHEN s.session_date IS NULL THEN 'scheduled'
            WHEN s.session_date <= now() THEN 'completed'
            ELSE 'scheduled'
        END AS status,
        s.mentor_notes,
        s.mentee_notes,
        s.topics_covered AS goals,
        s.duration_minutes,
        s.rating,
        s.outcome AS feedback_text,
        s.topics_covered,
        s.outcome
    FROM public.mentorship_sessions s
    JOIN public.mentorship_relationships r ON r.id = s.relationship_id
    WHERE s.relationship_id = p_relationship_id
      AND (r.mentor_id = auth.uid() OR r.mentee_id = auth.uid() OR public.is_admin_like(auth.uid()))
    ORDER BY s.session_date DESC;
$$;

-- ============================================================================
-- get_mentorship_progress
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_mentorship_progress(
    p_relationship_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_rel public.mentorship_relationships;
BEGIN
    SELECT * INTO v_rel
      FROM public.mentorship_relationships
     WHERE id = p_relationship_id;

    IF v_rel.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
    END IF;

    IF v_rel.mentor_id <> auth.uid() AND v_rel.mentee_id <> auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
        RAISE EXCEPTION 'Only participants can view progress' USING ERRCODE = 'insufficient_privilege';
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'progress', jsonb_build_object(
            'goals', COALESCE(v_rel.goals, '[]'::jsonb),
            'notes', COALESCE(v_rel.end_reason, ''),
            'next_steps', null,
            'progress_percentage', COALESCE(v_rel.progress_percentage, 0)
        )
    );
END;
$$;

-- ============================================================================
-- toggle_goal_achieved
-- ============================================================================
CREATE OR REPLACE FUNCTION public.toggle_goal_achieved(
    p_relationship_id uuid,
    p_goal_id text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_rel public.mentorship_relationships;
    v_goals jsonb;
    v_new_state boolean := false;
    v_i int;
    v_goal jsonb;
BEGIN
    SELECT * INTO v_rel
      FROM public.mentorship_relationships
     WHERE id = p_relationship_id;

    IF v_rel.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
    END IF;

    IF v_rel.mentor_id <> auth.uid() AND v_rel.mentee_id <> auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
        RAISE EXCEPTION 'Only participants can update goals' USING ERRCODE = 'insufficient_privilege';
    END IF;

    v_goals := COALESCE(v_rel.goals, '[]'::jsonb);

    FOR v_i IN 0 .. COALESCE(jsonb_array_length(v_goals), 0) - 1 LOOP
        v_goal := v_goals -> v_i;
        IF (v_goal ->> 'id') = p_goal_id THEN
            v_new_state := NOT COALESCE((v_goal ->> 'achieved')::boolean, false);
            v_goals := jsonb_set(v_goals, ARRAY[v_i::text, 'achieved'], to_jsonb(v_new_state));
            EXIT;
        END IF;
    END LOOP;

    UPDATE public.mentorship_relationships
       SET goals = v_goals,
           updated_at = now()
     WHERE id = p_relationship_id;

    RETURN jsonb_build_object('success', true, 'achieved', v_new_state);
END;
$$;

-- ============================================================================
-- update_mentorship_goals
-- ============================================================================
CREATE OR REPLACE FUNCTION public.update_mentorship_goals(
    p_relationship_id uuid,
    p_goals jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_rel public.mentorship_relationships;
BEGIN
    SELECT * INTO v_rel
      FROM public.mentorship_relationships
     WHERE id = p_relationship_id;

    IF v_rel.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
    END IF;

    IF v_rel.mentor_id <> auth.uid() AND v_rel.mentee_id <> auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
        RAISE EXCEPTION 'Only participants can update goals' USING ERRCODE = 'insufficient_privilege';
    END IF;

    UPDATE public.mentorship_relationships
       SET goals = p_goals,
           updated_at = now()
     WHERE id = p_relationship_id;

    RETURN jsonb_build_object('success', true, 'goals', p_goals);
END;
$$;

-- ============================================================================
-- submit_mentorship_feedback
-- ============================================================================
CREATE OR REPLACE FUNCTION public.submit_mentorship_feedback(
    p_relationship_id uuid,
    p_feedback text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_rel public.mentorship_relationships;
    v_auto_completed boolean := false;
BEGIN
    SELECT * INTO v_rel
      FROM public.mentorship_relationships
     WHERE id = p_relationship_id;

    IF v_rel.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
    END IF;

    IF v_rel.mentor_id <> auth.uid() AND v_rel.mentee_id <> auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
        RAISE EXCEPTION 'Only participants can submit feedback' USING ERRCODE = 'insufficient_privilege';
    END IF;

    IF v_rel.mentor_id = auth.uid() THEN
        UPDATE public.mentorship_relationships
           SET mentor_feedback = p_feedback,
               updated_at = now()
         WHERE id = p_relationship_id;
    ELSE
        UPDATE public.mentorship_relationships
           SET mentee_feedback = p_feedback,
               updated_at = now()
         WHERE id = p_relationship_id;
    END IF;

    -- Auto-complete when both sides have feedback
    SELECT * INTO v_rel
      FROM public.mentorship_relationships
     WHERE id = p_relationship_id;

    IF v_rel.mentor_feedback IS NOT NULL AND v_rel.mentee_feedback IS NOT NULL THEN
        UPDATE public.mentorship_relationships
           SET status = 'completed',
               completion_date = now(),
               progress_percentage = 100,
               updated_at = now()
         WHERE id = p_relationship_id;
        v_auto_completed := true;
    END IF;

    RETURN jsonb_build_object('success', true, 'auto_completed', v_auto_completed);
END;
$$;

-- ============================================================================
-- create_session_history_from_request
-- ============================================================================
CREATE OR REPLACE FUNCTION public.create_session_history_from_request(
    p_mentorship_request_id uuid,
    p_session_status text DEFAULT 'completed'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_request public.mentorship_requests;
    v_rel_id uuid;
    v_session_id uuid;
    v_duration int;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT * INTO v_request
      FROM public.mentorship_requests
     WHERE id = p_mentorship_request_id;

    IF v_request.id IS NULL THEN
        RAISE EXCEPTION 'Request not found';
    END IF;

    IF v_request.mentor_id <> v_user_id AND v_request.mentee_id <> v_user_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only participants can create session history' USING ERRCODE = 'insufficient_privilege';
    END IF;

    -- Ensure an active relationship exists
    IF v_request.relationship_id IS NULL THEN
        INSERT INTO public.mentorship_relationships (
            mentor_id, mentee_id, status, mentorship_request_id
        ) VALUES (
            v_request.mentor_id, v_request.mentee_id, 'active', v_request.id
        )
        RETURNING id INTO v_rel_id;

        UPDATE public.mentorship_requests
           SET relationship_id = v_rel_id,
               status = 'accepted'
         WHERE id = p_mentorship_request_id;
    ELSE
        v_rel_id := v_request.relationship_id;
    END IF;

    v_duration := CASE
        WHEN v_request.scheduled_start_time IS NOT NULL AND v_request.scheduled_end_time IS NOT NULL
        THEN GREATEST(1, EXTRACT(EPOCH FROM (v_request.scheduled_end_time - v_request.scheduled_start_time))::int / 60)
        ELSE 30
    END;

    INSERT INTO public.mentorship_sessions (
        relationship_id,
        session_date,
        duration_minutes,
        status,
        topics_covered,
        outcome,
        created_by
    ) VALUES (
        v_rel_id,
        COALESCE(v_request.scheduled_start_time, now()),
        v_duration,
        p_session_status,
        CASE WHEN v_request.goals IS NOT NULL AND v_request.goals <> '' THEN ARRAY[v_request.goals] ELSE '{}' END,
        v_request.message,
        v_user_id
    )
    RETURNING id INTO v_session_id;

    RETURN v_session_id;
END;
$$;

-- ============================================================================
-- update_session_feedback
-- ============================================================================
CREATE OR REPLACE FUNCTION public.update_session_feedback(
    p_session_history_id uuid,
    p_mentor_feedback text DEFAULT NULL,
    p_mentor_rating integer DEFAULT NULL,
    p_mentor_feedback_topics text[] DEFAULT NULL,
    p_mentee_feedback text DEFAULT NULL,
    p_mentee_rating integer DEFAULT NULL,
    p_mentee_feedback_topics text[] DEFAULT NULL
)
RETURNS public.mentorship_sessions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_session public.mentorship_sessions;
    v_rel public.mentorship_relationships;
    v_rating integer;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT * INTO v_session
      FROM public.mentorship_sessions
     WHERE id = p_session_history_id;

    IF v_session.id IS NULL THEN
        RAISE EXCEPTION 'Session not found';
    END IF;

    SELECT * INTO v_rel
      FROM public.mentorship_relationships
     WHERE id = v_session.relationship_id;

    IF v_rel.id IS NULL THEN
        RAISE EXCEPTION 'Relationship not found';
    END IF;

    IF v_rel.mentor_id <> v_user_id AND v_rel.mentee_id <> v_user_id AND NOT public.is_admin_like(v_user_id) THEN
        RAISE EXCEPTION 'Only participants can update feedback' USING ERRCODE = 'insufficient_privilege';
    END IF;

    IF v_rel.mentor_id = v_user_id THEN
        v_rating := COALESCE(p_mentor_rating, v_session.rating);
        UPDATE public.mentorship_sessions
           SET mentor_notes = COALESCE(p_mentor_feedback, mentor_notes),
               rating = v_rating,
               topics_covered = COALESCE(p_mentor_feedback_topics, topics_covered),
               updated_at = now()
         WHERE id = p_session_history_id
         RETURNING * INTO v_session;
    ELSE
        v_rating := COALESCE(p_mentee_rating, v_session.rating);
        UPDATE public.mentorship_sessions
           SET mentee_notes = COALESCE(p_mentee_feedback, mentee_notes),
               rating = v_rating,
               topics_covered = COALESCE(p_mentee_feedback_topics, topics_covered),
               updated_at = now()
         WHERE id = p_session_history_id
         RETURNING * INTO v_session;
    END IF;

    RETURN v_session;
END;
$$;

-- ============================================================================
-- Grants
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.save_mentor_profile(integer, text[], jsonb, integer, text, integer, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_mentors_for_current_mentee(integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_request_create(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_request_respond_v2(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_request_cancel(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_mentorship_session(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_toggle_availability(boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_force_mentor_unavailable(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_end_all_between(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_full_disconnect(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_relationship_end(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_open_chat(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.user_block(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.schedule_mentorship_video_session(uuid, timestamptz, timestamptz, text, text, text, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_mentorship_meeting_link(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_export_user_data(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_mentorship_session_history(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_mentorship_progress(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.toggle_goal_achieved(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_mentorship_goals(uuid, jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_mentorship_feedback(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_session_history_from_request(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_session_feedback(uuid, text, integer, text[], text, integer, text[]) TO authenticated;

-- Remove default PUBLIC/anon execute grants on SECURITY DEFINER mentorship functions.
DO $$
DECLARE
    r record;
BEGIN
    FOR r IN
        SELECT proname, pg_get_function_identity_arguments(oid) AS args
        FROM pg_proc
        WHERE pronamespace = 'public'::regnamespace
          AND prosecdef = true
          AND proname IN (
              'save_mentor_profile', 'get_mentors_for_current_mentee',
              'mentorship_request_create', 'mentorship_request_respond_v2',
              'mentorship_request_cancel', 'cancel_mentorship_session',
              'mentorship_toggle_availability', 'admin_force_mentor_unavailable',
              'mentorship_end_all_between', 'mentorship_full_disconnect',
              'mentorship_relationship_end', 'mentorship_open_chat', 'user_block',
              'schedule_mentorship_video_session', 'update_mentorship_meeting_link',
              'mentorship_export_user_data', 'get_mentorship_session_history',
              'get_mentorship_progress', 'toggle_goal_achieved',
              'update_mentorship_goals', 'submit_mentorship_feedback',
              'create_session_history_from_request', 'update_session_feedback'
          )
    LOOP
        EXECUTE format('REVOKE ALL ON FUNCTION public.%I(%s) FROM PUBLIC, anon', r.proname, r.args);
    END LOOP;
END;
$$;

COMMIT;
