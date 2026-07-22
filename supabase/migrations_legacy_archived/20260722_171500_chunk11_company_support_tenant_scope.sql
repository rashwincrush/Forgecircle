-- Chunk 11: Tenant-scope company jobs/team and support ticket RPCs/RLS
--
-- Discovery:
--   pg_proc audit of public-schema SECURITY DEFINER functions executable by authenticated
--   showed several high-risk RPCs reading tables with tenant_id without explicit
--   current_tenant_id() scoping.
--
-- Proposed scope:
--   1. get_company_jobs_with_bookmarks: dynamic SQL concatenates user input (SQL injection)
--      and queries jobs/companies without tenant filter. Rewrite with safe dynamic sort,
--      parameterized search, and j.tenant_id = current_tenant_id().
--   2. get_company_team_members: picks/validates company and reads profiles without
--      tenant filter; add tenant scoping through companies and profiles.
--   3. Support ticket RPCs (create/list/detail/message/admin) operate on support_tickets
--      without tenant scoping; add tenant_id writes and reads. RLS on child tables
--      (support_ticket_messages, support_ticket_status_history) allows any admin to see
--      all rows; add tenant scoping via support_tickets subquery.
--
-- Review (persona/council lens):
--   SecurityAudit: SQL injection in get_company_jobs_with_bookmarks is P0.
--   DatabaseRLS: support_ticket_messages/status_history admin policies are cross-tenant.
--   MultiTenantNoiseComplainer: company jobs/team members and support tickets leak across tenants.
--   SecurityComplaintBox: admin of one tenant can read/update support tickets in another.
--   SecurityComplianceCouncil: approve fix of P0 injection + tenant isolation in one chunk.
--
-- Plan:
--   Apply this single migration, run db_health_check.sql, and smoke-test company jobs,
--   company team, support ticket create/detail/admin, and cross-tenant denial.

BEGIN;

