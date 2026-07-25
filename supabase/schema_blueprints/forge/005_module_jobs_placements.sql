-- =============================================================================
-- ForgeCircle forge Schema — Module 005: Jobs & Placements
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
-- Depends: 000_bootstrap_core.sql, 000_rls_baseline.sql, 000_catalog_seed.sql,
--          001_module_identity_admin.sql
--
-- Domain rules:
--   * Tier 1 roots carry tenant_id: companies, jobs, placement_drives,
--     employer_pipeline_stages, placement_eligibility_rules,
--     student_placement_profiles.
--   * jobs is defined in 000_bootstrap_core.sql; this module extends it.
--   * Tier 2 children use parent-join EXISTS for RLS.
--   * Tenant members can see published jobs/companies.
--   * Placement staff (canonical permission: tenant.placement.manage) manage
--     the module.
--
-- Corrections from V2 module 005:
--   1. All public. → forge.
--   2. fc_is_placement_staff() rewritten to use has_tenant_permission(...)
--      instead of hardcoded role names.
--   3. search_path = forge, pg_temp on helpers.
--   4. Every FOR ALL policy has BOTH USING and WITH CHECK.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Module enums
-- -----------------------------------------------------------------------------

do $$ begin
  create type forge.job_status_enum as enum ('draft', 'published', 'closed', 'archived');
exception when duplicate_object then null;
end $$;

