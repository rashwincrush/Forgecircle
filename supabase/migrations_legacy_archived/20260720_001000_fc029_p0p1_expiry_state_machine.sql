-- FC-029 P0+P1: Mentorship request expiry mechanism + strengthened state machine
--
-- P0: Add automatic expiry for pending mentorship requests
--   - Add expires_at column (default 7 days from creation)
--   - Backfill existing pending requests
--   - Modify mentorship_request_create to set expires_at
--   - Modify mentorship_request_respond_v2 to reject expired requests
--   - Create expire_stale_mentorship_requests() function for manual/scheduled cleanup
--
-- P1: Strengthen state machine trigger to block ALL invalid transitions
--   - Only allow: pending→accepted, pending→rejected, pending→cancelled_by_user
--   - Only allow: accepted→cancelled_by_user, accepted→cancelled_by_system
--   - Block: accepted→rejected, rejected→accepted, rejected→cancelled_by_user, etc.

BEGIN;

-- ============================================================================
-- P0: Add expires_at column
-- ============================================================================
ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS expires_at timestamp with time zone;

-- Set default for future inserts: 7 days from creation
ALTER TABLE public.mentorship_requests
  ALTER COLUMN expires_at SET DEFAULT (now() + interval '7 days');

-- Backfill existing rows that have NULL expires_at
UPDATE public.mentorship_requests
  SET expires_at = created_at + interval '7 days'
  WHERE expires_at IS NULL;

-- ============================================================================
-- P0: Modify mentorship_request_create to set expires_at explicitly
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_request_create(
  p_mentor_id uuid,
  p_message text,
  p_goals text
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_mentee_id uuid := auth.uid();
  v_mentee_role text;
  v_mentee_ok boolean;
  v_mentor_ok boolean;
  v_programs_ok boolean;
  v_recent_count integer;
  v_has_active_rel boolean;
  v_request_id uuid;
begin
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('mentorship_enabled');

  -- FC-P0-1B: tier gate
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;

  if v_mentee_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  v_mentee_role := public.get_actor_role(v_mentee_id)::text;
  if v_mentee_role not in ('alumni','student') then
    raise exception 'Only alumni and students can request mentorship' using errcode = '42501';
  end if;

  select (approval_status = 'approved' and coalesce(is_deleted, false) = false and coalesce(is_active, true) = true)
    into v_mentee_ok
    from public.profiles
    where id = v_mentee_id;

  if not v_mentee_ok then
    raise exception 'Mentee profile not eligible for mentorship';
  end if;

  v_programs_ok := public.is_mentee_below_program_limit(v_mentee_id);
  if not v_programs_ok then
    raise exception 'You have reached the maximum of 5 mentorship programs (active or pending).' using errcode = 'P0001';
  end if;

  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  if not v_mentor_ok then
    raise exception 'Mentor not available for selection';
  end if;

  select exists (
    select 1
    from public.mentorship_relationships
    where mentor_id = p_mentor_id
      and mentee_id = v_mentee_id
      and status = 'active'
      and end_date is null
  ) into v_has_active_rel;

  if v_has_active_rel then
    raise exception 'You already have an active mentorship with this mentor.';
  end if;

  select count(*) into v_recent_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and mentor_id = p_mentor_id
    and created_at >= now() - interval '48 hours';

  if v_recent_count >= 3 then
    raise exception 'You have already sent 3 requests to this mentor in the last 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  insert into public.mentorship_requests (
    mentee_id, mentor_id, status, message, goals, expires_at
  ) values (
    v_mentee_id, p_mentor_id, 'pending', p_message, p_goals, now() + interval '7 days'
  ) returning id into v_request_id;

  return v_request_id;
end;
$function$;