-- =====================================================================
-- 1. get_company_jobs_with_bookmarks: fix SQL injection and add tenant scope
-- =====================================================================
CREATE OR REPLACE FUNCTION public.get_company_jobs_with_bookmarks(
  p_company_id uuid,
  p_search_query text DEFAULT NULL::text,
  p_sort_by text DEFAULT 'created_at'::text,
  p_sort_order text DEFAULT 'desc'::text,
  p_limit integer DEFAULT 10,
  p_offset integer DEFAULT 0
)
RETURNS SETOF json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_order_col text;
  v_order_dir text;
  v_query text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  -- Sanitize inputs
  p_limit := COALESCE(p_limit, 10);
  p_offset := COALESCE(p_offset, 0);
  p_sort_by := COALESCE(lower(p_sort_by), 'created_at');
  p_sort_order := COALESCE(lower(p_sort_order), 'desc');
  p_search_query := NULLIF(trim(p_search_query), '');

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  -- Whitelist sort column and direction to prevent SQL injection
  v_order_col := CASE
    WHEN p_sort_by IN ('created_at','title','salary_min','salary_max','application_deadline','updated_at')
      THEN p_sort_by
    ELSE 'created_at'
  END;

  v_order_dir := CASE
    WHEN p_sort_order = 'asc' THEN 'ASC'
    ELSE 'DESC'
  END;

  v_query := format($q$
    SELECT to_json(s.*)
    FROM (
      SELECT
        j.*,
        c.name AS company_name,
        c.logo_url AS company_logo_url,
        COALESCE(a.count, 0) AS applicant_count,
        EXISTS(
          SELECT 1 FROM public.job_bookmarks jb
          WHERE jb.job_id = j.id AND jb.user_id = $1
        ) AS is_bookmarked,
        COUNT(*) OVER() AS total_count
      FROM public.jobs j
      LEFT JOIN public.companies c
        ON c.id = j.company_id
       AND c.tenant_id = public.current_tenant_id()
      LEFT JOIN (
        SELECT job_id, COUNT(*) AS count
        FROM public.job_applications
        WHERE tenant_id = public.current_tenant_id()
        GROUP BY job_id
      ) a ON a.job_id = j.id
      WHERE j.company_id = $2
        AND j.tenant_id = public.current_tenant_id()
        AND ($3 IS NULL OR $3 = '' OR
             j.title ILIKE '%%' || $3 || '%%' OR
             j.description ILIKE '%%' || $3 || '%%' OR
             j.location ILIKE '%%' || $3 || '%%' OR
             c.name ILIKE '%%' || $3 || '%%')
      ORDER BY %I %s NULLS LAST, j.id
      LIMIT $4 OFFSET $5
    ) s
  $q$, v_order_col, v_order_dir);

  RETURN QUERY EXECUTE v_query USING v_user_id, p_company_id, p_search_query, p_limit, p_offset;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_company_jobs_with_bookmarks(uuid, text, text, text, integer, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_company_jobs_with_bookmarks(uuid, text, text, text, integer, integer) TO authenticated, service_role;

-- =====================================================================
-- 2. get_company_team_members: add tenant scope through companies/profiles
-- =====================================================================
CREATE OR REPLACE FUNCTION public.get_company_team_members(p_company_id uuid DEFAULT NULL::uuid)
RETURNS TABLE(
  id uuid,
  user_id uuid,
  email text,
  full_name text,
  role text,
  permissions jsonb,
  is_active boolean,
  joined_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_company_id UUID;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_company_id IS NULL THEN
    SELECT ctm.company_id INTO v_company_id
    FROM public.company_team_members ctm
    JOIN public.companies c ON c.id = ctm.company_id
    WHERE ctm.user_id = v_caller_id
      AND ctm.is_active = true
      AND c.tenant_id = public.current_tenant_id()
    LIMIT 1;
  ELSE
    v_company_id := p_company_id;
  END IF;

  IF v_company_id IS NULL THEN
    RETURN;
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.company_team_members ctm2
    JOIN public.companies c ON c.id = ctm2.company_id
    WHERE ctm2.company_id = v_company_id
      AND ctm2.user_id = v_caller_id
      AND ctm2.is_active = true
      AND c.tenant_id = public.current_tenant_id()
  ) THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    ctm.id,
    ctm.user_id,
    p.email,
    p.full_name,
    ctm.role,
    ctm.permissions,
    ctm.is_active,
    ctm.joined_at
  FROM public.company_team_members ctm
  JOIN public.companies c ON c.id = ctm.company_id
  JOIN public.profiles p ON p.id = ctm.user_id
  WHERE ctm.company_id = v_company_id
    AND c.tenant_id = public.current_tenant_id()
    AND p.tenant_id = public.current_tenant_id()
  ORDER BY ctm.joined_at;
END;
$function$;

-- =====================================================================
-- 3. Support ticket RPCs: add tenant_id write/read scoping
-- =====================================================================
CREATE OR REPLACE FUNCTION public.create_support_ticket(
  p_ticket_type text,
  p_subject text,
  p_description text,
  p_page text DEFAULT '/'::text,
  p_module text DEFAULT NULL::text,
  p_severity text DEFAULT 'medium'::text,
  p_screenshot_path text DEFAULT NULL::text,
  p_diagnostics jsonb DEFAULT '{}'::jsonb
)
RETURNS support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_ticket public.support_tickets;
  v_allowed_types text[] := ARRAY['bug','feature','improvement','question','access_issue','payment_issue','data_issue','other'];
  v_allowed_sev  text[] := ARRAY['low','medium','high','critical'];
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.fc_is_fully_approved() THEN
    RAISE EXCEPTION 'forbidden: user not fully approved' USING ERRCODE = '42501';
  END IF;

  IF public.app_profile_is_deleted_or_inactive() OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'forbidden: account inactive or rejected' USING ERRCODE = '42501';
  END IF;

  IF p_ticket_type IS NULL OR NOT (p_ticket_type = ANY(v_allowed_types)) THEN
    RAISE EXCEPTION 'invalid_ticket_type' USING ERRCODE = '22023';
  END IF;

  IF p_severity IS NULL OR NOT (p_severity = ANY(v_allowed_sev)) THEN
    RAISE EXCEPTION 'invalid_severity' USING ERRCODE = '22023';
  END IF;

  IF coalesce(trim(p_subject), '') = '' THEN
    RAISE EXCEPTION 'subject_required' USING ERRCODE = '22023';
  END IF;

  IF coalesce(trim(p_description), '') = '' THEN
    RAISE EXCEPTION 'description_required' USING ERRCODE = '22023';
  END IF;

  -- Rate limit per user per tenant
  SELECT count(*) INTO v_recent_count
  FROM public.support_tickets
  WHERE user_id = v_user_id
    AND tenant_id = public.current_tenant_id()
    AND created_at > now() - interval '1 hour';

  IF v_recent_count >= 5 THEN
    RAISE EXCEPTION 'rate_limit: max 5 tickets per hour' USING ERRCODE = 'P0001';
  END IF;

  -- Snapshot user's current role in the active tenant
  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id
    AND p.tenant_id = public.current_tenant_id();

  INSERT INTO public.support_tickets (
    ticket_number, user_id, role_at_creation, page, module,
    ticket_type, severity, subject, description, screenshot_path,
    diagnostics, status, assigned_to, admin_notes, resolution_reason,
    created_at, updated_at, tenant_id
  ) VALUES (
    public.generate_support_ticket_number(), v_user_id, coalesce(v_role, 'alumni'),
    coalesce(p_page, '/'), p_module, p_ticket_type, p_severity,
    p_subject, p_description, p_screenshot_path, p_diagnostics,
    'open', NULL, NULL, NULL, now(), now(), public.current_tenant_id()
  )
  RETURNING * INTO v_ticket;

  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal
  ) VALUES (
    v_ticket.id, v_user_id, 'user', p_description, false
  );

  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    v_ticket.id, v_user_id, NULL, 'open', 'Ticket created'
  );

  RETURN v_ticket;
