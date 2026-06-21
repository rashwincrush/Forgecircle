-- ============================================================================
-- MENTORSHIP BATCH 2A: Audit Infrastructure + RLS Hardening
-- Scope: Student/Mentee, Alumni/Mentee, Alumni Mentor Applicant, Approved Mentor
-- Do NOT touch Super Admin-specific UI.
-- ============================================================================
--
-- Changes:
-- 1. Add rejection_reason to mentorship_requests, end_reason to mentorship_relationships
-- 2. Create general mentorship_audit_log table with RLS
-- 3. Add audit logging helper + triggers for lifecycle events
-- 4. Update shared RPCs (respond_v2, relationship_end) to persist reasons
-- 5. Harden sessions_history UPDATE security (revoke broad direct UPDATE)
-- 6. Harden mentorship_toggle_availability (SECURITY DEFINER + mentor guard + audit)
-- 7. Secure create_or_update_mentor_profile (block students + audit)
-- 8. Add applicant approval/rejection notification trigger on mentors table
-- 9. Regression-safe: all changes are additive or replace-with-stricter

begin;

-- ============================================================================
-- 0. ADD MISSING COLUMNS FOR REASON TRACKING
-- ============================================================================

-- mentorship_requests needs a place to store the mentor's rejection reason
ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS rejection_reason TEXT;

COMMENT ON COLUMN public.mentorship_requests.rejection_reason IS
  'Reason provided by mentor when rejecting a request (optional)';

-- mentorship_relationships needs a place to store the end reason
ALTER TABLE public.mentorship_relationships
  ADD COLUMN IF NOT EXISTS end_reason TEXT;

COMMENT ON COLUMN public.mentorship_relationships.end_reason IS
  'Reason provided when ending an active mentorship (optional)';

-- ============================================================================
-- 1. GENERAL MENTORSHIP AUDIT LOG TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.mentorship_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  actor_role TEXT,                          -- e.g. 'mentee','mentor','admin','system'
  entity_type TEXT NOT NULL,                -- 'mentorship_request','mentorship_relationship','mentor_profile','mentorship_session','mentor_availability','feedback'
  entity_id UUID NOT NULL,
  action TEXT NOT NULL,                     -- 'created','accepted','rejected','cancelled','ended','scheduled','rescheduled','session_cancelled','feedback_submitted','availability_changed','profile_updated','approved','rejected'
  old_status TEXT,
  new_status TEXT,
  reason TEXT,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ DEFAULT now()
);

COMMENT ON TABLE public.mentorship_audit_log IS 'General audit log for all mentorship lifecycle events';
COMMENT ON COLUMN public.mentorship_audit_log.actor_id IS 'User who performed the action';
COMMENT ON COLUMN public.mentorship_audit_log.actor_role IS 'Role of the actor at the time of the action';
COMMENT ON COLUMN public.mentorship_audit_log.entity_type IS 'Type of entity affected (request, relationship, profile, session, availability, feedback)';
COMMENT ON COLUMN public.mentorship_audit_log.entity_id IS 'UUID of the affected entity';
COMMENT ON COLUMN public.mentorship_audit_log.action IS 'Specific action performed';
COMMENT ON COLUMN public.mentorship_audit_log.old_status IS 'Previous status, if applicable';
COMMENT ON COLUMN public.mentorship_audit_log.new_status IS 'New status, if applicable';
COMMENT ON COLUMN public.mentorship_audit_log.reason IS 'Optional reason provided for the action';
COMMENT ON COLUMN public.mentorship_audit_log.metadata IS 'Additional context as JSONB';

