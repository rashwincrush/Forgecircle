-- Minimal permission/entitlement seed to make the login smoke E2E pass.
-- Adds role_catalog, permission_catalog, and role_permissions rows for
-- the default tenant so get_app_context() returns access:dashboard for all
-- canonical user roles.

INSERT INTO public.permission_catalog (name, display_name, description, is_platform_level)
VALUES
  ('access:dashboard', 'Access Dashboard', 'Can access role-specific dashboard', false),
  ('platform.tenants.manage', 'Manage Platform Tenants', 'Platform-level tenant management', true),
  ('platform.users.invite', 'Invite Platform Users', 'Platform-level user invitations', true),
  ('tenant.members.manage', 'Manage Tenant Members', 'Tenant-level member management', false),
  ('tenant.members.assign_admin', 'Assign Tenant Admin', 'Can assign tenant admin role', false),
  ('tenant.content.moderate', 'Moderate Tenant Content', 'Tenant content moderation', false)
ON CONFLICT (name) DO NOTHING;

INSERT INTO public.role_catalog (name, display_name, description, layer, is_platform_role, is_tenant_role, is_persona, priority)
VALUES
  ('alumni', 'Alumni', 'Alumni user', 'tenant', false, true, false, 100),
  ('student', 'Student', 'Student user', 'tenant', false, true, false, 100),
  ('employer', 'Employer', 'Employer/Recruiter', 'tenant', false, true, false, 100),
  ('admin', 'Admin', 'Tenant admin', 'tenant', false, true, false, 80),
  ('tenant_admin', 'Tenant Admin', 'Tenant admin', 'tenant', false, true, false, 80),
  ('placement_officer', 'Placement Officer', 'Placement officer', 'tenant', false, true, false, 90),
  ('super_admin', 'Super Admin', 'Super admin / institute owner', 'platform', true, false, false, 10),
  ('platform_owner', 'Platform Owner', 'Platform owner', 'platform', true, false, false, 10),
  ('platform_admin', 'Platform Admin', 'Platform admin', 'platform', true, false, false, 20)
ON CONFLICT (name) DO NOTHING;

DO $$
DECLARE
  v_default_tenant uuid := '00000000-0000-0000-0000-000000000001';
BEGIN
  -- Map every role to access:dashboard
  INSERT INTO public.role_permissions (role_id, permission_id, tenant_id)
  SELECT rc.id, pc.id, v_default_tenant
  FROM public.role_catalog rc
  CROSS JOIN public.permission_catalog pc
  WHERE pc.name = 'access:dashboard'
  ON CONFLICT (role_id, permission_id) DO NOTHING;

  -- Admin/super_admin management permissions
  INSERT INTO public.role_permissions (role_id, permission_id, tenant_id)
  SELECT rc.id, pc.id, v_default_tenant
  FROM public.role_catalog rc
  CROSS JOIN public.permission_catalog pc
  WHERE rc.name IN ('admin', 'tenant_admin', 'super_admin', 'platform_owner', 'platform_admin')
    AND pc.name IN ('platform.tenants.manage', 'platform.users.invite', 'tenant.members.manage', 'tenant.members.assign_admin', 'tenant.content.moderate')
  ON CONFLICT (role_id, permission_id) DO NOTHING;
END $$;
