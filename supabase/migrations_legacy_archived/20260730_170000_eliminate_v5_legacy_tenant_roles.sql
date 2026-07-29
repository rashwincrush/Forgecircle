BEGIN;

-- 1. Mark the six eliminated tenant roles as non-selectable tenant roles.
--    They remain in the catalog as personas/capabilities (mentor, recruiter)
--    or statuses (viewer) to satisfy the role_catalog check constraint and
--    keep historical entitlements resolvable.
UPDATE public.role_catalog
SET is_tenant_role = false,
    is_persona = true
WHERE name IN ('moderator','staff','faculty','recruiter','mentor','viewer');

-- 2. Re-map existing 'viewer' tenant memberships to canonical v5 roles.
--    - is_employer=true  -> employer
--    - is_mentor=true    -> alumni (mentor is a profile capability, not a role)
--    - graduation_year >= current year or null -> student
--    - graduation_year < current year and not null -> alumni
UPDATE public.tenant_memberships tm
SET tenant_role = CASE
  WHEN p.is_employer = true THEN 'employer'::tenant_role_enum
  WHEN p.is_mentor = true THEN 'alumni'::tenant_role_enum
  WHEN p.graduation_year >= EXTRACT(YEAR FROM CURRENT_DATE)::int THEN 'student'::tenant_role_enum
  WHEN p.graduation_year IS NOT NULL THEN 'alumni'::tenant_role_enum
  ELSE 'student'::tenant_role_enum
END
FROM public.profiles p
WHERE tm.user_id = p.id
  AND tm.tenant_role = 'viewer'
  AND tm.is_active = true;

COMMIT;
