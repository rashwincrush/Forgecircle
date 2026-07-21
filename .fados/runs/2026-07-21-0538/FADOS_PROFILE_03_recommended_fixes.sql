-- =============================================================================
-- FADOS_PROFILE_03 Recommended Fixes — Profile Backend / DB / RLS Audit
-- Run ID: 2026-07-21-0538
-- Project: ForgeCircle (PROJ-FORGECIRCLE)
--
-- DO NOT APPLY WITHOUT APPROVAL.
-- This script consolidates DDL recommendations from FADOS_PROFILE_03_DB_RLS_AUDIT.md
-- Targets: P0-1, P1-1, P1-2, P1-3, P1-4, P2-1, P2-2, P2-3
--
-- Verify after applying with supabase/scripts/db_health_check.sql via execute_sql.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- P0-1: Make is_admin_like(uuid) SECURITY DEFINER + row_security=off
--       It is used by the RESTRICTIVE RLS policy on profile_field_templates.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_admin_like(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
SET row_security = 'off'
AS $$
  SELECT COALESCE(
    (SELECT (p.role IN ('admin', 'super_admin', 'placement_officer'))
              OR COALESCE(p.is_admin, false)
     FROM public.profiles p
     WHERE p.id = p_user_id),
    false
  );
$$;

REVOKE EXECUTE ON FUNCTION public.is_admin_like(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin_like(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- P1-1: Make is_admin_or_super_admin_or_service() SECURITY DEFINER + row_security=off
--       It guards the profile_approval_log ALL policy.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_admin_or_super_admin_or_service()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'auth', 'extensions'
SET row_security = 'off'
AS $function$
DECLARE
  has_jwt boolean;
  v_role text;
BEGIN
  has_jwt := current_setting('request.jwt.claims', true) IS NOT NULL;
  IF NOT has_jwt THEN
    RETURN true;
  END IF;

  BEGIN
    IF auth.role() = 'service_role' THEN
      RETURN true;
    END IF;
  EXCEPTION WHEN undefined_function THEN
  END;

  SELECT p.role::text INTO v_role
  FROM public.profiles p
  WHERE p.id = auth.uid();

  RETURN coalesce(v_role, '') IN ('admin', 'super_admin');
END
$function$;

REVOKE EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- P1-2: Drop duplicate foreign keys
-- -----------------------------------------------------------------------------
ALTER TABLE public.profile_approval_audit
  DROP CONSTRAINT IF EXISTS profile_approval_audit_admin_fk;

ALTER TABLE public.profile_approval_audit
  DROP CONSTRAINT IF EXISTS profile_approval_audit_profile_fk;

-- Keep profiles_degree_fk (ON DELETE SET NULL) over profiles_degree_code_fkey.
ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_degree_code_fkey;

-- -----------------------------------------------------------------------------
-- P1-3: Validate NOT VALID constraints
--       Run a data-quality check first; fix or delete violating rows if validation fails.
-- -----------------------------------------------------------------------------
ALTER TABLE public.profiles VALIDATE CONSTRAINT chk_avatar_url_length;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_role_check;

-- -----------------------------------------------------------------------------
-- P1-4 / P2-2: Drop duplicate / redundant indexes
--       resume_profiles_user_idx duplicates idx_resume_profiles_user_id.
--       profiles_id_idx duplicates profiles_pkey.
--       mentor_availability_mentor_id_idx is outside core profile scope but part
--       of the duplicate_index gate; drop to satisfy db_health_check.sql.
-- -----------------------------------------------------------------------------
DROP INDEX IF EXISTS public.resume_profiles_user_idx;
DROP INDEX IF EXISTS public.profiles_id_idx;
DROP INDEX IF EXISTS public.mentor_availability_mentor_id_idx;

-- -----------------------------------------------------------------------------
-- P2-1: Drop redundant / overlapping CHECK constraints on profiles
-- -----------------------------------------------------------------------------
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_avatar_source_check;     -- keep avatar_source_valid
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_approval_status_valid;   -- keep approval_status_valid
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS valid_digest_preference;          -- conflicts with profiles_digest_preference_check
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS chk_email_lower_no_co;            -- covered by chk_email_lower + chk_email_not_co
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS valid_role;                       -- covered by profiles_role_check

-- -----------------------------------------------------------------------------
-- P2-3: Force RLS on profile tables for owner-bypass consistency
-- -----------------------------------------------------------------------------
ALTER TABLE public.profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_achievements FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_degrees FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_views FORCE ROW LEVEL SECURITY;
ALTER TABLE public.resume_profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.mentee_profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_approval_audit FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_approval_log FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_bookmarks FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_field_templates FORCE ROW LEVEL SECURITY;

-- -----------------------------------------------------------------------------
-- Optional P2-4: Harden app_role_of for anonymous callers.
-- Only run this if public directory access by unauthenticated users is NOT intended.
-- If run, also update profiles_select_public to add an explicit anon policy.
-- -----------------------------------------------------------------------------
-- CREATE OR REPLACE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid())
-- RETURNS text
-- LANGUAGE sql
-- STABLE
-- SECURITY DEFINER
-- SET search_path = 'public', 'pg_temp'
-- SET row_security = 'off'
-- AS $$
--   SELECT CASE
--     WHEN p_user_id IS NULL THEN NULL
--     ELSE (SELECT p.role::text FROM public.profiles p WHERE p.id = p_user_id)
--   END;
-- $$;

COMMIT;

-- =============================================================================
-- Post-apply verification (run separately via execute_sql)
-- =============================================================================
-- \i supabase/scripts/db_health_check.sql
