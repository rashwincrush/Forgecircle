-- ============================================================================
-- P0: placement_officer access fix — is_admin_like(uuid) overload
-- ============================================================================
-- Date:       2026-07-14
-- Author:     Devin (FADOS council-reviewed)
-- Status:     WRITTEN — NOT YET APPLIED (awaiting Ashwin approval)
-- Risk:       LOW — one-line addition to an existing role-check function
-- Blast:      8 RLS policies across 8 tables (events, event_attendees,
--             event_feedback, event_rsvps, feature_catalog,
--             feature_dependencies, feature_role_permissions, packages)
-- Affected:   7 real placement_officer users in production
-- ============================================================================
-- ROOT CAUSE:
--   is_admin_like(uuid) checks role IN ('admin','super_admin') only.
--   The no-arg is_admin_like() overload has the same gap.
--   8 RLS policies call the uuid overload, blocking placement_officer from
--   reading events they don't organize, event_attendees, event_feedback,
--   event_rsvps, feature_catalog, feature_dependencies,
--   feature_role_permissions, and inactive packages.
--
-- FIX:
--   Add 'placement_officer' to the role check in BOTH overloads.
--   This is the smallest safe change — no structural changes, no new
--   functions, no policy rewrites.
--
-- VERIFICATION (run after applying):
--   SELECT pg_get_functiondef('is_admin_like(uuid)'::regprocedure);
--   -- Confirm body includes 'placement_officer'
--   SELECT polname FROM pg_policies WHERE qual ILIKE '%is_admin_like%';
--   -- Confirm 8 policies still reference the function
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Fix is_admin_like(uuid) overload — add placement_officer
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_admin_like(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(
    (
      select (p.role in ('admin','super_admin','placement_officer'))
             or coalesce(p.is_admin,false)
      from public.profiles p
      where p.id = p_user_id
    ),
    false
  );
$function$;

-- ----------------------------------------------------------------------------
-- 2. Fix is_admin_like() no-arg overload — add placement_officer for parity
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_admin_like()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(
    (
      select role in ('admin','super_admin','placement_officer')
      from public.profiles
      where id = auth.uid()
    ),
    false
  )
$function$;

-- ----------------------------------------------------------------------------
-- 3. Revoke anon execution on SECURITY DEFINER overload (P22 pattern)
-- ----------------------------------------------------------------------------
-- The no-arg is_admin_like() is SECURITY DEFINER — ensure anon can't execute.
-- The uuid overload is NOT SECURITY DEFINER (runs as caller) so it's safe.
REVOKE EXECUTE ON FUNCTION public.is_admin_like() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin_like() TO authenticated;

-- ----------------------------------------------------------------------------
-- 4. Verification block (run manually after applying)
-- ----------------------------------------------------------------------------
-- Confirm both overloads now include placement_officer:
-- SELECT pg_get_functiondef('is_admin_like(uuid)'::regprocedure);
-- SELECT pg_get_functiondef('is_admin_like()'::regprocedure);
--
-- Confirm a placement_officer would now pass the check:
-- SELECT is_admin_like('00000000-0000-0000-0000-000000000001'::uuid);
-- (replace with a real placement_officer profile id)
--
-- Confirm the 8 RLS policies still reference the function:
-- SELECT tablename, policyname FROM pg_policies
-- WHERE qual ILIKE '%is_admin_like%' ORDER BY tablename;
