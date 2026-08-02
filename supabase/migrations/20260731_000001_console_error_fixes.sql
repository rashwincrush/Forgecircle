-- ═══════════════════════════════════════════════════════════════════
-- Console Error Fix Migration — 2026-07-31
-- Fixes 992 console errors found during live demo UI/UX audit
-- Adapted to LOCAL DB schema (differs from main_schema.sql)
-- ═══════════════════════════════════════════════════════════════════

BEGIN;

-- ─────────────────────────────────────────────────────────────────
-- 1. Create are_connected function (dependency for v_my_dm_threads)
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.are_connected(a uuid, b uuid)
RETURNS boolean
LANGUAGE sql STABLE
SET search_path TO 'public', 'auth', 'extensions'
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.connections c
    WHERE (
      (c.requester_id = a AND c.recipient_id = b)
      OR (c.requester_id = b AND c.recipient_id = a)
    )
    AND c.status = 'accepted'
  );
$$;

-- ─────────────────────────────────────────────────────────────────
-- 2. Create v_my_dm_threads view (adapted to local schema)
--    Local: dm_threads(id, created_by, tenant_id, created_at, updated_at)
--    Local: dm_participants(dm_thread_id, user_id)
--    Local: dm_messages(dm_thread_id, sender_id, content, sent_at)
--    Local: profiles.role is text, no 'company' column
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW public.v_my_dm_threads WITH (security_invoker = true) AS
SELECT t.id AS thread_id,
    dp_other.user_id AS other_user_id,
    p.full_name AS other_user_name,
    p.avatar_url AS other_user_avatar_url,
    p.current_job_title AS other_user_title,
    p.company_name AS other_user_company,
    p.role AS other_user_role,
    public.are_connected(auth.uid(), dp_other.user_id) AS can_send,
    0 AS unread_count,
    t.created_at,
    t.updated_at AS last_message_at,
    NULL::text AS last_message_excerpt,
    NULL::text AS context_type
FROM public.dm_threads t
JOIN public.dm_participants dp_me ON dp_me.dm_thread_id = t.id AND dp_me.user_id = auth.uid()
JOIN public.dm_participants dp_other ON dp_other.dm_thread_id = t.id AND dp_other.user_id <> auth.uid()
JOIN public.profiles p ON p.id = dp_other.user_id;

-- ─────────────────────────────────────────────────────────────────
-- 3. Create v_profile_degrees_education view (adapted to local schema)
--    Local: profile_degrees(degree_name, field_of_study, institution_name, start_year, end_year)
--    No degree_code, no graduation_year, no is_primary, no program_name
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW public.v_profile_degrees_education WITH (security_invoker = true) AS
SELECT profile_id,
    jsonb_agg(
        jsonb_build_object(
            'degree', degree_name,
            'institution', institution_name,
            'department', COALESCE(field_of_study, institution_name),
            'year', end_year,
            'is_primary', false
        )
        ORDER BY end_year DESC NULLS LAST, created_at DESC
    ) AS education
FROM public.profile_degrees pd
GROUP BY profile_id;

-- ─────────────────────────────────────────────────────────────────
-- 4. Create v_directory_connection_states view (uses connections + profiles)
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW public.v_directory_connection_states WITH (security_invoker = on) AS
SELECT id AS other_user_id,
    (SELECT c.status FROM public.connections c
     WHERE LEAST(c.requester_id, c.recipient_id) = LEAST(p.id, auth.uid())
       AND GREATEST(c.requester_id, c.recipient_id) = GREATEST(p.id, auth.uid())
     ORDER BY c.updated_at DESC NULLS LAST, c.created_at DESC LIMIT 1) AS status,
    (SELECT CASE WHEN c.status = 'pending' AND c.requester_id = auth.uid() THEN 'sent'
                 WHEN c.status = 'pending' AND c.recipient_id = auth.uid() THEN 'received'
                 ELSE NULL END
     FROM public.connections c
     WHERE LEAST(c.requester_id, c.recipient_id) = LEAST(p.id, auth.uid())
       AND GREATEST(c.requester_id, c.recipient_id) = GREATEST(p.id, auth.uid())
     ORDER BY c.updated_at DESC NULLS LAST, c.created_at DESC LIMIT 1) AS pending_side,
    (SELECT COALESCE(c.updated_at, c.created_at) FROM public.connections c
     WHERE LEAST(c.requester_id, c.recipient_id) = LEAST(p.id, auth.uid())
       AND GREATEST(c.requester_id, c.recipient_id) = GREATEST(p.id, auth.uid())
     ORDER BY COALESCE(c.updated_at, c.created_at) DESC LIMIT 1) AS edge_ts
FROM public.profiles p
WHERE id <> auth.uid();

