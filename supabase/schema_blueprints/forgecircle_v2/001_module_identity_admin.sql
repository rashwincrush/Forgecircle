-- =============================================================================
-- ForgeCircle V2 Module 001: Identity & Admin
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
-- Depends: 000_bootstrap_core.sql
--
-- Purpose:
--   Tenant identity management, tenant administration, support access, and
--   profile structure extensions. Fills RLS gaps for core identity tables and
--   adds admin-specific tables.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Admin / identity extension tables
-- -----------------------------------------------------------------------------

create table if not exists public.profile_field_templates (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  field_key text not null,
  label text not null,
  field_type text not null default 'text',
  is_required boolean not null default false,
  options jsonb not null default '[]'::jsonb,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, field_key),
  constraint profile_field_templates_type_check check (
    field_type in ('text','textarea','number','date','select','multiselect','url','email')
  )
);

create index if not exists idx_profile_field_templates_tenant
  on public.profile_field_templates(tenant_id);
create index if not exists idx_profile_field_templates_tenant_key
  on public.profile_field_templates(tenant_id, field_key);

comment on table public.profile_field_templates is
'Tenant-scoped custom profile field definitions.';


create table if not exists public.departments (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  name text not null,
  code text,
  parent_department_id uuid references public.departments(id),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, name)
);

create index if not exists idx_departments_tenant_id
  on public.departments(tenant_id);
create index if not exists idx_departments_parent
  on public.departments(parent_department_id);

comment on table public.departments is
'College/institute departments scoped to a tenant.';


create table if not exists public.profile_approval_workflow (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  requested_by uuid not null references public.profiles(id),
  reviewed_by uuid references public.profiles(id),
  status text not null default 'pending',
  change_summary jsonb not null default '{}'::jsonb,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profile_approval_workflow_status_check check (
    status in ('pending','approved','rejected','cancelled')
  )
);

create index if not exists idx_profile_approval_workflow_tenant
  on public.profile_approval_workflow(tenant_id);
create index if not exists idx_profile_approval_workflow_profile
  on public.profile_approval_workflow(profile_id);
create index if not exists idx_profile_approval_workflow_requested_by
  on public.profile_approval_workflow(requested_by);
create index if not exists idx_profile_approval_workflow_reviewed_by
  on public.profile_approval_workflow(reviewed_by);

comment on table public.profile_approval_workflow is
'Profile change approvals; tenant admins review, requesters can cancel pending requests.';


-- -----------------------------------------------------------------------------
-- 2. Enable RLS on new tables
-- -----------------------------------------------------------------------------

alter table public.profile_field_templates enable row level security;
alter table public.departments enable row level security;
alter table public.profile_approval_workflow enable row level security;

-- -----------------------------------------------------------------------------
-- 3. Core identity table RLS (drop-if-exists + recreate for idempotency)
-- -----------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- 3.1 Tenants
-- ---------------------------------------------------------------------------
-- Tenant owners/admins see their own tenant; platform admins see all tenants.
-- Only the platform owner can create, retire, or delete tenants.

drop policy if exists tenants_select_visible on public.tenants;

create policy tenants_select_visible on public.tenants
  for select to authenticated
  using (
    public.fc_tenant_visible(id)
    or public.is_tenant_admin(id)
    or public.is_platform_admin()
  );

comment on policy tenants_select_visible on public.tenants is
'Tenant members see the tenant they belong to; tenant owners/admins and platform admins see the tenant.';

drop policy if exists tenants_insert_owner on public.tenants;

create policy tenants_insert_owner on public.tenants
  for insert to authenticated
  with check (public.is_platform_owner());

comment on policy tenants_insert_owner on public.tenants is
'Only the platform owner can create new tenants.';

drop policy if exists tenants_update_owner on public.tenants;

create policy tenants_update_owner on public.tenants
  for update to authenticated
  using (public.is_platform_owner())
  with check (public.is_platform_owner());

comment on policy tenants_update_owner on public.tenants is
'Only the platform owner can update or retire a tenant.';

drop policy if exists tenants_delete_owner on public.tenants;

create policy tenants_delete_owner on public.tenants
  for delete to authenticated
  using (public.is_platform_owner());

comment on policy tenants_delete_owner on public.tenants is
'Only the platform owner can delete a tenant.';


-- ---------------------------------------------------------------------------
-- 3.2 Profiles
-- ---------------------------------------------------------------------------
-- Recreate core profile policies with a clean, complete set:
--   - restrictive baseline: tenant visible
--   - own read/update
--   - tenant admin/platform admin manage any profile in scope

