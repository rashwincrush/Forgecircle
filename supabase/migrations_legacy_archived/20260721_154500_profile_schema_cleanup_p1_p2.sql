-- =============================================================================
-- Migration: CIRCLE-27 Profile schema cleanup — P1/P2 DB/RLS items
-- Date: 2026-07-21
-- Scope: Remove duplicate FKs/indexes, validate NOT VALID constraints, drop
--        redundant CHECK constraints, and FORCE RLS on profile tables.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- P1-2: Drop duplicate foreign keys (keep the constraints with richer actions)
-- -----------------------------------------------------------------------------
ALTER TABLE public.profile_approval_audit
  DROP CONSTRAINT IF EXISTS profile_approval_audit_admin_id_fkey;

ALTER TABLE public.profile_approval_audit
  DROP CONSTRAINT IF EXISTS profile_approval_audit_profile_id_fkey;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_degree_code_fkey;

-- -----------------------------------------------------------------------------
-- P1-3: Validate NOT VALID constraints (violations checked upstream; both 0)
-- -----------------------------------------------------------------------------
ALTER TABLE public.profiles VALIDATE CONSTRAINT chk_avatar_url_length;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_role_check;

-- -----------------------------------------------------------------------------
-- P1-4 / P2-2: Drop duplicate / redundant indexes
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
