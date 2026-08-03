-- ============================================================================
-- Migration: wire_dispatch_triggers_part2
-- Created: 2026-08-03
-- Purpose: Create triggers on public.mentorship_requests,
--          public.mentorship_relationships, and public.group_memberships
--          that call dispatch_notification().
-- ============================================================================

-- ============================================================================
-- 1. MENTORSHIP_REQUESTS — mentorship_request (INSERT) + mentorship_accepted/rejected (UPDATE)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_mentorship_requests()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_mentee_name TEXT;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT COALESCE(first_name || ' ' || last_name, email) INTO v_mentee_name
    FROM public.profiles WHERE id = new.mentee_id;

    PERFORM public.dispatch_notification(
      p_recipient_id := new.mentor_id,
      p_type := 'mentorship_request',
      p_title := 'New mentorship request',
      p_message := COALESCE(v_mentee_name, 'Someone') || ' has requested you as a mentor',
      p_link := '/mentorship',
      p_metadata := jsonb_build_object(
        'request_id', new.id::text,
        'mentee_id', new.mentee_id::text,
        'mentee_name', v_mentee_name,
        'mentor_id', new.mentor_id::text
      ),
      p_idempotency_key := 'mentor_req_' || new.id::text,
      p_sender_id := new.mentee_id
    );
    RETURN new;
  END IF;

  IF TG_OP = 'UPDATE' AND new.status IS DISTINCT FROM old.status THEN
    IF new.status = 'accepted' THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := new.mentee_id,
        p_type := 'mentorship_accepted',
        p_title := 'Mentorship request accepted',
        p_message := 'Your mentorship request has been accepted',
        p_link := '/mentorship',
        p_metadata := jsonb_build_object('request_id', new.id::text, 'mentor_id', new.mentor_id::text),
        p_idempotency_key := 'mentor_acc_' || new.id::text,
        p_sender_id := new.mentor_id
      );
    ELSIF new.status = 'rejected' THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := new.mentee_id,
        p_type := 'mentorship_rejected',
        p_title := 'Mentorship request declined',
        p_message := 'Your mentorship request has been declined',
        p_link := '/mentorship',
        p_metadata := jsonb_build_object('request_id', new.id::text, 'mentor_id', new.mentor_id::text),
        p_idempotency_key := 'mentor_rej_' || new.id::text,
        p_sender_id := new.mentor_id
      );
    END IF;
  END IF;

  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_mentorship_requests ON public.mentorship_requests;
CREATE TRIGGER trg_dispatch_mentorship_requests
  AFTER INSERT OR UPDATE OF status ON public.mentorship_requests
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_mentorship_requests();

-- ============================================================================
-- 2. MENTORSHIP_RELATIONSHIPS — relationship started (INSERT) + completed/terminated (UPDATE)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_mentorship_relationships()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    -- Notify mentor
    PERFORM public.dispatch_notification(
      p_recipient_id := new.mentor_id,
      p_type := 'mentorship_relationship_started',
      p_title := 'Mentorship relationship started',
      p_message := 'Your mentorship relationship has started',
      p_link := '/mentorship',
      p_metadata := jsonb_build_object('relationship_id', new.id::text, 'mentee_id', new.mentee_id::text),
      p_idempotency_key := 'mentor_rel_start_mentor_' || new.id::text
    );
    -- Notify mentee
    PERFORM public.dispatch_notification(
      p_recipient_id := new.mentee_id,
      p_type := 'mentorship_relationship_started',
      p_title := 'Mentorship relationship started',
      p_message := 'Your mentorship relationship has started',
      p_link := '/mentorship',
      p_metadata := jsonb_build_object('relationship_id', new.id::text, 'mentor_id', new.mentor_id::text),
      p_idempotency_key := 'mentor_rel_start_mentee_' || new.id::text
    );
    RETURN new;
  END IF;

  IF TG_OP = 'UPDATE' AND new.status IS DISTINCT FROM old.status THEN
    IF new.status = 'completed' THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := new.mentor_id,
        p_type := 'mentorship_relationship_completed',
        p_title := 'Mentorship completed',
        p_message := 'Your mentorship relationship has been completed',
        p_link := '/mentorship',
        p_metadata := jsonb_build_object('relationship_id', new.id::text, 'mentee_id', new.mentee_id::text),
        p_idempotency_key := 'mentor_rel_complete_mentor_' || new.id::text
      );
      PERFORM public.dispatch_notification(
        p_recipient_id := new.mentee_id,
        p_type := 'mentorship_relationship_completed',
        p_title := 'Mentorship completed',
        p_message := 'Your mentorship relationship has been completed',
        p_link := '/mentorship',
        p_metadata := jsonb_build_object('relationship_id', new.id::text, 'mentor_id', new.mentor_id::text),
        p_idempotency_key := 'mentor_rel_complete_mentee_' || new.id::text
      );
    ELSIF new.status = 'terminated' OR new.status = 'cancelled' THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := new.mentor_id,
        p_type := 'mentorship_relationship_terminated',
        p_title := 'Mentorship terminated',
        p_message := 'Your mentorship relationship has been terminated',
        p_link := '/mentorship',
        p_metadata := jsonb_build_object('relationship_id', new.id::text, 'mentee_id', new.mentee_id::text),
        p_idempotency_key := 'mentor_rel_term_mentor_' || new.id::text
      );
      PERFORM public.dispatch_notification(
        p_recipient_id := new.mentee_id,
        p_type := 'mentorship_relationship_terminated',
        p_title := 'Mentorship terminated',
        p_message := 'Your mentorship relationship has been terminated',
        p_link := '/mentorship',
        p_metadata := jsonb_build_object('relationship_id', new.id::text, 'mentor_id', new.mentor_id::text),
        p_idempotency_key := 'mentor_rel_term_mentee_' || new.id::text
      );
    END IF;
  END IF;

  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_mentorship_relationships ON public.mentorship_relationships;
