-- =============================================================================
-- ForgeCircle V2 — Module 010: Global Catalogs
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
--
-- Global Tier 4 tables (no tenant_id by default):
--   degrees, degree_programs,
--   packages, package_features, feature_catalog, feature_dependencies,
--   feature_role_permissions,
--   module_templates, template_packs, template_pack_items, template_approvals,
--   email_templates, email_template_versions,
--   consent_versions, sub_processors, api_versions.
--
-- Tenant overrides live in tenant_customizations (or tenant_module_entitlements
-- for module-specific entitlements); do not add tenant_id to global catalog
-- tables or duplicate catalog rows per tenant.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. degrees
-- ---------------------------------------------------------------------------

create table if not exists public.degrees (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  level text,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.degrees is
'Global academic degree catalog. Tier 4: no tenant_id. Tenant overrides use tenant_customizations.';

-- ---------------------------------------------------------------------------
-- 2. degree_programs
-- ---------------------------------------------------------------------------

create table if not exists public.degree_programs (
  id uuid primary key default gen_random_uuid(),
  degree_id uuid not null references public.degrees(id) on delete cascade,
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
  on public.degree_programs(degree_id);

comment on table public.degree_programs is
'Programs offered under a degree. Tier 4 child of degrees.';

-- ---------------------------------------------------------------------------
-- 3. feature_catalog
-- ---------------------------------------------------------------------------

create table if not exists public.feature_catalog (
  id uuid primary key default gen_random_uuid(),
  feature_key text not null unique,
  name text not null,
  description text,
  category text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.feature_catalog is
'Global feature catalog. Packages and entitlements reference feature_key. Tier 4.';

-- ---------------------------------------------------------------------------
-- 5. feature_dependencies
-- ---------------------------------------------------------------------------

create table if not exists public.feature_dependencies (
  id uuid primary key default gen_random_uuid(),
  parent_feature_id uuid not null references public.feature_catalog(id) on delete cascade,
  child_feature_id uuid not null references public.feature_catalog(id) on delete cascade,
  is_required boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint feature_dependencies_no_self_loop check (parent_feature_id <> child_feature_id)
);

create index if not exists idx_feature_dependencies_parent
  on public.feature_dependencies(parent_feature_id);
create index if not exists idx_feature_dependencies_child
  on public.feature_dependencies(child_feature_id);

comment on table public.feature_dependencies is
'Feature prerequisite / dependency graph. Tier 4 child of feature_catalog.';

-- ---------------------------------------------------------------------------
-- 6. feature_role_permissions
-- ---------------------------------------------------------------------------

create table if not exists public.feature_role_permissions (
  id uuid primary key default gen_random_uuid(),
  feature_id uuid not null references public.feature_catalog(id) on delete cascade,
  role public.tenant_role_enum not null,
  is_allowed boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (feature_id, role)
);

create index if not exists idx_feature_role_permissions_feature
  on public.feature_role_permissions(feature_id);
create index if not exists idx_feature_role_permissions_role
  on public.feature_role_permissions(role);

comment on table public.feature_role_permissions is
'Default role-to-feature permission catalog. Tenant-specific overrides use tenant_customizations. Tier 4.';

-- ---------------------------------------------------------------------------
-- 7. packages
-- ---------------------------------------------------------------------------

create table if not exists public.packages (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  is_active boolean not null default true,
  is_public boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.packages is
'Global pricing/package catalog. Tier 4.';

-- ---------------------------------------------------------------------------
-- 8. package_features
-- ---------------------------------------------------------------------------

create table if not exists public.package_features (
  id uuid primary key default gen_random_uuid(),
  package_id uuid not null references public.packages(id) on delete cascade,
  feature_id uuid not null references public.feature_catalog(id) on delete cascade,
  is_included boolean not null default true,
  quota integer,
  notes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (package_id, feature_id)
);

create index if not exists idx_package_features_package_id
  on public.package_features(package_id);
create index if not exists idx_package_features_feature_id
  on public.package_features(feature_id);

comment on table public.package_features is
'Package-to-feature mapping with quotas. Tier 4 child of packages and feature_catalog.';

-- ---------------------------------------------------------------------------
-- 9. module_templates
-- ---------------------------------------------------------------------------

create table if not exists public.module_templates (
  id uuid primary key default gen_random_uuid(),
  module_key text not null references public.module_catalog(module_key),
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
  on public.module_templates(module_key);

comment on table public.module_templates is
'Global module configuration templates. Tier 4. Tenant application uses tenant_module_entitlements + tenant_customizations.';

-- ---------------------------------------------------------------------------
-- 10. template_packs
-- ---------------------------------------------------------------------------

create table if not exists public.template_packs (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  is_active boolean not null default true,
  is_public boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.template_packs is
'Collections of module templates. Tier 4.';

-- ---------------------------------------------------------------------------
-- 11. template_pack_items
-- ---------------------------------------------------------------------------

create table if not exists public.template_pack_items (
  id uuid primary key default gen_random_uuid(),
  template_pack_id uuid not null references public.template_packs(id) on delete cascade,
  module_template_id uuid not null references public.module_templates(id) on delete cascade,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (template_pack_id, module_template_id)
);

create index if not exists idx_template_pack_items_pack_id
  on public.template_pack_items(template_pack_id);
create index if not exists idx_template_pack_items_template_id
  on public.template_pack_items(module_template_id);

comment on table public.template_pack_items is
'Items within a template pack. Tier 4 child of template_packs and module_templates.';

-- ---------------------------------------------------------------------------
-- 12. template_approvals
-- ---------------------------------------------------------------------------

create table if not exists public.template_approvals (
  id uuid primary key default gen_random_uuid(),
  template_pack_id uuid not null references public.template_packs(id) on delete cascade,
  requested_by uuid references public.profiles(id),
  approved_by uuid references public.profiles(id),
  status text not null default 'pending',
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_template_approvals_pack_id
  on public.template_approvals(template_pack_id);

comment on table public.template_approvals is
'Approval workflow for template packs. Tier 4; platform admin writes.';

-- ---------------------------------------------------------------------------
-- 13. email_templates
-- ---------------------------------------------------------------------------

create table if not exists public.email_templates (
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
  on public.email_templates(category);

comment on table public.email_templates is
'Global email template catalog. Tenant overrides use tenant_customizations. Tier 4.';

-- ---------------------------------------------------------------------------
-- 14. email_template_versions
-- ---------------------------------------------------------------------------

create table if not exists public.email_template_versions (
  id uuid primary key default gen_random_uuid(),
  email_template_id uuid not null references public.email_templates(id) on delete cascade,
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
  on public.email_template_versions(email_template_id);

comment on table public.email_template_versions is
'Versioned email templates. Tier 4 child of email_templates.';

-- ---------------------------------------------------------------------------
-- 15. consent_versions
-- ---------------------------------------------------------------------------

create table if not exists public.consent_versions (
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
  on public.consent_versions(consent_key);

comment on table public.consent_versions is
'Global consent/version catalog. Tier 4. Tenant acceptance records live in a tenant-scoped table.';

-- ---------------------------------------------------------------------------
-- 16. sub_processors
-- ---------------------------------------------------------------------------

create table if not exists public.sub_processors (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  purpose text not null,
  location text,
  privacy_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.sub_processors is
'Global sub-processor catalog for compliance. Tier 4.';

-- ---------------------------------------------------------------------------
-- 17. api_versions
-- ---------------------------------------------------------------------------

create table if not exists public.api_versions (
  id uuid primary key default gen_random_uuid(),
  version text not null unique,
  status text not null default 'active',
  release_notes text,
  is_active boolean not null default true,
  sunset_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.api_versions is
'Global API version catalog. Tier 4.';

-- ---------------------------------------------------------------------------
-- 18. tenant_customizations (tenant overrides; no global-catalog duplication)
-- ---------------------------------------------------------------------------

create table if not exists public.tenant_customizations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  catalog_table text not null,
  catalog_record_id uuid not null,
  override_data jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, catalog_table, catalog_record_id)
);

create index if not exists idx_tenant_customizations_tenant_id
  on public.tenant_customizations(tenant_id);
create index if not exists idx_tenant_customizations_record
  on public.tenant_customizations(catalog_table, catalog_record_id);

comment on table public.tenant_customizations is
'Tenant-specific overrides for global catalog records. Stores only the delta/override; does NOT duplicate the global catalog row with tenant_id.';

-- ---------------------------------------------------------------------------
-- 19. RLS
-- ---------------------------------------------------------------------------

alter table public.degrees enable row level security;
alter table public.degree_programs enable row level security;
alter table public.feature_catalog enable row level security;
alter table public.feature_dependencies enable row level security;
alter table public.feature_role_permissions enable row level security;
alter table public.packages enable row level security;
alter table public.package_features enable row level security;
alter table public.module_templates enable row level security;
alter table public.template_packs enable row level security;
alter table public.template_pack_items enable row level security;
alter table public.template_approvals enable row level security;
alter table public.email_templates enable row level security;
alter table public.email_template_versions enable row level security;
alter table public.consent_versions enable row level security;
alter table public.sub_processors enable row level security;
alter table public.api_versions enable row level security;
alter table public.tenant_customizations enable row level security;

-- Read: all authenticated users can read active catalog entries.
-- Write: platform admin only.

drop policy if exists degrees_select_active on public.degrees;
create policy degrees_select_active on public.degrees
  for select to authenticated
  using (is_active = true);

drop policy if exists degrees_write_platform_admin on public.degrees;
create policy degrees_write_platform_admin on public.degrees
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists degree_programs_select_active on public.degree_programs;
create policy degree_programs_select_active on public.degree_programs
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from public.degrees d
      where d.id = degree_programs.degree_id
        and d.is_active = true
    )
  );

drop policy if exists degree_programs_write_platform_admin on public.degree_programs;
create policy degree_programs_write_platform_admin on public.degree_programs
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists feature_catalog_select_active on public.feature_catalog;
create policy feature_catalog_select_active on public.feature_catalog
  for select to authenticated
  using (is_active = true);

drop policy if exists feature_catalog_write_platform_admin on public.feature_catalog;
create policy feature_catalog_write_platform_admin on public.feature_catalog
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists feature_dependencies_select_active on public.feature_dependencies;
create policy feature_dependencies_select_active on public.feature_dependencies
  for select to authenticated
  using (
    exists (
      select 1
      from public.feature_catalog f
      where f.id = feature_dependencies.parent_feature_id
        and f.is_active = true
    )
    and exists (
      select 1
      from public.feature_catalog f
      where f.id = feature_dependencies.child_feature_id
        and f.is_active = true
    )
  );

drop policy if exists feature_dependencies_write_platform_admin on public.feature_dependencies;
create policy feature_dependencies_write_platform_admin on public.feature_dependencies
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists feature_role_permissions_select_active on public.feature_role_permissions;
create policy feature_role_permissions_select_active on public.feature_role_permissions
  for select to authenticated
  using (
    is_allowed = true
    and exists (
      select 1
      from public.feature_catalog f
      where f.id = feature_role_permissions.feature_id
        and f.is_active = true
    )
  );

drop policy if exists feature_role_permissions_write_platform_admin on public.feature_role_permissions;
create policy feature_role_permissions_write_platform_admin on public.feature_role_permissions
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists packages_select_active on public.packages;
create policy packages_select_active on public.packages
  for select to authenticated
  using (is_active = true);

drop policy if exists packages_write_platform_admin on public.packages;
create policy packages_write_platform_admin on public.packages
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists package_features_select_active on public.package_features;
create policy package_features_select_active on public.package_features
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from public.packages p
      where p.id = package_features.package_id
        and p.is_active = true
    )
    and exists (
      select 1
      from public.feature_catalog f
      where f.id = package_features.feature_id
        and f.is_active = true
    )
  );

drop policy if exists package_features_write_platform_admin on public.package_features;
create policy package_features_write_platform_admin on public.package_features
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists module_templates_select_active on public.module_templates;
create policy module_templates_select_active on public.module_templates
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from public.module_catalog mc
      where mc.module_key = module_templates.module_key
        and mc.is_active = true
    )
  );

drop policy if exists module_templates_write_platform_admin on public.module_templates;
create policy module_templates_write_platform_admin on public.module_templates
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists template_packs_select_active on public.template_packs;
create policy template_packs_select_active on public.template_packs
  for select to authenticated
  using (is_active = true);

drop policy if exists template_packs_write_platform_admin on public.template_packs;
create policy template_packs_write_platform_admin on public.template_packs
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists template_pack_items_select_active on public.template_pack_items;
create policy template_pack_items_select_active on public.template_pack_items
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from public.template_packs tp
      where tp.id = template_pack_items.template_pack_id
        and tp.is_active = true
    )
    and exists (
      select 1
      from public.module_templates mt
      where mt.id = template_pack_items.module_template_id
        and mt.is_active = true
    )
  );

drop policy if exists template_pack_items_write_platform_admin on public.template_pack_items;
create policy template_pack_items_write_platform_admin on public.template_pack_items
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists template_approvals_select_active on public.template_approvals;
create policy template_approvals_select_active on public.template_approvals
  for select to authenticated
  using (
    exists (
      select 1
      from public.template_packs tp
      where tp.id = template_approvals.template_pack_id
    )
  );

drop policy if exists template_approvals_write_platform_admin on public.template_approvals;
create policy template_approvals_write_platform_admin on public.template_approvals
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists email_templates_select_active on public.email_templates;
create policy email_templates_select_active on public.email_templates
  for select to authenticated
  using (is_active = true);

drop policy if exists email_templates_write_platform_admin on public.email_templates;
create policy email_templates_write_platform_admin on public.email_templates
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists email_template_versions_select_active on public.email_template_versions;
create policy email_template_versions_select_active on public.email_template_versions
  for select to authenticated
  using (
    is_active = true
    and exists (
      select 1
      from public.email_templates et
      where et.id = email_template_versions.email_template_id
        and et.is_active = true
    )
  );

drop policy if exists email_template_versions_write_platform_admin on public.email_template_versions;
create policy email_template_versions_write_platform_admin on public.email_template_versions
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists consent_versions_select_active on public.consent_versions;
create policy consent_versions_select_active on public.consent_versions
  for select to authenticated
  using (is_active = true);

drop policy if exists consent_versions_write_platform_admin on public.consent_versions;
create policy consent_versions_write_platform_admin on public.consent_versions
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists sub_processors_select_active on public.sub_processors;
create policy sub_processors_select_active on public.sub_processors
  for select to authenticated
  using (is_active = true);

drop policy if exists sub_processors_write_platform_admin on public.sub_processors;
create policy sub_processors_write_platform_admin on public.sub_processors
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

drop policy if exists api_versions_select_active on public.api_versions;
create policy api_versions_select_active on public.api_versions
  for select to authenticated
  using (is_active = true);

drop policy if exists api_versions_write_platform_admin on public.api_versions;
create policy api_versions_write_platform_admin on public.api_versions
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

-- tenant_customizations: tenant admin for own tenant; platform admin with active support session.
drop policy if exists tenant_customizations_select_tenant_admin on public.tenant_customizations;
create policy tenant_customizations_select_tenant_admin on public.tenant_customizations
  for select to authenticated
  using (
    (tenant_id is not null and public.fc_has_active_support_access(tenant_id, 'metadata'))
    or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
  );

drop policy if exists tenant_customizations_write_tenant_admin on public.tenant_customizations;
create policy tenant_customizations_write_tenant_admin on public.tenant_customizations
  for all to authenticated
  using (
    tenant_id is not null
    and (
      public.fc_has_active_support_access(tenant_id, 'metadata')
      or public.is_tenant_admin(tenant_id)
    )
  )
  with check (
    tenant_id is not null
    and (
      public.fc_has_active_support_access(tenant_id, 'metadata')
      or public.is_tenant_admin(tenant_id)
    )
  );

-- =============================================================================
-- End of module 010: Global Catalogs
-- =============================================================================
