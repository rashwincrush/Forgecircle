-- P0 SECURITY: Server-side rate limiting for job_apply and send_dm_message RPCs. Ashwin must push via Supabase MCP apply_migration tool, then archive this file to migrations_legacy_archived/.
--
-- Fixes: P0-1 (job_apply has no server-side rate limit) and P1-7 (send_dm_message has no server-side rate limit).
--
-- The frontend enforces client-side rate limits (5/min for job_apply, 10/min for send_dm)
-- but these can be bypassed by calling the Supabase RPCs directly. This migration adds
-- server-side enforcement using the existing check_rate_limit() token-bucket function.
--
-- Pattern follows existing usage in apply_job_ratelimited (line 4793) and
-- create_job_alert_ratelimited (line 9360) of the baseline schema.
--
-- IMPORTANT: This file only adds the rate-limit check. All other logic is copied EXACTLY
-- from the baseline schema (20241207_000000_baseline_schema.sql) and is unchanged.

-- ============================================================================
-- 1) job_apply — add 5-per-minute server-side rate limit at the TOP of the function
--    Original: baseline_schema.sql line 22834
-- ============================================================================

CREATE OR REPLACE FUNCTION "public"."job_apply"("p_job_id" "uuid", "p_resume_path" "text", "p_cover_letter" "text" DEFAULT NULL::"text") RETURNS "public"."job_applications"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_uid             uuid := auth.uid();
  v_role            text;
  v_row             public.job_applications;
  v_already_applied boolean;
  v_job             record;
  v_rate            jsonb;
BEGIN
  -- 0) Server-side rate limit: 5 job applications per minute (P0-1)
  v_rate := public.check_rate_limit(auth.uid(), 'job_apply', 5, 60);
  IF NOT (v_rate->>'allowed')::boolean THEN
    RAISE EXCEPTION 'Rate limit exceeded. Max 5 job applications per minute.'
      USING ERRCODE = 'P0001';
  END IF;

  -- 1) Must be logged in
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  -- 2) Only alumni/students can apply
  v_role := public.get_user_role(v_uid);
  IF v_role NOT IN ('alumni','student') THEN
    RAISE EXCEPTION 'Only alumni and students can apply to jobs'
      USING ERRCODE = '42501';
  END IF;

  -- 3) Must be fully approved (matches fc_is_fully_approved RLS)
  IF NOT public.fc_is_fully_approved(v_uid) THEN
    RAISE EXCEPTION 'Your account is not fully approved to apply for jobs'
      USING ERRCODE = '42501';
  END IF;

  -- 4) Fetch job and validate it exists, is open, and is NOT a quick-link job
  SELECT 
    j.id,
    j.source_type,
    j.application_url,
    j.external_url,
    j.apply_url,
    j.is_rejected,
    j.is_approved,
    j.is_active,
    j.deadline,
    j.expires_at,
    j.status
  INTO v_job
  FROM public.jobs j
  WHERE j.id = p_job_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found'
      USING ERRCODE = 'P0001';
  END IF;

  -- 4a) Check job is open for applications (aligned with computeJobApplyState)
  IF COALESCE(v_job.is_rejected, false) = true THEN
    RAISE EXCEPTION 'Job has been rejected'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.is_approved, false) = false THEN
    RAISE EXCEPTION 'Job is not approved'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.is_active IS NOT NULL AND v_job.is_active = false THEN
    RAISE EXCEPTION 'Job is not active'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.status IS NOT NULL AND lower(v_job.status) <> 'active' THEN
    RAISE EXCEPTION 'Job is not open for applications'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.deadline IS NOT NULL AND v_job.deadline < now() THEN
    RAISE EXCEPTION 'Job application deadline has passed'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.expires_at IS NOT NULL AND v_job.expires_at < now() THEN
    RAISE EXCEPTION 'Job has expired'
      USING ERRCODE = 'P0001';
  END IF;

  -- 4b) CRITICAL: Reject quick-link/external jobs
  IF v_job.source_type = 'quick_link' THEN
    RAISE EXCEPTION 'This job only accepts applications via the employer''s external site'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.application_url, '') <> '' 
     OR COALESCE(v_job.external_url, '') <> '' 
     OR COALESCE(v_job.apply_url, '') <> '' THEN
    RAISE EXCEPTION 'This job only accepts applications via the employer''s external site'
      USING ERRCODE = 'P0001';
  END IF;

  -- 5) Enforce one application per job per user
  SELECT EXISTS (
    SELECT 1
    FROM public.job_applications ja
    WHERE ja.job_id = p_job_id
      AND ja.applicant_id = v_uid
  ) INTO v_already_applied;

  IF v_already_applied THEN
    RAISE EXCEPTION 'You have already applied to this job'
      USING ERRCODE = '23505';
  END IF;

  -- 6) Create application row
  INSERT INTO public.job_applications (
    job_id,
    applicant_id,
    resume_url,
    cover_letter
  )
  VALUES (
    p_job_id,
    v_uid,
    p_resume_path,
    NULLIF(p_cover_letter, '')
  )
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;


