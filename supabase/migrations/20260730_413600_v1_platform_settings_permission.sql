-- Migration: Add platform.settings.manage permission and grant to platform roles
-- Date: 2026-07-30

BEGIN;

INSERT INTO public.permission_catalog (name, display_name, description, is_platform_level)
VALUES ('platform.settings.manage', 'Manage Platform Settings', 'Manage global platform settings and defaults.', true)
ON CONFLICT (name) DO NOTHING;

WITH perm AS (
  SELECT id FROM public.permission_catalog WHERE name = 'platform.settings.manage'
),
roles AS (
  SELECT id FROM public.role_catalog WHERE name IN ('platform_owner', 'platform_admin', 'implementation_officer')
)
INSERT INTO public.role_permissions (role_id, permission_id, tenant_id)
SELECT r.id, p.id, '00000000-0000-0000-0000-000000000001'::uuid
FROM roles r
CROSS JOIN perm p
ON CONFLICT (role_id, permission_id) DO NOTHING;

COMMIT;
