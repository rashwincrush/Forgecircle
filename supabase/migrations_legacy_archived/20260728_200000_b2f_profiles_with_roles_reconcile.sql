-- ============================================================================
-- B2F Fix Mode — Layer 1 reconciliation
-- 2026-07-28
--
-- Re-create public.profiles_with_roles to align with the V2 SSOT cutover.
--
-- Before the cutover, the view used:
--   - profiles.role / profiles.is_admin (dropped)
--   - tenant_memberships.role (renamed to tenant_role)
--
-- After the cutover, effective_role is derived from:
--   1. The user's active platform_membership (highest role: platform_owner)
--   2. The user's default active tenant_membership.tenant_role
--   3. Falls back to 'student' if neither exists.
--
-- The view is created WITH (security_invoker = 'on') so the caller's RLS
-- policies on profiles and membership tables continue to apply.
-- ============================================================================

BEGIN;

DROP VIEW IF EXISTS public.profiles_with_roles;

CREATE OR REPLACE VIEW public.profiles_with_roles
WITH (security_invoker = 'on')
AS
SELECT
  p.*,
  COALESCE(
    (SELECT pm.platform_role::text
     FROM public.platform_memberships pm
     WHERE pm.user_id = p.id
       AND pm.is_active = true
     ORDER BY CASE pm.platform_role WHEN 'platform_owner' THEN 0 WHEN 'platform_admin' THEN 1 ELSE 2 END
     LIMIT 1),
    (SELECT tm.tenant_role::text
     FROM public.tenant_memberships tm
     WHERE tm.user_id = p.id
       AND tm.is_active = true
       AND tm.is_default = true
     LIMIT 1),
    'student'
  ) AS effective_role
FROM public.profiles p
WHERE p.is_deleted = false;


ALTER VIEW public.profiles_with_roles OWNER TO "postgres";


COMMENT ON VIEW public.profiles_with_roles IS
  'B2F Fix Mode: profiles with an effective_role derived from the active platform/tenant membership hierarchy after the V2 SSOT cutover.';


GRANT SELECT ON public.profiles_with_roles TO "authenticated";
GRANT SELECT ON public.profiles_with_roles TO "anon";


COMMIT;