ALTER FUNCTION "public"."job_apply"("p_job_id" "uuid", "p_resume_path" "text", "p_cover_letter" "text") OWNER TO "postgres";

-- ============================================================================
-- 2) send_dm_message (4-arg) — add 10-per-minute server-side rate limit
--    after the auth check, before the thread lookup
--    Original: baseline_schema.sql line 33430
-- ============================================================================

CREATE OR REPLACE FUNCTION "public"."send_dm_message"("p_thread_id" "uuid", "p_body" "text", "p_client_id" "text" DEFAULT NULL::"text", "p_meta" "jsonb" DEFAULT '{}'::"jsonb") RETURNS "public"."dm_messages"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v         public.dm_messages;
  v_user_a  uuid;
  v_user_b  uuid;
  v_other   uuid;
  v_role    text;
  v_rate    jsonb;
BEGIN
  -- Require authentication
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Server-side rate limit: 10 messages per minute (P1-7)
  v_rate := public.check_rate_limit(auth.uid(), 'send_dm', 10, 60);
  IF NOT (v_rate->>'allowed')::boolean THEN
    RAISE EXCEPTION 'Rate limit exceeded. Max 10 messages per minute.'
      USING ERRCODE = 'P0001';
  END IF;

  -- Load role (may still be useful for future policy tweaks)
  SELECT role INTO v_role
  FROM public.profiles
  WHERE id = auth.uid();

  -- Block non-fully-approved users for messaging
  IF NOT public.fc_is_fully_approved(auth.uid()) THEN
    RAISE EXCEPTION 'User not approved for messaging';
  END IF;

  -- Validate thread exists and participants
  SELECT t.user_a, t.user_b
  INTO v_user_a, v_user_b
  FROM public.dm_threads t
  WHERE t.id = p_thread_id;

  IF v_user_a IS NULL THEN
    RAISE EXCEPTION 'Thread not found';
  END IF;

  -- The sender must be a participant
  IF auth.uid() NOT IN (v_user_a, v_user_b) THEN
    RAISE EXCEPTION 'Not a participant';
  END IF;

  -- Determine the other participant
  v_other := CASE
    WHEN auth.uid() = v_user_a THEN v_user_b
    ELSE v_user_a
  END;

  -- HARD backend rule:
  -- No active connection → No messaging (covers all roles, including employers)
  IF NOT public.are_connected(auth.uid(), v_other) THEN
    RAISE EXCEPTION 'Not connected';
  END IF;

  -- Insert or update idempotent message
  INSERT INTO public.dm_messages (thread_id, sender_id, body, client_id, metadata)
  VALUES (p_thread_id, auth.uid(), p_body, p_client_id, p_meta)
  ON CONFLICT (thread_id, sender_id, client_id)
  DO UPDATE SET body = EXCLUDED.body, metadata = EXCLUDED.metadata
  RETURNING * INTO v;

  RETURN v;
END;
$$;


ALTER FUNCTION "public"."send_dm_message"("p_thread_id" "uuid", "p_body" "text", "p_client_id" "text", "p_meta" "jsonb") OWNER TO "postgres";

-- ============================================================================
-- ROLLBACK (commented out — see rollback file for executable version)
-- ============================================================================
-- To revert these changes, run the companion rollback file:
--   supabase/migrations/20260716_010000_p0_server_side_rate_limits_rollback.sql
-- That file recreates both functions with their original bodies (no rate limit check).
-- ============================================================================
