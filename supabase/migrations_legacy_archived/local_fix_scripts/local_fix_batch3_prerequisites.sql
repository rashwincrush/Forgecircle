-- =============================================================================
-- Local prerequisite fixes for 20260721 Batch 3 RLS migrations
-- Scope: ForgeCircle local E2E DB
-- Purpose: Create missing functions, tables, columns and policies so the
--          20260721 RLS migrations apply cleanly.
-- =============================================================================

BEGIN;

-- ============================================================================
-- Schema alignment: add columns the migration expects but the local DB lacks
-- ============================================================================

ALTER TABLE public.group_members
  ADD COLUMN IF NOT EXISTS status text DEFAULT 'active';
UPDATE public.group_members SET status = COALESCE(status, 'active');

ALTER TABLE public.events
  ADD COLUMN IF NOT EXISTS organizer_id uuid;
UPDATE public.events
  SET organizer_id = created_by
  WHERE organizer_id IS NULL;

ALTER TABLE public.group_polls
  ADD COLUMN IF NOT EXISTS created_by uuid;
UPDATE public.group_polls
  SET created_by = author_id
  WHERE created_by IS NULL;

ALTER TABLE public.group_poll_votes
  ADD COLUMN IF NOT EXISTS poll_id uuid;
UPDATE public.group_poll_votes v
  SET poll_id = o.poll_id
  FROM public.group_poll_options o
  WHERE v.option_id = o.id
    AND v.poll_id IS NULL;


-- ============================================================================
-- Missing tables referenced by the migration
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.mentorship_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    mentorship_request_id uuid,
    submitted_by uuid,
    rating integer,
    comments text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT mentorship_feedback_rating_check CHECK ((rating >= 1 AND rating <= 5))
);
ALTER TABLE public.mentorship_feedback OWNER TO postgres;

CREATE TABLE IF NOT EXISTS public.mentorship_session_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    session_id uuid NOT NULL,
    submitted_by uuid NOT NULL,
    rating integer,
    topics_covered text[],
    action_items text,
    feedback_notes text,
    submitted_at timestamp with time zone DEFAULT now(),
    CONSTRAINT mentorship_session_feedback_rating_check CHECK ((rating >= 1 AND rating <= 5))
);
ALTER TABLE public.mentorship_session_feedback OWNER TO postgres;

CREATE TABLE IF NOT EXISTS public.mentorship_goals (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    mentorship_id uuid NOT NULL,
    goal_description text NOT NULL,
    goal_category text DEFAULT 'learning',
    created_by uuid NOT NULL,
    target_date date,
    status text DEFAULT 'not_started',
    progress_percentage integer DEFAULT 0,
    notes text,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT mentorship_goals_goal_category_check CHECK (goal_category = ANY(ARRAY['skill','career','project','learning'])),
    CONSTRAINT mentorship_goals_progress_percentage_check CHECK ((progress_percentage >= 0 AND progress_percentage <= 100)),
    CONSTRAINT mentorship_goals_status_check CHECK (status = ANY(ARRAY['not_started','in_progress','completed','cancelled']))
);
ALTER TABLE public.mentorship_goals OWNER TO postgres;

CREATE TABLE IF NOT EXISTS public.mentorship_progress (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    mentorship_id uuid NOT NULL,
    milestone_name text NOT NULL,
    description text,
    status text DEFAULT 'not_started',
    target_completion_date date,
    completed_at timestamp with time zone,
    notes text,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT mentorship_progress_status_check CHECK (status = ANY(ARRAY['not_started','in_progress','completed']))
);
ALTER TABLE public.mentorship_progress OWNER TO postgres;


-- ============================================================================
-- admin_impersonation_sessions policies (migration 20260721_000001 only
-- enables RLS; these policies must already exist so the table is not left
-- in the rls_enabled_no_policy state).
-- ============================================================================

DROP POLICY IF EXISTS admin_impersonation_sessions_tenant_select ON public.admin_impersonation_sessions;
DROP POLICY IF EXISTS admin_impersonation_sessions_tenant_insert ON public.admin_impersonation_sessions;
DROP POLICY IF EXISTS admin_impersonation_sessions_tenant_update ON public.admin_impersonation_sessions;
DROP POLICY IF EXISTS admin_impersonation_sessions_tenant_delete ON public.admin_impersonation_sessions;

CREATE POLICY admin_impersonation_sessions_tenant_select ON public.admin_impersonation_sessions
  FOR SELECT TO authenticated
  USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()));

CREATE POLICY admin_impersonation_sessions_tenant_insert ON public.admin_impersonation_sessions
  FOR INSERT TO authenticated
  WITH CHECK ((tenant_id = public.current_tenant_id()));

CREATE POLICY admin_impersonation_sessions_tenant_update ON public.admin_impersonation_sessions
  FOR UPDATE TO authenticated
  USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()))
  WITH CHECK ((tenant_id = public.current_tenant_id()));

CREATE POLICY admin_impersonation_sessions_tenant_delete ON public.admin_impersonation_sessions
  FOR DELETE TO authenticated
  USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()));


-- ============================================================================
-- Missing helper functions used by the 20260721_000000 migration
-- ============================================================================

CREATE OR REPLACE FUNCTION public.app_profile_is_rejected()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.approval_status::text = 'rejected'
  );
$$;
ALTER FUNCTION public.app_profile_is_rejected() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.app_profile_is_rejected() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_profile_is_rejected() TO authenticated, service_role;


CREATE OR REPLACE FUNCTION public.is_user_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT public.app_is_admin_of(p_user_id);
$$;
ALTER FUNCTION public.is_user_admin(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_user_admin(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_user_admin(uuid) TO authenticated, service_role;


CREATE OR REPLACE FUNCTION public.fc_is_admin()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(public.app_is_admin_of(auth.uid()), false);
$$;
ALTER FUNCTION public.fc_is_admin() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.fc_is_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fc_is_admin() TO authenticated, service_role;


CREATE OR REPLACE FUNCTION public.fc_is_admin(p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(public.app_is_admin_of(p_user_id), false);
$$;
ALTER FUNCTION public.fc_is_admin(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.fc_is_admin(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fc_is_admin(uuid) TO authenticated, service_role;


CREATE OR REPLACE FUNCTION public.is_member_of_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.group_members m
    WHERE m.group_id = p_group_id
      AND m.user_id = p_user_id
      AND m.status = 'active'
  );
$$;
ALTER FUNCTION public.is_member_of_group(uuid, uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_member_of_group(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_member_of_group(uuid, uuid) TO authenticated, service_role;


CREATE OR REPLACE FUNCTION public.is_group_admin(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT public.is_platform_admin(p_user_id)
    OR EXISTS (
      SELECT 1
      FROM public.group_members m
      WHERE m.group_id = p_group_id
        AND m.user_id = p_user_id
        AND m.role = 'admin'
        AND m.status = 'active'
    );
$$;
ALTER FUNCTION public.is_group_admin(uuid, uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_group_admin(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_group_admin(uuid, uuid) TO authenticated, service_role;


-- Harden is_user_blocked to also respect is_deleted while avoiding the
-- missing is_data_purged column.
CREATE OR REPLACE FUNCTION public.is_user_blocked(uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (NOT COALESCE(is_active, true))
    OR COALESCE(is_deleted, false),
    false
  )
  FROM public.profiles
  WHERE id = uid;
$$;
ALTER FUNCTION public.is_user_blocked(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_user_blocked(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_user_blocked(uuid) TO authenticated, service_role;

COMMIT;
