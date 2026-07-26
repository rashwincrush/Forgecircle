-- =============================================================================
-- ForgeCircle forge Schema — Module 010: Global Catalogs
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
-- Depends: 000_bootstrap_core.sql,
--          000_rls_baseline.sql,
--          000_catalog_seed.sql
--
-- Corrections from V2:
--   1. All forge. -> forge.
--   2. is_tenant_admin() -> has_tenant_permission(..., 'tenant.settings.manage')
--   3. is_platform_admin() -> has_platform_permission('platform.tenants.manage')
--   4. search_path = forge, pg_temp on all SECURITY DEFINER functions
--   5. Every FOR ALL policy has BOTH USING and WITH CHECK
-- =============================================================================


-- ---------------------------------------------------------------------------
-- 1. degrees
-- ---------------------------------------------------------------------------

create table if not exists forge.degrees (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  level text,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table forge.degrees is
'Global academic degree catalog. Tier 4: no tenant_id. Tenant overrides use tenant_customizations.';

-- ---------------------------------------------------------------------------
-- 2. degree_programs
-- ---------------------------------------------------------------------------

create table if not exists forge.degree_programs (
  id uuid primary key default gen_random_uuid(),
  degree_id uuid not null references forge.degrees(id) on delete cascade,
  code text not null,
  name text not null,
  duration_months integer,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (degree_id, code)
);

create index if not exists idx_degree_programs_degree_id
  on forge.degree_programs(degree_id);

comment on table forge.degree_programs is
'Programs offered under a degree. Tier 4 child of degrees.';

-- ---------------------------------------------------------------------------
-- 3. feature_catalog
-- ---------------------------------------------------------------------------



-- ---------------------------------------------------------------------------
-- 5. feature_dependencies
-- ---------------------------------------------------------------------------

create table if not exists forge.feature_dependencies (
  id uuid primary key default gen_random_uuid(),
  parent_feature_id uuid not null references forge.feature_catalog(id) on delete cascade,
  child_feature_id uuid not null references forge.feature_catalog(id) on delete cascade,
  is_required boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint feature_dependencies_no_self_loop check (parent_feature_id <> child_feature_id)
);

create index if not exists idx_feature_dependencies_parent
  on forge.feature_dependencies(parent_feature_id);
create index if not exists idx_feature_dependencies_child
  on forge.feature_dependencies(child_feature_id);

comment on table forge.feature_dependencies is
'Feature prerequisite / dependency graph. Tier 4 child of feature_catalog.';

-- ---------------------------------------------------------------------------
-- 6. feature_role_permissions
-- ---------------------------------------------------------------------------


create index if not exists idx_feature_role_permissions_feature
  on forge.feature_role_permissions(feature_id);
create index if not exists idx_feature_role_permissions_role
  on forge.feature_role_permissions(role);


-- ---------------------------------------------------------------------------
-- 7. packages
-- ---------------------------------------------------------------------------



-- ---------------------------------------------------------------------------
-- 8. package_features
-- ---------------------------------------------------------------------------


create index if not exists idx_package_features_package_id
  on forge.package_features(package_id);
create index if not exists idx_package_features_feature_id
  on forge.package_features(feature_id);


-- ---------------------------------------------------------------------------
-- 9. module_templates
-- ---------------------------------------------------------------------------

create table if not exists forge.module_templates (
  id uuid primary key default gen_random_uuid(),
  module_key text not null references forge.module_catalog(module_key),
  template_key text not null unique,
  name text not null,
  description text,
  config_schema jsonb not null default '{}'::jsonb,
  default_config jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_module_templates_module_key
  on forge.module_templates(module_key);

comment on table forge.module_templates is
'Global module configuration templates. Tier 4. Tenant application uses tenant_module_entitlements + tenant_customizations.';

-- ---------------------------------------------------------------------------
-- 10. template_packs
-- ---------------------------------------------------------------------------

create table if not exists forge.template_packs (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  is_active boolean not null default true,
  is_public boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table forge.template_packs is
'Collections of module templates. Tier 4.';

-- ---------------------------------------------------------------------------
-- 11. template_pack_items
-- ---------------------------------------------------------------------------

create table if not exists forge.template_pack_items (
  id uuid primary key default gen_random_uuid(),
  template_pack_id uuid not null references forge.template_packs(id) on delete cascade,
  module_template_id uuid not null references forge.module_templates(id) on delete cascade,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (template_pack_id, module_template_id)
);

create index if not exists idx_template_pack_items_pack_id
  on forge.template_pack_items(template_pack_id);
create index if not exists idx_template_pack_items_template_id
  on forge.template_pack_items(module_template_id);

comment on table forge.template_pack_items is
'Items within a template pack. Tier 4 child of template_packs and module_templates.';

-- ---------------------------------------------------------------------------
-- 12. template_approvals
-- ---------------------------------------------------------------------------

create table if not exists forge.template_approvals (
  id uuid primary key default gen_random_uuid(),
  template_pack_id uuid not null references forge.template_packs(id) on delete cascade,
  requested_by uuid references forge.profiles(id),
  approved_by uuid references forge.profiles(id),
  status text not null default 'pending',
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_template_approvals_pack_id
  on forge.template_approvals(template_pack_id);

comment on table forge.template_approvals is
'Approval workflow for template packs. Tier 4; platform admin writes.';

-- ---------------------------------------------------------------------------
-- 13. email_templates
-- ---------------------------------------------------------------------------

create table if not exists forge.email_templates (
  id uuid primary key default gen_random_uuid(),
  template_key text not null unique,
  name text not null,
  category text,
  subject text not null,
  body_html text,
  body_text text,
  variables jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_email_templates_category
  on forge.email_templates(category);

comment on table forge.email_templates is
'Global email template catalog. Tenant overrides use tenant_customizations. Tier 4.';

-- ---------------------------------------------------------------------------
-- 14. email_template_versions
-- ---------------------------------------------------------------------------

create table if not exists forge.email_template_versions (
  id uuid primary key default gen_random_uuid(),
  email_template_id uuid not null references forge.email_templates(id) on delete cascade,
  version_number integer not null,
  subject text not null,
  body_html text,
  body_text text,
  is_active boolean not null default false,
  effective_from timestamptz,
  effective_until timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (email_template_id, version_number)
);

create index if not exists idx_email_template_versions_template_id
  on forge.email_template_versions(email_template_id);

comment on table forge.email_template_versions is
'Versioned email templates. Tier 4 child of email_templates.';

-- ---------------------------------------------------------------------------
-- 15. consent_versions
-- ---------------------------------------------------------------------------

create table if not exists forge.consent_versions (
  id uuid primary key default gen_random_uuid(),
  consent_key text not null,
  version text not null,
  title text not null,
  content text not null,
  is_active boolean not null default true,
  effective_from timestamptz not null default now(),
  effective_until timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (consent_key, version)
);

create index if not exists idx_consent_versions_consent_key
  on forge.consent_versions(consent_key);

comment on table forge.consent_versions is
'Global consent/version catalog. Tier 4. Tenant acceptance records live in a tenant-scoped table.';

-- ---------------------------------------------------------------------------
-- 16. sub_processors
-- ---------------------------------------------------------------------------

create table if not exists forge.sub_processors (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  purpose text not null,
  location text,
  privacy_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table forge.sub_processors is
'Global sub-processor catalog for compliance. Tier 4.';

-- ---------------------------------------------------------------------------
-- 17. api_versions
-- ---------------------------------------------------------------------------

create table if not exists forge.api_versions (
  id uuid primary key default gen_random_uuid(),
  version text not null unique,
  status text not null default 'active',
  release_notes text,
  is_active boolean not null default true,
  sunset_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table forge.api_versions is
'Global API version catalog. Tier 4.';

-- ---------------------------------------------------------------------------
-- 18. tenant_customizations (tenant overrides; no global-catalog duplication)
-- ---------------------------------------------------------------------------

create table if not exists forge.tenant_customizations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  catalog_table text not null,
  catalog_record_id uuid not null,
  override_data jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, catalog_table, catalog_record_id)
);

create index if not exists idx_tenant_customizations_tenant_id
  on forge.tenant_customizations(tenant_id);
create index if not exists idx_tenant_customizations_record
  on forge.tenant_customizations(catalog_table, catalog_record_id);

comment on table forge.tenant_customizations is
'Tenant-specific overrides for global catalog records. Stores only the delta/override; does NOT duplicate the global catalog row with tenant_id.';

-- ---------------------------------------------------------------------------
-- 19. RLS
-- ---------------------------------------------------------------------------

alter table forge.degrees enable row level security;
alter table forge.degree_programs enable row level security;

alter table forge.feature_dependencies enable row level security;

alter table forge.module_templates enable row level security;
alter table forge.template_packs enable row level security;
alter table forge.template_pack_items enable row level security;
alter table forge.template_approvals enable row level security;
alter table forge.email_templates enable row level security;
alter table forge.email_template_versions enable row level security;
alter table forge.consent_versions enable row level security;
alter table forge.sub_processors enable row level security;
alter table forge.api_versions enable row level security;
alter table forge.tenant_customizations enable row level security;

-- Read: all authenticated users can read active catalog entries.
-- Write: platform admin only.

drop policy if exists degrees_select_active on forge.degrees;
create policy degrees_select_active on forge.degrees
  for select to authenticated
  using (is_active = true);

drop policy if exists degrees_write_platform_admin on forge.degrees;
create policy degrees_write_platform_admin on forge.degrees
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists degree_programs_select_active on forge.degree_programs;
create policy degree_programs_select_active on forge.degree_programs
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from forge.degrees d
      where d.id = degree_programs.degree_id
        and d.is_active = true
    )
  );

drop policy if exists degree_programs_write_platform_admin on forge.degree_programs;
create policy degree_programs_write_platform_admin on forge.degree_programs
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));



drop policy if exists feature_dependencies_select_active on forge.feature_dependencies;
create policy feature_dependencies_select_active on forge.feature_dependencies
  for select to authenticated
  using (
    exists (
      select 1
      from forge.feature_catalog f
      where f.id = feature_dependencies.parent_feature_id
        and f.is_active = true
    )
    and exists (
      select 1
      from forge.feature_catalog f
      where f.id = feature_dependencies.child_feature_id
        and f.is_active = true
    )
  );

drop policy if exists feature_dependencies_write_platform_admin on forge.feature_dependencies;
create policy feature_dependencies_write_platform_admin on forge.feature_dependencies
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));



