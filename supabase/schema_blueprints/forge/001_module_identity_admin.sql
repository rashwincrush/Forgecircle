-- =============================================================================
-- ForgeCircle forge Schema — Module 001: Identity & Admin
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
-- Depends: 000_bootstrap_core.sql, 000_rls_baseline.sql, 000_catalog_seed.sql
--
-- Purpose:
--   Tenant identity management, tenant administration, support access, and
--   profile structure extensions. Fills RLS gaps for core identity tables and
--   adds admin-specific tables.
--
-- Corrections from V2 module 001:
--   1. All public. → forge.
--   2. is_tenant_admin() / is_platform_admin() / is_platform_owner() →
--      has_tenant_permission(tenant_id, 'tenant.members.manage') /
--      has_platform_permission('platform.tenants.manage')
--   3. search_path = forge, pg_temp on all SECURITY DEFINER functions
--   4. Every FOR ALL policy has BOTH USING and WITH CHECK
--   5. No pilot compatibility fields, no profiles.role references
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Admin / identity extension tables
-- -----------------------------------------------------------------------------

create table if not exists forge.profile_field_templates (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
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
  on forge.profile_field_templates(tenant_id);
create index if not exists idx_profile_field_templates_tenant_key
  on forge.profile_field_templates(tenant_id, field_key);

comment on table forge.profile_field_templates is
'Tenant-scoped custom profile field definitions.';


create table if not exists forge.departments (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  name text not null,
  code text,
  parent_department_id uuid references forge.departments(id),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, name)
);

create index if not exists idx_departments_tenant_id
  on forge.departments(tenant_id);
create index if not exists idx_departments_parent
  on forge.departments(parent_department_id);

comment on table forge.departments is
'College/institute departments scoped to a tenant.';


create table if not exists forge.profile_approval_workflow (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  profile_id uuid not null references forge.profiles(id) on delete cascade,
  requested_by uuid not null references forge.profiles(id),
  reviewed_by uuid references forge.profiles(id),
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
  on forge.profile_approval_workflow(tenant_id);
create index if not exists idx_profile_approval_workflow_profile
  on forge.profile_approval_workflow(profile_id);
create index if not exists idx_profile_approval_workflow_requested_by
  on forge.profile_approval_workflow(requested_by);
create index if not exists idx_profile_approval_workflow_reviewed_by
  on forge.profile_approval_workflow(reviewed_by);

comment on table forge.profile_approval_workflow is
'Profile change approvals; tenant admins review, requesters can cancel pending requests.';

-- Admin actions audit log (tenant-scoped)
create table if not exists forge.admin_actions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  actor_id uuid not null references forge.profiles(id),
  action_code text not null,
  target_type text,
  target_id uuid,
  before_data jsonb,
  after_data jsonb,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_admin_actions_tenant_created
  on forge.admin_actions(tenant_id, created_at desc);
create index if not exists idx_admin_actions_actor_created
  on forge.admin_actions(actor_id, created_at desc);

comment on table forge.admin_actions is
'Tenant-scoped admin action audit log. Immutable once written.';

-- Content moderation queue
create table if not exists forge.content_moderation (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  entity_type text not null,
  entity_id uuid not null,
  reported_by uuid references forge.profiles(id),
  reason text,
  status text not null default 'pending',
  reviewed_by uuid references forge.profiles(id),
  reviewed_at timestamptz,
  resolution_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint content_moderation_status_check check (
    status in ('pending','approved','rejected','escalated')
  )
);

create index if not exists idx_content_moderation_tenant_status
  on forge.content_moderation(tenant_id, status);
create index if not exists idx_content_moderation_entity
  on forge.content_moderation(entity_type, entity_id);

comment on table forge.content_moderation is
'Tenant-scoped content moderation queue.';

-- User consents (GDPR/DPDP)
create table if not exists forge.user_consents (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  consent_type text not null,
  consent_given boolean not null,
  consent_text_hash text,
  ip_hash text,
  user_agent_hash text,
  granted_at timestamptz not null default now(),
  revoked_at timestamptz,
  unique (tenant_id, user_id, consent_type)
);

create index if not exists idx_user_consents_tenant_user
  on forge.user_consents(tenant_id, user_id);
create index if not exists idx_user_consents_user_type
  on forge.user_consents(user_id, consent_type);

comment on table forge.user_consents is
'User consent records for GDPR/DPDP compliance. Immutable except for revocation.';

-- Invitations
create table if not exists forge.invitations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  email text not null,
  invited_by uuid not null references forge.profiles(id),
  tenant_role forge.tenant_role_enum not null default 'viewer',
  status text not null default 'pending',
  token_hash text not null unique,
  expires_at timestamptz not null,
  accepted_by uuid references forge.profiles(id),
  accepted_at timestamptz,
  revoked_by uuid references forge.profiles(id),
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  constraint invitations_email_lowercase check (email = lower(email)),
  constraint invitations_status_check check (
    status in ('pending','accepted','revoked','expired')
  )
);