do $$ begin
  create type forge.application_status_enum as enum (
    'new', 'screening', 'interview', 'offered', 'hired', 'rejected', 'withdrawn'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type forge.offer_status_enum as enum ('draft', 'sent', 'accepted', 'declined', 'expired');
exception when duplicate_object then null;
end $$;

do $$ begin
  create type forge.placement_drive_status_enum as enum ('draft', 'active', 'closed', 'archived');
exception when duplicate_object then null;
end $$;

-- -----------------------------------------------------------------------------
-- Helper: placement staff can manage jobs/placements within a tenant.
-- Canonical permission: tenant.placement.manage (granted to tenant_owner,
-- tenant_admin, placement_admin, placement_officer per 000_catalog_seed.sql).
-- -----------------------------------------------------------------------------

create or replace function forge.fc_is_placement_staff(p_tenant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select forge.has_tenant_permission(p_tenant_id, 'tenant.placement.manage')
$$;

revoke all on function forge.fc_is_placement_staff(uuid) from public, anon;
grant execute on function forge.fc_is_placement_staff(uuid) to authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Tier 1 roots
-- -----------------------------------------------------------------------------

create table if not exists forge.companies (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  name text not null,
  website text,
  description text,
  logo_url text,
  status text not null default 'active',
  is_featured boolean not null default false,
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_companies_tenant_id on forge.companies(tenant_id);
create index if not exists idx_companies_status on forge.companies(status);

comment on table forge.companies is
'Employer/company records posted inside a tenant. Tenant members see active companies.';


create table if not exists forge.placement_drives (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  name text not null,
  description text,
  starts_at timestamptz,
  ends_at timestamptz,
  status text not null default 'draft',
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_placement_drives_tenant_id on forge.placement_drives(tenant_id);
create index if not exists idx_placement_drives_status on forge.placement_drives(status);

comment on table forge.placement_drives is
'Placement drive/campaign root for a tenant.';


create table if not exists forge.employer_pipeline_stages (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  name text not null,
  sort_order integer not null default 0,
  color text,
  is_default boolean not null default false,
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, name)
);

create index if not exists idx_employer_pipeline_stages_tenant_id
  on forge.employer_pipeline_stages(tenant_id);

comment on table forge.employer_pipeline_stages is
'Stages of the recruitment pipeline inside a tenant.';


create table if not exists forge.placement_eligibility_rules (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  name text not null,
  description text,
  criteria jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_placement_eligibility_rules_tenant_id
  on forge.placement_eligibility_rules(tenant_id);

comment on table forge.placement_eligibility_rules is
'Rules that determine whether a student is eligible for a drive or job.';


create table if not exists forge.student_placement_profiles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  resume_url text,
  cgpa numeric,
  graduation_year integer,
  course text,
  branch text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, user_id)
);

create index if not exists idx_student_placement_profiles_tenant_id
  on forge.student_placement_profiles(tenant_id);
create index if not exists idx_student_placement_profiles_user_id
  on forge.student_placement_profiles(user_id);

comment on table forge.student_placement_profiles is
'Student-facing placement profile scoped to a tenant.';

-- -----------------------------------------------------------------------------
-- Extend jobs (created in 000_bootstrap_core.sql) with placement fields.
-- -----------------------------------------------------------------------------

alter table forge.jobs
  add column if not exists description text,
  add column if not exists location text,
  add column if not exists job_type text,
  add column if not exists salary_min numeric,
  add column if not exists salary_max numeric,
  add column if not exists currency text default 'INR',
  add column if not exists placement_drive_id uuid,
  add column if not exists opens_at timestamptz,
  add column if not exists closes_at timestamptz,
  add column if not exists published_at timestamptz;

alter table forge.jobs
  drop constraint if exists fk_jobs_company,
  drop constraint if exists fk_jobs_placement_drive,
  drop constraint if exists fk_jobs_created_by;

alter table forge.jobs
  add constraint fk_jobs_company
    foreign key (company_id) references forge.companies(id) on delete set null,
  add constraint fk_jobs_placement_drive
    foreign key (placement_drive_id) references forge.placement_drives(id) on delete set null,
  add constraint fk_jobs_created_by
    foreign key (created_by) references forge.profiles(id) on delete set null;

create index if not exists idx_jobs_company_id on forge.jobs(company_id);
create index if not exists idx_jobs_placement_drive_id on forge.jobs(placement_drive_id);
create index if not exists idx_jobs_status on forge.jobs(status);
create index if not exists idx_jobs_job_type on forge.jobs(job_type);
create index if not exists idx_jobs_published_at on forge.jobs(published_at desc);

comment on table forge.jobs is
'Job posting inside a tenant. Created in 000_bootstrap_core.sql and extended here.';

-- -----------------------------------------------------------------------------
-- Tier 2 children
-- -----------------------------------------------------------------------------

create table if not exists forge.company_team_members (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references forge.companies(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  role text not null default 'member',
  is_active boolean not null default true,
  is_primary_contact boolean not null default false,
  tenant_membership_id uuid references forge.tenant_memberships(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, user_id)
);

create index if not exists idx_company_team_members_company_id on forge.company_team_members(company_id);
create index if not exists idx_company_team_members_user_id on forge.company_team_members(user_id);

comment on table forge.company_team_members is
'Users attached to a company/employer record inside a tenant.';


create table if not exists forge.job_applications (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references forge.jobs(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  status text not null default 'new',
  current_stage_id uuid references forge.employer_pipeline_stages(id) on delete set null,
  resume_url text,
  cover_letter text,
  source text,
  applied_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (job_id, user_id)
);

create index if not exists idx_job_applications_job_id on forge.job_applications(job_id);
create index if not exists idx_job_applications_user_id on forge.job_applications(user_id);
create index if not exists idx_job_applications_status on forge.job_applications(status);
create index if not exists idx_job_applications_stage_id on forge.job_applications(current_stage_id);

comment on table forge.job_applications is
'Applications from a user to a job. RLS joins to the job parent.';


create table if not exists forge.job_bookmarks (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references forge.jobs(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (job_id, user_id)
);

create index if not exists idx_job_bookmarks_job_id on forge.job_bookmarks(job_id);
create index if not exists idx_job_bookmarks_user_id on forge.job_bookmarks(user_id);

comment on table forge.job_bookmarks is
'User bookmarks of jobs.';


create table if not exists forge.job_alerts (
  id uuid primary key default gen_random_uuid(),
  student_placement_profile_id uuid not null references forge.student_placement_profiles(id) on delete cascade,
  name text,
  criteria jsonb not null default '{}'::jsonb,
  frequency text not null default 'daily',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_job_alerts_profile_id on forge.job_alerts(student_placement_profile_id);

comment on table forge.job_alerts is
'Saved search alerts owned by a student placement profile.';


create table if not exists forge.job_alert_matches (
  id uuid primary key default gen_random_uuid(),
  job_alert_id uuid not null references forge.job_alerts(id) on delete cascade,
  job_id uuid not null references forge.jobs(id) on delete cascade,
  notified_at timestamptz,
  created_at timestamptz not null default now(),
  unique (job_alert_id, job_id)
);

create index if not exists idx_job_alert_matches_alert_id on forge.job_alert_matches(job_alert_id);
create index if not exists idx_job_alert_matches_job_id on forge.job_alert_matches(job_id);

comment on table forge.job_alert_matches is
'Matched jobs for a saved alert.';


create table if not exists forge.offer_letters (
  id uuid primary key default gen_random_uuid(),
  job_application_id uuid not null references forge.job_applications(id) on delete cascade,
  status text not null default 'draft',
  offer_amount numeric,
  currency text default 'INR',
  joining_date date,
  expires_at timestamptz,
  sent_by uuid references forge.profiles(id),
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_offer_letters_application_id on forge.offer_letters(job_application_id);

comment on table forge.offer_letters is
'Offer letter issued for a job application.';


create table if not exists forge.job_offer_responses (
  id uuid primary key default gen_random_uuid(),
  offer_letter_id uuid not null references forge.offer_letters(id) on delete cascade,
  response text not null,
  notes text,
  responded_by uuid references forge.profiles(id),
  responded_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_job_offer_responses_offer_id on forge.job_offer_responses(offer_letter_id);

comment on table forge.job_offer_responses is
'Candidate or staff response to an offer letter.';


create table if not exists forge.placement_eligibility_overrides (
  id uuid primary key default gen_random_uuid(),
  placement_eligibility_rule_id uuid not null references forge.placement_eligibility_rules(id) on delete cascade,
  student_placement_profile_id uuid not null references forge.student_placement_profiles(id) on delete cascade,
  is_eligible boolean not null,
  reason text,
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (placement_eligibility_rule_id, student_placement_profile_id)
);

create index if not exists idx_placement_eligibility_overrides_rule_id
  on forge.placement_eligibility_overrides(placement_eligibility_rule_id);
create index if not exists idx_placement_eligibility_overrides_profile_id
  on forge.placement_eligibility_overrides(student_placement_profile_id);

comment on table forge.placement_eligibility_overrides is
'Per-student override of an eligibility rule.';

-- -----------------------------------------------------------------------------
-- Additional FK indexes
-- -----------------------------------------------------------------------------

create index if not exists idx_jobs_created_by on forge.jobs(created_by);
create index if not exists idx_companies_created_by on forge.companies(created_by);
create index if not exists idx_placement_drives_created_by on forge.placement_drives(created_by);
create index if not exists idx_employer_pipeline_stages_created_by on forge.employer_pipeline_stages(created_by);
create index if not exists idx_placement_eligibility_rules_created_by on forge.placement_eligibility_rules(created_by);
create index if not exists idx_company_team_members_tenant_membership_id on forge.company_team_members(tenant_membership_id);
create index if not exists idx_offer_letters_sent_by on forge.offer_letters(sent_by);
create index if not exists idx_job_offer_responses_responded_by on forge.job_offer_responses(responded_by);
create index if not exists idx_placement_eligibility_overrides_created_by on forge.placement_eligibility_overrides(created_by);

-- -----------------------------------------------------------------------------
-- Enable RLS
-- -----------------------------------------------------------------------------

alter table forge.companies enable row level security;
alter table forge.placement_drives enable row level security;
alter table forge.employer_pipeline_stages enable row level security;
alter table forge.placement_eligibility_rules enable row level security;
alter table forge.student_placement_profiles enable row level security;
alter table forge.jobs enable row level security;
alter table forge.company_team_members enable row level security;
alter table forge.job_applications enable row level security;
alter table forge.job_bookmarks enable row level security;
alter table forge.job_alerts enable row level security;
alter table forge.job_alert_matches enable row level security;
alter table forge.offer_letters enable row level security;
alter table forge.job_offer_responses enable row level security;
alter table forge.placement_eligibility_overrides enable row level security;

-- -----------------------------------------------------------------------------
-- RLS policies
-- -----------------------------------------------------------------------------

-- companies
drop policy if exists companies_tenant_select on forge.companies;

create policy companies_select on forge.companies
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and forge.fc_tenant_visible(tenant_id)
    and (
      status = 'active'
      or forge.fc_is_placement_staff(tenant_id)
      or forge.fc_has_active_support_access(tenant_id, 'metadata')
      or exists (
        select 1 from forge.company_team_members ctm
        where ctm.company_id = companies.id
          and ctm.user_id = (select auth.uid() as uid)
          and ctm.is_active = true
      )
    )
  );

create policy companies_insert on forge.companies
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

create policy companies_update on forge.companies
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

create policy companies_delete on forge.companies
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

-- placement_drives
drop policy if exists placement_drives_select on forge.placement_drives;

create policy placement_drives_select on forge.placement_drives
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and forge.fc_tenant_visible(tenant_id)
    and (
      status = 'active'
      or forge.fc_is_placement_staff(tenant_id)
      or forge.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

create policy placement_drives_insert on forge.placement_drives
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

create policy placement_drives_update on forge.placement_drives
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

create policy placement_drives_delete on forge.placement_drives
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

-- employer_pipeline_stages
drop policy if exists employer_pipeline_stages_select on forge.employer_pipeline_stages;

create policy employer_pipeline_stages_select on forge.employer_pipeline_stages
  for select to authenticated
  using (forge.fc_tenant_visible(tenant_id));

create policy employer_pipeline_stages_insert on forge.employer_pipeline_stages
  for insert to authenticated
  with check (
    tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

create policy employer_pipeline_stages_update on forge.employer_pipeline_stages
  for update to authenticated
  using (
    tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  )
  with check (
    tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

create policy employer_pipeline_stages_delete on forge.employer_pipeline_stages
  for delete to authenticated
  using (
    tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

-- placement_eligibility_rules
drop policy if exists placement_eligibility_rules_select on forge.placement_eligibility_rules;

create policy placement_eligibility_rules_select on forge.placement_eligibility_rules
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and forge.fc_tenant_visible(tenant_id)
  );

create policy placement_eligibility_rules_insert on forge.placement_eligibility_rules
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

create policy placement_eligibility_rules_update on forge.placement_eligibility_rules
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

create policy placement_eligibility_rules_delete on forge.placement_eligibility_rules
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

-- student_placement_profiles
drop policy if exists student_placement_profiles_select on forge.student_placement_profiles;

create policy student_placement_profiles_select on forge.student_placement_profiles
  for select to authenticated
  using (
    forge.fc_tenant_visible(tenant_id)
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff(tenant_id)
      or forge.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

create policy student_placement_profiles_insert on forge.student_placement_profiles
  for insert to authenticated
  with check (
    tenant_id = forge.current_tenant_id()
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff(tenant_id)
    )
  );

create policy student_placement_profiles_update on forge.student_placement_profiles
  for update to authenticated
  using (
    tenant_id = forge.current_tenant_id()
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff(tenant_id)
    )
  )
  with check (
    tenant_id = forge.current_tenant_id()
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff(tenant_id)
    )
  );

create policy student_placement_profiles_delete on forge.student_placement_profiles
  for delete to authenticated
  using (
    tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

-- jobs (extended from 000_bootstrap_core.sql)
drop policy if exists jobs_tenant_select on forge.jobs;

create policy jobs_select on forge.jobs
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and forge.fc_tenant_visible(tenant_id)
    and (
      status = 'published'
      or forge.fc_is_placement_staff(tenant_id)
      or forge.fc_has_active_support_access(tenant_id, 'metadata')
      or exists (
        select 1 from forge.company_team_members ctm
        where ctm.company_id = jobs.company_id
          and ctm.user_id = (select auth.uid() as uid)
          and ctm.is_active = true
      )
    )
  );

create policy jobs_insert on forge.jobs
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
    and (company_id is null or exists (
      select 1 from forge.companies c
      where c.id = jobs.company_id and c.tenant_id = jobs.tenant_id
    ))
    and (placement_drive_id is null or exists (
      select 1 from forge.placement_drives pd
      where pd.id = jobs.placement_drive_id and pd.tenant_id = jobs.tenant_id
    ))
  );

create policy jobs_update on forge.jobs
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
    and (company_id is null or exists (
      select 1 from forge.companies c
      where c.id = jobs.company_id and c.tenant_id = jobs.tenant_id
    ))
    and (placement_drive_id is null or exists (
      select 1 from forge.placement_drives pd
      where pd.id = jobs.placement_drive_id and pd.tenant_id = jobs.tenant_id
    ))
  );

create policy jobs_delete on forge.jobs
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'jobs')
    and tenant_id = forge.current_tenant_id()
    and forge.fc_is_placement_staff(tenant_id)
  );

-- company_team_members
create policy company_team_members_select on forge.company_team_members
  for select to authenticated
  using (
    exists (
      select 1 from forge.companies c
      where c.id = company_team_members.company_id
        and forge.fc_tenant_visible(c.tenant_id)
    )
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff((select c.tenant_id from forge.companies c where c.id = company_team_members.company_id))
      or forge.fc_has_active_support_access((select c.tenant_id from forge.companies c where c.id = company_team_members.company_id), 'metadata')
    )
  );

create policy company_team_members_insert on forge.company_team_members
  for insert to authenticated
  with check (
    exists (
      select 1 from forge.companies c
      where c.id = company_team_members.company_id
        and c.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(c.tenant_id)
    )
  );

create policy company_team_members_update on forge.company_team_members
  for update to authenticated
  using (
    exists (
      select 1 from forge.companies c
      where c.id = company_team_members.company_id
        and c.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(c.tenant_id)
    )
  )
  with check (
    exists (
      select 1 from forge.companies c
      where c.id = company_team_members.company_id
        and c.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(c.tenant_id)
    )
  );

create policy company_team_members_delete on forge.company_team_members
  for delete to authenticated
  using (
    exists (
      select 1 from forge.companies c
      where c.id = company_team_members.company_id
        and c.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(c.tenant_id)
    )
  );

-- job_applications
create policy job_applications_select on forge.job_applications
  for select to authenticated
  using (
    exists (
      select 1 from forge.jobs j
      where j.id = job_applications.job_id
        and forge.fc_tenant_visible(j.tenant_id)
    )
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff((select j.tenant_id from forge.jobs j where j.id = job_applications.job_id))
      or forge.fc_has_active_support_access((select j.tenant_id from forge.jobs j where j.id = job_applications.job_id), 'metadata')
    )
  );

create policy job_applications_insert on forge.job_applications
  for insert to authenticated
  with check (
    user_id = (select auth.uid() as uid)
    and exists (
      select 1 from forge.jobs j
      where j.id = job_applications.job_id
        and j.tenant_id = forge.current_tenant_id()
        and j.status = 'published'
    )
    and (current_stage_id is null or exists (
      select 1 from forge.employer_pipeline_stages eps
      where eps.id = job_applications.current_stage_id
        and eps.tenant_id = (select j.tenant_id from forge.jobs j where j.id = job_applications.job_id)
    ))
  );

create policy job_applications_update on forge.job_applications
  for update to authenticated
  using (
    exists (
      select 1 from forge.jobs j
      where j.id = job_applications.job_id
        and j.tenant_id = forge.current_tenant_id()
    )
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff((select j.tenant_id from forge.jobs j where j.id = job_applications.job_id))
    )
  )
  with check (
    exists (
      select 1 from forge.jobs j
      where j.id = job_applications.job_id
        and j.tenant_id = forge.current_tenant_id()
    )
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff((select j.tenant_id from forge.jobs j where j.id = job_applications.job_id))
    )
    and (current_stage_id is null or exists (
      select 1 from forge.employer_pipeline_stages eps
      where eps.id = job_applications.current_stage_id
        and eps.tenant_id = (select j.tenant_id from forge.jobs j where j.id = job_applications.job_id)
    ))
  );

