-- RCA-Eagle fix: Align fc_is_placement_officer() with frontend isPlacementStaff check.
--
-- The frontend AuthContext PLACEMENT_STAFF_PERMISSIONS now checks 5 permissions:
--   placement_drives.manage, placement_reports.view, company.crm.manage,
--   tenant.placement.manage, access:all
--
-- The backend fc_is_placement_officer() only checked placement_drives.manage.
-- This caused users with placement_reports.view or company.crm.manage (but NOT
-- placement_drives.manage) to fail backend RLS checks despite passing frontend checks.
--
-- Also update fc_is_placement_staff() to call fc_is_placement_officer() (already does
-- via composition: fc_is_admin() OR fc_is_super_admin() OR fc_is_placement_officer()).
-- Since fc_is_admin() and fc_is_super_admin() already cover access:all users, the
-- expanded fc_is_placement_officer() now covers the remaining 4 placement permissions.

CREATE OR REPLACE FUNCTION public.fc_is_placement_officer(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT
    has_any_tenant_permission_for_user(p_user_id, 'placement_drives.manage')
    OR has_any_tenant_permission_for_user(p_user_id, 'placement_reports.view')
    OR has_any_tenant_permission_for_user(p_user_id, 'company.crm.manage')
    OR has_any_tenant_permission_for_user(p_user_id, 'tenant.placement.manage')
    OR has_any_tenant_permission_for_user(p_user_id, 'access:all');
$$;

-- Verify: the function should now return true for users with any of the 5 permissions.
-- Note: fc_is_placement_staff() = fc_is_admin() OR fc_is_super_admin() OR fc_is_placement_officer()
-- This already covers access:all via fc_is_admin(), but the expanded fc_is_placement_officer()
-- provides defense-in-depth for the non-admin placement permissions.