create index if not exists idx_invitations_tenant_status
  on forge.invitations(tenant_id, status);
create index if not exists idx_invitations_email
  on forge.invitations(email);

comment on table forge.invitations is
'Tenant-scoped user invitations. Token hash is unique; status tracks lifecycle.';

-- Rate limits (per-user, per-action)
create table if not exists forge.rate_limits (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid references forge.tenants(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  action_code text not null,
  window_start timestamptz not null,
  window_end timestamptz not null,
  hit_count integer not null default 1,
  max_hits integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, action_code, window_start)
);

create index if not exists idx_rate_limits_user_action_window
  on forge.rate_limits(user_id, action_code, window_start);
create index if not exists idx_rate_limits_tenant_action
  on forge.rate_limits(tenant_id, action_code);

comment on table forge.rate_limits is
'Per-user, per-action rate limit tracking. Enforced at the application or RPC layer.';

-- -----------------------------------------------------------------------------
-- 2. Enable RLS on new tables
-- -----------------------------------------------------------------------------

alter table forge.profile_field_templates enable row level security;
alter table forge.departments enable row level security;
alter table forge.profile_approval_workflow enable row level security;
alter table forge.admin_actions enable row level security;
alter table forge.content_moderation enable row level security;
alter table forge.user_consents enable row level security;
alter table forge.invitations enable row level security;
alter table forge.rate_limits enable row level security;

-- -----------------------------------------------------------------------------
-- 3. Core identity table RLS overrides
-- -----------------------------------------------------------------------------
-- These policies replace the baseline policies from 000_rls_baseline.sql
-- with the complete set including insert/delete for admin operations.
-- All use canonical permission helpers.
-- -----------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- 3.1 Tenants — drop baseline and recreate with full CRUD
-- ---------------------------------------------------------------------------

drop policy if exists tenants_select on forge.tenants;
drop policy if exists tenants_platform_write on forge.tenants;

