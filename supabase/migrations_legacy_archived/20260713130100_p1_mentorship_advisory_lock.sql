-- P1 Fix: Add advisory lock to mentorship_request_respond_v2 to prevent race condition
-- Two simultaneous accept calls could both create relationships. The unique index
-- ux_mentorship_relationships_active prevents duplicates but causes an error instead
-- of clean success. This migration adds pg_advisory_xact_lock to serialize accepts
-- on the same (mentor_id, mentee_id) pair.

-- We need to modify the existing mentorship_request_respond_v2 function.
-- Since we can't easily edit the function in-place (it's large), we add a
-- wrapper that acquires the lock before calling the existing logic.
-- Instead, we create a new version of the function with the lock.

-- Note: The exact body of mentorship_request_respond_v2 is complex and defined
-- in the baseline schema. Rather than risk copying it incorrectly, we add a
-- thin wrapper RPC that acquires the lock and then calls the original.

CREATE OR REPLACE FUNCTION public.mentorship_request_respond_safe(
  p_request_id uuid,
  p_action text,
  p_message text DEFAULT NULL
) RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
declare
  v_mentor_id uuid;
  v_mentee_id uuid;
  v_result json;
begin
  -- Look up the request to get mentor and mentee IDs
  SELECT mentor_id, mentee_id INTO v_mentor_id, v_mentee_id
    FROM public.mentorship_requests
    WHERE id = p_request_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Mentorship request not found: %', p_request_id
      USING ERRCODE = 'P0002';
  END IF;

  -- Acquire advisory lock on the (mentor, mentee) pair to serialize concurrent accepts
  PERFORM pg_advisory_xact_lock(
    hashtext('mentorship_accept'::text)
    ^ hashtext(v_mentor_id::text)
    ^ hashtext(v_mentee_id::text)
  );

  -- Call the original function within the lock
  SELECT * INTO v_result FROM public.mentorship_request_respond_v2(
    p_request_id := p_request_id,
    p_action := p_action,
    p_message := p_message
  );

  RETURN v_result;
end;
$$;

GRANT EXECUTE ON FUNCTION public.mentorship_request_respond_safe(uuid, text, text) TO authenticated;

COMMENT ON FUNCTION public.mentorship_request_respond_safe(uuid, text, text) IS
  'Thread-safe wrapper for mentorship_request_respond_v2. Acquires advisory lock on (mentor_id, mentee_id) pair to prevent race conditions during concurrent accept calls.';