drop policy if exists profiles_tenant_scope_restrictive on public.profiles;
drop policy if exists profiles_select_own on public.profiles;
drop policy if exists profiles_update_own_safe on public.profiles;

drop policy if exists profiles_baseline_restrictive on public.profiles;
create policy profiles_baseline_restrictive on public.profiles
  as restrictive
  for all to authenticated
  using (
    public.fc_tenant_visible(tenant_id)
    or public.is_tenant_admin(tenant_id)
    or public.is_platform_admin()
  )
  with check (
    public.fc_tenant_visible(tenant_id)
    or public.is_tenant_admin(tenant_id)
    or public.is_platform_admin()
  );

comment on policy profiles_baseline_restrictive on public.profiles is
'Restrictive baseline: a profile row is only reachable if the caller is an active member of the tenant, has an approved support session, or is a platform admin.';

drop policy if exists profiles_select_own_or_admin on public.profiles;
create policy profiles_select_own_or_admin on public.profiles
  for select to authenticated
  using (
    id = (select auth.uid() as uid)
    or public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'metadata')
    or public.is_platform_admin()
  );

drop policy if exists profiles_insert_tenant_admin on public.profiles;
create policy profiles_insert_tenant_admin on public.profiles
  for insert to authenticated
  with check (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  );

drop policy if exists profiles_update_own_or_admin on public.profiles;
create policy profiles_update_own_or_admin on public.profiles
  for update to authenticated
  using (
    id = (select auth.uid() as uid)
    or public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  )
  with check (
    public.fc_tenant_visible(tenant_id)
    or public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  );

drop policy if exists profiles_delete_tenant_admin on public.profiles;
create policy profiles_delete_tenant_admin on public.profiles
  for delete to authenticated
  using (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  );


-- ---------------------------------------------------------------------------
-- 3.3 Platform memberships
-- ---------------------------------------------------------------------------
-- Platform members can see their own memberships; platform admins can see all.
-- Only the platform owner can grant, modify, or revoke platform roles.

drop policy if exists platform_memberships_owner_all on public.platform_memberships;

drop policy if exists platform_memberships_select_own_or_admin on public.platform_memberships;
create policy platform_memberships_select_own_or_admin on public.platform_memberships
  for select to authenticated
  using (
    public.is_platform_owner()
  );

drop policy if exists platform_memberships_insert_owner on public.platform_memberships;
create policy platform_memberships_insert_owner on public.platform_memberships
  for insert to authenticated
  with check (public.is_platform_owner());

drop policy if exists platform_memberships_update_owner on public.platform_memberships;
create policy platform_memberships_update_owner on public.platform_memberships
  for update to authenticated
  using (public.is_platform_owner())
  with check (public.is_platform_owner());

drop policy if exists platform_memberships_delete_owner on public.platform_memberships;
create policy platform_memberships_delete_owner on public.platform_memberships
  for delete to authenticated
  using (public.is_platform_owner());


-- ---------------------------------------------------------------------------
-- 3.4 Tenant memberships
-- ---------------------------------------------------------------------------
-- A user can see their own tenant memberships. Tenant owners/admins manage the
-- membership list for their tenant. Platform owner has global override.

drop policy if exists tenant_memberships_select_self_or_admin on public.tenant_memberships;
drop policy if exists tenant_memberships_tenant_admin_write on public.tenant_memberships;
drop policy if exists tenant_memberships_platform_owner_write on public.tenant_memberships;

drop policy if exists tenant_memberships_select_self_tenant_admin on public.tenant_memberships;
create policy tenant_memberships_select_self_tenant_admin on public.tenant_memberships
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(tenant_id)
    or public.is_platform_admin()
  );

drop policy if exists tenant_memberships_insert_tenant_admin on public.tenant_memberships;
create policy tenant_memberships_insert_tenant_admin on public.tenant_memberships
  for insert to authenticated
  with check (
    public.is_tenant_admin(tenant_id)
    or public.is_platform_owner()
  );

drop policy if exists tenant_memberships_update_tenant_admin on public.tenant_memberships;
create policy tenant_memberships_update_tenant_admin on public.tenant_memberships
  for update to authenticated
  using (
    public.is_tenant_admin(tenant_id)
    or public.is_platform_owner()
  )
  with check (
    public.is_tenant_admin(tenant_id)
    or public.is_platform_owner()
  );

drop policy if exists tenant_memberships_delete_tenant_admin on public.tenant_memberships;
create policy tenant_memberships_delete_tenant_admin on public.tenant_memberships
  for delete to authenticated
  using (
    public.is_tenant_admin(tenant_id)
    or public.is_platform_owner()
  );


