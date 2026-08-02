-- Migration: SSOT Compatibility Layer — profiles.role + profiles.is_admin
-- Date: 2026-07-31
-- Purpose: Add backward-compatible `role` and `is_admin` columns to profiles
--          so 103+ functions referencing profiles.role and 131+ referencing
--          is_admin work without rewriting each function body.
--
-- Root cause: V2 auth migration removed `role` and `is_admin` from profiles,
-- replacing them with `primary_role` + membership tables. But 103+ RPC functions
-- still reference the old columns.
--
-- Strategy: Add real (writable) columns + sync trigger + backfill from memberships.
-- The canonical source remains `primary_role` + `platform_memberships`.
-- The `role` column is a derived compatibility shim.
--
-- Rollback:
--   ALTER TABLE public.profiles DROP COLUMN IF EXISTS role;
--   ALTER TABLE public.profiles DROP COLUMN IF EXISTS is_admin;
--   DROP TRIGGER IF EXISTS profiles_role_sync ON public.profiles;
--   DROP FUNCTION IF EXISTS public.sync_profiles_role();

-- ============================================================
-- Step 1: Add `role` column to profiles (text, nullable)
-- ============================================================
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS role text;

-- ============================================================
-- Step 2: Add `is_admin` column to profiles (boolean, default false)
-- ============================================================
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS is_admin boolean DEFAULT false;

-- ============================================================
-- Step 3: Backfill role from primary_role + memberships
-- ============================================================
-- First: copy primary_role where it exists
UPDATE public.profiles p
SET role = p.primary_role
WHERE p.primary_role IS NOT NULL AND p.role IS NULL;

-- Second: derive from platform_memberships for users with platform roles
UPDATE public.profiles p
SET role = (
  SELECT pm.platform_role::text
  FROM public.platform_memberships pm
  WHERE pm.user_id = p.id AND pm.is_active = true
  ORDER BY pm.granted_at DESC LIMIT 1
)
WHERE p.role IS NULL
  AND EXISTS (
    SELECT 1 FROM public.platform_memberships pm
    WHERE pm.user_id = p.id AND pm.is_active = true
  );

-- Third: derive from tenant_memberships for users with tenant roles
UPDATE public.profiles p
SET role = (
  SELECT tm.tenant_role::text
  FROM public.tenant_memberships tm
  WHERE tm.user_id = p.id AND tm.is_active = true
  ORDER BY tm.granted_at DESC LIMIT 1
)
WHERE p.role IS NULL
  AND EXISTS (
    SELECT 1 FROM public.tenant_memberships tm
    WHERE tm.user_id = p.id AND tm.is_active = true
  );

-- Fourth: default remaining nulls to 'alumni'
UPDATE public.profiles SET role = 'alumni' WHERE role IS NULL;

-- ============================================================
-- Step 4: Backfill is_admin from platform_memberships
-- ============================================================
UPDATE public.profiles p
SET is_admin = EXISTS (
  SELECT 1 FROM public.platform_memberships pm
  WHERE pm.user_id = p.id
    AND pm.is_active = true
    AND pm.platform_role IN ('platform_owner', 'platform_admin')
);

-- ============================================================
-- Step 5: Create sync trigger — keep role in sync with primary_role
-- ============================================================
CREATE OR REPLACE FUNCTION public.sync_profiles_role()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  -- When primary_role changes, update role to match
  IF NEW.primary_role IS DISTINCT FROM OLD.primary_role AND NEW.primary_role IS NOT NULL THEN
    NEW.role = NEW.primary_role;
  END IF;

  -- When role changes, update primary_role to match (bidirectional sync)
  IF NEW.role IS DISTINCT FROM OLD.role AND NEW.role IS NOT NULL THEN
    NEW.primary_role = NEW.role;
  END IF;

  -- Keep is_admin in sync
  NEW.is_admin = EXISTS (
    SELECT 1 FROM public.platform_memberships pm
    WHERE pm.user_id = NEW.id
      AND pm.is_active = true
      AND pm.platform_role IN ('platform_owner', 'platform_admin')
  );

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS profiles_role_sync ON public.profiles;
CREATE TRIGGER profiles_role_sync
BEFORE INSERT OR UPDATE ON public.profiles
FOR EACH ROW EXECUTE FUNCTION public.sync_profiles_role();

-- ============================================================
-- Step 6: Rewrite core helper functions to use primary_role
-- ============================================================

