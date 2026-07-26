-- =============================================================================
-- ForgeCircle forge Schema — Product Tier 1 Root Tables
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
--
-- Purpose:
--   Create the missing Tier 1 product root tables that modules 003–005 expect
--   to already exist. These tables were omitted from 000_bootstrap_core.sql
--   during the V2→forge fork. This file is inserted between 000 and 001–012.
--
-- Tables created here:
--   - forge.groups
--   - forge.group_members
--   - forge.events
--   - forge.event_rsvps
--   - forge.jobs
--
-- SSOT invariants:
--   - Every table has tenant_id NOT NULL.
--   - Children reference a tenant-owned parent.
--   - No authorization columns (role, is_admin, persona) on identity tables.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Groups & group members (roots for module 003)
-- -----------------------------------------------------------------------------

create table if not exists forge.groups (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  name text not null,
  description text,
  created_by uuid not null references forge.profiles(id) on delete set null,
  visibility text not null default 'tenant',
  is_private boolean not null default false,
  is_admin_only_posts boolean not null default false,
  is_approved boolean not null default false,
  approval_status text not null default 'pending',
  is_rejected boolean not null default false,
  rejection_reason text,
  is_archived boolean not null default false,
  archived_at timestamptz,
  alumni_only boolean not null default false,
  category text,
  tags text[],
  group_avatar_url text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint groups_tenant_id_not_null check (tenant_id is not null),
  constraint groups_visibility_check check (visibility in ('public','tenant','private')),
  constraint groups_approval_status_check check (approval_status in ('pending','approved','rejected'))
);

create index if not exists idx_groups_tenant_id on forge.groups(tenant_id);
create index if not exists idx_groups_created_by on forge.groups(created_by);
create index if not exists idx_groups_visibility on forge.groups(visibility);
create index if not exists idx_groups_is_archived on forge.groups(is_archived);

comment on table forge.groups is
'Tenant-scoped groups. Created as Tier 1 root for module 003.';