create policy tenants_select_visible on forge.tenants
  for select to authenticated
  using (
    forge.fc_tenant_visible(id)
    or forge.has_tenant_permission(id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy tenants_insert_owner on forge.tenants
  for insert to authenticated
  with check (forge.has_platform_permission('platform.tenants.manage'));

create policy tenants_update_owner on forge.tenants
  for update to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

create policy tenants_delete_owner on forge.tenants
  for delete to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'));

-- ---------------------------------------------------------------------------
-- 3.2 Profiles — drop baseline and recreate with full set
-- ---------------------------------------------------------------------------

drop policy if exists profiles_tenant_scope_restrictive on forge.profiles;
drop policy if exists profiles_select_own on forge.profiles;
drop policy if exists profiles_insert_own on forge.profiles;
drop policy if exists profiles_update_own_safe on forge.profiles;

-- Restrictive baseline: tenant visible
create policy profiles_baseline_restrictive on forge.profiles
  as restrictive
  for all to authenticated
  using (
    forge.fc_tenant_visible(tenant_id)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  )
  with check (
    forge.fc_tenant_visible(tenant_id)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- Self read
create policy profiles_select_own_or_admin on forge.profiles
  for select to authenticated
  using (
    id = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'metadata')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- Self insert (new user signup creates own profile)
create policy profiles_insert_own on forge.profiles
  for insert to authenticated
  with check (
    id = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- Self update OR admin update
create policy profiles_update_own_or_admin on forge.profiles
  for update to authenticated
  using (
    id = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or forge.has_platform_permission('platform.tenants.manage')
  )
  with check (
    forge.fc_tenant_visible(tenant_id)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- Admin delete
create policy profiles_delete_tenant_admin on forge.profiles
  for delete to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- ---------------------------------------------------------------------------
-- 3.3 Platform memberships — drop baseline and recreate with full set
-- ---------------------------------------------------------------------------

drop policy if exists platform_memberships_select on forge.platform_memberships;
drop policy if exists platform_memberships_platform_write on forge.platform_memberships;

create policy platform_memberships_select_own_or_admin on forge.platform_memberships
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy platform_memberships_insert_owner on forge.platform_memberships
  for insert to authenticated
  with check (forge.has_platform_permission('platform.tenants.manage'));

create policy platform_memberships_update_owner on forge.platform_memberships
  for update to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'))
  with check (forge.has_platform_permission('platform.tenants.manage'));

create policy platform_memberships_delete_owner on forge.platform_memberships
  for delete to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'));

-- ---------------------------------------------------------------------------
-- 3.4 Tenant memberships — drop baseline and recreate with full set
-- ---------------------------------------------------------------------------

drop policy if exists tenant_memberships_select on forge.tenant_memberships;
drop policy if exists tenant_memberships_tenant_admin_write on forge.tenant_memberships;

create policy tenant_memberships_select_self_tenant_admin on forge.tenant_memberships
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy tenant_memberships_insert_tenant_admin on forge.tenant_memberships
  for insert to authenticated
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy tenant_memberships_update_tenant_admin on forge.tenant_memberships
  for update to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  )
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy tenant_memberships_delete_tenant_admin on forge.tenant_memberships
  for delete to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- ---------------------------------------------------------------------------
-- 3.5 Support access sessions — drop baseline and recreate with full set
-- ---------------------------------------------------------------------------

drop policy if exists support_access_sessions_select on forge.support_access_sessions;
drop policy if exists support_access_sessions_insert on forge.support_access_sessions;
drop policy if exists support_access_sessions_update on forge.support_access_sessions;

create policy support_access_sessions_select_requester_or_admin on forge.support_access_sessions
  for select to authenticated
  using (
    requested_by = (select auth.uid() as uid)
    or approved_by = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    or forge.has_platform_permission('platform.support.access')
  );

create policy support_access_sessions_insert_requester on forge.support_access_sessions
  for insert to authenticated
  with check (
    (requested_by = (select auth.uid() as uid) and forge.fc_tenant_visible(tenant_id))
    or forge.has_platform_permission('platform.support.access')
  );

create policy support_access_sessions_update_approval on forge.support_access_sessions
  for update to authenticated
  using (
    (requested_by = (select auth.uid() as uid) and status = 'requested')
    or forge.has_platform_permission('platform.support.access')
    or (
      sensitivity_level = 'metadata'
      and status in ('requested','approved')
      and forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    )
  )
  with check (
    (requested_by = (select auth.uid() as uid) and status in ('requested','revoked'))
    or forge.has_platform_permission('platform.support.access')
    or (
      sensitivity_level = 'metadata'
      and status in ('requested','approved','denied')
      and forge.has_tenant_permission(tenant_id, 'tenant.settings.manage')
    )
  );

create policy support_access_sessions_delete_platform on forge.support_access_sessions
  for delete to authenticated
  using (forge.has_platform_permission('platform.tenants.manage'));

-- -----------------------------------------------------------------------------
-- 4. New identity/admin module table policies
-- -----------------------------------------------------------------------------

-- Profile field templates: tenant members read, tenant admins write.
create policy profile_field_templates_select_tenant on forge.profile_field_templates
  for select to authenticated
  using (forge.fc_tenant_visible(tenant_id));

create policy profile_field_templates_write_admin on forge.profile_field_templates
  for all to authenticated
  using (forge.has_tenant_permission(tenant_id, 'tenant.settings.manage'))
  with check (forge.has_tenant_permission(tenant_id, 'tenant.settings.manage'));

-- Departments: tenant members read, tenant admins write.
create policy departments_select_tenant on forge.departments
  for select to authenticated
  using (forge.fc_tenant_visible(tenant_id));

create policy departments_write_admin on forge.departments
  for all to authenticated
  using (forge.has_tenant_permission(tenant_id, 'tenant.settings.manage'))
  with check (forge.has_tenant_permission(tenant_id, 'tenant.settings.manage'));

-- Profile approval workflow: requesters read their own; tenant admins read/write all.
create policy profile_approval_workflow_select on forge.profile_approval_workflow
  for select to authenticated
  using (
    requested_by = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'metadata')
  );

create policy profile_approval_workflow_insert on forge.profile_approval_workflow
  for insert to authenticated
  with check (
    (requested_by = (select auth.uid() as uid) and forge.fc_tenant_visible(tenant_id))
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
  );

create policy profile_approval_workflow_update on forge.profile_approval_workflow
  for update to authenticated
  using (
    (requested_by = (select auth.uid() as uid) and status = 'pending')
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
  )
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or (requested_by = (select auth.uid() as uid) and status in ('pending','cancelled'))
  );

create policy profile_approval_workflow_delete on forge.profile_approval_workflow
  for delete to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
  );

-- Admin actions: tenant admins read, all tenant members can insert own actions
create policy admin_actions_select on forge.admin_actions
  for select to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
    or actor_id = (select auth.uid() as uid)
  );