-- ---------------------------------------------------------------------------
-- 3.5 Support access sessions
-- ---------------------------------------------------------------------------
-- Requesters see their own sessions. Tenant admins see sessions for their tenant.
-- Platform admins see all. Approval depends on sensitivity:
--   - 'metadata' level: tenant owner/admin may approve
--   - 'sensitive' or higher: only platform admin/owner may approve.

drop policy if exists support_access_sessions_select_requester_or_admin on public.support_access_sessions;

create policy support_access_sessions_select_requester_or_admin on public.support_access_sessions
  for select to authenticated
  using (
    requested_by = (select auth.uid() as uid)
    or public.is_tenant_admin(tenant_id)
    or public.is_platform_admin()
  );

drop policy if exists support_access_sessions_insert_requester on public.support_access_sessions;

create policy support_access_sessions_insert_requester on public.support_access_sessions
  for insert to authenticated
  with check (
    (requested_by = (select auth.uid() as uid) and public.fc_tenant_visible(tenant_id))
    or public.is_platform_admin()
  );

drop policy if exists support_access_sessions_update_approval on public.support_access_sessions;

create policy support_access_sessions_update_approval on public.support_access_sessions
  for update to authenticated
  using (
    (requested_by = (select auth.uid() as uid) and status = 'requested')
    or public.is_platform_admin()
    or (
      sensitivity_level = 'metadata'
      and status in ('requested','approved')
      and public.is_tenant_admin(tenant_id)
    )
  )
  with check (
    (requested_by = (select auth.uid() as uid) and status in ('requested','revoked'))
    or public.is_platform_admin()
    or (
      sensitivity_level = 'metadata'
      and status in ('requested','approved','denied')
      and public.is_tenant_admin(tenant_id)
    )
  );

drop policy if exists support_access_sessions_delete_platform on public.support_access_sessions;

create policy support_access_sessions_delete_platform on public.support_access_sessions
  for delete to authenticated
  using (public.is_platform_owner());


-- -----------------------------------------------------------------------------
-- 4. New identity/admin module table policies
-- -----------------------------------------------------------------------------

-- Profile field templates: tenant members read, tenant admins write.
drop policy if exists profile_field_templates_select_tenant on public.profile_field_templates;
create policy profile_field_templates_select_tenant on public.profile_field_templates
  for select to authenticated
  using (public.fc_tenant_visible(tenant_id));

drop policy if exists profile_field_templates_write_admin on public.profile_field_templates;
create policy profile_field_templates_write_admin on public.profile_field_templates
  for all to authenticated
  using (public.is_tenant_admin(tenant_id))
  with check (public.is_tenant_admin(tenant_id));


-- Departments: tenant members read, tenant admins write.
drop policy if exists departments_select_tenant on public.departments;
create policy departments_select_tenant on public.departments
  for select to authenticated
  using (public.fc_tenant_visible(tenant_id));

drop policy if exists departments_write_admin on public.departments;
create policy departments_write_admin on public.departments
  for all to authenticated
  using (public.is_tenant_admin(tenant_id))
  with check (public.is_tenant_admin(tenant_id));


-- Profile approval workflow: requesters read their own; tenant admins read/write all.
drop policy if exists profile_approval_workflow_select on public.profile_approval_workflow;
create policy profile_approval_workflow_select on public.profile_approval_workflow
  for select to authenticated
  using (
    requested_by = (select auth.uid() as uid)
    or public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'metadata')
  );

drop policy if exists profile_approval_workflow_insert on public.profile_approval_workflow;
create policy profile_approval_workflow_insert on public.profile_approval_workflow
  for insert to authenticated
  with check (
    (requested_by = (select auth.uid() as uid) and public.fc_tenant_visible(tenant_id))
    or public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  );

drop policy if exists profile_approval_workflow_update on public.profile_approval_workflow;
create policy profile_approval_workflow_update on public.profile_approval_workflow
  for update to authenticated
  using (
    (requested_by = (select auth.uid() as uid) and status = 'pending')
    or public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  )
  with check (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
    or (requested_by = (select auth.uid() as uid) and status in ('pending','cancelled'))
  );

drop policy if exists profile_approval_workflow_delete on public.profile_approval_workflow;
create policy profile_approval_workflow_delete on public.profile_approval_workflow
  for delete to authenticated
  using (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  );


-- =============================================================================
-- End of V2 Module 001: Identity & Admin
-- =============================================================================
