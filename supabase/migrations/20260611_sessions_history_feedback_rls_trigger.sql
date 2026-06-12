-- ============================================================================
-- MENTORSHIP BATCH 5B: Column-Level RLS Hardening for sessions_history
-- Scope: Student/Mentee, Alumni/Mentee, Approved Mentor
-- Do NOT touch Super Admin UI.
-- ============================================================================
--
-- Adds a BEFORE UPDATE trigger on sessions_history that prevents:
--   - Mentors from overwriting mentee feedback/rating/topics
--   - Mentees from overwriting mentor feedback/rating/topics
--
-- This closes the gap where the RLS UPDATE policy allows both parties to
-- update the row, but the update_session_feedback RPC already restricts
-- columns by role. The trigger is a defense-in-depth layer in case someone
-- bypasses the RPC.

begin;

CREATE OR REPLACE FUNCTION public.trg_protect_feedback_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_is_admin boolean;
BEGIN
  IF TG_OP <> 'UPDATE' THEN
    RETURN NEW;
  END IF;

  v_is_mentor := (v_user_id = OLD.mentor_id);
  v_is_mentee := (v_user_id = OLD.mentee_id);
  v_is_admin  := public.is_site_admin();

  -- Admins can update anything
  IF v_is_admin THEN
    RETURN NEW;
  END IF;

  -- Mentee trying to change mentor feedback columns
  IF v_is_mentee THEN
    IF NEW.mentor_feedback IS DISTINCT FROM OLD.mentor_feedback THEN
      RAISE EXCEPTION 'not_authorized: mentee cannot update mentor feedback'
        USING ERRCODE = '42501';
    END IF;
    IF NEW.mentor_rating IS DISTINCT FROM OLD.mentor_rating THEN
      RAISE EXCEPTION 'not_authorized: mentee cannot update mentor rating'
        USING ERRCODE = '42501';
    END IF;
    IF NEW.mentor_feedback_topics IS DISTINCT FROM OLD.mentor_feedback_topics THEN
      RAISE EXCEPTION 'not_authorized: mentee cannot update mentor feedback topics'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  -- Mentor trying to change mentee feedback columns
  IF v_is_mentor THEN
    IF NEW.mentee_feedback IS DISTINCT FROM OLD.mentee_feedback THEN
      RAISE EXCEPTION 'not_authorized: mentor cannot update mentee feedback'
        USING ERRCODE = '42501';
    END IF;
    IF NEW.mentee_rating IS DISTINCT FROM OLD.mentee_rating THEN
      RAISE EXCEPTION 'not_authorized: mentor cannot update mentee rating'
        USING ERRCODE = '42501';
    END IF;
    IF NEW.mentee_feedback_topics IS DISTINCT FROM OLD.mentee_feedback_topics THEN
      RAISE EXCEPTION 'not_authorized: mentor cannot update mentee feedback topics'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_feedback_columns ON public.sessions_history;

CREATE TRIGGER trg_protect_feedback_columns
  BEFORE UPDATE ON public.sessions_history
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_protect_feedback_columns();

COMMENT ON FUNCTION public.trg_protect_feedback_columns IS
  'Prevents cross-party feedback overwriting. Mentors cannot modify mentee_feedback/rating/topics. Mentees cannot modify mentor_feedback/rating/topics. Admins exempt.';

commit;