create policy job_applications_delete on forge.job_applications
  for delete to authenticated
  using (
    exists (
      select 1 from forge.jobs j
      where j.id = job_applications.job_id
        and j.tenant_id = forge.current_tenant_id()
    )
    and (
      user_id = (select auth.uid() as uid)
      or forge.fc_is_placement_staff((select j.tenant_id from forge.jobs j where j.id = job_applications.job_id))
    )
  );

-- job_bookmarks
create policy job_bookmarks_select on forge.job_bookmarks
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    and exists (
      select 1 from forge.jobs j
      where j.id = job_bookmarks.job_id
        and forge.fc_tenant_visible(j.tenant_id)
    )
  );

create policy job_bookmarks_insert on forge.job_bookmarks
  for insert to authenticated
  with check (
    user_id = (select auth.uid() as uid)
    and exists (
      select 1 from forge.jobs j
      where j.id = job_bookmarks.job_id
        and j.tenant_id = forge.current_tenant_id()
    )
  );

create policy job_bookmarks_delete on forge.job_bookmarks
  for delete to authenticated
  using (
    user_id = (select auth.uid() as uid)
    and exists (
      select 1 from forge.jobs j
      where j.id = job_bookmarks.job_id
        and j.tenant_id = forge.current_tenant_id()
    )
  );