-- ─────────────────────────────────────────────────────────────────
-- 5. Create v_activity_log_admin view (get_activity_logs depends on it)
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW public.v_activity_log_admin WITH (security_invoker = on) AS
WITH combined AS (
    SELECT ae.id,
        ae.actor_id AS user_id,
        COALESCE(ae.entity_type::text, 'mutation') AS category,
        ae.action_code AS action,
        ae.action_label,
        ae.entity_type::text AS resource_type,
        ae.entity_id AS resource_id,
        ae.entity_name,
        ae.metadata,
        ae.old_values,
        ae.new_values,
        ae.route,
        ae.source,
        ae.impact,
        ae.ip_address,
        ae.user_agent,
        ae.created_at,
        'activity_events'::text AS log_source
    FROM public.activity_events ae
    UNION ALL
    SELECT ual.id,
        ual.user_id,
        'browse'::text AS category,
        ual.action,
        NULL::text AS action_label,
        ual.resource_type,
        ual.resource_id,
        NULL::text AS entity_name,
        COALESCE(ual.meta, ual.metadata) AS metadata,
        NULL::jsonb AS old_values,
        NULL::jsonb AS new_values,
        ual.route,
        'frontend'::text AS source,
        NULL::jsonb AS impact,
        ual.ip_address,
        COALESCE(ual.ua, ual.user_agent) AS user_agent,
        ual.created_at,
        'user_activity_logs'::text AS log_source
    FROM public.user_activity_logs ual
)
SELECT c.id,
    c.user_id,
    c.category,
    c.action,
    c.action_label,
    c.resource_type,
    c.resource_id,
    c.entity_name,
    c.metadata,
    c.old_values,
    c.new_values,
    c.route,
    c.source,
    c.impact,
    c.ip_address,
    c.user_agent,
    c.created_at,
    c.log_source,
    p.first_name,
    p.last_name,
    p.full_name,
    p.email,
    p.avatar_url,
    COALESCE(p.full_name, TRIM(BOTH FROM concat(p.first_name, ' ', p.last_name)), p.email, c.user_id::text) AS actor_display_name
FROM combined c
LEFT JOIN public.profiles p ON c.user_id = p.id;

-- ─────────────────────────────────────────────────────────────────
-- 6. Recreate v_my_mentorship_relationships with end_date column
--    Local table has: mentorship_id (not program_id), end_date, mentorship_request_id
--    No dm_thread_id column
-- ─────────────────────────────────────────────────────────────────
DROP VIEW IF EXISTS public.v_my_mentorship_relationships;
CREATE VIEW public.v_my_mentorship_relationships WITH (security_invoker = on) AS
SELECT r.id,
    r.mentorship_id AS program_id,
    r.mentor_id,
    r.mentee_id,
    r.status,
    r.created_at,
    r.updated_at,
    r.start_date,
    r.end_date,
    r.mentorship_request_id,
    mentor.full_name AS mentor_name,
    mentee.full_name AS mentee_name
FROM public.mentorship_relationships r
JOIN public.profiles mentor ON mentor.id = r.mentor_id
JOIN public.profiles mentee ON mentee.id = r.mentee_id;

-- ─────────────────────────────────────────────────────────────────
-- 7. Fix app_role_of — remove invalid 'moderator' and 'staff' enum values
--    These cause: "invalid input value for enum tenant_role_enum: 'moderator'"
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT COALESCE(
    (
      SELECT
        CASE
          WHEN pm.platform_role IN ('platform_owner', 'platform_admin') THEN 'super_admin'
          WHEN tm.tenant_role IN ('institute_owner', 'tenant_admin', 'admin') THEN 'admin'
          WHEN tm.tenant_role = 'placement_officer' THEN 'placement_officer'
          WHEN tm.tenant_role = 'employer' THEN 'employer'
          WHEN tm.tenant_role = 'alumni' THEN 'alumni'
          WHEN tm.tenant_role = 'student' THEN 'student'
          ELSE 'alumni'
        END
      FROM public.tenant_memberships tm
      LEFT JOIN public.platform_memberships pm ON pm.user_id = tm.user_id AND pm.is_active = true
      WHERE tm.user_id = p_user_id AND tm.is_active = true
      ORDER BY tm.is_default DESC
      LIMIT 1
    ),
    'alumni'
  );
$function$;

