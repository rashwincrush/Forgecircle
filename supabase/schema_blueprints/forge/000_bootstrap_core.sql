-- =============================================================================
-- ForgeCircle forge Schema — Core Bootstrap
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
--
-- Forked from: schema_blueprints/forgecircle_v2/000_bootstrap_core.sql
-- Changes from V2 blueprint:
--   1. Schema qualified as forge. (not public.)
--   2. profiles.role, profiles.is_admin, profiles.persona REMOVED
--   3. platform_memberships.role → platform_memberships.platform_role
--   4. tenant_memberships.role → tenant_memberships.tenant_role
--   5. derive_legacy_role(), sync_profile_role(), sync triggers REMOVED
--   6. Hardcoded role checks replaced with permission catalog lookups
--   7. role_catalog, permission_catalog, role_permissions tables ADDED
--   8. Canonical permission helpers ADDED (has_platform_permission, etc.)
--   9. search_path = forge, pg_temp (hardened)
--
-- SSOT invariants enforced:
--   - Identity is distinct from authorization (no profiles.role)
--   - Platform and tenant authority are separate
--   - One canonical permission model
--   - Only canonical authorization helpers decide access
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 0. Schema creation
-- -----------------------------------------------------------------------------

create schema if not exists forge;

-- -----------------------------------------------------------------------------
-- 1. Core enums
-- -----------------------------------------------------------------------------