-- job_alerts
create policy job_alerts_select on forge.job_alerts
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled((select sp.tenant_id from forge.student_placement_profiles sp where sp.id = job_alerts.student_placement_profile_id), 'jobs')
    and exists (
      select 1 from forge.student_placement_profiles sp
      where sp.id = job_alerts.student_placement_profile_id
        and forge.fc_tenant_visible(sp.tenant_id)
    )
    and (
      (select auth.uid() as uid) = (select sp.user_id from forge.student_placement_profiles sp where sp.id = job_alerts.student_placement_profile_id)
      or forge.fc_is_placement_staff((select sp.tenant_id from forge.student_placement_profiles sp where sp.id = job_alerts.student_placement_profile_id))
      or forge.fc_has_active_support_access((select sp.tenant_id from forge.student_placement_profiles sp where sp.id = job_alerts.student_placement_profile_id), 'metadata')
    )
  );

create policy job_alerts_insert on forge.job_alerts
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled((select sp.tenant_id from forge.student_placement_profiles sp where sp.id = job_alerts.student_placement_profile_id), 'jobs')
    and (
      exists (
        select 1 from forge.student_placement_profiles sp
        where sp.id = job_alerts.student_placement_profile_id
          and sp.tenant_id = forge.current_tenant_id()
          and sp.user_id = (select auth.uid() as uid)
      )
      or forge.fc_is_placement_staff(forge.current_tenant_id())
    )
  );

