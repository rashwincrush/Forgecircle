-- ============================================================================
-- Rollback: Restore 'mentor' to app_role_enum
-- Reverses: 20260708_000003_remove_mentor_from_app_role_enum.sql
-- ============================================================================

-- Step 1: Rename the value back
ALTER TYPE public.app_role_enum RENAME VALUE '_deprecated_mentor' TO 'mentor';

-- Step 2: Drop the updated CHECK constraint
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_role_check;

-- Step 3: Restore the original CHECK constraint that included 'mentor'
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_role_check
  CHECK ((role)::text = ANY (ARRAY[
    'student'::text, 'alumni'::text, 'employer'::text,
    'admin'::text, 'super_admin'::text, 'mentor'::text,
    'placement_officer'::text
  ])) NOT VALID;