do $$ begin
  create type forge.tenant_status_enum as enum (
    'discovery',
    'implementation',
    'active',
    'suspended',
    'retirement_pending',
    'retired'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type forge.platform_role_enum as enum (
    'platform_owner',
    'platform_admin',
    'implementation_officer'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type forge.tenant_role_enum as enum (
    'institute_owner',
    'tenant_admin',
    'admin',
    'moderator',
    'staff',
    'placement_officer',
    'faculty',
    'student',
    'alumni',
    'employer',
    'recruiter',
    'mentor',
    'viewer'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type forge.audit_scope_type_enum as enum (
    'platform',
    'tenant',
    'support_session',
    'system'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type forge.support_session_status_enum as enum (
    'requested',
    'approved',
    'denied',
    'active',
    'expired',
    'revoked'
  );
exception when duplicate_object then null;
end $$;

-- -----------------------------------------------------------------------------
-- 2. Tenants / institutes
-- -----------------------------------------------------------------------------

create table if not exists forge.tenants (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  legal_name text not null,
  display_name text not null,
  status forge.tenant_status_enum not null default 'discovery',
  primary_domain text,
  country_code text,
  timezone text not null default 'Asia/Kolkata',
  onboarding_owner_id uuid,
  created_by uuid,
  approved_by uuid,
  retirement_requested_by uuid,
  retirement_approved_by uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  activated_at timestamptz,
  retired_at timestamptz,
  constraint tenants_slug_format check (slug ~ '^[a-z0-9][a-z0-9-]{1,62}[a-z0-9]$'),
  constraint tenants_retirement_requires_approval check (
    status <> 'retired'
    or retirement_approved_by is not null
  )
);

comment on table forge.tenants is
'One row per college/institute tenant. Retirement/delete must require platform_owner approval outside ordinary platform_admin powers.';

-- -----------------------------------------------------------------------------
-- 3. Identity / profiles — NO role, NO is_admin, NO persona
-- -----------------------------------------------------------------------------

create table if not exists forge.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  tenant_id uuid not null references forge.tenants(id),
  email text not null,
  full_name text,
  avatar_url text,
  lifecycle_status text not null default 'active',
  is_deleted boolean not null default false,
  -- Profile/onboarding fields (NOT authorization-bearing)
  first_name text,
  last_name text,
  graduation_year integer,
  expected_graduation_year integer,
  degree_program text,
  degree_code text,
  department_id uuid,
  company_name text,
  current_job_title text,
  current_position text,
  company_size text,
  industry text,
  location text,
  linkedin_url text,
  twitter_url text,
  website_url text,
  company_website text,
  resume_url text,
  about text,
  bio text,
  headline text,
  phone text,
  phone_number text,
  is_profile_complete boolean,
  onboarding_completed_at timestamptz,
  onboarding_skipped boolean not null default false,
  onboarding_completed boolean not null default false,
  show_in_directory boolean not null default true,
  is_available_for_mentorship boolean not null default false,
  is_private boolean not null default false,
  show_email boolean not null default true,
  show_phone boolean not null default true,
  show_contact_info boolean not null default true,
  searchable_in_directory boolean not null default true,
  profile_visibility text not null default 'all_alumni',
  wants_job_alerts boolean not null default false,
  mentorship_topics text[],
  default_tenant_id uuid references forge.tenants(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_email_lowercase check (email = lower(email)),
  constraint profiles_default_tenant_matches check (
    default_tenant_id is null or default_tenant_id = tenant_id
  )
);

-- NOTE: profiles.role, profiles.is_admin, profiles.is_active, profiles.is_approved,
-- profiles.approval_status, profiles.alumni_verification_status, profiles.blocked_at,
-- profiles.blocked_reason, profiles.warned_until, profiles.warning_reason
-- are INTENTIONALLY ABSENT. Authority lives in platform_memberships and tenant_memberships.

create index if not exists idx_profiles_tenant_id on forge.profiles(tenant_id);
create index if not exists idx_profiles_email on forge.profiles(email);

comment on table forge.profiles is
'User identity record. tenant_id anchors default tenant. NO role/is_admin/persona columns — authority lives exclusively in platform_memberships and tenant_memberships.';

-- -----------------------------------------------------------------------------
-- 4. Platform and tenant roles are separate — explicit column names
-- -----------------------------------------------------------------------------

create table if not exists forge.platform_memberships (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references forge.profiles(id) on delete cascade,
  platform_role forge.platform_role_enum not null,
  is_active boolean not null default true,
  granted_by uuid references forge.profiles(id),
  granted_at timestamptz not null default now(),
  revoked_by uuid references forge.profiles(id),
  revoked_at timestamptz,
  reason text,
  unique (user_id, platform_role)
);

create index if not exists idx_platform_memberships_user_active
  on forge.platform_memberships(user_id, is_active);

comment on column forge.platform_memberships.platform_role is
'Canonical platform role. NOT a generic "role" column. Values from forge.platform_role_enum.';

create table if not exists forge.tenant_memberships (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  tenant_role forge.tenant_role_enum not null default 'viewer',
  is_active boolean not null default true,
  is_default boolean not null default false,
  granted_by uuid references forge.profiles(id),
  granted_at timestamptz not null default now(),
  revoked_by uuid references forge.profiles(id),
  revoked_at timestamptz,
  unique (tenant_id, user_id, tenant_role)
);

create index if not exists idx_tenant_memberships_tenant_user
  on forge.tenant_memberships(tenant_id, user_id);

create unique index if not exists ux_tenant_memberships_one_default
  on forge.tenant_memberships(user_id)
  where is_default = true and is_active = true;

comment on column forge.tenant_memberships.tenant_role is
'Canonical tenant role. NOT a generic "role" column. Values from forge.tenant_role_enum.';

-- -----------------------------------------------------------------------------
-- 5. Canonical permission model — role_catalog, permission_catalog, role_permissions
-- -----------------------------------------------------------------------------

create table if not exists forge.role_catalog (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  display_name text not null,
  description text,
  layer text not null,
  is_platform_role boolean not null default false,
  is_tenant_role boolean not null default false,
  is_persona boolean not null default false,
  priority integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table forge.role_catalog is
'Canonical role catalog. 3 platform roles + 13 tenant roles. super_admin is RETIRED — replaced by tenant_admin per ADR Option 2 (institute_owner > tenant_admin > admin).';

create table if not exists forge.permission_catalog (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  display_name text not null,
  description text,
  is_platform_level boolean not null default false,
  created_at timestamptz not null default now()
);

comment on table forge.permission_catalog is
'Canonical permission catalog. Platform-level: platform.<domain>.<action>. Tenant-level: <domain>.<action>. Tenant governance: tenant.<action>.';

create table if not exists forge.role_permissions (
  id uuid primary key default gen_random_uuid(),
  role_id uuid not null references forge.role_catalog(id) on delete cascade,
  permission_id uuid not null references forge.permission_catalog(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (role_id, permission_id)
);

comment on table forge.role_permissions is
'Many-to-many mapping between roles and permissions. This is the authoritative source — no function may hardcode role-to-permission mappings.';

-- -----------------------------------------------------------------------------
-- 6. Feature and entitlement core
-- -----------------------------------------------------------------------------

create table if not exists forge.feature_catalog (
  id uuid primary key default gen_random_uuid(),
  feature_key text not null unique,
  display_name text not null,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists forge.feature_permission_requirements (
  id uuid primary key default gen_random_uuid(),
  feature_id uuid not null references forge.feature_catalog(id) on delete cascade,
  permission_id uuid not null references forge.permission_catalog(id) on delete cascade,
  action text not null default 'access',
  created_at timestamptz not null default now(),
  unique (feature_id, permission_id, action)
);

comment on table forge.feature_permission_requirements is
'Maps features to the permissions required to access them. A feature gate checks both entitlement AND permission.';

create table if not exists forge.packages (
  id uuid primary key default gen_random_uuid(),
  package_key text not null unique,
  display_name text not null,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists forge.package_features (
  id uuid primary key default gen_random_uuid(),
  package_id uuid not null references forge.packages(id) on delete cascade,
  feature_id uuid not null references forge.feature_catalog(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (package_id, feature_id)
);

create table if not exists forge.tenant_entitlements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  package_id uuid references forge.packages(id),
  source text not null default 'manual',
  is_active boolean not null default true,
  starts_at timestamptz,
  expires_at timestamptz,
  configured_by uuid references forge.profiles(id),
  configured_at timestamptz not null default now(),
  unique (tenant_id, package_id)
);

create index if not exists idx_tenant_entitlements_tenant
  on forge.tenant_entitlements(tenant_id);

-- Module catalog (legacy module entitlements, kept for compatibility)
create table if not exists forge.module_catalog (
  id uuid primary key default gen_random_uuid(),
  module_key text not null unique,
  display_name text not null,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists forge.tenant_module_entitlements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  module_key text not null references forge.module_catalog(module_key),
  is_enabled boolean not null default false,
  source text not null default 'manual',
  configured_by uuid references forge.profiles(id),
  configured_at timestamptz not null default now(),
  unique (tenant_id, module_key)
);

create index if not exists idx_tenant_module_entitlements_tenant
  on forge.tenant_module_entitlements(tenant_id);

-- -----------------------------------------------------------------------------
-- 7. Canonical audit and support access
-- -----------------------------------------------------------------------------

create table if not exists forge.audit_events (
  id uuid primary key default gen_random_uuid(),
  scope_type forge.audit_scope_type_enum not null,
  tenant_id uuid references forge.tenants(id),
  actor_id uuid references forge.profiles(id),
  actor_platform_role forge.platform_role_enum,
  actor_tenant_role forge.tenant_role_enum,
  action_code text not null,
  entity_type text,
  entity_id uuid,
  before_data jsonb,
  after_data jsonb,
  metadata jsonb not null default '{}'::jsonb,
  request_id text,
  ip_hash text,
  user_agent_hash text,
  created_at timestamptz not null default now(),
  constraint audit_tenant_scope_requires_tenant check (
    scope_type <> 'tenant' or tenant_id is not null
  )
);

create index if not exists idx_audit_events_tenant_created
  on forge.audit_events(tenant_id, created_at desc);

create index if not exists idx_audit_events_actor_created
  on forge.audit_events(actor_id, created_at desc);

comment on table forge.audit_events is
'Immutable canonical audit trail. Every authorization-relevant action (role grants, revocations, tenant changes, support access, entitlement changes, privileged admin actions) must create a record here.';

create table if not exists forge.support_access_sessions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  requested_by uuid not null references forge.profiles(id),
  approved_by uuid references forge.profiles(id),
  status forge.support_session_status_enum not null default 'requested',
  access_reason text not null,
  sensitivity_level text not null default 'metadata',
  starts_at timestamptz,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  constraint support_session_expiry_valid check (
    expires_at is null or starts_at is null or expires_at > starts_at
  )
);

-- -----------------------------------------------------------------------------
-- 8. Canonical authorization helpers
-- -----------------------------------------------------------------------------
-- These are the ONLY functions that may decide access.
-- All use SECURITY DEFINER with hardened search_path = forge, pg_temp.
-- All revoke anon/PUBLIC, grant authenticated/service_role.
-- -----------------------------------------------------------------------------

-- is_service_role() — true if current role is service_role
create or replace function forge.is_service_role()
returns boolean
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select auth.role() = 'service_role';
$$;

-- current_tenant_id() — the active tenant for the current user
create or replace function forge.current_tenant_id()
returns uuid
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select tm.tenant_id
  from forge.tenant_memberships tm
  where tm.user_id = (select auth.uid() as uid)
    and tm.is_active = true
    and tm.is_default = true
  limit 1
$$;

-- has_platform_permission(p_permission_name text) — canonical platform permission check
create or replace function forge.has_platform_permission(p_permission_name text)
returns boolean
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.platform_memberships pm
    join forge.role_permissions rp on rp.role_id = (
      select rc.id from forge.role_catalog rc
      where rc.name = pm.platform_role::text
    )
    join forge.permission_catalog pc on pc.id = rp.permission_id
    where pm.user_id = auth.uid()
      and pm.is_active = true
      and pc.name = p_permission_name
      and pc.is_platform_level = true
  );
$$;

-- has_tenant_permission(p_tenant_id uuid, p_permission_name text) — canonical tenant permission check
create or replace function forge.has_tenant_permission(p_tenant_id uuid, p_permission_name text)
returns boolean
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.tenant_memberships tm
    join forge.role_permissions rp on rp.role_id = (
      select rc.id from forge.role_catalog rc
      where rc.name = tm.tenant_role::text
    )
    join forge.permission_catalog pc on pc.id = rp.permission_id
    where tm.tenant_id = p_tenant_id
      and tm.user_id = auth.uid()
      and tm.is_active = true
      and pc.name = p_permission_name
  );
$$;

-- has_platform_permission_for_user(p_user_id uuid, p_permission_name text) — for specific user
create or replace function forge.has_platform_permission_for_user(p_user_id uuid, p_permission_name text)
returns boolean
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.platform_memberships pm
    join forge.role_permissions rp on rp.role_id = (
      select rc.id from forge.role_catalog rc
      where rc.name = pm.platform_role::text
    )
    join forge.permission_catalog pc on pc.id = rp.permission_id
    where pm.user_id = p_user_id
      and pm.is_active = true
      and pc.name = p_permission_name
      and pc.is_platform_level = true
  );
$$;

-- has_tenant_permission_for_user(p_user_id uuid, p_tenant_id uuid, p_permission_name text)
create or replace function forge.has_tenant_permission_for_user(p_user_id uuid, p_tenant_id uuid, p_permission_name text)
returns boolean
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.tenant_memberships tm
    join forge.role_permissions rp on rp.role_id = (
      select rc.id from forge.role_catalog rc
      where rc.name = tm.tenant_role::text
    )
    join forge.permission_catalog pc on pc.id = rp.permission_id
    where tm.tenant_id = p_tenant_id
      and tm.user_id = p_user_id
      and tm.is_active = true
      and pc.name = p_permission_name
  );
$$;

-- can_access_feature(p_tenant_id uuid, p_feature_key text, p_action text)
create or replace function forge.can_access_feature(p_tenant_id uuid, p_feature_key text, p_action text default 'access')
returns boolean
language plpgsql
stable security definer
set search_path = forge, pg_temp
as $$
declare
  v_feature_id uuid;
  v_has_entitlement boolean;
  v_has_permission boolean;
begin
  -- 1. Feature must exist and be active
  select id into v_feature_id
  from forge.feature_catalog
  where feature_key = p_feature_key and is_active = true;
  if v_feature_id is null then return false; end if;

  -- 2. Tenant must have entitlement (via package)
  select exists (
    select 1
    from forge.tenant_entitlements te
    join forge.package_features pf on pf.package_id = te.package_id
    where te.tenant_id = p_tenant_id
      and pf.feature_id = v_feature_id
      and te.is_active = true
      and (te.expires_at is null or te.expires_at > now())
  ) into v_has_entitlement;
  if not v_has_entitlement then return false; end if;

  -- 3. User must have at least one required permission for this feature+action
  select exists (
    select 1
    from forge.feature_permission_requirements fpr
    join forge.tenant_memberships tm on tm.tenant_id = p_tenant_id and tm.user_id = auth.uid() and tm.is_active = true
    join forge.role_permissions rp on rp.role_id = (
      select rc.id from forge.role_catalog rc where rc.name = tm.tenant_role::text
    )
    where fpr.feature_id = v_feature_id
      and fpr.action = p_action
      and rp.permission_id = fpr.permission_id
  ) into v_has_permission;
  -- Also check platform-level permissions (platform admins can access all features)
  if not v_has_permission then
    select exists (
      select 1
      from forge.feature_permission_requirements fpr
      join forge.platform_memberships pm on pm.user_id = auth.uid() and pm.is_active = true
      join forge.role_permissions rp on rp.role_id = (
        select rc.id from forge.role_catalog rc where rc.name = pm.platform_role::text
      )
      where fpr.feature_id = v_feature_id
        and fpr.action = p_action
        and rp.permission_id = fpr.permission_id
    ) into v_has_permission;
  end if;

  return v_has_permission;
end;
$$;

-- can_assign_tenant_role(p_tenant_id uuid, p_target_role text)
-- Checks if current user can assign the target tenant role
create or replace function forge.can_assign_tenant_role(p_tenant_id uuid, p_target_role text)
returns boolean
language plpgsql
stable security definer
set search_path = forge, pg_temp
as $$
declare
  v_target_priority int;
  v_actor_priority int;
begin
  -- Service role can assign any role
  if forge.is_service_role() then return true; end if;

  -- Get target role priority
  select priority into v_target_priority
  from forge.role_catalog
  where name = p_target_role and is_tenant_role = true;
  if v_target_priority is null then return false; end if;

  -- Actor must have tenant.members.manage permission
  if not forge.has_tenant_permission(p_tenant_id, 'tenant.members.manage') then
    return false;
  end if;

  -- Get actor's tenant role priority
  select rc.priority into v_actor_priority
  from forge.tenant_memberships tm
  join forge.role_catalog rc on rc.name = tm.tenant_role::text
  where tm.tenant_id = p_tenant_id
    and tm.user_id = auth.uid()
    and tm.is_active = true
  order by rc.priority desc
  limit 1;

  -- Actor must have higher or equal priority to assign target role
  return v_actor_priority >= v_target_priority;
end;
$$;

-- can_manage_platform_role(p_target_role text)
-- Checks if current user can assign the target platform role
create or replace function forge.can_manage_platform_role(p_target_role text)
returns boolean
language plpgsql
stable security definer
set search_path = forge, pg_temp
as $$
declare
  v_target_priority int;
  v_actor_priority int;
begin
  -- Service role can assign any role
  if forge.is_service_role() then return true; end if;

  -- Get target role priority
  select priority into v_target_priority
  from forge.role_catalog
  where name = p_target_role and is_platform_role = true;
  if v_target_priority is null then return false; end if;

  -- Actor must have platform.users.invite permission
  if not forge.has_platform_permission('platform.users.invite') then
    return false;
  end if;

  -- Get actor's platform role priority
  select rc.priority into v_actor_priority
  from forge.platform_memberships pm
  join forge.role_catalog rc on rc.name = pm.platform_role::text
  where pm.user_id = auth.uid()
    and pm.is_active = true
  order by rc.priority desc
  limit 1;

  -- Actor must have higher priority than target (can't assign roles above your own)
  return v_actor_priority > v_target_priority;
end;
$$;

-- get_app_context() — returns the full authorization context for the current user
-- This is the canonical replacement for reading profiles.role in the frontend
create or replace function forge.get_app_context()
returns jsonb
language plpgsql
stable security definer
set search_path = forge, pg_temp
as $$
declare
  v_result jsonb;
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    return jsonb_build_object('authenticated', false);
  end if;

  select jsonb_build_object(
    'authenticated', true,
    'user_id', v_uid,
    'active_tenant_id', forge.current_tenant_id(),
    'platform_roles', (
      select jsonb_agg(jsonb_build_object(
        'role', pm.platform_role::text,
        'is_active', pm.is_active
      ))
      from forge.platform_memberships pm
      where pm.user_id = v_uid and pm.is_active = true
    ),
    'tenant_roles', (
      select jsonb_agg(jsonb_build_object(
        'tenant_id', tm.tenant_id,
        'role', tm.tenant_role::text,
        'is_default', tm.is_default,
        'is_active', tm.is_active
      ))
      from forge.tenant_memberships tm
      where tm.user_id = v_uid and tm.is_active = true
    ),
    'permissions', (
      select jsonb_agg(distinct pc.name)
      from (
        select pc.name
        from forge.platform_memberships pm
        join forge.role_permissions rp on rp.role_id = (
          select rc.id from forge.role_catalog rc where rc.name = pm.platform_role::text
        )
        join forge.permission_catalog pc on pc.id = rp.permission_id
        where pm.user_id = v_uid and pm.is_active = true
        union all
        select pc.name
        from forge.tenant_memberships tm
        join forge.role_permissions rp on rp.role_id = (
          select rc.id from forge.role_catalog rc where rc.name = tm.tenant_role::text
        )
        join forge.permission_catalog pc on pc.id = rp.permission_id
        where tm.user_id = v_uid and tm.is_active = true
      ) pc
    ),
    'entitlements', (
      select jsonb_agg(distinct jsonb_build_object(
        'feature_key', pf.feature_key,
        'is_enabled', pf.is_included,
        'is_addon', pf.is_addon,
        'module', fc.module,
        'display_name', fc.display_name
      ))
      from forge.tenant_entitlements te
      join forge.package_features pf on pf.package_id = te.package_id
      left join forge.feature_catalog fc on fc.feature_key = pf.feature_key
      where te.is_active = true
        and (te.expires_at is null or te.expires_at > now())
        and pf.is_included = true
    )
  ) into v_result;

  return v_result;
end;
$$;

-- get_my_permissions() — returns the list of permission names for the current user
create or replace function forge.get_my_permissions()
returns table(permission_name text)
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select distinct pc.name
  from forge.platform_memberships pm
  join forge.role_permissions rp on rp.role_id = (
    select rc.id from forge.role_catalog rc where rc.name = pm.platform_role::text
  )
  join forge.permission_catalog pc on pc.id = rp.permission_id
  where pm.user_id = auth.uid() and pm.is_active = true
  union
  select distinct pc.name
  from forge.tenant_memberships tm
  join forge.role_permissions rp on rp.role_id = (
    select rc.id from forge.role_catalog rc where rc.name = tm.tenant_role::text
  )
  join forge.permission_catalog pc on pc.id = rp.permission_id
  where tm.user_id = auth.uid() and tm.is_active = true;
$$;

-- Support access helpers
create or replace function forge.fc_support_sensitivity_permits(p_required text, p_granted text)
returns boolean
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select
    case
      when p_granted is null then false
      when p_granted = 'critical' then true
      when p_granted = 'sensitive' and p_required in ('metadata','read_only','sensitive') then true
      when p_granted = 'read_only' and p_required in ('metadata','read_only') then true
      when p_granted = 'metadata' and p_required = 'metadata' then true
      else false
    end
$$;

create or replace function forge.fc_has_active_support_access(
  p_tenant_id uuid,
  p_required_sensitivity text default 'metadata',
  p_user_id uuid default auth.uid()
)
returns boolean
language plpgsql
stable security definer
set search_path = forge, pg_temp
as $$
begin
  return exists (
    select 1
    from forge.support_access_sessions s
    where s.tenant_id = p_tenant_id
      and (s.requested_by = p_user_id or s.approved_by = p_user_id)
      and s.status in ('approved','active')
      and (s.starts_at is null or s.starts_at <= now())
      and (s.expires_at is null or s.expires_at > now())
      and forge.fc_support_sensitivity_permits(p_required_sensitivity, s.sensitivity_level)
  );
end
$$;

-- Tenant visibility helper
create or replace function forge.fc_is_tenant_member(p_tenant_id uuid, p_user_id uuid default auth.uid())
returns boolean
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.tenant_memberships tm
    where tm.user_id = p_user_id
      and tm.tenant_id = p_tenant_id
      and tm.is_active = true
  )
$$;

create or replace function forge.fc_tenant_visible(p_tenant_id uuid)
returns boolean
language sql
stable security definer
set search_path = forge, pg_temp
as $$
  select
    forge.fc_is_tenant_member(p_tenant_id)
    or forge.fc_has_active_support_access(p_tenant_id, 'metadata')
    or forge.has_platform_permission('platform.tenants.manage')
$$;

-- Module entitlement helper
create or replace function forge.fc_tenant_module_enabled(p_tenant_id uuid, p_module_key text)
returns boolean
language plpgsql
stable security definer
set search_path = forge, pg_temp
as $$
begin
  return exists (
    select 1
    from forge.tenant_module_entitlements te
    join forge.module_catalog mc on mc.module_key = te.module_key
    where te.tenant_id = p_tenant_id
      and te.module_key = p_module_key
      and te.is_enabled = true
      and mc.is_active = true
  );
end
$$;

-- Security hygiene: revoke anon/PUBLIC on all helpers, grant authenticated/service_role
revoke all on function forge.is_service_role() from public, anon;
revoke all on function forge.current_tenant_id() from public, anon;
revoke all on function forge.has_platform_permission(text) from public, anon;
revoke all on function forge.has_tenant_permission(uuid, text) from public, anon;
revoke all on function forge.has_platform_permission_for_user(uuid, text) from public, anon;
revoke all on function forge.has_tenant_permission_for_user(uuid, uuid, text) from public, anon;
revoke all on function forge.can_access_feature(uuid, text, text) from public, anon;
revoke all on function forge.can_assign_tenant_role(uuid, text) from public, anon;
revoke all on function forge.can_manage_platform_role(text) from public, anon;
revoke all on function forge.get_app_context() from public, anon;
revoke all on function forge.get_my_permissions() from public, anon;
revoke all on function forge.fc_support_sensitivity_permits(text, text) from public, anon;
revoke all on function forge.fc_has_active_support_access(uuid, text, uuid) from public, anon;
revoke all on function forge.fc_is_tenant_member(uuid, uuid) from public, anon;
revoke all on function forge.fc_tenant_visible(uuid) from public, anon;
revoke all on function forge.fc_tenant_module_enabled(uuid, text) from public, anon;

grant execute on function forge.is_service_role() to authenticated, service_role;
grant execute on function forge.current_tenant_id() to authenticated, service_role;
grant execute on function forge.has_platform_permission(text) to authenticated, service_role;
grant execute on function forge.has_tenant_permission(uuid, text) to authenticated, service_role;
grant execute on function forge.has_platform_permission_for_user(uuid, text) to authenticated, service_role;
grant execute on function forge.has_tenant_permission_for_user(uuid, uuid, text) to authenticated, service_role;
grant execute on function forge.can_access_feature(uuid, text, text) to authenticated, service_role;
grant execute on function forge.can_assign_tenant_role(uuid, text) to authenticated, service_role;
grant execute on function forge.can_manage_platform_role(text) to authenticated, service_role;
grant execute on function forge.get_app_context() to authenticated, service_role;
grant execute on function forge.get_my_permissions() to authenticated, service_role;
grant execute on function forge.fc_support_sensitivity_permits(text, text) to authenticated, service_role;
grant execute on function forge.fc_has_active_support_access(uuid, text, uuid) to authenticated, service_role;
grant execute on function forge.fc_is_tenant_member(uuid, uuid) to authenticated, service_role;
grant execute on function forge.fc_tenant_visible(uuid) to authenticated, service_role;
grant execute on function forge.fc_tenant_module_enabled(uuid, text) to authenticated, service_role;

-- Grant USAGE on schema to authenticated, service_role, and anon
grant usage on schema forge to authenticated, service_role, anon;

-- Grant SELECT on reference/catalog tables to authenticated
grant select on forge.role_catalog, forge.permission_catalog, forge.feature_catalog, forge.packages, forge.module_catalog to authenticated;

-- =============================================================================
-- End of forge core bootstrap
-- =============================================================================
