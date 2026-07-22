-- Chunk 12: Tenant-scope mentorship + connections RPCs, triggers, and RLS.
-- Scope: mentorship_requests, mentorship_relationships, connections, and
-- directly related audit/notification/thread/conversation side effects.
--
-- 4-step validation summary:
--   DISCOVER: mentorship_requests and connections have no tenant_id column;
--     mentorship_relationships/mentorship_audit_log default to tenant 0001;
--     SECURITY DEFINER RPCs do not scope reads/inserts by tenant;
--     is_mentor_selectable / is_mentee_below_program_limit count across tenants.
--   PROPOSE: Add tenant_id to mentorship_requests/connections/mentorship_rate_limits;
--     backfill from profile tenants; set tenant_id in all mutators and side-effect
--     triggers; tighten RLS to require tenant_id = current_tenant_id().
--   REVIEW: SecurityAudit + DatabaseRLS + MultiTenantNoiseComplainer + SecurityComplaintBox
--     flagged cross-tenant request creation, cross-tenant admin end, and missing
--     tenant_id on notifications/activity/thread/conversation rows.
--   PLAN: This migration makes schema changes, backfills, replaces at-risk functions,
--     updates key side-effect triggers, and alters RLS policies in one transaction.

BEGIN;

-- 1. Schema changes -----------------------------------------------------------

ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS tenant_id uuid;

ALTER TABLE public.connections
  ADD COLUMN IF NOT EXISTS tenant_id uuid;

ALTER TABLE public.mentorship_rate_limits
  ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- 2. Backfill tenant_id -------------------------------------------------------

-- mentorship_relationships already has the column but defaulted to tenant 0001.
UPDATE public.mentorship_relationships mr
SET tenant_id = p.tenant_id
FROM public.profiles p
WHERE mr.mentee_id = p.id;

-- mentorship_requests derives from the requesting mentee's profile tenant.
UPDATE public.mentorship_requests mr
SET tenant_id = p.tenant_id
FROM public.profiles p
WHERE mr.mentee_id = p.id;

-- connections derives from the requester's profile tenant, falling back to recipient.
UPDATE public.connections c
SET tenant_id = COALESCE(
  (SELECT p.tenant_id FROM public.profiles p WHERE p.id = c.requester_id),
  (SELECT p.tenant_id FROM public.profiles p WHERE p.id = c.recipient_id)
);

-- rate-limits derive from the user's profile tenant (table currently empty).
UPDATE public.mentorship_rate_limits mrl
SET tenant_id = p.tenant_id
FROM public.profiles p
WHERE mrl.user_id = p.id;

-- mentorship_audit_log defaulted to 0001 on prior writes.
UPDATE public.mentorship_audit_log mal
SET tenant_id = p.tenant_id
FROM public.profiles p
WHERE mal.actor_id = p.id;

-- 3. Enforce NOT NULL after backfill ------------------------------------------

ALTER TABLE public.mentorship_requests
  ALTER COLUMN tenant_id SET NOT NULL;

ALTER TABLE public.connections
  ALTER COLUMN tenant_id SET NOT NULL;

ALTER TABLE public.mentorship_rate_limits
  ALTER COLUMN tenant_id SET NOT NULL;

-- 4. Indexes ------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_mentorship_requests_tenant_id
  ON public.mentorship_requests(tenant_id);

CREATE INDEX IF NOT EXISTS idx_connections_tenant_id
  ON public.connections(tenant_id);

CREATE INDEX IF NOT EXISTS idx_mentorship_rate_limits_tenant_id
  ON public.mentorship_rate_limits(tenant_id, user_id);

-- Make rate-limits tenant-scoped so the per-tenant limit can be enforced.
ALTER TABLE public.mentorship_rate_limits
  DROP CONSTRAINT IF EXISTS mentorship_rate_limits_pkey,
  ADD PRIMARY KEY (user_id, tenant_id);

-- 5. Replace at-risk SECURITY DEFINER functions -------------------------------