-- Indexes for common audit queries
CREATE INDEX IF NOT EXISTS idx_mentorship_audit_log_entity
  ON public.mentorship_audit_log(entity_type, entity_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_mentorship_audit_log_actor
  ON public.mentorship_audit_log(actor_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_mentorship_audit_log_created_at
  ON public.mentorship_audit_log(created_at DESC);

-- Enable RLS
ALTER TABLE public.mentorship_audit_log ENABLE ROW LEVEL SECURITY;

-- Admins can view all audit entries
CREATE POLICY "admins_can_view_all_mentorship_audit"
  ON public.mentorship_audit_log FOR SELECT
  TO authenticated
  USING (is_site_admin());

-- Participants can view audit entries where they are the actor.
-- Additional entity-based visibility can be exposed via a secure view if needed.
CREATE POLICY "parties_can_view_own_mentorship_audit"
  ON public.mentorship_audit_log FOR SELECT
  TO authenticated
  USING (actor_id = auth.uid());

-- Append-only: no authenticated user can insert, update, or delete directly.
CREATE POLICY "system_only_insert_mentorship_audit"
  ON public.mentorship_audit_log FOR INSERT
  TO authenticated
  WITH CHECK (false);

CREATE POLICY "no_update_mentorship_audit"
  ON public.mentorship_audit_log FOR UPDATE
  TO authenticated
  USING (false)
  WITH CHECK (false);

CREATE POLICY "no_delete_mentorship_audit"
  ON public.mentorship_audit_log FOR DELETE
  TO authenticated
  USING (false);

-- ============================================================================
-- 2. AUDIT LOGGING HELPER FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION public.log_mentorship_audit(
  p_actor_id UUID,
  p_actor_role TEXT,
  p_entity_type TEXT,
  p_entity_id UUID,
  p_action TEXT,
  p_old_status TEXT DEFAULT NULL,
  p_new_status TEXT DEFAULT NULL,
  p_reason TEXT DEFAULT NULL,
  p_metadata JSONB DEFAULT '{}'
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_log_id UUID;
BEGIN
  INSERT INTO public.mentorship_audit_log (
    actor_id, actor_role, entity_type, entity_id,
    action, old_status, new_status, reason, metadata
  ) VALUES (
    p_actor_id, p_actor_role, p_entity_type, p_entity_id,
    p_action, p_old_status, p_new_status, p_reason, p_metadata
  ) RETURNING id INTO v_log_id;

  RETURN v_log_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.log_mentorship_audit TO authenticated;

-- ============================================================================
-- 3. UPDATE SHARED RPCs TO PERSIST REASONS
-- ============================================================================

-- 3a. mentorship_request_respond_v2: persist p_reason on rejection
CREATE OR REPLACE FUNCTION public.mentorship_request_respond_v2(
  p_request_id UUID,
  p_action public.mentorship_request_status,
  p_reason TEXT DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_current_user_id uuid := auth.uid();
  v_req             public.mentorship_requests%ROWTYPE;
  v_relationship_id uuid;
BEGIN
  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_req
  FROM public.mentorship_requests r
  WHERE r.id = p_request_id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Mentorship request not found';
  END IF;

  IF v_current_user_id NOT IN (v_req.mentor_id, v_req.mentee_id)
     AND NOT public.is_site_admin()
  THEN
    RAISE EXCEPTION 'You are not allowed to respond to this request';
  END IF;

  IF v_req.status <> 'pending'::public.mentorship_request_status THEN
    RAISE EXCEPTION 'Only pending requests can be updated';
  END IF;

  IF p_action = 'accepted'::public.mentorship_request_status THEN
    IF v_current_user_id <> v_req.mentor_id AND NOT public.is_site_admin() THEN
      RAISE EXCEPTION 'Only the mentor can accept a request';
    END IF;

    UPDATE public.mentorship_requests
    SET status       = 'accepted',
        responded_at = now()
    WHERE id = p_request_id;

    INSERT INTO public.mentorship_relationships (
      mentor_id, mentee_id, status, start_date
    )
    VALUES (
      v_req.mentor_id, v_req.mentee_id, 'active', now()
    )
    ON CONFLICT (mentor_id, mentee_id)
    WHERE mentorship_relationships.status = 'active'
      AND mentorship_relationships.end_date IS NULL
    DO UPDATE SET updated_at = now()
    RETURNING id INTO v_relationship_id;

    PERFORM public.mentorship_open_chat(v_relationship_id);
    RETURN v_relationship_id;

  ELSIF p_action = 'rejected'::public.mentorship_request_status THEN
    IF v_current_user_id <> v_req.mentor_id AND NOT public.is_site_admin() THEN
      RAISE EXCEPTION 'Only the mentor can reject a request';
    END IF;

    UPDATE public.mentorship_requests
    SET status           = 'rejected',
        responded_at     = now(),
        rejection_reason = p_reason
    WHERE id = p_request_id;

    RETURN NULL;

  ELSIF p_action = 'cancelled'::public.mentorship_request_status THEN
    IF v_current_user_id <> v_req.mentee_id AND NOT public.is_site_admin() THEN
      RAISE EXCEPTION 'Only the mentee can cancel a request';
    END IF;

    UPDATE public.mentorship_requests
    SET status       = 'cancelled_by_user',
        responded_at = now()
    WHERE id = p_request_id;

    RETURN NULL;
  ELSE
    RAISE EXCEPTION 'Unsupported mentorship request action: %', p_action;
  END IF;
END;
$$;

ALTER FUNCTION public.mentorship_request_respond_v2 OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.mentorship_request_respond_v2 TO authenticated;

-- 3b. mentorship_relationship_end: persist p_reason
CREATE OR REPLACE FUNCTION public.mentorship_relationship_end(
  p_relationship_id UUID,
  p_reason TEXT DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_rel     public.mentorship_relationships;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_rel
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Mentorship relationship not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT (v_user_id = v_rel.mentor_id
          OR v_user_id = v_rel.mentee_id
          OR public.is_user_admin(v_user_id)) THEN
    RAISE EXCEPTION 'Not authorized to end this mentorship' USING ERRCODE = '42501';
  END IF;

  IF v_rel.status::text <> 'active' THEN
    RAISE EXCEPTION 'Only active mentorships can be ended' USING ERRCODE = '40900';
  END IF;

  UPDATE public.mentorship_relationships
  SET status    = 'terminated_by_user',
      end_date  = now(),
      end_reason = p_reason
  WHERE id = v_rel.id;
END;
$$;

ALTER FUNCTION public.mentorship_relationship_end OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.mentorship_relationship_end TO authenticated;

-- ============================================================================
-- 4. TRIGGERS FOR LIFECYCLE AUDIT LOGGING
-- ============================================================================

-- 4a. Trigger on mentorship_requests for request lifecycle
CREATE OR REPLACE FUNCTION public.trg_log_mentorship_request_audit()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_actor_role TEXT;
BEGIN
  IF auth.uid() = NEW.mentee_id THEN
    v_actor_role := 'mentee';
  ELSIF auth.uid() = NEW.mentor_id THEN
    v_actor_role := 'mentor';
  ELSE
    v_actor_role := 'system';
  END IF;

  IF TG_OP = 'INSERT' THEN
    PERFORM public.log_mentorship_audit(
      auth.uid(), v_actor_role, 'mentorship_request', NEW.id,
      'created', NULL, NEW.status::text, NULL,
      jsonb_build_object('mentor_id', NEW.mentor_id, 'mentee_id', NEW.mentee_id)
    );
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    IF OLD.status IS DISTINCT FROM NEW.status THEN
      PERFORM public.log_mentorship_audit(
        auth.uid(), v_actor_role, 'mentorship_request', NEW.id,
        CASE NEW.status::text
          WHEN 'accepted' THEN 'accepted'
          WHEN 'rejected' THEN 'rejected'
          WHEN 'cancelled_by_user' THEN 'cancelled'
          WHEN 'cancelled_by_system' THEN 'cancelled'
          ELSE 'status_changed'
        END,
        OLD.status::text, NEW.status::text, NEW.rejection_reason,
        jsonb_build_object('mentor_id', NEW.mentor_id, 'mentee_id', NEW.mentee_id)
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mentorship_request_audit ON public.mentorship_requests;
CREATE TRIGGER trg_mentorship_request_audit
  AFTER INSERT OR UPDATE ON public.mentorship_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_log_mentorship_request_audit();

-- 4b. Trigger on mentorship_relationships for relationship lifecycle
CREATE OR REPLACE FUNCTION public.trg_log_mentorship_relationship_audit()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_actor_role TEXT;
BEGIN
  IF auth.uid() = NEW.mentee_id THEN
    v_actor_role := 'mentee';
  ELSIF auth.uid() = NEW.mentor_id THEN
    v_actor_role := 'mentor';
  ELSE
    v_actor_role := 'system';
  END IF;

  IF TG_OP = 'INSERT' THEN
    PERFORM public.log_mentorship_audit(
      auth.uid(), v_actor_role, 'mentorship_relationship', NEW.id,
      'created', NULL, NEW.status, NEW.end_reason,
      jsonb_build_object('mentor_id', NEW.mentor_id, 'mentee_id', NEW.mentee_id, 'request_id', NEW.request_id)
    );
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    IF OLD.status IS DISTINCT FROM NEW.status THEN
      PERFORM public.log_mentorship_audit(
        auth.uid(), v_actor_role, 'mentorship_relationship', NEW.id,
        CASE
          WHEN NEW.status IN ('terminated','terminated_by_user','terminated_by_system','ended','ended_by_mentor','ended_by_mentee') THEN 'ended'
          ELSE 'status_changed'
        END,
        OLD.status, NEW.status, NEW.end_reason,
        jsonb_build_object('mentor_id', NEW.mentor_id, 'mentee_id', NEW.mentee_id)
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mentorship_relationship_audit ON public.mentorship_relationships;
CREATE TRIGGER trg_mentorship_relationship_audit
  AFTER INSERT OR UPDATE ON public.mentorship_relationships
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_log_mentorship_relationship_audit();

-- 4c. Trigger on mentors table for profile updates
CREATE OR REPLACE FUNCTION public.trg_log_mentor_profile_audit()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    PERFORM public.log_mentorship_audit(
      NEW.user_id, 'mentor_applicant', 'mentor_profile', NEW.id,
      'created', NULL, NEW.status, NULL,
      jsonb_build_object('user_id', NEW.user_id, 'status', NEW.status)
    );
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    IF OLD.status IS DISTINCT FROM NEW.status THEN
      PERFORM public.log_mentorship_audit(
        COALESCE(auth.uid(), NEW.user_id), 'system', 'mentor_profile', NEW.id,
        CASE
          WHEN NEW.status = 'approved' THEN 'approved'
          WHEN NEW.status = 'rejected' THEN 'rejected'
          ELSE 'status_changed'
        END,
        OLD.status, NEW.status, NEW.rejection_reason,
        jsonb_build_object('user_id', NEW.user_id)
      );
    ELSE
      PERFORM public.log_mentorship_audit(
        auth.uid(), 'mentor', 'mentor_profile', NEW.id,
        'profile_updated', NULL, NEW.status, NULL,
        jsonb_build_object('user_id', NEW.user_id)
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mentor_profile_audit ON public.mentors;
CREATE TRIGGER trg_mentor_profile_audit
  AFTER INSERT OR UPDATE ON public.mentors
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_log_mentor_profile_audit();

-- ============================================================================
-- 5. APPLICANT NOTIFICATION TRIGGER (on mentors status change)
-- ============================================================================
-- Fires when a mentor application is approved or rejected.
-- Creates an in-app notification for the applicant.
-- Uses the canonical create_notification RPC (defensive: catches exceptions).

CREATE OR REPLACE FUNCTION public.trg_notify_mentor_applicant()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_applicant_name TEXT;
  v_admin_name TEXT;
BEGIN
  IF TG_OP != 'UPDATE' THEN
    RETURN NEW;
  END IF;

  -- Only act on pending -> approved or pending -> rejected transitions
  IF OLD.status = 'pending' AND NEW.status = 'approved' THEN
    BEGIN
      PERFORM public.create_notification(
        NEW.user_id,
        'mentor_approved',
        'Mentor Application Approved',
        'Your mentor application has been approved. You can now start accepting mentee requests.',
        '/mentorship?tab=settings&mode=mentor',
        jsonb_build_object('mentor_id', NEW.id)
      );
    EXCEPTION WHEN OTHERS THEN
      -- Silently swallow notification errors so the status update still succeeds
      NULL;
    END;

  ELSIF OLD.status = 'pending' AND NEW.status = 'rejected' THEN
    BEGIN
      PERFORM public.create_notification(
        NEW.user_id,
        'mentor_rejected',
        'Mentor Application Not Approved',
        'Your mentor application was not approved. Reason: ' || COALESCE(NEW.rejection_reason, 'No reason provided') || '. You can review and resubmit.',
        '/mentorship?tab=settings&mode=mentor',
        jsonb_build_object('mentor_id', NEW.id, 'rejection_reason', NEW.rejection_reason)
      );
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_mentor_applicant ON public.mentors;
CREATE TRIGGER trg_notify_mentor_applicant
  AFTER UPDATE ON public.mentors
  FOR EACH ROW
  WHEN (OLD.status = 'pending')
  EXECUTE FUNCTION public.trg_notify_mentor_applicant();

-- ============================================================================
-- 6. HARDEN sessions_history UPDATE SECURITY
-- ============================================================================
-- Current risk: the UPDATE policy allows mentor OR mentee to update the ENTIRE row.
-- Fix: remove the broad direct UPDATE policy. All updates must go through the
-- update_session_feedback RPC (SECURITY DEFINER, postgres owner bypasses RLS).

DROP POLICY IF EXISTS "users_can_update_own_sessions_history" ON public.sessions_history;

COMMENT ON TABLE public.sessions_history IS
  'Historical record of completed mentorship sessions. Direct UPDATE is revoked; use update_session_feedback RPC only.';

-- ============================================================================
-- 7. HARDEN mentorship_toggle_availability
-- ============================================================================
-- Current issues:
--   - No SECURITY DEFINER (runs as invoker)
--   - search_path includes 'auth', 'extensions' (unnecessary)
--   - No mentor approval check
--   - No audit logging
-- Fix: replace with hardened version.

CREATE OR REPLACE FUNCTION public.mentorship_toggle_availability(p_next boolean)
RETURNS public.profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_prof public.profiles;
  v_mentor_record public.mentors%ROWTYPE;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'not_authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Verify the user has an approved mentor profile
  SELECT * INTO v_mentor_record
  FROM public.mentors
  WHERE user_id = v_user AND status = 'approved';

  IF v_mentor_record.id IS NULL THEN
    RAISE EXCEPTION 'not_approved_mentor'
      USING ERRCODE = '42501',
            MESSAGE = 'You must be an approved mentor to toggle availability.';
  END IF;

  UPDATE public.profiles
  SET is_available_for_mentorship = p_next
  WHERE id = v_user
  RETURNING * INTO v_prof;

  -- Audit log
  PERFORM public.log_mentorship_audit(
    v_user, 'mentor', 'mentor_availability', v_mentor_record.id,
    'availability_changed', NULL, NULL, NULL,
    jsonb_build_object('previous_available', NOT p_next, 'new_available', p_next)
  );

  RETURN v_prof;
END;
$$;

ALTER FUNCTION public.mentorship_toggle_availability OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.mentorship_toggle_availability TO authenticated;

-- ============================================================================
-- 8. SECURE create_or_update_mentor_profile (legacy RPC)
-- ============================================================================
-- Adds explicit student role check inside the function body for defense in depth.
-- Also adds audit logging. The table-level trigger trg_prevent_student_mentors
-- is still the primary guard; this is a secondary layer.

CREATE OR REPLACE FUNCTION public.create_or_update_mentor_profile(
  p_expertise text[] DEFAULT '{}'::text[],
  p_mentoring_statement text DEFAULT NULL,
  p_max_mentees integer DEFAULT NULL,
  p_availability text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_role text;
  v_existing boolean;
  v_row public.mentors;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE='28000';
  END IF;

  -- Block students explicitly (defense in depth)
  SELECT lower(role::text) INTO v_role FROM public.profiles WHERE id = v_uid;
  IF v_role = 'student' THEN
    RAISE EXCEPTION 'students_cannot_be_mentors';
  END IF;

  SELECT TRUE INTO v_existing FROM public.mentors WHERE user_id = v_uid;

  IF v_existing THEN
    UPDATE public.mentors
       SET expertise          = COALESCE(p_expertise, expertise),
           mentoring_statement= COALESCE(p_mentoring_statement, mentoring_statement),
           max_mentees        = COALESCE(p_max_mentees, max_mentees),
           availability       = COALESCE(p_availability, availability)
     WHERE user_id = v_uid
     RETURNING * INTO v_row;
  ELSE
    INSERT INTO public.mentors (user_id, expertise, mentoring_statement, max_mentees, availability, status)
    VALUES (v_uid, p_expertise, p_mentoring_statement, p_max_mentees, p_availability, 'pending')
    RETURNING * INTO v_row;
  END IF;

  -- Audit log
  PERFORM public.log_mentorship_audit(
    v_uid, 'mentor_applicant', 'mentor_profile', v_row.id,
    CASE WHEN v_existing THEN 'profile_updated' ELSE 'created' END,
    NULL, v_row.status, NULL,
    jsonb_build_object('user_id', v_uid, 'expertise', p_expertise, 'max_mentees', p_max_mentees)
  );

  RETURN to_jsonb(v_row);
END;
$$;

ALTER FUNCTION public.create_or_update_mentor_profile OWNER TO postgres;

-- ============================================================================
-- 9. ADD AUDIT LOGGING TO update_session_feedback RPC
-- ============================================================================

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
SET search_path = public, pg_temp
AS $$
DECLARE
  v_session RECORD;
  v_current_user_id UUID := auth.uid();
  v_result JSONB;
BEGIN
  SELECT * INTO v_session
  FROM public.sessions_history
  WHERE id = p_session_history_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'session_history_not_found';
  END IF;

  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT (
    v_current_user_id = v_session.mentor_id OR
    v_current_user_id = v_session.mentee_id OR
    public.is_site_admin()
  ) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  -- Validate ratings
  IF p_mentor_rating IS NOT NULL AND (p_mentor_rating < 1 OR p_mentor_rating > 5) THEN
    RAISE EXCEPTION 'mentor_rating_must_be_between_1_and_5';
  END IF;
  IF p_mentee_rating IS NOT NULL AND (p_mentee_rating < 1 OR p_mentee_rating > 5) THEN
    RAISE EXCEPTION 'mentee_rating_must_be_between_1_and_5';
  END IF;

  IF v_current_user_id = v_session.mentor_id THEN
    UPDATE public.sessions_history
    SET
      mentor_feedback = COALESCE(p_mentor_feedback, mentor_feedback),
      mentor_rating = COALESCE(p_mentor_rating, mentor_rating),
      mentor_feedback_topics = COALESCE(p_mentor_feedback_topics, mentor_feedback_topics),
      updated_at = now()
    WHERE id = p_session_history_id;

    PERFORM public.log_mentorship_audit(
      v_current_user_id, 'mentor', 'feedback', p_session_history_id,
      'feedback_submitted', NULL, NULL, NULL,
      jsonb_build_object('role', 'mentor', 'rating', p_mentor_rating, 'request_id', v_session.mentorship_request_id)
    );

  ELSIF v_current_user_id = v_session.mentee_id THEN
    UPDATE public.sessions_history
    SET
      mentee_feedback = COALESCE(p_mentee_feedback, mentee_feedback),
      mentee_rating = COALESCE(p_mentee_rating, mentee_rating),
      mentee_feedback_topics = COALESCE(p_mentee_feedback_topics, mentee_feedback_topics),
      updated_at = now()
    WHERE id = p_session_history_id;

    PERFORM public.log_mentorship_audit(
      v_current_user_id, 'mentee', 'feedback', p_session_history_id,
      'feedback_submitted', NULL, NULL, NULL,
      jsonb_build_object('role', 'mentee', 'rating', p_mentee_rating, 'request_id', v_session.mentorship_request_id)
    );
  END IF;

  SELECT jsonb_build_object(
    'success', true,
    'session_history_id', p_session_history_id,
    'message', 'Feedback updated successfully'
  ) INTO v_result;

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.update_session_feedback TO authenticated;

-- ============================================================================
-- 10. GRANT PERMISSIONS FOR AUDIT TABLE
-- ============================================================================
GRANT SELECT ON public.mentorship_audit_log TO authenticated;

commit;