-- get_user_role(uuid) — canonical version using primary_role
CREATE OR REPLACE FUNCTION public.get_user_role(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT
    CASE
      WHEN EXISTS (
        SELECT 1 FROM public.platform_memberships pm
        WHERE pm.user_id = p_user_id
          AND pm.is_active = true
          AND pm.platform_role IN ('platform_owner', 'platform_admin')
      ) THEN 'admin'
      WHEN p.primary_role IS NULL THEN NULL
      WHEN p.primary_role::text = 'user' THEN 'alumni'
      ELSE p.primary_role::text
    END
  FROM public.profiles p
  WHERE p.id = p_user_id
$function$;

-- get_user_role() — no-arg version (uses auth.uid())
CREATE OR REPLACE FUNCTION public.get_user_role()
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT public.get_user_role(auth.uid())
$function$;

-- get_actor_role(uuid) — canonical version using primary_role
CREATE OR REPLACE FUNCTION public.get_actor_role(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT COALESCE(
    p.primary_role::text,
    (SELECT pm.platform_role::text FROM public.platform_memberships pm
     WHERE pm.user_id = p_user_id AND pm.is_active = true
     ORDER BY pm.granted_at DESC LIMIT 1),
    (SELECT tm.tenant_role::text FROM public.tenant_memberships tm
     WHERE tm.user_id = p_user_id AND tm.is_active = true
     ORDER BY tm.granted_at DESC LIMIT 1),
    'alumni'
  )
  FROM public.profiles p
  WHERE p.id = p_user_id
$function$;

-- get_user_role_safe(uuid) — canonical version using primary_role
CREATE OR REPLACE FUNCTION public.get_user_role_safe(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT COALESCE(p.primary_role::text, p.role::text) FROM public.profiles p WHERE p.id = p_user_id
$function$;

-- app_role_of(uuid) — canonical version using primary_role
CREATE OR REPLACE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT COALESCE(
    (SELECT p.primary_role::text FROM public.profiles p WHERE p.id = p_user_id),
    (SELECT pm.platform_role::text FROM public.platform_memberships pm
     WHERE pm.user_id = p_user_id AND pm.is_active = true
     ORDER BY pm.granted_at DESC LIMIT 1),
    (SELECT tm.tenant_role::text FROM public.tenant_memberships tm
     WHERE tm.user_id = p_user_id AND tm.is_active = true
     ORDER BY tm.granted_at DESC LIMIT 1),
    'alumni'
  )
$function$;

-- current_role_text(uuid) — canonical version using primary_role
CREATE OR REPLACE FUNCTION public.current_role_text(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
SET row_security TO 'off'
AS $function$
declare
  v_role text;
begin
  select COALESCE(p.primary_role::text, p.role::text) into v_role
  from public.profiles p
  where p.id = p_user_id;
  return coalesce(v_role, 'alumni');
end;
$function$;

-- ============================================================
-- Step 7: Rewrite key dashboard/admin RPCs that use p.role directly
-- ============================================================

-- get_dashboard_summary_for_user — replace role with primary_role
CREATE OR REPLACE FUNCTION public.get_dashboard_summary_for_user(p_user_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_target uuid := COALESCE(p_user_id, auth.uid());
  v_role   text;
  v_is_deleted boolean;
  v_summary jsonb;
BEGIN
  IF v_target IS NULL THEN
    RETURN jsonb_build_object('error', 'Not authenticated');
  END IF;

  SELECT COALESCE(primary_role::text, role::text), COALESCE(is_deleted, false)
  INTO v_role, v_is_deleted
  FROM public.profiles
  WHERE id = v_target;

  IF v_is_deleted OR v_role IS NULL THEN
    RETURN jsonb_build_object('error', 'User not found or deleted');
  END IF;

  v_summary := jsonb_build_object(
    'role', v_role,
    'total_alumni', (SELECT count(*)::int FROM public.profiles p WHERE COALESCE(p.primary_role, p.role) = 'alumni' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'total_students', (SELECT count(*)::int FROM public.profiles p WHERE COALESCE(p.primary_role, p.role) = 'student' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'total_employers', (SELECT count(*)::int FROM public.profiles p WHERE COALESCE(p.primary_role, p.role) = 'employer' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'total_users', (SELECT count(*)::int FROM public.profiles p WHERE COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true AND p.approval_status = 'approved'),
    'pending_approvals', (SELECT count(*)::int FROM public.profiles p WHERE p.approval_status = 'pending' AND COALESCE(p.is_deleted, false) = false),
    'security_alerts', (SELECT count(*)::int FROM public.system_alerts sa WHERE COALESCE(sa.is_resolved, false) = false),
    'active_mentors', (SELECT count(*)::int FROM public.mentor_profiles mp WHERE mp.is_accepting_mentees = true),
    'total_companies', (SELECT count(*)::int FROM public.companies c WHERE COALESCE(c.is_deleted, false) = false),
    'active_drives', (SELECT count(*)::int FROM public.placement_drives pd WHERE pd.status = 'open' AND COALESCE(pd.is_deleted, false) = false),
    'placement_outcomes', (SELECT count(*)::int FROM public.placement_drives pd WHERE pd.status = 'closed' AND COALESCE(pd.is_deleted, false) = false),
    'job_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target),
    'my_connections', (SELECT count(*)::int FROM public.connections c WHERE (c.requester_id = v_target OR c.recipient_id = v_target) AND c.status = 'accepted'),
    'upcoming_events', (SELECT count(*)::int FROM public.events e WHERE e.start_date >= CURRENT_DATE AND e.is_published = true AND e.approval_status = 'approved'),
    'active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.is_active = true AND j.is_approved = true),
    'unread_messages', (SELECT count(*)::int FROM public.messages m WHERE m.recipient_id = v_target AND m.read_at IS NULL)
  );

  -- Add role-specific data
  v_summary := v_summary || jsonb_build_object(
    'role_data', CASE
      WHEN v_role = 'employer' THEN jsonb_build_object(
        'my_active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.created_by = v_target AND j.is_active = true),
        'my_total_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target),
        'has_company_profile', EXISTS(SELECT 1 FROM public.companies c WHERE c.created_by = v_target AND COALESCE(c.is_deleted, false) = false)
      )
      WHEN v_role IN ('student', 'alumni') THEN jsonb_build_object(
        'my_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target),
        'my_pending_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target AND ja.status = 'pending')
      )
      ELSE jsonb_build_object()
    END
  );

  -- Add upcoming events list
  v_summary := v_summary || jsonb_build_object(
    'upcoming_events_list',
    COALESCE(
      (SELECT jsonb_agg(jsonb_build_object('id', e.id, 'title', e.title, 'start_date', e.start_date, 'start_time', e.start_at, 'location', e.location, 'event_type', e.event_type) ORDER BY e.start_date ASC, e.start_at ASC)
       FROM (SELECT id, title, start_date, start_at, location, event_type FROM public.events WHERE start_date >= CURRENT_DATE AND is_published = true AND approval_status = 'approved' ORDER BY start_date ASC, start_at ASC LIMIT 3) e),
      '[]'::jsonb
    )
  );

  -- Add recent jobs list
  v_summary := v_summary || jsonb_build_object(
    'recent_jobs',
    COALESCE(
      (SELECT jsonb_agg(jsonb_build_object('id', j.id, 'title', j.title, 'company_name', COALESCE(c.name, j.company_name), 'location', j.location, 'salary_range', CASE WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN j.salary_min::text || ' - ' || j.salary_max::text WHEN j.salary_min IS NOT NULL THEN 'From ' || j.salary_min::text ELSE 'Not specified' END, 'created_at', j.created_at) ORDER BY j.created_at DESC)
       FROM (SELECT id, title, company_id, company_name, location, salary_min, salary_max, created_at FROM public.jobs WHERE is_active = true AND is_approved = true ORDER BY created_at DESC LIMIT 3) j
       LEFT JOIN public.companies c ON c.id = j.company_id),
      '[]'::jsonb
    )
  );

  RETURN v_summary;
END;
$function$;

-- ============================================================
-- Step 8: Create profiles_with_roles view
-- ============================================================
CREATE OR REPLACE VIEW public.profiles_with_roles AS
SELECT
  p.*,
  COALESCE(
    p.primary_role,
    pm.platform_role::text,
    tm.tenant_role::text,
    p.role
  ) as effective_role
FROM public.profiles p
LEFT JOIN LATERAL (
  SELECT platform_role FROM public.platform_memberships pm
  WHERE pm.user_id = p.id AND pm.is_active = true
  ORDER BY pm.granted_at DESC LIMIT 1
) pm ON true
LEFT JOIN LATERAL (
  SELECT tenant_role FROM public.tenant_memberships tm
  WHERE tm.user_id = p.id AND tm.is_active = true
  ORDER BY tm.granted_at DESC LIMIT 1
) tm ON true;

-- Grant access to the view
GRANT SELECT ON public.profiles_with_roles TO authenticated, anon;

-- ============================================================
-- Step 9: Add current_mentees_count to mentors
-- ============================================================
ALTER TABLE public.mentors ADD COLUMN IF NOT EXISTS current_mentees_count integer DEFAULT 0;

-- Backfill current_mentees_count
UPDATE public.mentors m
SET current_mentees_count = (
  SELECT count(*) FROM public.mentorship_relationships mr
  WHERE mr.mentor_id = m.id AND mr.status = 'active'
);

-- ============================================================
-- Step 10: Reload PostgREST schema cache
-- ============================================================
NOTIFY pgrst, 'reload schema';

-- ============================================================
-- Verification queries (run after migration)
-- ============================================================
-- SELECT count(*) FROM public.profiles WHERE role IS NOT NULL;  -- should be 88
-- SELECT count(*) FROM public.profiles WHERE is_admin = true;   -- should be 23
-- SELECT count(*) FROM public.profiles_with_roles;              -- should be 88
-- SELECT * FROM public.profiles WHERE id = '168e6f91-f499-4449-bfad-28aad43080d7'; -- platform.owner should have role='platform_owner'