-- ─────────────────────────────────────────────────────────────────
-- 8. Fix get_dashboard_summary_for_user — m.recipient_id doesn't exist
--    Local messages table: conversation_id + sender_id (no recipient_id)
--    Local conversation_participants: user_id + last_read_at
--    Count unread via conversation_participants joined with messages
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_dashboard_summary_for_user(p_user_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_target uuid := COALESCE(p_user_id, auth.uid());
  v_role text;
  v_result jsonb;
BEGIN
  IF v_target IS NULL THEN
    RETURN jsonb_build_object('error', 'Authentication required');
  END IF;

  v_role := public.get_user_role(v_target);

  SELECT jsonb_build_object(
    'total_users', (SELECT count(*)::int FROM public.profiles WHERE COALESCE(is_deleted, false) = false),
    'pending_approvals', (SELECT count(*)::int FROM public.profiles WHERE approval_status = 'pending' AND COALESCE(is_deleted, false) = false),
    'open_jobs', (SELECT count(*)::int FROM public.jobs WHERE is_active = true AND is_approved = true),
    'upcoming_events', (SELECT count(*)::int FROM public.events WHERE start_date >= CURRENT_DATE AND is_published = true AND approval_status = 'approved'),
    'active_employers', (SELECT count(*)::int FROM public.profiles p WHERE p.role = 'employer' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'my_connections', (SELECT count(*)::int FROM public.connections c WHERE (c.requester_id = v_target OR c.recipient_id = v_target) AND c.status = 'accepted'),
    'unread_messages', (
      SELECT count(*)::int
      FROM public.messages m
      JOIN public.conversation_participants cp ON cp.conversation_id = m.conversation_id
      WHERE cp.user_id = v_target
        AND m.sender_id <> v_target
        AND (cp.last_read_at IS NULL OR m.sent_at > cp.last_read_at)
    ),
    'role_data',
      CASE
        WHEN v_role = 'employer' THEN jsonb_build_object(
          'my_active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.created_by = v_target AND j.is_active = true),
          'my_total_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target)
        )
        WHEN v_role IN ('student', 'alumni') THEN jsonb_build_object(
          'my_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target),
          'my_pending_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target AND ja.status = 'pending')
        )
        ELSE '{}'::jsonb
      END
  ) INTO v_result;

  RETURN v_result;
END;
$function$;

-- ─────────────────────────────────────────────────────────────────
-- 9. Create language_packs table (404 — missing from local DB)
-- ─────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.language_packs (
    locale text NOT NULL,
    pack jsonb NOT NULL DEFAULT '{}'::jsonb,
    version integer NOT NULL DEFAULT 1,
    is_active boolean NOT NULL DEFAULT true,
    updated_by uuid,
    updated_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (locale)
);
ALTER TABLE public.language_packs ENABLE ROW LEVEL SECURITY;
CREATE POLICY language_packs_read_all ON public.language_packs FOR SELECT TO authenticated USING (is_active = true);

INSERT INTO public.language_packs (locale, pack, is_active)
VALUES ('en', '{}'::jsonb, true)
ON CONFLICT (locale) DO NOTHING;

-- ─────────────────────────────────────────────────────────────────
-- 10. Create tenant_language_overrides table
-- ─────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.tenant_language_overrides (
    tenant_id uuid NOT NULL,
    locale text NOT NULL,
    overrides jsonb NOT NULL DEFAULT '{}'::jsonb,
    updated_by uuid,
    updated_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, locale)
);
ALTER TABLE public.tenant_language_overrides ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_language_overrides_read ON public.tenant_language_overrides FOR SELECT TO authenticated USING (true);

-- ─────────────────────────────────────────────────────────────────
-- 11. Create jsonb_deep_merge helper
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.jsonb_deep_merge(a jsonb, b jsonb)
RETURNS jsonb
LANGUAGE sql IMMUTABLE
AS $$
  SELECT CASE WHEN a IS NULL THEN b WHEN b IS NULL THEN a ELSE a || b END;
$$;

-- ─────────────────────────────────────────────────────────────────
-- 12. Create get_tenant_language_pack function
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_tenant_language_pack(p_locale text DEFAULT 'en')
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_tenant_id uuid;
  v_base_pack jsonb;
  v_overrides jsonb;
  v_locale text := COALESCE(p_locale, 'en');
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No tenant found for current user';
  END IF;

  SELECT pack INTO v_base_pack FROM public.language_packs WHERE locale = v_locale AND is_active = true LIMIT 1;
  IF v_base_pack IS NULL THEN v_base_pack := '{}'::jsonb; END IF;

  SELECT overrides INTO v_overrides FROM public.tenant_language_overrides WHERE tenant_id = v_tenant_id AND locale = v_locale LIMIT 1;
  IF v_overrides IS NULL THEN v_overrides := '{}'::jsonb; END IF;

  RETURN public.jsonb_deep_merge(v_base_pack, v_overrides);
END;
$$;

-- ─────────────────────────────────────────────────────────────────
-- 13. Fix admin_analytics_audit_log RLS — add tenant admin insert policy
-- ─────────────────────────────────────────────────────────────────
DROP POLICY IF EXISTS admin_analytics_audit_log_insert_tenant_admin ON public.admin_analytics_audit_log;
CREATE POLICY admin_analytics_audit_log_insert_tenant_admin
  ON public.admin_analytics_audit_log
  FOR INSERT TO authenticated
  WITH CHECK (
    admin_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.tenant_memberships tm
      WHERE tm.user_id = auth.uid()
        AND tm.is_active = true
        AND tm.tenant_role IN ('institute_owner', 'tenant_admin', 'admin')
    )
  );

COMMIT;

-- Notify PostgREST to reload schema cache
NOTIFY pgrst, 'reload schema';
