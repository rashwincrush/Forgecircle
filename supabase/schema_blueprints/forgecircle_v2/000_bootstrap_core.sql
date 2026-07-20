-- =============================================================================
-- ForgeCircle V2 Greenfield Core Schema Blueprint
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
--
-- Intent:
--   Clean-slate target schema for ForgeCircle multi-tenant SaaS.
--   This file captures the core database contract, not all 222 current tables.
--   Domain modules should extend these patterns.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 0. Extensions
-- -----------------------------------------------------------------------------

create extension if not exists "pgcrypto" with schema extensions;
create extension if not exists "uuid-ossp" with schema extensions;

-- -----------------------------------------------------------------------------
-- 1. Core enums
-- -----------------------------------------------------------------------------

do $$ begin
  create type public.tenant_status_enum as enum (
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
  create type public.platform_role_enum as enum (
    'platform_owner',
    'platform_admin',
    'implementation_admin',
    'support_admin',
    'billing_admin',
    'auditor'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.tenant_role_enum as enum (
    'tenant_owner',
    'tenant_admin',
    'placement_admin',
    'placement_officer',
    'alumni_admin',
    'content_moderator',
    'employer',
    'mentor',
    'alumni',
    'student',
    'member'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.audit_scope_type_enum as enum (
    'platform',
    'tenant',
    'support_session',
    'system'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.support_session_status_enum as enum (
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

create table if not exists public.tenants (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  legal_name text not null,
  display_name text not null,
  status public.tenant_status_enum not null default 'discovery',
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

comment on table public.tenants is
'One row per college/institute tenant. Retirement/delete must require platform_owner approval outside ordinary platform_admin powers.';

-- -----------------------------------------------------------------------------
-- 3. Identity / profiles
-- -----------------------------------------------------------------------------

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  tenant_id uuid not null references public.tenants(id),
  email text not null,
  full_name text,
  avatar_url text,
  lifecycle_status text not null default 'active',
  is_deleted boolean not null default false,
  -- PILOT COMPATIBILITY: legacy role/status fields for the current frontend.
  -- Long-term authority remains in platform_memberships / tenant_memberships.
  role text,
  is_active boolean not null default true,
  is_approved boolean not null default true,
  approval_status text not null default 'approved',
  alumni_verification_status text,
  blocked_at timestamptz,
  blocked_reason text,
  warned_until timestamptz,
  warning_reason text,
  -- Onboarding / profile-completion fields used by ProtectedRoute and OnboardingWizard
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
  default_tenant_id uuid references public.tenants(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_email_lowercase check (email = lower(email)),
  constraint profiles_default_tenant_matches check (
    default_tenant_id is null or default_tenant_id = tenant_id
  )
);

create index if not exists idx_profiles_tenant_id on public.profiles(tenant_id);
create index if not exists idx_profiles_email on public.profiles(email);

comment on table public.profiles is
'User identity record. tenant_id anchors default tenant. Profiles.role is a PILOT COMPATIBILITY denormalization of platform_memberships/tenant_memberships; long-term authority remains in those tables.';

-- -----------------------------------------------------------------------------
-- 4. Platform roles and tenant roles are separate
-- -----------------------------------------------------------------------------

create table if not exists public.platform_memberships (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.platform_role_enum not null,
  is_active boolean not null default true,
  granted_by uuid references public.profiles(id),
  granted_at timestamptz not null default now(),
  revoked_by uuid references public.profiles(id),
  revoked_at timestamptz,
  reason text,
  unique (user_id, role)
);

create index if not exists idx_platform_memberships_user_active
  on public.platform_memberships(user_id, is_active);

create table if not exists public.tenant_memberships (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.tenant_role_enum not null default 'member',
  is_active boolean not null default true,
  is_default boolean not null default false,
  granted_by uuid references public.profiles(id),
  granted_at timestamptz not null default now(),
  revoked_by uuid references public.profiles(id),
  revoked_at timestamptz,
  unique (tenant_id, user_id, role)
);

create index if not exists idx_tenant_memberships_tenant_user
  on public.tenant_memberships(tenant_id, user_id);

create unique index if not exists ux_tenant_memberships_one_default
  on public.tenant_memberships(user_id)
  where is_default = true and is_active = true;

comment on table public.platform_memberships is
'Platform/company-side authority. Separate from college tenant authority.';

comment on table public.tenant_memberships is
'College/institute-side authority. All tenant admin powers must be tenant-scoped.';

-- -----------------------------------------------------------------------------
-- 5. RLS helper functions
-- -----------------------------------------------------------------------------

create or replace function public.current_tenant_id()
returns uuid
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select tm.tenant_id
  from public.tenant_memberships tm
  where tm.user_id = (select auth.uid() as uid)
    and tm.is_active = true
    and tm.is_default = true
  limit 1
$$;

create or replace function public.is_platform_admin(p_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.platform_memberships pm
    where pm.user_id = p_user_id
      and pm.is_active = true
      and pm.role in ('platform_owner', 'platform_admin')
  )
$$;

create or replace function public.is_platform_owner(p_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.platform_memberships pm
    where pm.user_id = p_user_id
      and pm.is_active = true
      and pm.role = 'platform_owner'
  )
$$;

create or replace function public.is_tenant_admin(p_tenant_id uuid default public.current_tenant_id())
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.tenant_memberships tm
    where tm.user_id = (select auth.uid() as uid)
      and tm.tenant_id = p_tenant_id
      and tm.is_active = true
      and tm.role in ('tenant_owner', 'tenant_admin', 'placement_admin')
  )
$$;

-- Legacy/admin-like helper used by live DB health checks and migration compatibility.
create or replace function public.is_admin_like(p_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.tenant_memberships tm
    where tm.user_id = p_user_id
      and tm.is_active = true
      and tm.role::text in ('tenant_owner', 'tenant_admin', 'placement_admin', 'placement_officer')
  )
  or public.is_platform_admin(p_user_id)
  or public.is_platform_owner(p_user_id)
$$;

-- PILOT COMPATIBILITY: derive a legacy role string from platform/tenant memberships.
-- Used to populate profiles.role for the current frontend. Long-term authority remains
-- in platform_memberships and tenant_memberships.
create or replace function public.derive_legacy_role(p_user_id uuid)
returns text
language sql
stable security definer
set search_path = public, pg_temp
as $$
  select COALESCE(
    (
      select case pm.role::text
        when 'platform_owner' then 'super_admin'
        when 'platform_admin' then 'super_admin'
        when 'implementation_admin' then 'admin'
        when 'support_admin' then 'admin'
        when 'billing_admin' then 'admin'
        when 'auditor' then 'admin'
      end
      from public.platform_memberships pm
      where pm.user_id = p_user_id
        and pm.is_active = true
      order by array_position(
        array['platform_owner','platform_admin','implementation_admin','support_admin','billing_admin','auditor']::text[],
        pm.role::text
      )
      limit 1
    ),
    (
      select case tm.role::text
        when 'tenant_owner' then 'admin'
        when 'tenant_admin' then 'admin'
        when 'alumni_admin' then 'admin'
        when 'content_moderator' then 'admin'
        when 'placement_admin' then 'placement_officer'
        when 'placement_officer' then 'placement_officer'
        when 'employer' then 'employer'
        when 'mentor' then 'alumni'
        when 'alumni' then 'alumni'
        when 'student' then 'student'
        when 'member' then 'alumni'
      end
      from public.tenant_memberships tm
      where tm.user_id = p_user_id
        and tm.is_active = true
      order by array_position(
        array['tenant_owner','tenant_admin','alumni_admin','content_moderator','placement_admin','placement_officer','employer','mentor','alumni','student','member']::text[],
        tm.role::text
      )
      limit 1
    )
  );
$$;

create or replace function public.sync_profile_role(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.profiles
  set role = public.derive_legacy_role(p_user_id),
      updated_at = now()
  where id = p_user_id;
end;
$$;

create or replace function public.trg_sync_profile_role()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid;
begin
  if TG_OP = 'DELETE' then
    v_user_id := OLD.user_id;
  else
    v_user_id := NEW.user_id;
  end if;

  perform public.sync_profile_role(v_user_id);
  return null;
end;
$$;

drop trigger if exists trg_platform_memberships_sync_role on public.platform_memberships;
create trigger trg_platform_memberships_sync_role
  after insert or update or delete on public.platform_memberships
  for each row execute function public.trg_sync_profile_role();

drop trigger if exists trg_tenant_memberships_sync_role on public.tenant_memberships;
create trigger trg_tenant_memberships_sync_role
  after insert or update or delete on public.tenant_memberships
  for each row execute function public.trg_sync_profile_role();

-- PILOT COMPATIBILITY: replacement for legacy get_my_profile_full() used by the frontend.
create or replace function public.get_my_profile_full()
returns setof public.profiles
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform public.sync_profile_role(auth.uid());
  return query
  select *
  from public.profiles
  where id = auth.uid();
end;
$$;

-- Restrict execute so only authenticated/service_role can call it.
revoke all on function public.get_my_profile_full() from public, anon;
grant execute on function public.get_my_profile_full() to authenticated, service_role;

revoke all on function public.derive_legacy_role(uuid) from public, anon, authenticated;
revoke all on function public.sync_profile_role(uuid) from public, anon, authenticated;
grant execute on function public.derive_legacy_role(uuid) to service_role;
grant execute on function public.sync_profile_role(uuid) to service_role;

create or replace function public.fc_is_tenant_member(p_tenant_id uuid, p_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.tenant_memberships tm
    where tm.user_id = p_user_id
      and tm.tenant_id = p_tenant_id
      and tm.is_active = true
  )
$$;

create or replace function public.fc_support_sensitivity_permits(p_required text, p_granted text)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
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

create or replace function public.fc_has_active_support_access(
  p_tenant_id uuid,
  p_required_sensitivity text default 'metadata',
  p_user_id uuid default auth.uid()
)
returns boolean
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  return exists (
    select 1
    from public.support_access_sessions s
    where s.tenant_id = p_tenant_id
      and (s.requested_by = p_user_id or s.approved_by = p_user_id)
      and s.status in ('approved','active')
      and (s.starts_at is null or s.starts_at <= now())
      and (s.expires_at is null or s.expires_at > now())
      and public.fc_support_sensitivity_permits(p_required_sensitivity, s.sensitivity_level)
  );
end
$$;

create or replace function public.fc_tenant_module_enabled(p_tenant_id uuid, p_module_key text)
returns boolean
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  return exists (
    select 1
    from public.tenant_module_entitlements te
    join public.module_catalog mc on mc.module_key = te.module_key
    where te.tenant_id = p_tenant_id
      and te.module_key = p_module_key
      and te.is_enabled = true
      and mc.is_active = true
  );
end
$$;

create or replace function public.fc_tenant_visible(p_tenant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select
    public.fc_is_tenant_member(p_tenant_id)
    or public.fc_has_active_support_access(p_tenant_id, 'metadata')
$$;

-- Security hygiene: do not leave SECURITY DEFINER functions executable by anon.
revoke all on function public.current_tenant_id() from public, anon;
revoke all on function public.is_platform_admin(uuid) from public, anon;
revoke all on function public.is_platform_owner(uuid) from public, anon;
revoke all on function public.is_tenant_admin(uuid) from public, anon;
revoke all on function public.fc_tenant_visible(uuid) from public, anon;
revoke all on function public.fc_is_tenant_member(uuid, uuid) from public, anon;
revoke all on function public.fc_support_sensitivity_permits(text, text) from public, anon;
revoke all on function public.fc_has_active_support_access(uuid, text, uuid) from public, anon;
revoke all on function public.fc_tenant_module_enabled(uuid, text) from public, anon;
revoke all on function public.is_admin_like(uuid) from public, anon;

grant execute on function public.current_tenant_id() to authenticated, service_role;
grant execute on function public.is_platform_admin(uuid) to authenticated, service_role;
grant execute on function public.is_platform_owner(uuid) to authenticated, service_role;
grant execute on function public.is_tenant_admin(uuid) to authenticated, service_role;
grant execute on function public.fc_tenant_visible(uuid) to authenticated, service_role;
grant execute on function public.fc_is_tenant_member(uuid, uuid) to authenticated, service_role;
grant execute on function public.fc_support_sensitivity_permits(text, text) to authenticated, service_role;
grant execute on function public.fc_has_active_support_access(uuid, text, uuid) to authenticated, service_role;
grant execute on function public.fc_tenant_module_enabled(uuid, text) to authenticated, service_role;
grant execute on function public.is_admin_like(uuid) to authenticated, service_role;

-- -----------------------------------------------------------------------------
-- 6. Module/package layer: pricing-independent
-- -----------------------------------------------------------------------------

create table if not exists public.module_catalog (
  id uuid primary key default gen_random_uuid(),
  module_key text not null unique,
  display_name text not null,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.tenant_module_entitlements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  module_key text not null references public.module_catalog(module_key),
  is_enabled boolean not null default false,
  source text not null default 'manual',
  configured_by uuid references public.profiles(id),
  configured_at timestamptz not null default now(),
  unique (tenant_id, module_key)
);

create index if not exists idx_tenant_module_entitlements_tenant
  on public.tenant_module_entitlements(tenant_id);

-- -----------------------------------------------------------------------------
-- 7. Canonical audit and support access
-- -----------------------------------------------------------------------------

create table if not exists public.audit_events (
  id uuid primary key default gen_random_uuid(),
  scope_type public.audit_scope_type_enum not null,
  tenant_id uuid references public.tenants(id),
  actor_id uuid references public.profiles(id),
  actor_platform_role public.platform_role_enum,
  actor_tenant_role public.tenant_role_enum,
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
  on public.audit_events(tenant_id, created_at desc);

create index if not exists idx_audit_events_actor_created
  on public.audit_events(actor_id, created_at desc);

create table if not exists public.support_access_sessions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  requested_by uuid not null references public.profiles(id),
  approved_by uuid references public.profiles(id),
  status public.support_session_status_enum not null default 'requested',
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
-- 8. Example Tier 1 root tables
-- -----------------------------------------------------------------------------

create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  name text not null,
  description text,
  visibility text not null default 'tenant',
  -- Legacy compatibility fields the frontend expects
  is_private boolean not null default false,
  is_approved boolean not null default true,
  is_archived boolean not null default false,
  is_admin_only_posts boolean not null default false,
  alumni_only boolean not null default false,
  tags text[] default '{}',
  group_avatar_url text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_groups_tenant_id on public.groups(tenant_id);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  title text not null,
  description text,
  starts_at timestamptz,
  ends_at timestamptz,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_events_tenant_id on public.events(tenant_id);

create table if not exists public.jobs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  company_id uuid,
  title text not null,
  status text not null default 'draft',
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_jobs_tenant_id on public.jobs(tenant_id);

-- -----------------------------------------------------------------------------
-- 9. Example Tier 2 child tables
-- -----------------------------------------------------------------------------

create table if not exists public.group_members (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member',
  joined_at timestamptz not null default now(),
  unique (group_id, user_id)
);

create index if not exists idx_group_members_group_id on public.group_members(group_id);
create index if not exists idx_group_members_user_id on public.group_members(user_id);

create table if not exists public.event_rsvps (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'going',
  created_at timestamptz not null default now(),
  unique (event_id, user_id)
);

create index if not exists idx_event_rsvps_event_id on public.event_rsvps(event_id);
create index if not exists idx_event_rsvps_user_id on public.event_rsvps(user_id);

-- -----------------------------------------------------------------------------
-- 10. RLS baseline patterns
-- -----------------------------------------------------------------------------

alter table public.tenants enable row level security;
alter table public.profiles enable row level security;
alter table public.platform_memberships enable row level security;
alter table public.tenant_memberships enable row level security;
alter table public.module_catalog enable row level security;
alter table public.tenant_module_entitlements enable row level security;
alter table public.audit_events enable row level security;
alter table public.support_access_sessions enable row level security;
alter table public.groups enable row level security;
alter table public.events enable row level security;
alter table public.jobs enable row level security;
alter table public.group_members enable row level security;
alter table public.event_rsvps enable row level security;

-- Tenant roots: direct tenant_id.
create policy groups_tenant_select on public.groups
  for select to authenticated
  using (public.fc_tenant_visible(tenant_id));

create policy groups_tenant_insert on public.groups
  for insert to authenticated
  with check (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id));

create policy groups_tenant_update on public.groups
  for update to authenticated
  using (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
  with check (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id));

-- Tier 2 child: parent join.
create policy group_members_tenant_select on public.group_members
  for select to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_members.group_id
        and public.fc_tenant_visible(g.tenant_id)
    )
  );

create policy group_members_tenant_insert on public.group_members
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_members.group_id
        and g.tenant_id = public.current_tenant_id()
        and public.is_tenant_admin(g.tenant_id)
    )
  );

-- Profiles: restrictive tenant baseline plus narrower permissive access.
create policy profiles_tenant_scope_restrictive on public.profiles
  as restrictive
  for all to authenticated
  using (public.fc_is_tenant_member(tenant_id) or public.fc_has_active_support_access(tenant_id, 'metadata'))
  with check (public.fc_is_tenant_member(tenant_id) or public.fc_has_active_support_access(tenant_id, 'sensitive'));

create policy profiles_select_own on public.profiles
  for select to authenticated
  using (id = (select auth.uid() as uid));

create policy profiles_update_own_safe on public.profiles
  for update to authenticated
  using (id = (select auth.uid() as uid))
  with check (id = (select auth.uid() as uid) and tenant_id = public.current_tenant_id());

-- Platform-only write control for platform memberships.
create policy platform_memberships_owner_all on public.platform_memberships
  for all to authenticated
  using (public.is_platform_owner())
  with check (public.is_platform_owner());

-- Tenant membership control: tenant owner/admin scoped; platform owner override.
create policy tenant_memberships_select_self_or_admin on public.tenant_memberships
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
    or public.is_platform_admin()
  );

create policy tenant_memberships_tenant_admin_write on public.tenant_memberships
  for all to authenticated
  using (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
  with check (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id));

create policy tenant_memberships_platform_owner_write on public.tenant_memberships
  for all to authenticated
  using (public.is_platform_owner())
  with check (public.is_platform_owner());

-- Audit visibility: tenant admins see tenant audit; platform admins see platform.
create policy audit_events_tenant_admin_select on public.audit_events
  for select to authenticated
  using (
    (scope_type = 'tenant' and tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
    or public.is_platform_admin()
  );

create policy audit_events_insert_own_tenant on public.audit_events
  for insert to authenticated
  with check (
    tenant_id = public.current_tenant_id()
    and actor_id = (select auth.uid() as uid)
  );

-- Global catalog read.
create policy module_catalog_read on public.module_catalog
  for select to authenticated
  using (is_active = true);

-- Tenant entitlements: tenant admins/platform admins only.
create policy tenant_module_entitlements_admin_select on public.tenant_module_entitlements
  for select to authenticated
  using (
    (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
    or public.is_platform_admin()
  );

-- =============================================================================
-- End of V2 core blueprint
-- =============================================================================
