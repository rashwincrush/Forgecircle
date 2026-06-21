-- ============================================================================
-- Help & Feedback OS -- Batch 4: Admin Notifications + Storage Hardening
-- Date: 2026-06-13
-- Scope:
--   1. Harden add_support_ticket_message attachment path validation.
--   2. Notify ticket owner on admin public reply.
--   3. Notify ticket owner on admin status change.
--   4. Preserve all existing authorization, rate limiting, and audit.
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. Harden add_support_ticket_message with path validation + notification
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.add_support_ticket_message(
  p_ticket_id uuid,
  p_body text,
  p_attachment_paths text[] DEFAULT '{}',
  p_is_internal boolean DEFAULT false
)
RETURNS public.support_ticket_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_ticket_user uuid;
  v_ticket_number text;
  v_msg public.support_ticket_messages;
  v_recent_count int;
  v_path text;
  v_expected_prefix text;
  v_ext text;
  v_allowed_exts text[] := ARRAY['png','jpg','jpeg','webp','gif','pdf'];
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF coalesce(trim(p_body), '') = '' THEN
    RAISE EXCEPTION 'body_required' USING ERRCODE = '22023';
  END IF;

  v_is_admin := public.app_is_admin();

  -- Load ticket owner and number
  SELECT user_id, ticket_number INTO v_ticket_user, v_ticket_number
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  -- Authorization
  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  -- Only admins can send internal messages
  IF p_is_internal AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can send internal messages' USING ERRCODE = '42501';
  END IF;

  -- Attachment path validation (defense-in-depth)
  v_expected_prefix := 'tickets/' || p_ticket_id::text || '/';
  FOREACH v_path IN ARRAY coalesce(p_attachment_paths, '{}'::text[])
  LOOP
    -- Must start with expected prefix
    IF NOT (v_path LIKE v_expected_prefix || '%') THEN
      RAISE EXCEPTION 'invalid_attachment_path: path must start with %', v_expected_prefix
        USING ERRCODE = '22023';
    END IF;

    -- No directory traversal
    IF v_path LIKE '%..%' THEN
      RAISE EXCEPTION 'invalid_attachment_path: directory traversal not allowed'
        USING ERRCODE = '22023';
    END IF;

    -- No backslashes
    IF v_path LIKE '%\\%' THEN
      RAISE EXCEPTION 'invalid_attachment_path: backslashes not allowed'
        USING ERRCODE = '22023';
    END IF;

    -- No double slashes
    IF v_path LIKE '%//%' THEN
      RAISE EXCEPTION 'invalid_attachment_path: double slashes not allowed'
        USING ERRCODE = '22023';
    END IF;

    -- Must have allowed extension
    v_ext := lower(split_part(v_path, '.', array_length(string_to_array(v_path, '.'), 1)));
    IF NOT (v_ext = ANY(v_allowed_exts)) THEN
      RAISE EXCEPTION 'invalid_attachment_path: extension % not allowed', v_ext
        USING ERRCODE = '22023';
    END IF;
  END LOOP;

  -- Rate limit: max 10 messages per 10 minutes per user
  SELECT count(*) INTO v_recent_count
  FROM public.support_ticket_messages
  WHERE sender_id = v_user_id AND created_at > now() - interval '10 minutes';

  IF v_recent_count >= 10 THEN
    RAISE EXCEPTION 'rate_limit: max 10 messages per 10 minutes' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal, attachment_paths
  ) VALUES (
    p_ticket_id, v_user_id,
    CASE WHEN v_is_admin THEN 'admin' ELSE 'user' END,
    p_body, p_is_internal, coalesce(p_attachment_paths, '{}')
  )
  RETURNING * INTO v_msg;

  -- Bump ticket updated_at
  UPDATE public.support_tickets
  SET updated_at = now()
  WHERE id = p_ticket_id;

  -- Notify ticket owner when admin sends a public reply (not internal, not self-reply)
  IF v_is_admin AND NOT p_is_internal AND v_ticket_user IS NOT NULL AND v_ticket_user <> v_user_id THEN
    BEGIN
      PERFORM public.notify_user(
        p_recipient_id := v_ticket_user,
        p_type         := 'support_ticket_reply',
        p_title        := 'New reply on support ticket ' || coalesce(v_ticket_number, ''),
        p_message      := 'An admin has replied to your support ticket.',
        p_link         := '/dashboard',
        p_metadata     := jsonb_build_object(
          'ticket_id', p_ticket_id,
          'ticket_number', v_ticket_number,
          'action', 'view_ticket'
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block message creation
      NULL;
    END;
  END IF;

  RETURN v_msg;
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Notify ticket owner on admin status change
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_update_support_ticket_status(
  p_ticket_id uuid,
  p_new_status text,
  p_reason text DEFAULT NULL
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_admin boolean;
  v_old_status text;
  v_ticket public.support_tickets;
  v_allowed text[] := ARRAY['open','in_progress','waiting_user','resolved','closed','spam'];
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can update ticket status' USING ERRCODE = '42501';
  END IF;

  IF p_new_status IS NULL OR NOT (p_new_status = ANY(v_allowed)) THEN
    RAISE EXCEPTION 'invalid_status' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_ticket
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  v_old_status := v_ticket.status;

  UPDATE public.support_tickets
  SET status = p_new_status,
      resolved_at = CASE
        WHEN p_new_status IN ('resolved','closed') AND v_old_status NOT IN ('resolved','closed')
        THEN now()
        ELSE resolved_at
      END
  WHERE id = p_ticket_id
  RETURNING * INTO v_ticket;

  -- Explicit audit history (trigger is defense-in-depth)
  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    p_ticket_id, v_caller, v_old_status, p_new_status, p_reason
  );

  -- Notify ticket owner on actual status change
  IF v_old_status IS DISTINCT FROM p_new_status AND v_ticket.user_id IS NOT NULL THEN
    BEGIN
      PERFORM public.notify_user(
        p_recipient_id := v_ticket.user_id,
        p_type         := 'support_ticket_status_change',
        p_title        := 'Support ticket ' || coalesce(v_ticket.ticket_number, '') || ' updated',
        p_message      := 'Your support ticket status changed to ' || p_new_status || '.',
        p_link         := '/dashboard',
        p_metadata     := jsonb_build_object(
          'ticket_id', p_ticket_id,
          'ticket_number', v_ticket.ticket_number,
          'old_status', v_old_status,
          'new_status', p_new_status,
          'action', 'view_ticket'
        )
      );
    EXCEPTION WHEN OTHERS THEN
      -- Notification failure must not block status update
      NULL;
    END;
  END IF;

  RETURN v_ticket;
END;
$$;

COMMIT;