CREATE OR REPLACE FUNCTION public.is_mentor_selectable(p_mentor_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_profile_approved    boolean;
  v_profile_deleted     boolean;
  v_profile_active      boolean;
  v_profile_available   boolean;
  v_profile_max_mentees integer;
  v_profile_tenant      uuid;
  v_has_mentor_row      boolean := false;
  v_mentor_status       text;
  v_mentor_max_mentees  integer;
  v_max_mentees         integer;
  v_current_mentees     integer;
BEGIN
  SELECT
    (approval_status = 'approved'),
    COALESCE(is_deleted, false),
    COALESCE(is_active, true),
    COALESCE(is_available_for_mentorship, false),
    max_mentees,
    tenant_id
  INTO
    v_profile_approved,
    v_profile_deleted,
    v_profile_active,
    v_profile_available,
    v_profile_max_mentees,
    v_profile_tenant
  FROM public.profiles
  WHERE id = p_mentor_id;

  IF NOT FOUND THEN
    RETURN false;
  END IF;

  -- Tenant boundary: the mentor must live in the caller's active tenant
  IF v_profile_tenant IS DISTINCT FROM public.current_tenant_id() THEN
    RETURN false;
  END IF;

  IF NOT v_profile_approved OR v_profile_deleted OR NOT v_profile_active THEN
    RETURN false;
  END IF;

  SELECT TRUE, status, max_mentees
  INTO v_has_mentor_row, v_mentor_status, v_mentor_max_mentees
  FROM public.mentors
  WHERE user_id = p_mentor_id;

  IF NOT v_has_mentor_row THEN
    RETURN false;
  END IF;

  IF v_mentor_status <> 'approved' THEN
    RETURN false;
  END IF;

  IF NOT v_profile_available THEN
    RETURN false;
  END IF;

  v_max_mentees := COALESCE(v_mentor_max_mentees, v_profile_max_mentees, 5);

  SELECT COUNT(*)
  INTO v_current_mentees
  FROM public.mentorship_relationships
  WHERE mentor_id = p_mentor_id
    AND status = 'active'
    AND tenant_id = public.current_tenant_id();

  IF v_current_mentees >= v_max_mentees THEN
    RETURN false;
  END IF;

  RETURN true;
END;
$function$;

CREATE OR REPLACE FUNCTION public.is_mentee_below_program_limit(p_mentee_id uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH active_relationships AS (
    SELECT DISTINCT mentor_id
    FROM public.mentorship_relationships
    WHERE mentee_id = p_mentee_id
      AND status = 'active'
      AND tenant_id = public.current_tenant_id()
  ),
  pending_or_accepted_requests AS (
    SELECT DISTINCT mentor_id
    FROM public.mentorship_requests
    WHERE mentee_id = p_mentee_id
      AND status IN ('pending', 'accepted')
      AND tenant_id = public.current_tenant_id()
  ),
  all_programs AS (
    SELECT mentor_id FROM active_relationships
    UNION
    SELECT mentor_id FROM pending_or_accepted_requests
  )
  SELECT COUNT(*) < 5
  FROM all_programs;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_create(p_mentor_id uuid, p_message text, p_goals text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
declare
  v_mentee_id uuid := auth.uid();
  v_mentee_role text;
  v_mentee_ok boolean;
  v_mentor_ok boolean;
  v_programs_ok boolean;
  v_recent_count integer;
  v_global_count integer;
  v_has_active_rel boolean;
  v_request_id uuid;
  v_mentee_tenant uuid;
  v_mentor_tenant uuid;
begin
  PERFORM public.require_feature_flag('mentorship_enabled');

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

  select (approval_status = 'approved' and coalesce(is_deleted, false) = false and coalesce(is_active, true) = true),
         tenant_id
    into v_mentee_ok, v_mentee_tenant
  from public.profiles
  where id = v_mentee_id;

  if not v_mentee_ok then
    raise exception 'Mentee profile not eligible for mentorship';
  end if;

  if v_mentee_tenant is distinct from public.current_tenant_id() then
    raise exception 'Mentee profile is not in the active tenant' using errcode = '42501';
  end if;

  -- Validate mentor is selectable (includes tenant boundary)
  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  if not v_mentor_ok then
    raise exception 'Mentor not available for selection';
  end if;

  select tenant_id into v_mentor_tenant
  from public.profiles
  where id = p_mentor_id;

  if v_mentor_tenant is distinct from public.current_tenant_id() then
    raise exception 'Mentor is not in the active tenant' using errcode = '42501';
  end if;

  v_programs_ok := public.is_mentee_below_program_limit(v_mentee_id);
  if not v_programs_ok then
    raise exception 'You have reached the maximum of 5 mentorship programs (active or pending).' using errcode = 'P0001';
  end if;

  select exists (
    select 1
    from public.mentorship_relationships
    where mentor_id = p_mentor_id
      and mentee_id = v_mentee_id
      and status = 'active'
      and end_date is null
      and tenant_id = public.current_tenant_id()
  ) into v_has_active_rel;

  if v_has_active_rel then
    raise exception 'You already have an active mentorship with this mentor.';
  end if;

  select count(*) into v_recent_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and mentor_id = p_mentor_id
    and created_at >= now() - interval '48 hours'
    and tenant_id = public.current_tenant_id();

  if v_recent_count >= 3 then
    raise exception 'You have already sent 3 requests to this mentor in the last 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  select count(*) into v_global_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and created_at >= now() - interval '48 hours'
    and tenant_id = public.current_tenant_id();

  if v_global_count >= 10 then
    raise exception 'You have reached the maximum of 10 mentorship requests in 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  insert into public.mentorship_requests (
    mentee_id, mentor_id, status, message, goals, tenant_id
  ) values (
    v_mentee_id, p_mentor_id, 'pending', p_message, p_goals, public.current_tenant_id()
  ) returning id into v_request_id;

  return v_request_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_create_ratelimited(
  p_mentor_id uuid,
  p_message text DEFAULT NULL::text,
  p_goals text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_count INTEGER;
  v_window_start TIMESTAMPTZ;
  v_daily_limit INTEGER := 10;
  v_mentor_ok boolean;
  v_mentee_ok boolean;
  v_mentor_tenant uuid;
  v_mentee_tenant uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  IF NOT v_mentor_ok THEN
    RAISE EXCEPTION 'Mentor not available for selection' USING ERRCODE = 'P0003';
  END IF;

  SELECT (approval_status = 'approved'
          AND COALESCE(is_deleted, false) = false
          AND COALESCE(is_active, true) = true),
         tenant_id
    INTO v_mentee_ok, v_mentee_tenant
  FROM public.profiles
  WHERE id = v_user_id;

  IF NOT COALESCE(v_mentee_ok, false) THEN
    RAISE EXCEPTION 'Mentee account is not approved or is inactive' USING ERRCODE = 'P0003';
  END IF;

  IF v_mentee_tenant IS DISTINCT FROM public.current_tenant_id() THEN
    RAISE EXCEPTION 'Mentee account is not in the active tenant' USING ERRCODE = 'P0003';
  END IF;

  SELECT tenant_id INTO v_mentor_tenant
  FROM public.profiles
  WHERE id = p_mentor_id;

  IF v_mentor_tenant IS DISTINCT FROM public.current_tenant_id() THEN
    RAISE EXCEPTION 'Mentor is not in the active tenant' USING ERRCODE = 'P0003';
  END IF;

  -- Per-tenant daily rate limit
  SELECT request_count, window_start
    INTO v_count, v_window_start
  FROM public.mentorship_rate_limits
  WHERE user_id = v_user_id
    AND tenant_id = public.current_tenant_id();

  IF v_window_start IS NULL OR DATE(v_window_start) < DATE(NOW()) THEN
    v_count := 0;
    v_window_start := NOW();
  END IF;

  IF v_count >= v_daily_limit THEN
    RAISE EXCEPTION 'rate_limit_exceeded: Daily mentorship request limit reached. Try again tomorrow.'
      USING ERRCODE = 'exclusion_violation';
  END IF;

  INSERT INTO public.mentorship_requests (
    mentor_id, mentee_id, status, message, goals, tenant_id
  ) VALUES (
    p_mentor_id, v_user_id, 'pending', p_message, p_goals, public.current_tenant_id()
  );

  INSERT INTO public.mentorship_rate_limits (user_id, tenant_id, request_count, window_start)
  VALUES (v_user_id, public.current_tenant_id(), 1, NOW())
  ON CONFLICT (user_id, tenant_id)
  DO UPDATE SET
    request_count = public.mentorship_rate_limits.request_count + 1,
    window_start = CASE
      WHEN DATE(public.mentorship_rate_limits.window_start) < DATE(NOW()) THEN NOW()
      ELSE public.mentorship_rate_limits.window_start
    END,
    updated_at = NOW();
END;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_respond_v2(
  p_request_id uuid,
  p_action mentorship_request_status,
  p_reason text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_current_user_id uuid := auth.uid();
  v_req public.mentorship_requests%ROWTYPE;
  v_relationship_id uuid;
  v_mentor_id uuid;
  v_mentee_id uuid;
BEGIN
  PERFORM public.require_feature_flag('mentorship_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;
  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;
  SELECT * INTO v_req FROM public.mentorship_requests r
  WHERE r.id = p_request_id AND r.tenant_id = public.current_tenant_id()
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found: %', p_request_id USING ERRCODE = 'P0002';
  END IF;
  v_mentor_id := v_req.mentor_id;
  v_mentee_id := v_req.mentee_id;
  IF v_req.status = 'pending' AND v_req.expires_at IS NOT NULL AND now() > v_req.expires_at THEN
    UPDATE public.mentorship_requests
    SET status = 'cancelled_by_system', updated_at = now(), responded_at = now()
    WHERE id = p_request_id AND tenant_id = public.current_tenant_id();
    RAISE EXCEPTION 'This mentorship request has expired and can no longer be responded to' USING ERRCODE = 'P0001';
  END IF;

  -- Accepted/rejected require the mentor; cancellation requires the mentee
  IF p_action IN ('accepted', 'rejected') THEN
    IF v_current_user_id != v_mentor_id THEN
      RAISE EXCEPTION 'Only the mentor can accept or reject requests' USING ERRCODE = '42501';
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
      rejection_reason = CASE WHEN p_action = 'rejected' THEN p_reason ELSE rejection_reason END
  WHERE id = p_request_id AND tenant_id = public.current_tenant_id();

  PERFORM public.log_mentorship_audit(
    v_current_user_id,
    CASE WHEN v_current_user_id = v_mentor_id THEN 'mentor'
         WHEN v_current_user_id = v_mentee_id THEN 'mentee'
         ELSE 'admin' END,
    'mentorship_request', p_request_id, p_action::text, v_req.status::text,
    p_action::text, p_reason,
    jsonb_build_object('mentor_id', v_mentor_id, 'mentee_id', v_mentee_id)
  );

  IF p_action = 'accepted' THEN
    SELECT id INTO v_relationship_id
    FROM public.mentorship_relationships
    WHERE mentor_id = v_mentor_id
      AND mentee_id = v_mentee_id
      AND status = 'active'
      AND tenant_id = public.current_tenant_id()
    LIMIT 1;

    IF v_relationship_id IS NULL THEN
      INSERT INTO public.mentorship_relationships (
        mentor_id, mentee_id, status, start_date, mentorship_request_id, tenant_id
      ) VALUES (
        v_mentor_id, v_mentee_id, 'active', now(), p_request_id, public.current_tenant_id()
      ) RETURNING id INTO v_relationship_id;
    END IF;

    UPDATE public.connections
    SET status = 'accepted', updated_at = now(), tenant_id = public.current_tenant_id()
    WHERE _conn_min(requester_id, recipient_id) = _conn_min(v_mentee_id, v_mentor_id)
      AND _conn_max(requester_id, recipient_id) = _conn_max(v_mentee_id, v_mentor_id)
      AND tenant_id = public.current_tenant_id();

    IF NOT FOUND THEN
      INSERT INTO public.connections (requester_id, recipient_id, status, updated_at, tenant_id)
      VALUES (v_mentee_id, v_mentor_id, 'accepted', now(), public.current_tenant_id())
      ON CONFLICT (requester_id, recipient_id)
      DO UPDATE SET status = 'accepted', updated_at = now(), tenant_id = public.current_tenant_id()
      WHERE public.connections.status != 'accepted';
    END IF;
  END IF;

  RETURN v_relationship_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_respond(p_request_id uuid, p_new_status text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_action public.mentorship_request_status;
  v_norm   text := lower(p_new_status);
BEGIN
  IF p_new_status IS NULL THEN
    RAISE EXCEPTION 'Status is required' USING ERRCODE = '22023';
  END IF;
  IF v_norm = 'accepted' THEN
    v_action := 'accepted';
  ELSIF v_norm = 'rejected' THEN
    v_action := 'rejected';
  ELSIF v_norm = 'cancelled' OR v_norm = 'cancelled_by_user' THEN
    v_action := 'cancelled_by_user';
  ELSIF v_norm = 'cancelled_by_system' THEN
    v_action := 'cancelled_by_system';
  ELSE
    RAISE EXCEPTION 'Invalid mentorship request status: %', p_new_status USING ERRCODE = '23514';
  END IF;
  RETURN public.mentorship_request_respond_v2(p_request_id, v_action, NULL);
END;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_respond_safe(
  p_request_id uuid,
  p_action text,
  p_message text DEFAULT NULL::text
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
declare
  v_mentor_id uuid;
  v_mentee_id uuid;
  v_result json;
begin
  SELECT mentor_id, mentee_id INTO v_mentor_id, v_mentee_id
    FROM public.mentorship_requests
    WHERE id = p_request_id AND tenant_id = public.current_tenant_id();

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Mentorship request not found: %', p_request_id USING ERRCODE = 'P0002';
  END IF;

  PERFORM pg_advisory_xact_lock(
    hashtext('mentorship_accept'::text)
    ^ hashtext(v_mentor_id::text)
    ^ hashtext(v_mentee_id::text)
  );

  SELECT * INTO v_result FROM public.mentorship_request_respond_v2(
    p_request_id := p_request_id,
    p_action := p_action,
    p_message := p_message
  );

  RETURN v_result;
end;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_cancel(p_request_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_req     public.mentorship_requests%ROWTYPE;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT *
  INTO v_req
  FROM public.mentorship_requests
  WHERE id = p_request_id AND tenant_id = public.current_tenant_id()
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_req.mentee_id <> v_user_id THEN
    RAISE EXCEPTION 'You can only cancel your own requests' USING ERRCODE = '42501';
  END IF;

  IF v_req.status <> 'pending' THEN
    RAISE EXCEPTION 'Only pending requests can be cancelled' USING ERRCODE = '40900';
  END IF;

  UPDATE public.mentorship_requests
  SET status       = 'cancelled_by_user',
      responded_at = now(),
      updated_at   = now()
  WHERE id = v_req.id AND tenant_id = public.current_tenant_id();
END;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_relationship_end(p_relationship_id uuid, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_rel     public.mentorship_relationships;
begin
  if v_user_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  select *
  into v_rel
  from public.mentorship_relationships
  where id = p_relationship_id
    and tenant_id = public.current_tenant_id()
  for update;

  if not found then
    raise exception 'Mentorship relationship not found' using errcode = 'P0002';
  end if;

  if not (v_user_id = v_rel.mentor_id
          or v_user_id = v_rel.mentee_id
          or public.is_platform_admin()) then
    raise exception 'Not authorized to end this mentorship' using errcode = '42501';
  end if;

  if v_rel.status::text <> 'active' then
    raise exception 'Only active mentorships can be ended' using errcode = 'P0001';
  end if;

  update public.mentorship_relationships
  set status   = 'terminated_by_user',
      end_date = now(),
      end_reason = p_reason
  where id = v_rel.id
    and tenant_id = public.current_tenant_id();

  PERFORM public.log_mentorship_audit(
    v_user_id,
    CASE WHEN v_user_id = v_rel.mentor_id THEN 'mentor'
         WHEN v_user_id = v_rel.mentee_id THEN 'mentee'
         ELSE 'admin' END,
    'mentorship_relationship',
    p_relationship_id,
    'ended',
    'active',
    'terminated_by_user',
    p_reason,
    jsonb_build_object('mentor_id', v_rel.mentor_id, 'mentee_id', v_rel.mentee_id)
  );
end;
$function$;

CREATE OR REPLACE FUNCTION public.log_mentorship_audit(
  p_actor_id uuid,
  p_actor_role text,
  p_entity_type text,
  p_entity_id uuid,
  p_action text,
  p_old_status text DEFAULT NULL::text,
  p_new_status text DEFAULT NULL::text,
  p_reason text DEFAULT NULL::text,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_log_id UUID;
BEGIN
  INSERT INTO public.mentorship_audit_log (
    actor_id, actor_role, entity_type, entity_id,
    action, old_status, new_status, reason, metadata,
    tenant_id
  ) VALUES (
    p_actor_id, p_actor_role, p_entity_type, p_entity_id,
    p_action, p_old_status, p_new_status, p_reason, p_metadata,
    public.current_tenant_id()
  ) RETURNING id INTO v_log_id;
  RETURN v_log_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.connection_accept(p_connection_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_me   uuid := auth.uid();
  v_conn public.connections%ROWTYPE;
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_conn
  FROM public.connections
  WHERE id = p_connection_id
    AND tenant_id = public.current_tenant_id()
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Connection request not found' USING ERRCODE = '22003';
  END IF;

  IF v_conn.recipient_id != v_me THEN
    RAISE EXCEPTION 'Only the recipient can accept a connection request' USING ERRCODE = '42501';
  END IF;

  IF v_conn.status != 'pending' THEN
    RAISE EXCEPTION 'Connection request is not pending (current status: %)', v_conn.status
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.connections
  SET status = 'accepted', updated_at = now()
  WHERE id = p_connection_id
    AND tenant_id = public.current_tenant_id();
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_connection_status(user_1_id uuid, user_2_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  connection_status text;
  v_me uuid := auth.uid();
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF v_me <> user_1_id AND v_me <> user_2_id AND NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  SELECT status INTO connection_status
  FROM public.connections
  WHERE (requester_id = user_1_id AND recipient_id = user_2_id
         OR requester_id = user_2_id AND recipient_id = user_1_id)
    AND tenant_id = public.current_tenant_id()
  LIMIT 1;

  IF connection_status IS NULL THEN
    RETURN 'idle';
  ELSE
    RETURN connection_status;
  END IF;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_connections_count(p_user_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  connection_count INTEGER;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF p_user_id <> auth.uid() AND NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*) INTO connection_count
  FROM public.connections
  WHERE (requester_id = p_user_id OR recipient_id = p_user_id)
    AND status = 'accepted'
    AND tenant_id = public.current_tenant_id();

  RETURN connection_count;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_connection_peers()
RETURNS TABLE(
  peer_id uuid,
  status text,
  direction text,
  first_name text,
  last_name text,
  avatar_url text,
  degree_program text,
  department text,
  graduation_year integer,
  company_name text,
  current_job_title text,
  location text
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH edges AS (
    SELECT
      CASE WHEN c.requester_id = auth.uid() THEN c.recipient_id ELSE c.requester_id END AS peer_id,
      c.status,
      CASE
        WHEN c.status = 'accepted' THEN 'accepted'
        WHEN c.recipient_id = auth.uid() THEN 'received'
        ELSE 'sent'
      END AS direction
    FROM public.connections c
    WHERE (c.requester_id = auth.uid() OR c.recipient_id = auth.uid())
      AND c.tenant_id = public.current_tenant_id()
  )
  SELECT
    e.peer_id,
    e.status,
    e.direction,
    p.first_name, p.last_name, p.avatar_url,
    p.degree_program, p.department, p.graduation_year,
    p.company_name, p.current_job_title, p.location
  FROM edges e
  JOIN public.profiles p ON p.id = e.peer_id
  WHERE p.tenant_id = public.current_tenant_id();
$function$;

CREATE OR REPLACE FUNCTION public.get_pending_connections_count()
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  has_recipient boolean;
  has_target    boolean;
  result        bigint;
  v_me uuid := auth.uid();
begin
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  select exists(
           select 1 from information_schema.columns
           where table_schema='public' and table_name='connections' and column_name='recipient_id'
         )
    into has_recipient;

  select exists(
           select 1 from information_schema.columns
           where table_schema='public' and table_name='connections' and column_name='target_id'
         )
    into has_target;

  if has_recipient then
    execute $q$
      select count(*)::bigint
      from public.connections
      where recipient_id = $1
        and status = 'pending'
        and tenant_id = public.current_tenant_id()
    $q$ using v_me into result;
  elsif has_target then
    execute $q$
      select count(*)::bigint
      from public.connections
      where target_id = $1
        and status = 'pending'
        and tenant_id = public.current_tenant_id()
    $q$ using v_me into result;
  else
    execute $q$
      select count(*)::bigint
      from public.connections
      where status = 'pending'
        and tenant_id = public.current_tenant_id()
        and (requester_id = $1
             or coalesce((to_jsonb(public.connections)->>'recipient_id')::uuid, '00000000-0000-0000-0000-000000000000'::uuid) = $1
             or coalesce((to_jsonb(public.connections)->>'target_id')::uuid, '00000000-0000-0000-0000-000000000000'::uuid) = $1)
    $q$ using v_me into result;
  end if;

  return coalesce(result, 0);
end;
$function$;

-- 6. Update side-effect triggers to stamp tenant_id ---------------------------

CREATE OR REPLACE FUNCTION public.check_mentor_capacity()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_mentor record;
  v_active_mentees int;
  v_max_mentees int;
begin
  if (tg_op = 'INSERT' and new.status = 'pending') or
     (tg_op = 'UPDATE' and new.status = 'accepted' and old.status != 'accepted') then

    select * into v_mentor from public.profiles where id = new.mentor_id;

    if v_mentor is null or v_mentor.is_mentor != true then
      raise exception 'Invalid mentor';
    end if;

    select count(*) into v_active_mentees
    from public.mentorship_relationships
    where mentor_id = new.mentor_id
      and status = 'active'
      and tenant_id = coalesce(new.tenant_id, public.current_tenant_id());

    v_max_mentees := coalesce(v_mentor.max_mentees, 5);

    if v_active_mentees >= v_max_mentees then
      new.status := 'rejected';
      new.rejection_reason := 'Mentor has reached maximum capacity. Please try again later or find another mentor.';

      insert into public.notifications (
        title, message, type, module, recipient_id, metadata, tenant_id
      ) values (
        'Mentorship request could not be accepted',
        'This mentor has reached their maximum number of mentees. Please find another mentor.',
        'mentorship_capacity_full', 'mentorship', new.mentee_id,
        jsonb_build_object('entity_id', new.mentor_id::text, 'entity_type', 'mentor', 'mentor_name', v_mentor.full_name),
        public.current_tenant_id()
      );
    end if;
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.trg_connection_notifications()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_requester record;
  v_recipient record;
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    select * into v_requester from public.profiles where id = new.requester_id;
    select * into v_recipient from public.profiles where id = new.recipient_id;

    insert into public.notifications (title, message, type, module, recipient_id, subject_user_id, metadata, tenant_id)
    values ('New connection request', coalesce(v_requester.full_name, 'Someone') || ' wants to connect with you',
      'connection_request', 'system', new.recipient_id, new.requester_id,
      jsonb_build_object('entity_id', new.id::text, 'entity_type', 'connection',
        'requester_id', new.requester_id::text, 'requester_name', v_requester.full_name),
      public.current_tenant_id());

  elsif tg_op = 'UPDATE' and new.status = 'accepted' and old.status = 'pending' then
    select * into v_requester from public.profiles where id = new.requester_id;
    select * into v_recipient from public.profiles where id = new.recipient_id;

    insert into public.notifications (title, message, type, module, recipient_id, subject_user_id, metadata, tenant_id)
    values ('Connection request accepted', coalesce(v_recipient.full_name, 'Someone') || ' accepted your connection request',
      'connection_accepted', 'system', new.requester_id, new.recipient_id,
      jsonb_build_object('entity_id', new.id::text, 'entity_type', 'connection',
        'recipient_id', new.recipient_id::text, 'recipient_name', v_recipient.full_name),
      public.current_tenant_id());
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.log_connection_changes_activity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_actor_id uuid;
  v_action_code text;
  v_action_label text;
  v_category activity_category;
  v_requester_name text;
  v_recipient_name text;
  v_old_values jsonb;
  v_new_values jsonb;
BEGIN
  v_actor_id := COALESCE(auth.uid(), NEW.requester_id, OLD.requester_id);

  IF v_actor_id IS NULL THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  SELECT COALESCE(full_name, first_name || ' ' || last_name, email) INTO v_requester_name
  FROM profiles WHERE id = COALESCE(NEW.requester_id, OLD.requester_id);

  SELECT COALESCE(full_name, first_name || ' ' || last_name, email) INTO v_recipient_name
  FROM profiles WHERE id = COALESCE(NEW.recipient_id, OLD.recipient_id);

  IF TG_OP = 'INSERT' THEN
    v_category := 'relationship';
    v_action_code := 'connection_requested';
    v_action_label := COALESCE(v_requester_name, 'User') || ' sent connection request to ' || COALESCE(v_recipient_name, 'user');
    v_new_values := jsonb_build_object(
      'requester_id', NEW.requester_id,
      'recipient_id', NEW.recipient_id,
      'status', NEW.status
    );

    INSERT INTO activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, entity_name, new_values, source,
      metadata, tenant_id
    ) VALUES (
      v_actor_id, get_actor_role(v_actor_id), v_category, v_action_code, v_action_label,
      'connection', NEW.id, 'Connection', v_new_values, 'trigger',
      jsonb_build_object('requester_name', v_requester_name, 'recipient_name', v_recipient_name),
      public.current_tenant_id()
    );

  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD.status IS DISTINCT FROM NEW.status THEN
      v_category := 'relationship';
      v_action_code := 'connection_' || COALESCE(NEW.status, 'updated');

      CASE NEW.status
        WHEN 'accepted' THEN
          v_action_label := COALESCE(v_recipient_name, 'User') || ' accepted connection from ' || COALESCE(v_requester_name, 'user');
        WHEN 'declined' THEN
          v_action_label := COALESCE(v_recipient_name, 'User') || ' declined connection from ' || COALESCE(v_requester_name, 'user');
        WHEN 'removed' THEN
          v_action_label := 'Connection removed between ' || COALESCE(v_requester_name, 'user') || ' and ' || COALESCE(v_recipient_name, 'user');
        WHEN 'blocked' THEN
          v_action_label := 'Connection blocked';
        ELSE
          v_action_label := 'Connection status changed to ' || COALESCE(NEW.status, 'unknown');
      END CASE;

      v_old_values := jsonb_build_object('status', OLD.status);
      v_new_values := jsonb_build_object('status', NEW.status);

      INSERT INTO activity_events (
        actor_id, actor_role, category, action_code, action_label,
        entity_type, entity_id, entity_name, old_values, new_values, source,
        metadata, tenant_id
      ) VALUES (
        v_actor_id, get_actor_role(v_actor_id), v_category, v_action_code, v_action_label,
        'connection', NEW.id, 'Connection', v_old_values, v_new_values, 'trigger',
        jsonb_build_object('requester_name', v_requester_name, 'recipient_name', v_recipient_name),
        public.current_tenant_id()
      );
    END IF;

  ELSIF TG_OP = 'DELETE' THEN
    v_category := 'relationship';
    v_action_code := 'connection_deleted';
    v_action_label := 'Connection deleted between ' || COALESCE(v_requester_name, 'user') || ' and ' || COALESCE(v_recipient_name, 'user');

    v_old_values := jsonb_build_object(
      'requester_id', OLD.requester_id,
      'recipient_id', OLD.recipient_id,
      'status', OLD.status
    );

    INSERT INTO activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, entity_name, old_values, source,
      metadata, tenant_id
    ) VALUES (
      v_actor_id, get_actor_role(v_actor_id), v_category, v_action_code, v_action_label,
      'connection', OLD.id, 'Connection', v_old_values, 'trigger',
      jsonb_build_object('requester_name', v_requester_name, 'recipient_name', v_recipient_name),
      public.current_tenant_id()
    );
  END IF;

  RETURN COALESCE(NEW, OLD);
END;
$function$;

CREATE OR REPLACE FUNCTION public.log_connection_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if tg_op = 'update' and old.status is distinct from new.status then
    insert into activity_log(user_id, activity_type, description, metadata, created_at, tenant_id)
    values (
      coalesce(new.requester_id, old.requester_id),
      'connection_'||lower(new.status),
      'Connection status changed',
      jsonb_build_object('connection_id', new.id, 'recipient_id', new.recipient_id, 'requester_id', new.requester_id),
      now(),
      public.current_tenant_id()
    );
  end if;
  return new;
end$function$;

CREATE OR REPLACE FUNCTION public.ensure_thread_for_connection()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
BEGIN
  IF (
       (TG_OP = 'INSERT' AND NEW.status IN ('accepted','connected'))
       OR
       (TG_OP = 'UPDATE'
        AND NEW.status IN ('accepted','connected')
        AND (OLD.status IS DISTINCT FROM NEW.status))
     )
  THEN
    INSERT INTO public.dm_threads (user_a, user_b, tenant_id)
    VALUES (
      LEAST(NEW.requester_id, NEW.recipient_id),
      GREATEST(NEW.requester_id, NEW.recipient_id),
      public.current_tenant_id()
    )
    ON CONFLICT (user_a, user_b) DO NOTHING;
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.dm_get_or_create_thread(u1 uuid, u2 uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare a uuid; b uuid; tid uuid;
begin
  if u1 is null or u2 is null then
    raise exception 'Both participants required';
  end if;
  if u1 = u2 then
    raise exception 'Cannot start a thread with yourself';
  end if;

  a := least(u1,u2);
  b := greatest(u1,u2);

  select id into tid
  from public.dm_threads
  where user_a = a and user_b = b
  limit 1;

  if tid is null then
    insert into public.dm_threads (user_a, user_b, tenant_id) values (a, b, public.current_tenant_id())
    returning id into tid;
  end if;

  insert into public.dm_participants(thread_id, user_id)
  values (tid, a), (tid, b)
  on conflict (thread_id, user_id) do nothing;

  return tid;
end$function$;

CREATE OR REPLACE FUNCTION public.create_conversation_for_mentorship(mentor_uuid uuid, mentee_uuid uuid)
RETURNS uuid
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
DECLARE
  conv_id UUID;
BEGIN
  SELECT c.id INTO conv_id
  FROM public.conversations c
  JOIN public.conversation_participants cp1 ON cp1.conversation_id = c.id AND cp1.user_id = mentor_uuid
  JOIN public.conversation_participants cp2 ON cp2.conversation_id = c.id AND cp2.user_id = mentee_uuid
  LIMIT 1;

  IF conv_id IS NULL THEN
    INSERT INTO public.conversations DEFAULT VALUES RETURNING id INTO conv_id;
    UPDATE public.conversations SET tenant_id = public.current_tenant_id() WHERE id = conv_id;

    INSERT INTO public.conversation_participants (conversation_id, user_id)
    VALUES
      (conv_id, mentor_uuid),
      (conv_id, mentee_uuid);
  END IF;

  RETURN conv_id;
END;
$function$;

-- 7. RLS policy tenant hardening ---------------------------------------------

ALTER POLICY connections_read_participants ON public.connections
  USING (((requester_id = (SELECT auth.uid() AS uid)) OR (recipient_id = (SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY connections_insert_fully_approved ON public.connections
  WITH CHECK (((requester_id = (SELECT auth.uid() AS uid)) AND fc_is_fully_approved((SELECT auth.uid() AS uid)))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY connections_update_participants ON public.connections
  USING (((requester_id = (SELECT auth.uid() AS uid)) OR (recipient_id = (SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id())
  WITH CHECK (((requester_id = (SELECT auth.uid() AS uid)) OR (recipient_id = (SELECT auth.uid() AS uid)))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY conn_delete_either ON public.connections
  USING (((requester_id = (SELECT auth.uid() AS uid)) OR (recipient_id = (SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY block_connection_inserts_from_blocked_users ON public.connections
  WITH CHECK ((NOT is_user_blocked((SELECT auth.uid() AS uid)))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_connection_updates_from_blocked_users ON public.connections
  USING ((NOT is_user_blocked((SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY mentorship_requests_select_own ON public.mentorship_requests
  USING (((SELECT auth.uid() AS uid) IS NOT NULL)
         AND (((SELECT auth.uid() AS uid) = mentee_id) OR ((SELECT auth.uid() AS uid) = mentor_id) OR is_user_admin((SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY mentorship_requests_mentee_insert ON public.mentorship_requests
  WITH CHECK (((mentee_id = (SELECT auth.uid() AS uid)) AND (NOT is_user_blocked((SELECT auth.uid() AS uid))))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_mentorship_request_inserts_from_blocked_users ON public.mentorship_requests
  WITH CHECK ((NOT is_user_blocked((SELECT auth.uid() AS uid)))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_mentorship_request_updates_from_blocked_users ON public.mentorship_requests
  USING ((NOT is_user_blocked((SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY block_rejected_on_mentorship_requests_insert ON public.mentorship_requests
  WITH CHECK ((NOT app_profile_is_rejected())
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_rejected_on_mentorship_requests_update ON public.mentorship_requests
  USING ((NOT app_profile_is_rejected())
         AND tenant_id = public.current_tenant_id())
  WITH CHECK ((NOT app_profile_is_rejected())
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_deleted_on_mentorship_requests_ins ON public.mentorship_requests
  WITH CHECK ((NOT app_profile_is_deleted_or_inactive())
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_deleted_on_mentorship_requests_upd ON public.mentorship_requests
  USING ((NOT app_profile_is_deleted_or_inactive())
         AND tenant_id = public.current_tenant_id())
  WITH CHECK ((NOT app_profile_is_deleted_or_inactive())
              AND tenant_id = public.current_tenant_id());

COMMIT;