create policy job_alerts_update on forge.job_alerts
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled((select sp.tenant_id from forge.student_placement_profiles sp where sp.id = job_alerts.student_placement_profile_id), 'jobs')
    and exists (
      select 1 from forge.student_placement_profiles sp
      where sp.id = job_alerts.student_placement_profile_id
        and sp.tenant_id = forge.current_tenant_id()
        and (sp.user_id = (select auth.uid() as uid) or forge.fc_is_placement_staff(sp.tenant_id))
    )
  )
  with check (
    forge.fc_tenant_module_enabled((select sp.tenant_id from forge.student_placement_profiles sp where sp.id = job_alerts.student_placement_profile_id), 'jobs')
    and exists (
      select 1 from forge.student_placement_profiles sp
      where sp.id = job_alerts.student_placement_profile_id
        and sp.tenant_id = forge.current_tenant_id()
        and (sp.user_id = (select auth.uid() as uid) or forge.fc_is_placement_staff(sp.tenant_id))
    )
  );

create policy job_alerts_delete on forge.job_alerts
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled((select sp.tenant_id from forge.student_placement_profiles sp where sp.id = job_alerts.student_placement_profile_id), 'jobs')
    and exists (
      select 1 from forge.student_placement_profiles sp
      where sp.id = job_alerts.student_placement_profile_id
        and sp.tenant_id = forge.current_tenant_id()
        and (sp.user_id = (select auth.uid() as uid) or forge.fc_is_placement_staff(sp.tenant_id))
    )
  );

