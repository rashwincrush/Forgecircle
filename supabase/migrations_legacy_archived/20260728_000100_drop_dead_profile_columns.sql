-- ============================================================
-- Drop dead profile columns
-- ============================================================
-- is_placement_officer, is_recruiter, and persona are legacy
-- capability/classification columns. The canonical authorization
-- model uses role_catalog, tenant_memberships, platform_memberships,
-- and permission_catalog. No function, RLS policy, view, or active
-- frontend code references these columns.
-- ============================================================

ALTER TABLE public.profiles
  DROP COLUMN IF EXISTS is_placement_officer,
  DROP COLUMN IF EXISTS is_recruiter,
  DROP COLUMN IF EXISTS persona;