drop policy if exists module_templates_select_active on forge.module_templates;
create policy module_templates_select_active on forge.module_templates
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from forge.module_catalog mc
      where mc.module_key = module_templates.module_key
        and mc.is_active = true
    )
  );

drop policy if exists module_templates_write_platform_admin on forge.module_templates;
create policy module_templates_write_platform_admin on forge.module_templates
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists template_packs_select_active on forge.template_packs;
create policy template_packs_select_active on forge.template_packs
  for select to authenticated
  using (is_active = true);

drop policy if exists template_packs_write_platform_admin on forge.template_packs;
create policy template_packs_write_platform_admin on forge.template_packs
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists template_pack_items_select_active on forge.template_pack_items;
create policy template_pack_items_select_active on forge.template_pack_items
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from forge.template_packs tp
      where tp.id = template_pack_items.template_pack_id
        and tp.is_active = true
    )
    and exists (
      select 1
      from forge.module_templates mt
      where mt.id = template_pack_items.module_template_id
        and mt.is_active = true
    )
  );

drop policy if exists template_pack_items_write_platform_admin on forge.template_pack_items;
create policy template_pack_items_write_platform_admin on forge.template_pack_items
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists template_approvals_select_active on forge.template_approvals;
create policy template_approvals_select_active on forge.template_approvals
  for select to authenticated
  using (
    exists (
      select 1
      from forge.template_packs tp
      where tp.id = template_approvals.template_pack_id
    )
  );