create policy admin_actions_insert on forge.admin_actions
  for insert to authenticated
  with check (
    actor_id = (select auth.uid() as uid)
    and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or forge.has_platform_permission('platform.tenants.manage')
    )
  );

-- Admin actions are immutable — no update or delete policies (fail-closed)

-- Content moderation: tenant admins manage, reporters see their own
create policy content_moderation_select on forge.content_moderation
  for select to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    or reported_by = (select auth.uid() as uid)
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy content_moderation_insert on forge.content_moderation
  for insert to authenticated
  with check (
    forge.fc_tenant_visible(tenant_id)
    and (reported_by = (select auth.uid() as uid) or forge.has_tenant_permission(tenant_id, 'tenant.content.moderate'))
  );

create policy content_moderation_update on forge.content_moderation
  for update to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    or forge.has_platform_permission('platform.tenants.manage')
  )
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy content_moderation_delete on forge.content_moderation
  for delete to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- User consents: self read, self insert, self revoke (update)
create policy user_consents_select_own on forge.user_consents
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy user_consents_insert_own on forge.user_consents
  for insert to authenticated
  with check (user_id = (select auth.uid() as uid));

create policy user_consents_update_own on forge.user_consents
  for update to authenticated
  using (user_id = (select auth.uid() as uid))
  with check (user_id = (select auth.uid() as uid));

-- Consents are immutable except for revocation — no delete policy (fail-closed)

-- Invitations: tenant admins manage, invitees can view by token (handled at API layer)
create policy invitations_select on forge.invitations
  for select to authenticated
  using (
    invited_by = (select auth.uid() as uid)
    or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy invitations_insert on forge.invitations
  for insert to authenticated
  with check (
    invited_by = (select auth.uid() as uid)
    and forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

create policy invitations_update on forge.invitations
  for update to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  )
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

create policy invitations_delete on forge.invitations
  for delete to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.has_platform_permission('platform.tenants.manage')
  );

-- Rate limits: self read only, service_role manages (no direct app writes)
create policy rate_limits_select_own on forge.rate_limits
  for select to authenticated
  using (user_id = (select auth.uid() as uid));

-- Rate limits are managed by service_role only — no insert/update/delete policies for authenticated

-- =============================================================================
-- End of forge Module 001: Identity & Admin
-- =============================================================================
