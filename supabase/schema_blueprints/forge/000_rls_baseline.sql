-- =============================================================================
-- ForgeCircle forge Schema — RLS Baseline
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
--
-- RLS policies for the core tables defined in 000_bootstrap_core.sql.
-- Every table gets an explicit disposition:
--   - RLS enabled with policies
--   - RLS intentionally not applicable (documented why)
--   - Service-only table with no direct app grants
--
-- Every FOR ALL policy contains BOTH USING and WITH CHECK.
-- All policies use canonical permission helpers, never direct role checks.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Idempotency: drop existing policies on core tables before recreating
-- -----------------------------------------------------------------------------

DO $$
DECLARE
  pol record;
BEGIN
  FOR pol IN
    SELECT policyname, tablename
    FROM pg_policies
    WHERE schemaname = 'forge'
      AND tablename IN (
        'tenants','profiles','platform_memberships','tenant_memberships',
        'role_catalog','permission_catalog','role_permissions','feature_catalog',
        'feature_permission_requirements','packages','package_features','tenant_entitlements',
        'module_catalog','tenant_module_entitlements','audit_events','support_access_sessions'
      )
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON forge.%I', pol.policyname, pol.tablename);
  END LOOP;
END $$;

-- -----------------------------------------------------------------------------
-- Enable RLS on all core tables
-- -----------------------------------------------------------------------------

alter table forge.tenants enable row level security;
alter table forge.profiles enable row level security;
alter table forge.platform_memberships enable row level security;
alter table forge.tenant_memberships enable row level security;
alter table forge.role_catalog enable row level security;
alter table forge.permission_catalog enable row level security;
alter table forge.role_permissions enable row level security;
alter table forge.feature_catalog enable row level security;
alter table forge.feature_permission_requirements enable row level security;
alter table forge.packages enable row level security;
alter table forge.package_features enable row level security;
alter table forge.tenant_entitlements enable row level security;
alter table forge.module_catalog enable row level security;
alter table forge.tenant_module_entitlements enable row level security;
alter table forge.audit_events enable row level security;
alter table forge.support_access_sessions enable row level security;

-- -----------------------------------------------------------------------------
-- Catalog tables: read-only for authenticated, write only for platform admins
-- -----------------------------------------------------------------------------

-- role_catalog: all authenticated can read, only platform owners can write
create policy role_catalog_select on forge.role_catalog
  for select to authenticated
  using (true);

create policy role_catalog_platform_write on forge.role_catalog
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

-- permission_catalog: all authenticated can read, only platform owners can write
create policy permission_catalog_select on forge.permission_catalog
  for select to authenticated
  using (true);

create policy permission_catalog_platform_write on forge.permission_catalog
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

-- role_permissions: all authenticated can read, only platform owners can write
create policy role_permissions_select on forge.role_permissions
  for select to authenticated
  using (true);

create policy role_permissions_platform_write on forge.role_permissions
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

-- feature_catalog: all authenticated can read, only platform admins can write
create policy feature_catalog_select on forge.feature_catalog
  for select to authenticated
  using (is_active = true);

create policy feature_catalog_platform_write on forge.feature_catalog
  for all to authenticated
  using (forge.has_platform_permission('platform.packages.manage'))
  with check (forge.has_platform_permission('platform.packages.manage'));

-- feature_permission_requirements: all authenticated can read, only platform admins
create policy feature_permission_requirements_select on forge.feature_permission_requirements
  for select to authenticated
  using (true);

create policy feature_permission_requirements_platform_write on forge.feature_permission_requirements
  for all to authenticated
  using (forge.has_platform_permission('platform.packages.manage'))
  with check (forge.has_platform_permission('platform.packages.manage'));

-- packages: all authenticated can read, only platform admins can write
create policy packages_select on forge.packages
  for select to authenticated
  using (is_active = true);

create policy packages_platform_write on forge.packages
  for all to authenticated
  using (forge.has_platform_permission('platform.packages.manage'))
  with check (forge.has_platform_permission('platform.packages.manage'));

-- package_features: all authenticated can read, only platform admins can write
create policy package_features_select on forge.package_features
  for select to authenticated
  using (true);

create policy package_features_platform_write on forge.package_features
  for all to authenticated
  using (forge.has_platform_permission('platform.packages.manage'))
  with check (forge.has_platform_permission('platform.packages.manage'));

-- module_catalog: all authenticated can read, only platform admins can write
create policy module_catalog_select on forge.module_catalog
  for select to authenticated
  using (is_active = true);

create policy module_catalog_platform_write on forge.module_catalog
  for all to authenticated
  using (forge.has_platform_permission('platform.packages.manage'))
  with check (forge.has_platform_permission('platform.packages.manage'));