END;
$function$;

CREATE OR REPLACE FUNCTION public.list_my_support_tickets(
  p_status text DEFAULT NULL::text,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS SETOF support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE t.user_id = v_user_id
      AND t.tenant_id = public.current_tenant_id()
      AND (p_status IS NULL OR t.status = p_status)
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_support_ticket_detail(p_ticket_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_ticket_user uuid;
  v_result jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();

  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id
    AND tenant_id = public.current_tenant_id();

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'ticket', to_jsonb(t.*),
    'messages', coalesce((
      SELECT jsonb_agg(to_jsonb(m.*) ORDER BY m.created_at)
      FROM public.support_ticket_messages m
      WHERE m.ticket_id = p_ticket_id
        AND (v_is_admin OR m.is_internal = false)
    ), '[]'::jsonb),
    'history', coalesce((
      SELECT jsonb_agg(to_jsonb(h.*) ORDER BY h.created_at)
      FROM public.support_ticket_status_history h
      WHERE h.ticket_id = p_ticket_id
    ), '[]'::jsonb)
  ) INTO v_result
  FROM public.support_tickets t
  WHERE t.id = p_ticket_id
    AND t.tenant_id = public.current_tenant_id();

  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.add_support_ticket_message(
  p_ticket_id uuid,
  p_body text,
  p_attachment_paths text[] DEFAULT '{}'::text[],
  p_is_internal boolean DEFAULT false
)
RETURNS support_ticket_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_ticket_user uuid;
  v_msg public.support_ticket_messages;
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF coalesce(trim(p_body), '') = '' THEN
    RAISE EXCEPTION 'body_required' USING ERRCODE = '22023';
  END IF;

  v_is_admin := public.app_is_admin();

  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id
    AND tenant_id = public.current_tenant_id();

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  IF p_is_internal AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can send internal messages' USING ERRCODE = '42501';
  END IF;

  -- Rate limit per user per tenant
  SELECT count(*) INTO v_recent_count
  FROM public.support_ticket_messages m
  WHERE m.sender_id = v_user_id
    AND m.created_at > now() - interval '10 minutes'
    AND EXISTS (
      SELECT 1 FROM public.support_tickets t
      WHERE t.id = m.ticket_id
        AND t.tenant_id = public.current_tenant_id()
    );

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

  UPDATE public.support_tickets
  SET updated_at = now()
  WHERE id = p_ticket_id
    AND tenant_id = public.current_tenant_id();

  RETURN v_msg;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(
  p_status text DEFAULT NULL::text,
  p_module text DEFAULT NULL::text,
  p_severity text DEFAULT NULL::text,
  p_assigned_to uuid DEFAULT NULL::uuid,
  p_search text DEFAULT NULL::text,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS SETOF support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: admin only' USING ERRCODE = '42501';
  END IF;

  PERFORM public.require_feature_flag('admin_console_enabled');

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
      AND (p_status IS NULL OR t.status = p_status)
      AND (p_module IS NULL OR t.module = p_module)
      AND (p_severity IS NULL OR t.severity = p_severity)
      AND (p_assigned_to IS NULL OR t.assigned_to = p_assigned_to)
      AND (p_search IS NULL OR
           t.ticket_number ILIKE '%' || p_search || '%' OR
           t.subject ILIKE '%' || p_search || '%' OR
           t.description ILIKE '%' || p_search || '%' OR
           t.page ILIKE '%' || p_search || '%' OR
           t.module ILIKE '%' || p_search || '%')
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_support_ticket_status(
  p_ticket_id uuid,
  p_new_status text,
  p_reason text DEFAULT NULL::text
)
RETURNS support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
  v_ticket public.support_tickets;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: admin only' USING ERRCODE = '42501';
  END IF;

  PERFORM public.require_feature_flag('admin_console_enabled');

  UPDATE public.support_tickets
  SET status = p_new_status,
      resolution_reason = COALESCE(p_reason, resolution_reason),
      resolved_at = CASE WHEN p_new_status IN ('resolved','closed') THEN coalesce(resolved_at, now()) ELSE resolved_at END,
      updated_at = now()
  WHERE id = p_ticket_id
    AND (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  RETURNING * INTO v_ticket;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_ticket;
END;
$function$;

-- =====================================================================
-- 4. RLS on support ticket child tables: scope admin visibility to tenant
-- =====================================================================
DROP POLICY IF EXISTS support_messages_select_admin ON public.support_ticket_messages;
DROP POLICY IF EXISTS support_messages_select_user ON public.support_ticket_messages;
DROP POLICY IF EXISTS support_messages_insert_admin ON public.support_ticket_messages;
DROP POLICY IF EXISTS support_messages_insert_user_own ON public.support_ticket_messages;

CREATE POLICY support_messages_select_admin ON public.support_ticket_messages
FOR SELECT TO authenticated
USING (
  public.app_is_admin()
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_messages.ticket_id
      AND (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  )
);

CREATE POLICY support_messages_select_user ON public.support_ticket_messages
FOR SELECT TO authenticated
USING (
  support_ticket_messages.is_internal = false
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_messages.ticket_id
      AND t.user_id = (SELECT auth.uid() AS uid)
      AND (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  )
);

CREATE POLICY support_messages_insert_admin ON public.support_ticket_messages
FOR INSERT TO authenticated
WITH CHECK (
  support_ticket_messages.sender_id = (SELECT auth.uid() AS uid)
  AND public.app_is_admin()
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_messages.ticket_id
      AND (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  )
);

CREATE POLICY support_messages_insert_user_own ON public.support_ticket_messages
FOR INSERT TO authenticated
WITH CHECK (
  support_ticket_messages.sender_id = (SELECT auth.uid() AS uid)
  AND support_ticket_messages.is_internal = false
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_messages.ticket_id
      AND t.user_id = (SELECT auth.uid() AS uid)
      AND t.tenant_id = public.current_tenant_id()
  )
);

DROP POLICY IF EXISTS support_history_select_admin ON public.support_ticket_status_history;
DROP POLICY IF EXISTS support_history_select_user ON public.support_ticket_status_history;

CREATE POLICY support_history_select_admin ON public.support_ticket_status_history
FOR SELECT TO authenticated
USING (
  public.app_is_admin()
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_status_history.ticket_id
      AND (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  )
);

CREATE POLICY support_history_select_user ON public.support_ticket_status_history
FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_status_history.ticket_id
      AND t.user_id = (SELECT auth.uid() AS uid)
      AND t.tenant_id = public.current_tenant_id()
  )
);

COMMIT;