-- job_alert_matches
create policy job_alert_matches_select on forge.job_alert_matches
  for select to authenticated
  using (
    exists (
      select 1 from forge.job_alerts ja
      join forge.student_placement_profiles sp on sp.id = ja.student_placement_profile_id
      where ja.id = job_alert_matches.job_alert_id
        and forge.fc_tenant_visible(sp.tenant_id)
        and (
          sp.user_id = (select auth.uid() as uid)
          or forge.fc_is_placement_staff(sp.tenant_id)
          or forge.fc_has_active_support_access(sp.tenant_id, 'metadata')
        )
    )
  );

create policy job_alert_matches_insert on forge.job_alert_matches
  for insert to authenticated
  with check (
    exists (
      select 1 from forge.job_alerts ja
      join forge.student_placement_profiles sp on sp.id = ja.student_placement_profile_id
      where ja.id = job_alert_matches.job_alert_id
        and sp.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(sp.tenant_id)
    )
    and exists (
      select 1 from forge.jobs j
      where j.id = job_alert_matches.job_id
        and j.tenant_id = forge.current_tenant_id()
    )
  );

create policy job_alert_matches_delete on forge.job_alert_matches
  for delete to authenticated
  using (
    exists (
      select 1 from forge.job_alerts ja
      join forge.student_placement_profiles sp on sp.id = ja.student_placement_profile_id
      where ja.id = job_alert_matches.job_alert_id
        and sp.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(sp.tenant_id)
    )
  );