-- -----------------------------------------------------------------------------
-- Tenants: platform admins can see all, tenant members can see their own
-- -----------------------------------------------------------------------------

create policy tenants_select on forge.tenants
  for select to authenticated
  using (
    forge.fc_is_tenant_member(id)
    or forge.has_platform_permission('platform.tenants.manage')
    or forge.has_platform_permission('platform.support.access')
  );

create policy tenants_platform_write on forge.tenants
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

-- -----------------------------------------------------------------------------
-- Profiles: restrictive tenant baseline plus narrower permissive access
-- -----------------------------------------------------------------------------

create policy profiles_tenant_scope_restrictive on forge.profiles
  as restrictive
  for all to authenticated
  using (
    forge.fc_is_tenant_member(tenant_id)
    or forge.fc_has_active_support_access(tenant_id, 'metadata')
    or forge.has_platform_permission('platform.tenants.manage')
  )
  with check (
    forge.fc_is_tenant_member(tenant_id)
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy profiles_select_own on forge.profiles
  for select to authenticated
  using (id = (select auth.uid() as uid));

create policy profiles_insert_own on forge.profiles
  for insert to authenticated
  with check (id = (select auth.uid() as uid));

create policy profiles_update_own_safe on forge.profiles
  for update to authenticated
  using (id = (select auth.uid() as uid))
  with check (id = (select auth.uid() as uid) and tenant_id = forge.current_tenant_id());

-- -----------------------------------------------------------------------------
-- Platform memberships: platform owners/admins only
-- -----------------------------------------------------------------------------

create policy platform_memberships_select on forge.platform_memberships
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy platform_memberships_platform_write on forge.platform_memberships
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

-- -----------------------------------------------------------------------------
-- Tenant memberships: self-read, tenant-admin-manage, platform-admin-override
-- -----------------------------------------------------------------------------

create policy tenant_memberships_select on forge.tenant_memberships
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy tenant_memberships_tenant_admin_write on forge.tenant_memberships
  for all to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  )
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- -----------------------------------------------------------------------------
-- Tenant entitlements: tenant admins/platform admins only
-- -----------------------------------------------------------------------------

create policy tenant_entitlements_select on forge.tenant_entitlements
  for select to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    or forge.has_platform_permission('platform.entitlements.manage')
  );

create policy tenant_entitlements_platform_write on forge.tenant_entitlements
  for all to authenticated
  using (forge.has_platform_permission('platform.entitlements.manage'))
  with check (forge.has_platform_permission('platform.entitlements.manage'));

-- tenant_module_entitlements: tenant admins/platform admins
create policy tenant_module_entitlements_select on forge.tenant_module_entitlements
  for select to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    or forge.has_platform_permission('platform.entitlements.manage')
  );

create policy tenant_module_entitlements_platform_write on forge.tenant_module_entitlements
  for all to authenticated
  using (forge.has_platform_permission('platform.entitlements.manage'))
  with check (forge.has_platform_permission('platform.entitlements.manage'));

-- -----------------------------------------------------------------------------
-- Audit events: tenant admins see tenant audit, platform admins see all
-- -----------------------------------------------------------------------------

create policy audit_events_select on forge.audit_events
  for select to authenticated
  using (
    (scope_type = 'tenant' and forge.has_tenant_permission(tenant_id, 'tenant.members.manage'))
    or (scope_type = 'platform' and forge.has_platform_permission('platform.security.alert'))
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy audit_events_insert on forge.audit_events
  for insert to authenticated
  with check (
    actor_id = (select auth.uid() as uid)
    and (
      tenant_id = forge.current_tenant_id()
      or forge.has_platform_permission('platform.tenants.manage')
    )
  );

-- Audit events are immutable — no update or delete policies (fail-closed)

-- -----------------------------------------------------------------------------
-- Support access sessions: tenant admins manage, platform admins see all
-- -----------------------------------------------------------------------------

create policy support_access_sessions_select on forge.support_access_sessions
  for select to authenticated
  using (
    requested_by = (select auth.uid() as uid)
    or approved_by = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    or forge.has_platform_permission('platform.support.access')
  );

create policy support_access_sessions_insert on forge.support_access_sessions
  for insert to authenticated
  with check (
    requested_by = (select auth.uid() as uid)
    and (
      forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
      or forge.has_platform_permission('platform.support.access')
    )
  );

create policy support_access_sessions_update on forge.support_access_sessions
  for update to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    or forge.has_platform_permission('platform.support.access')
  )
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    or forge.has_platform_permission('platform.support.access')
  );

-- =============================================================================
-- End of forge RLS baseline
-- =============================================================================
