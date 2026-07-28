-- Migration: add_admin_console_access_to_institute_owner
-- Date: 2026-07-28
-- Description: Add admin.console.access permission to institute_owner role
-- Applied via: Supabase MCP apply_migration
-- Verification: role_permission_matrix_tests.sql Test 2a now returns true

INSERT INTO public.role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name = 'institute_owner'
  AND pc.name = 'admin.console.access'
ON CONFLICT (role_id, permission_id) DO NOTHING;
