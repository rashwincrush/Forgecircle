-- P0-6: Add missing platform.settings.manage permission
-- Applied via MCP apply_migration on 2026-07-30
-- Verification: PASS (platform_settings_manage_exists=1)

INSERT INTO public.permission_catalog (name, description, category, is_platform_level, is_tenant_level, is_feature_use, is_lifecycle)
VALUES (
  'platform.settings.manage',
  'Manage platform-wide settings (SMTP, storage, feature flags, etc.)',
  'platform',
  true,
  false,
  false,
  false
)
ON CONFLICT (name) DO NOTHING;

-- Map the permission to platform_owner and platform_admin roles
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM public.role_catalog r
CROSS JOIN public.permission_catalog p
WHERE r.name IN ('platform_owner', 'platform_admin')
  AND p.name = 'platform.settings.manage'
  AND r.is_deprecated = false
ON CONFLICT (role_id, permission_id) DO NOTHING;