-- offer_letters
create policy offer_letters_select on forge.offer_letters
  for select to authenticated
  using (
    exists (
      select 1 from forge.job_applications ja
      join forge.jobs j on j.id = ja.job_id
      where ja.id = offer_letters.job_application_id
        and forge.fc_tenant_visible(j.tenant_id)
    )
    and (
      (select auth.uid() as uid) = (select ja.user_id from forge.job_applications ja where ja.id = offer_letters.job_application_id)
      or forge.fc_is_placement_staff((select j.tenant_id from forge.job_applications ja join forge.jobs j on j.id = ja.job_id where ja.id = offer_letters.job_application_id))
      or forge.fc_has_active_support_access((select j.tenant_id from forge.job_applications ja join forge.jobs j on j.id = ja.job_id where ja.id = offer_letters.job_application_id), 'metadata')
    )
  );

create policy offer_letters_insert on forge.offer_letters
  for insert to authenticated
  with check (
    exists (
      select 1 from forge.job_applications ja
      join forge.jobs j on j.id = ja.job_id
      where ja.id = offer_letters.job_application_id
        and j.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(j.tenant_id)
    )
  );

create policy offer_letters_update on forge.offer_letters
  for update to authenticated
  using (
    exists (
      select 1 from forge.job_applications ja
      join forge.jobs j on j.id = ja.job_id
      where ja.id = offer_letters.job_application_id
        and j.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(j.tenant_id)
    )
  )
  with check (
    exists (
      select 1 from forge.job_applications ja
      join forge.jobs j on j.id = ja.job_id
      where ja.id = offer_letters.job_application_id
        and j.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(j.tenant_id)
    )
  );

create policy offer_letters_delete on forge.offer_letters
  for delete to authenticated
  using (
    exists (
      select 1 from forge.job_applications ja
      join forge.jobs j on j.id = ja.job_id
      where ja.id = offer_letters.job_application_id
        and j.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(j.tenant_id)
    )
  );

-- job_offer_responses
create policy job_offer_responses_select on forge.job_offer_responses
  for select to authenticated
  using (
    exists (
      select 1 from forge.offer_letters ol
      join forge.job_applications ja on ja.id = ol.job_application_id
      join forge.jobs j on j.id = ja.job_id
      where ol.id = job_offer_responses.offer_letter_id
        and forge.fc_tenant_visible(j.tenant_id)
    )
    and (
      (select auth.uid() as uid) in (
        select ja.user_id from forge.offer_letters ol
        join forge.job_applications ja on ja.id = ol.job_application_id
        where ol.id = job_offer_responses.offer_letter_id
      )
      or forge.fc_is_placement_staff((select j.tenant_id from forge.offer_letters ol join forge.job_applications ja on ja.id = ol.job_application_id join forge.jobs j on j.id = ja.job_id where ol.id = job_offer_responses.offer_letter_id))
      or forge.fc_has_active_support_access((select j.tenant_id from forge.offer_letters ol join forge.job_applications ja on ja.id = ol.job_application_id join forge.jobs j on j.id = ja.job_id where ol.id = job_offer_responses.offer_letter_id), 'metadata')
    )
  );

create policy job_offer_responses_insert on forge.job_offer_responses
  for insert to authenticated
  with check (
    responded_by = (select auth.uid() as uid)
    and exists (
      select 1 from forge.offer_letters ol
      join forge.job_applications ja on ja.id = ol.job_application_id
      join forge.jobs j on j.id = ja.job_id
      where ol.id = job_offer_responses.offer_letter_id
        and j.tenant_id = forge.current_tenant_id()
        and ol.status = 'sent'
    )
  );