drop policy if exists template_approvals_write_platform_admin on forge.template_approvals;
create policy template_approvals_write_platform_admin on forge.template_approvals
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists email_templates_select_active on forge.email_templates;
create policy email_templates_select_active on forge.email_templates
  for select to authenticated
  using (is_active = true);

drop policy if exists email_templates_write_platform_admin on forge.email_templates;
create policy email_templates_write_platform_admin on forge.email_templates
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists email_template_versions_select_active on forge.email_template_versions;
create policy email_template_versions_select_active on forge.email_template_versions
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from forge.email_templates et
      where et.id = email_template_versions.email_template_id
        and et.is_active = true
    )
  );

drop policy if exists email_template_versions_write_platform_admin on forge.email_template_versions;
create policy email_template_versions_write_platform_admin on forge.email_template_versions
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists consent_versions_select_active on forge.consent_versions;
create policy consent_versions_select_active on forge.consent_versions
  for select to authenticated
  using (is_active = true);

drop policy if exists consent_versions_write_platform_admin on forge.consent_versions;
create policy consent_versions_write_platform_admin on forge.consent_versions
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists sub_processors_select_active on forge.sub_processors;
create policy sub_processors_select_active on forge.sub_processors
  for select to authenticated
  using (is_active = true);

drop policy if exists sub_processors_write_platform_admin on forge.sub_processors;
create policy sub_processors_write_platform_admin on forge.sub_processors
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

drop policy if exists api_versions_select_active on forge.api_versions;
create policy api_versions_select_active on forge.api_versions
  for select to authenticated
  using (is_active = true);

drop policy if exists api_versions_write_platform_admin on forge.api_versions;
create policy api_versions_write_platform_admin on forge.api_versions
  for all to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

-- tenant_customizations: tenant admin for own tenant; platform admin with active support session.
drop policy if exists tenant_customizations_select_tenant_admin on forge.tenant_customizations;
create policy tenant_customizations_select_tenant_admin on forge.tenant_customizations
  for select to authenticated
  using (
    (tenant_id is not null and forge.fc_has_active_support_access(tenant_id, 'metadata'))
    or (tenant_id = forge.current_tenant_id() and forge.has_tenant_permission(tenant_id, 'tenant.settings.manage'))
  );

drop policy if exists tenant_customizations_write_tenant_admin on forge.tenant_customizations;
create policy tenant_customizations_write_tenant_admin on forge.tenant_customizations
  for all to authenticated
  using (
    tenant_id is not null
    and (
      forge.fc_has_active_support_access(tenant_id, 'metadata')
      or forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    )
  )
  with check (
    tenant_id is not null
    and (
      forge.fc_has_active_support_access(tenant_id, 'metadata')
      or forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    )
  );

-- =============================================================================
-- End of module 010: Global Catalogs
-- =============================================================================