-- ============================================================================
-- P0: Modify mentorship_request_respond_v2 to reject expired requests
-- ============================================================================
CREATE OR REPLACE FUNCTION public.mentorship_request_respond_v2(
  p_request_id uuid,
  p_action mentorship_request_status,
  p_reason text DEFAULT NULL::text
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_current_user_id uuid := auth.uid();
  v_req             public.mentorship_requests%ROWTYPE;
  v_relationship_id uuid;
  v_mentor_id       uuid;
  v_mentee_id       uuid;
BEGIN
  PERFORM public.require_feature_flag('mentorship_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;

  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT *
  INTO v_req
  FROM public.mentorship_requests r
  WHERE r.id = p_request_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found: %', p_request_id USING ERRCODE = 'P0002';
  END IF;

  v_mentor_id := v_req.mentor_id;
  v_mentee_id := v_req.mentee_id;

  -- P0: Reject operations on expired pending requests
  IF v_req.status = 'pending' AND v_req.expires_at IS NOT NULL AND now() > v_req.expires_at THEN
    -- Auto-mark as cancelled_by_system before raising
    UPDATE public.mentorship_requests
      SET status = 'cancelled_by_system',
          updated_at = now(),
          responded_at = now()
      WHERE id = p_request_id;

    RAISE EXCEPTION 'This mentorship request has expired and can no longer be responded to' USING ERRCODE = 'P0001';
  END IF;

  IF p_action = 'accepted' THEN
    IF v_current_user_id != v_mentor_id THEN
      RAISE EXCEPTION 'Only the mentor can accept requests' USING ERRCODE = '42501';
    END IF;
  ELSIF p_action = 'cancelled_by_user' THEN
    IF v_current_user_id != v_mentee_id THEN
      RAISE EXCEPTION 'Only the mentee can cancel requests' USING ERRCODE = '42501';
    END IF;
  END IF;

  UPDATE public.mentorship_requests
  SET status = p_action,
      responded_at = now(),
      updated_at = now(),
      rejection_reason = CASE
        WHEN p_action = 'rejected' THEN p_reason
        ELSE rejection_reason
      END
  WHERE id = p_request_id;

  PERFORM public.log_mentorship_audit(
    v_current_user_id,
    CASE WHEN v_current_user_id = v_mentor_id THEN 'mentor'
         WHEN v_current_user_id = v_mentee_id THEN 'mentee'
         ELSE 'admin' END,
    'mentorship_request',
    p_request_id,
    p_action::text,
    v_req.status::text,
    p_action::text,
    p_reason,
    jsonb_build_object('mentor_id', v_mentor_id, 'mentee_id', v_mentee_id)
  );

  IF p_action = 'accepted' THEN
    SELECT id INTO v_relationship_id
    FROM public.mentorship_relationships
    WHERE mentor_id = v_mentor_id
      AND mentee_id = v_mentee_id
      AND status = 'active'
    LIMIT 1;

    IF v_relationship_id IS NULL THEN
      INSERT INTO public.mentorship_relationships (
        mentor_id, mentee_id, status, start_date, mentorship_request_id
      ) VALUES (
        v_mentor_id, v_mentee_id, 'active', now(), p_request_id
      ) RETURNING id INTO v_relationship_id;
    END IF;

    UPDATE public.connections
    SET status = 'accepted',
        updated_at = now()
    WHERE _conn_min(requester_id, recipient_id) = _conn_min(v_mentee_id, v_mentor_id)
      AND _conn_max(requester_id, recipient_id) = _conn_max(v_mentee_id, v_mentor_id);

    IF NOT FOUND THEN
      INSERT INTO public.connections (requester_id, recipient_id, status, updated_at)
      VALUES (v_mentee_id, v_mentor_id, 'accepted', now())
      ON CONFLICT (requester_id, recipient_id)
      DO UPDATE SET status = 'accepted', updated_at = now()
      WHERE public.connections.status != 'accepted';
    END IF;
  END IF;

  RETURN v_relationship_id;
END;
$function$;

-- ============================================================================
-- P0: Create expire_stale_mentorship_requests() function
-- Can be called manually or via pg_cron (if available) to auto-expire stale requests
-- ============================================================================
CREATE OR REPLACE FUNCTION public.expire_stale_mentorship_requests()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_expired_count integer;
BEGIN
  UPDATE public.mentorship_requests
    SET status = 'cancelled_by_system',
        updated_at = now(),
        responded_at = now()
    WHERE status = 'pending'
      AND expires_at IS NOT NULL
      AND now() > expires_at;

  GET DIAGNOSTICS v_expired_count = ROW_COUNT;

  -- Log the bulk expiry
  IF v_expired_count > 0 THEN
    INSERT INTO public.audit_log (actor_id, action, entity_type, details)
    VALUES (
      NULL,
      'bulk_expire_stale_requests',
      'mentorship_request',
      jsonb_build_object('expired_count', v_expired_count, 'expired_at', now())
    );
  END IF;

  RETURN v_expired_count;
END;
$function$;

-- Revoke anon access to the new function
REVOKE EXECUTE ON FUNCTION public.expire_stale_mentorship_requests() FROM anon, PUBLIC;

-- ============================================================================
-- P1: Strengthen state machine trigger to block ALL invalid transitions
-- ============================================================================
CREATE OR REPLACE FUNCTION public.on_mentorship_request_status()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_valid_transition boolean;
BEGIN
  -- Ensure status is one of the allowed enum values
  IF NEW.status NOT IN (
    'pending',
    'accepted',
    'rejected',
    'cancelled_by_user',
    'cancelled_by_system'
  ) THEN
    RAISE EXCEPTION 'Invalid mentorship request status: %', NEW.status
      USING ERRCODE = '23514';
  END IF;

  -- On INSERT (OLD.status IS NULL), allow any valid status
  IF OLD.status IS NULL THEN
    RETURN NEW;
  END IF;

  -- Define the valid transition matrix
  -- Allowed transitions:
  --   pending → accepted
  --   pending → rejected
  --   pending → cancelled_by_user
  --   pending → cancelled_by_system
  --   accepted → cancelled_by_user
  --   accepted → cancelled_by_system
  --   rejected → (no further transitions)
  --   cancelled_by_user → (no further transitions)
  --   cancelled_by_system → (no further transitions)
  v_valid_transition := (
    (OLD.status = 'pending' AND NEW.status IN ('accepted', 'rejected', 'cancelled_by_user', 'cancelled_by_system'))
    OR
    (OLD.status = 'accepted' AND NEW.status IN ('cancelled_by_user', 'cancelled_by_system'))
  );

  IF NOT v_valid_transition THEN
    RAISE EXCEPTION 'Invalid mentorship request status transition: % → %', OLD.status, NEW.status
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$function$;

COMMIT;