create table if not exists forge.group_members (
  group_id uuid not null references forge.groups(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  role text not null default 'member',
  status text not null default 'active',
  joined_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  invitation_email_sent_at timestamptz,
  invitation_token text,
  invitation_expires_at timestamptz,
  primary key (group_id, user_id),
  constraint group_members_status_check check (status in ('active','pending','removed','rejected')),
  constraint group_members_role_check check (role in ('member','admin','moderator'))
);

create index if not exists idx_group_members_user_id on forge.group_members(user_id);

comment on table forge.group_members is
'Many-to-many membership between groups and profiles. Module 003 extends this with group_memberships for request flows.';


-- -----------------------------------------------------------------------------
-- 2. Events & RSVPs (roots for module 004)
-- -----------------------------------------------------------------------------

create table if not exists forge.events (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  title text not null,
  description text,
  short_description text,
  long_description text,
  start_date timestamptz not null,
  end_date timestamptz not null,
  start_at timestamptz,
  end_at timestamptz,
  venue text,
  location text,
  is_virtual boolean not null default false,
  virtual_link text,
  virtual_meeting_link text,
  organizer_id uuid references forge.profiles(id) on delete set null,
  created_by uuid not null references forge.profiles(id) on delete set null,
  updated_by uuid references forge.profiles(id) on delete set null,
  featured_image_url text,
  featured_image_path text,
  is_featured boolean not null default false,
  is_published boolean not null default false,
  is_public boolean not null default true,
  is_approved boolean not null default false,
  is_rejected boolean not null default false,
  approval_status text not null default 'pending',
  rejection_reason text,
  requires_approval boolean not null default true,
  registration_required boolean not null default true,
  registration_url text,
  registration_deadline timestamptz,
  category text not null default 'General',
  event_type text not null default 'networking',
  status text not null default 'pending',
  max_attendees integer,
  price numeric(10,2),
  price_type text,
  cost text,
  has_cost boolean not null default false,
  sponsors text,
  sponsor_info text,
  tags text[],
  requirements text[],
  amenities text[],
  gallery text[],
  agenda jsonb,
  additional_info text,
  allow_volunteering boolean not null default false,
  allow_waitlist boolean not null default false,
  group_id uuid references forge.groups(id) on delete set null,
  reviewed_by uuid references forge.profiles(id) on delete set null,
  reviewed_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint events_tenant_id_not_null check (tenant_id is not null),
  constraint events_approval_status_check check (approval_status in ('pending','approved','rejected')),
  constraint events_status_check check (status in ('pending','published','draft','archived','cancelled'))
);

create index if not exists idx_events_tenant_id on forge.events(tenant_id);
create index if not exists idx_events_created_by on forge.events(created_by);
create index if not exists idx_events_start_date on forge.events(start_date);
create index if not exists idx_events_status on forge.events(status);
create index if not exists idx_events_group_id on forge.events(group_id);

comment on table forge.events is
'Tenant-scoped events. Created as Tier 1 root for module 004.';


create table if not exists forge.event_rsvps (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references forge.events(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  attendance_status text not null default 'registered',
  wants_to_volunteer boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (event_id, user_id),
  constraint event_rsvps_attendance_status_check check (attendance_status in ('registered','attended','cancelled','no_show'))
);

create index if not exists idx_event_rsvps_event_id on forge.event_rsvps(event_id);
create index if not exists idx_event_rsvps_user_id on forge.event_rsvps(user_id);

comment on table forge.event_rsvps is
'Event RSVPs. Module 004 adds updated_at and policies.';


-- -----------------------------------------------------------------------------
-- 3. Jobs (root for module 005)
-- -----------------------------------------------------------------------------

create table if not exists forge.jobs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  title text not null,
  description text,
  location text,
  job_type text,
  company_id uuid references forge.companies(id) on delete set null,
  placement_drive_id uuid references forge.placement_drives(id) on delete set null,
  created_by uuid not null references forge.profiles(id) on delete set null,
  updated_by uuid references forge.profiles(id) on delete set null,
  status text not null default 'draft',
  is_active boolean not null default true,
  is_approved boolean not null default false,
  is_rejected boolean not null default false,
  approval_status text not null default 'pending',
  rejection_reason text,
  reviewed_by uuid references forge.profiles(id) on delete set null,
  reviewed_at timestamptz,
  application_deadline timestamptz,
  salary_min numeric(12,2),
  salary_max numeric(12,2),
  currency text not null default 'INR',
  skills text[],
  requirements text,
  experience_required text,
  education_required text,
  education_level text,
  external_url text,
  application_url text,
  apply_url text,
  external_apply_url text,
  application_instructions text,
  contact_email text,
  contact_name text,
  contact_phone text,
  is_verified boolean not null default false,
  published_at timestamptz,
  opens_at timestamptz,
  closes_at timestamptz,
  archived_at timestamptz,
  archived_by uuid references forge.profiles(id) on delete set null,
  job_origin text not null default 'employer_posted',
  employer_owner_id uuid references forge.profiles(id) on delete set null,
  co_owner_id uuid references forge.profiles(id) on delete set null,
  placement_visibility text not null default 'all',
  placement_status text not null default 'not_participating',
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint jobs_tenant_id_not_null check (tenant_id is not null),
  constraint jobs_approval_status_check check (approval_status in ('pending','approved','rejected')),
  constraint jobs_status_check check (status in ('draft','published','closed','archived')),
  constraint jobs_placement_visibility_check check (placement_visibility in ('all','selected','tenant')),
  constraint jobs_placement_status_check check (placement_status in ('not_participating','in_review','approved','rejected')),
  constraint jobs_job_origin_check check (job_origin in ('employer_posted','admin_posted','imported','quick_link'))
);

create index if not exists idx_jobs_tenant_id on forge.jobs(tenant_id);
create index if not exists idx_jobs_company_id on forge.jobs(company_id);
create index if not exists idx_jobs_created_by on forge.jobs(created_by);
create index if not exists idx_jobs_status on forge.jobs(status);
create index if not exists idx_jobs_placement_drive_id on forge.jobs(placement_drive_id);

comment on table forge.jobs is
'Tenant-scoped job postings. Created as Tier 1 root for module 005; extended with placement fields in 005.';