CREATE TRIGGER trg_dispatch_mentorship_relationships
  AFTER INSERT OR UPDATE OF status ON public.mentorship_relationships
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_mentorship_relationships();

-- ============================================================================
-- 3. GROUP_MEMBERSHIPS — group_join_request (INSERT) + approved/rejected (UPDATE)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_group_memberships()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_group_name TEXT;
  v_group_creator UUID;
  v_user_name TEXT;
BEGIN
  SELECT name, created_by INTO v_group_name, v_group_creator
  FROM public.groups WHERE id = new.group_id;

  IF TG_OP = 'INSERT' THEN
    SELECT COALESCE(first_name || ' ' || last_name, email) INTO v_user_name
    FROM public.profiles WHERE id = new.user_id;

    -- Notify group creator/admin
    IF v_group_creator IS NOT NULL THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := v_group_creator,
        p_type := 'group_join_request',
        p_title := 'New join request for ' || COALESCE(v_group_name, 'your group'),
        p_message := COALESCE(v_user_name, 'Someone') || ' wants to join ' || COALESCE(v_group_name, 'your group'),
        p_link := '/groups/' || new.group_id::text,
        p_metadata := jsonb_build_object('group_id', new.group_id::text, 'group_name', v_group_name, 'user_id', new.user_id::text, 'user_name', v_user_name),
        p_idempotency_key := 'group_join_' || new.id::text,
        p_sender_id := new.user_id
      );
    END IF;
    RETURN new;
  END IF;

  IF TG_OP = 'UPDATE' AND new.status IS DISTINCT FROM old.status THEN
    IF new.status = 'approved' OR new.status = 'accepted' THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := new.user_id,
        p_type := 'group_membership_approved',
        p_title := 'Join request approved',
        p_message := 'You have been approved to join ' || COALESCE(v_group_name, 'the group'),
        p_link := '/groups/' || new.group_id::text,
        p_metadata := jsonb_build_object('group_id', new.group_id::text, 'group_name', v_group_name),
        p_idempotency_key := 'group_approved_' || new.id::text
      );
    ELSIF new.status = 'rejected' THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := new.user_id,
        p_type := 'group_membership_rejected',
        p_title := 'Join request declined',
        p_message := 'Your request to join ' || COALESCE(v_group_name, 'the group') || ' has been declined',
        p_link := '/groups/' || new.group_id::text,
        p_metadata := jsonb_build_object('group_id', new.group_id::text, 'group_name', v_group_name),
        p_idempotency_key := 'group_rejected_' || new.id::text
      );
    END IF;
  END IF;

  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_group_memberships ON public.group_memberships;
CREATE TRIGGER trg_dispatch_group_memberships
  AFTER INSERT OR UPDATE OF status ON public.group_memberships
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_group_memberships();
