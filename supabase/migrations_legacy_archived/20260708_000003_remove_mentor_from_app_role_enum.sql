-- ============================================================================
-- Remove 'mentor' from app_role_enum
-- Reason: 'mentor' role is unused (0 users), not in frontend roles.js, and
--   the mentorship feature uses alumni users via a separate mentors table.
-- Approach: Postgres does not support ALTER TYPE DROP VALUE. Direct
--   pg_enum deletion requires superuser access (unavailable on Supabase
--   managed platform). Full type recreation would require dropping 155+
--   functions, 11 views, and 91 RLS policies — too risky.
--   Instead, we rename the value to '_deprecated_mentor' so it is no longer
--   usable by application code, and update the CHECK constraint to exclude it.
-- Applied: 2026-07-08 via forgecircle_supabase MCP
-- ============================================================================

-- Step 1: Rename the enum value (safe, no dependency drops needed)
ALTER TYPE public.app_role_enum RENAME VALUE 'mentor' TO '_deprecated_mentor';

-- Step 2: Drop the old CHECK constraint that included 'mentor'
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_role_check;

-- Step 3: Add back the CHECK constraint without 'mentor' (NOT VALID to avoid full table scan)
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_role_check
  CHECK ((role)::text = ANY (ARRAY[
    'student'::text, 'alumni'::text, 'employer'::text,
    'admin'::text, 'super_admin'::text, 'placement_officer'::text
  ])) NOT VALID;