create policy job_offer_responses_update on forge.job_offer_responses
  for update to authenticated
  using (
    exists (
      select 1 from forge.offer_letters ol
      join forge.job_applications ja on ja.id = ol.job_application_id
      join forge.jobs j on j.id = ja.job_id
      where ol.id = job_offer_responses.offer_letter_id
        and j.tenant_id = forge.current_tenant_id()
    )
    and (
      responded_by = (select auth.uid() as uid)
      or forge.fc_is_placement_staff((select j.tenant_id from forge.offer_letters ol join forge.job_applications ja on ja.id = ol.job_application_id join forge.jobs j on j.id = ja.job_id where ol.id = job_offer_responses.offer_letter_id))
    )
  )
  with check (
    exists (
      select 1 from forge.offer_letters ol
      join forge.job_applications ja on ja.id = ol.job_application_id
      join forge.jobs j on j.id = ja.job_id
      where ol.id = job_offer_responses.offer_letter_id
        and j.tenant_id = forge.current_tenant_id()
    )
    and (
      responded_by = (select auth.uid() as uid)
      or forge.fc_is_placement_staff((select j.tenant_id from forge.offer_letters ol join forge.job_applications ja on ja.id = ol.job_application_id join forge.jobs j on j.id = ja.job_id where ol.id = job_offer_responses.offer_letter_id))
    )
  );

create policy job_offer_responses_delete on forge.job_offer_responses
  for delete to authenticated
  using (
    responded_by = (select auth.uid() as uid)
    and exists (
      select 1 from forge.offer_letters ol
      join forge.job_applications ja on ja.id = ol.job_application_id
      join forge.jobs j on j.id = ja.job_id
      where ol.id = job_offer_responses.offer_letter_id
        and j.tenant_id = forge.current_tenant_id()
    )
  );

-- placement_eligibility_overrides
create policy placement_eligibility_overrides_select on forge.placement_eligibility_overrides
  for select to authenticated
  using (
    exists (
      select 1 from forge.placement_eligibility_rules er
      where er.id = placement_eligibility_overrides.placement_eligibility_rule_id
        and forge.fc_tenant_visible(er.tenant_id)
    )
    and (
      (select auth.uid() as uid) = (select sp.user_id from forge.student_placement_profiles sp where sp.id = placement_eligibility_overrides.student_placement_profile_id)
      or forge.fc_is_placement_staff((select er.tenant_id from forge.placement_eligibility_rules er where er.id = placement_eligibility_overrides.placement_eligibility_rule_id))
      or forge.fc_has_active_support_access((select er.tenant_id from forge.placement_eligibility_rules er where er.id = placement_eligibility_overrides.placement_eligibility_rule_id), 'metadata')
    )
  );

create policy placement_eligibility_overrides_insert on forge.placement_eligibility_overrides
  for insert to authenticated
  with check (
    exists (
      select 1 from forge.placement_eligibility_rules er
      where er.id = placement_eligibility_overrides.placement_eligibility_rule_id
        and er.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(er.tenant_id)
    )
    and exists (
      select 1 from forge.student_placement_profiles sp
      where sp.id = placement_eligibility_overrides.student_placement_profile_id
        and sp.tenant_id = forge.current_tenant_id()
    )
  );

create policy placement_eligibility_overrides_update on forge.placement_eligibility_overrides
  for update to authenticated
  using (
    exists (
      select 1 from forge.placement_eligibility_rules er
      where er.id = placement_eligibility_overrides.placement_eligibility_rule_id
        and er.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(er.tenant_id)
    )
  )
  with check (
    exists (
      select 1 from forge.placement_eligibility_rules er
      where er.id = placement_eligibility_overrides.placement_eligibility_rule_id
        and er.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(er.tenant_id)
    )
  );

create policy placement_eligibility_overrides_delete on forge.placement_eligibility_overrides
  for delete to authenticated
  using (
    exists (
      select 1 from forge.placement_eligibility_rules er
      where er.id = placement_eligibility_overrides.placement_eligibility_rule_id
        and er.tenant_id = forge.current_tenant_id()
        and forge.fc_is_placement_staff(er.tenant_id)
    )
  );


-- =============================================================================
-- End of forge Module 005: Jobs & Placements
-- =============================================================================
