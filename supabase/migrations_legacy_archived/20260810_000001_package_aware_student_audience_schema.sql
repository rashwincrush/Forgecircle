-- Migration: 20260810_000001_package_aware_student_audience_schema
-- Purpose: Add package-aware "allow students" audience gating for events, groups,
--          and jobs. Includes package metadata flags and helper functions used
--          by creation RPCs, listing views, and RLS policies in follow-up migrations.

-- 1. Mark which packages expose the allow_students option.
--    - alumni_connect and complete_campus support the toggle (both alumni and students).
--    - placements is student-only, so the toggle is hidden and all content is
--      effectively open to students.
UPDATE public.packages
SET metadata = jsonb_set(
  COALESCE(metadata, '{}'::jsonb),
  '{supports_student_audience}',
  'true'::jsonb,
  true
)
WHERE package_key IN ('alumni_connect', 'complete_campus');

UPDATE public.packages
SET metadata = jsonb_set(
  COALESCE(metadata, '{}'::jsonb),
  '{supports_student_audience}',
  'false'::jsonb,
  true
)
WHERE package_key = 'placements';

-- 2. Add the audience toggle column to the three content tables.
ALTER TABLE public.events ADD COLUMN IF NOT EXISTS allow_students boolean NOT NULL DEFAULT false;
ALTER TABLE public.groups ADD COLUMN IF NOT EXISTS allow_students boolean NOT NULL DEFAULT false;
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS allow_students boolean NOT NULL DEFAULT false;

-- 3. Helper: does the active base package support the allow_students option?
CREATE OR REPLACE FUNCTION public.is_package_supporting_student_audience()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT COALESCE(
    (SELECT (p.metadata->>'supports_student_audience')::boolean
     FROM public.tenant_entitlements te
     JOIN public.packages p ON p.id = te.package_id
     WHERE te.tenant_id = public.current_tenant_id()
       AND te.is_active = true
       AND (te.expires_at IS NULL OR te.expires_at > now())
       AND p.package_type = 'base'
       AND p.is_active = true
     LIMIT 1),
    true  -- default to supporting the option for unknown packages
  );
$$;

-- 4. Helper: current base package key for the active tenant.
CREATE OR REPLACE FUNCTION public.current_tenant_package_key()
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT p.package_key
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.tenant_id = public.current_tenant_id()
    AND te.is_active = true
    AND (te.expires_at IS NULL OR te.expires_at > now())
    AND p.package_type = 'base'
    AND p.is_active = true
  LIMIT 1;
$$;

-- 5. Helper: is a piece of content visible to the current student user?
--    - Content must be approved and published/active.
--    - If the package does not support the allow_students option (placements),
--      all approved content is visible to students.
--    - If the package does support the option (alumni_connect, complete_campus),
--      the content must also have allow_students = true.
CREATE OR REPLACE FUNCTION public.is_content_visible_to_student(
  p_allow_students boolean,
  p_is_approved boolean,
  p_is_published boolean DEFAULT true
)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT
    COALESCE(p_is_published, true) = true
    AND COALESCE(p_is_approved, false) = true
    AND (
      NOT public.is_package_supporting_student_audience()
      OR COALESCE(p_allow_students, false) = true
    );
$$;

-- 6. Helper: is the current caller a student?
--    Used in views and RLS to apply student-specific filters.
CREATE OR REPLACE FUNCTION public.current_user_is_student()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT public.app_role_of(auth.uid()) = 'student';
$$;
