-- =============================================================================
-- ForgeCircle V2 Module: Mentorship (006)
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
-- Depends on: 000_bootstrap_core.sql
--
-- Domain rules:
--   * Tier 1 roots: programs, mentorship_programs, mentor_profiles, mentee_profiles.
--   * Tier 2/3 children use parent-join RLS back to the mentorship hierarchy.
--   * Tenant visible for read; mentor/mentee can see own relationships;
--     tenant admin can manage.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Module enums
-- -----------------------------------------------------------------------------

do $$ begin
  create type public.mentorship_status_enum as enum (
    'pending', 'active', 'paused', 'completed', 'cancelled'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.mentorship_request_status_enum as enum (
    'pending', 'accepted', 'rejected', 'cancelled'
  );
exception when duplicate_object then null;
end $$;

-- -----------------------------------------------------------------------------
-- Tier 1 roots
-- -----------------------------------------------------------------------------

create table if not exists public.programs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  name text not null,
  description text,
  program_type text not null default 'mentorship',
  status text not null default 'active',
  starts_at timestamptz,
  ends_at timestamptz,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_programs_tenant_id on public.programs(tenant_id);

comment on table public.programs is
'Generic program catalog root (mentorship, career, etc.) scoped to a tenant.';


create table if not exists public.mentorship_programs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  program_id uuid references public.programs(id) on delete set null,
  name text not null,
  description text,
  settings jsonb not null default '{}'::jsonb,
  max_mentees_per_mentor integer,
  status text not null default 'active',
  is_active boolean not null default true,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentorship_programs_tenant_id on public.mentorship_programs(tenant_id);
create index if not exists idx_mentorship_programs_program_id on public.mentorship_programs(program_id);
create index if not exists idx_mentorship_programs_status on public.mentorship_programs(status);

comment on table public.mentorship_programs is
'A mentorship offering inside a tenant. May link to a generic program.';


create table if not exists public.mentor_profiles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  bio text,
  expertise jsonb not null default '{}'::jsonb,
  max_mentees integer default 5,
  is_active boolean not null default true,
  rating numeric,
  total_sessions integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, user_id)
);

create index if not exists idx_mentor_profiles_tenant_id on public.mentor_profiles(tenant_id);
create index if not exists idx_mentor_profiles_user_id on public.mentor_profiles(user_id);

comment on table public.mentor_profiles is
'Public mentor profile inside a tenant.';


create table if not exists public.mentee_profiles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  bio text,
  goals jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, user_id)
);

create index if not exists idx_mentee_profiles_tenant_id on public.mentee_profiles(tenant_id);
create index if not exists idx_mentee_profiles_user_id on public.mentee_profiles(user_id);

comment on table public.mentee_profiles is
'Public mentee profile inside a tenant.';

-- -----------------------------------------------------------------------------
-- Tier 2/3 children
-- -----------------------------------------------------------------------------

create table if not exists public.mentorship_requests (
  id uuid primary key default gen_random_uuid(),
  mentorship_program_id uuid not null references public.mentorship_programs(id) on delete cascade,
  requester_id uuid not null references public.profiles(id) on delete cascade,
  requested_user_id uuid not null references public.profiles(id) on delete cascade,
  requester_role text not null,
  status text not null default 'pending',
  message text,
  responded_by uuid references public.profiles(id),
  responded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentorship_requests_program_id on public.mentorship_requests(mentorship_program_id);
create index if not exists idx_mentorship_requests_requester on public.mentorship_requests(requester_id);
create index if not exists idx_mentorship_requests_requested_user on public.mentorship_requests(requested_user_id);

comment on table public.mentorship_requests is
'A user request to join a mentorship program as mentor or mentee.';


create table if not exists public.mentorships (
  id uuid primary key default gen_random_uuid(),
  mentorship_program_id uuid not null references public.mentorship_programs(id) on delete cascade,
  mentor_id uuid not null references public.profiles(id),
  mentee_id uuid not null references public.profiles(id),
  status text not null default 'pending',
  start_date date,
  end_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (mentorship_program_id, mentor_id, mentee_id)
);

create index if not exists idx_mentorships_program_id on public.mentorships(mentorship_program_id);
create index if not exists idx_mentorships_mentor on public.mentorships(mentor_id);
create index if not exists idx_mentorships_mentee on public.mentorships(mentee_id);
create index if not exists idx_mentorships_status on public.mentorships(status);

comment on table public.mentorships is
'An active mentor/mentee pairing under a program.';


create table if not exists public.mentorship_relationships (
  id uuid primary key default gen_random_uuid(),
  mentorship_id uuid not null references public.mentorships(id) on delete cascade,
  status text not null default 'active',
  relationship_type text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentorship_relationships_mentorship_id on public.mentorship_relationships(mentorship_id);

comment on table public.mentorship_relationships is
'Container for goals, sessions and messages within a mentorship.';


create table if not exists public.mentorship_sessions (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.mentorship_relationships(id) on delete cascade,
  scheduled_at timestamptz not null,
  duration_minutes integer,
  status text not null default 'scheduled',
  location text,
  notes text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentorship_sessions_relationship_id on public.mentorship_sessions(relationship_id);
create index if not exists idx_mentorship_sessions_scheduled_at on public.mentorship_sessions(scheduled_at);

comment on table public.mentorship_sessions is
'A scheduled mentorship session within a relationship.';


create table if not exists public.mentorship_appointments (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.mentorship_relationships(id) on delete cascade,
  scheduled_at timestamptz not null,
  duration_minutes integer,
  status text not null default 'scheduled',
  location text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentorship_appointments_relationship_id on public.mentorship_appointments(relationship_id);

comment on table public.mentorship_appointments is
'A booked appointment within a mentorship relationship.';


create table if not exists public.mentorship_feedback (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.mentorship_relationships(id) on delete cascade,
  from_user_id uuid not null references public.profiles(id) on delete cascade,
  to_user_id uuid not null references public.profiles(id) on delete cascade,
  rating integer,
  comment text,
  created_at timestamptz not null default now()
);

create index if not exists idx_mentorship_feedback_relationship_id on public.mentorship_feedback(relationship_id);
create index if not exists idx_mentorship_feedback_from_user on public.mentorship_feedback(from_user_id);

comment on table public.mentorship_feedback is
'Feedback exchanged between mentor and mentee within a relationship.';


create table if not exists public.mentorship_goals (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.mentorship_relationships(id) on delete cascade,
  title text not null,
  description text,
  status text not null default 'active',
  target_date date,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentorship_goals_relationship_id on public.mentorship_goals(relationship_id);

comment on table public.mentorship_goals is
'A goal attached to a mentorship relationship.';


create table if not exists public.mentorship_messages (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.mentorship_relationships(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  content text not null,
  sent_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists idx_mentorship_messages_relationship_id on public.mentorship_messages(relationship_id);
create index if not exists idx_mentorship_messages_sender_id on public.mentorship_messages(sender_id);

comment on table public.mentorship_messages is
'Messages within a mentorship relationship.';


create table if not exists public.mentorship_plans (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.mentorship_relationships(id) on delete cascade,
  title text not null,
  description text,
  starts_at date,
  ends_at date,
  status text not null default 'active',
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentorship_plans_relationship_id on public.mentorship_plans(relationship_id);

comment on table public.mentorship_plans is
'A structured plan within a mentorship relationship.';


create table if not exists public.mentorship_progress (
  id uuid primary key default gen_random_uuid(),
  goal_id uuid not null references public.mentorship_goals(id) on delete cascade,
  milestone text not null,
  status text not null default 'in_progress',
  notes text,
  achieved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentorship_progress_goal_id on public.mentorship_progress(goal_id);

comment on table public.mentorship_progress is
'Progress milestones attached to a mentorship goal.';


create table if not exists public.mentorship_session_feedback (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.mentorship_sessions(id) on delete cascade,
  from_user_id uuid not null references public.profiles(id) on delete cascade,
  rating integer,
  comment text,
  created_at timestamptz not null default now()
);

create index if not exists idx_mentorship_session_feedback_session_id on public.mentorship_session_feedback(session_id);

comment on table public.mentorship_session_feedback is
'Feedback tied to a specific mentorship session.';


create table if not exists public.mentor_availability (
  id uuid primary key default gen_random_uuid(),
  mentor_profile_id uuid not null references public.mentor_profiles(id) on delete cascade,
  day_of_week integer not null,
  start_time time not null,
  end_time time not null,
  timezone text not null default 'Asia/Kolkata',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_mentor_availability_mentor_profile_id on public.mentor_availability(mentor_profile_id);

comment on table public.mentor_availability is
'Recurring weekly availability for a mentor.';


create table if not exists public.mentor_calendar_auth (
  id uuid primary key default gen_random_uuid(),
  mentor_profile_id uuid not null references public.mentor_profiles(id) on delete cascade,
  provider text not null,
  provider_account_id text not null,
  access_token_encrypted text,
  refresh_token_encrypted text,
  token_expires_at timestamptz,
  scopes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (mentor_profile_id, provider)
);

create index if not exists idx_mentor_calendar_auth_mentor_profile_id on public.mentor_calendar_auth(mentor_profile_id);

comment on table public.mentor_calendar_auth is
'OAuth credentials for a mentor calendar integration (encrypted at application layer).';

-- -----------------------------------------------------------------------------
-- Additional FK indexes
-- -----------------------------------------------------------------------------

create index if not exists idx_programs_created_by on public.programs(created_by);
create index if not exists idx_mentorship_programs_created_by on public.mentorship_programs(created_by);
create index if not exists idx_mentorship_requests_responded_by on public.mentorship_requests(responded_by);
create index if not exists idx_mentorship_sessions_created_by on public.mentorship_sessions(created_by);
create index if not exists idx_mentorship_feedback_to_user on public.mentorship_feedback(to_user_id);
create index if not exists idx_mentorship_goals_created_by on public.mentorship_goals(created_by);
create index if not exists idx_mentorship_plans_created_by on public.mentorship_plans(created_by);
create index if not exists idx_mentorship_session_feedback_from_user on public.mentorship_session_feedback(from_user_id);

-- -----------------------------------------------------------------------------
-- Helper functions for participant checks
-- -----------------------------------------------------------------------------

create or replace function public.fc_is_mentorship_participant(p_mentorship_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.mentorships m
    where m.id = p_mentorship_id
      and (
        m.mentor_id = (select auth.uid() as uid)
        or m.mentee_id = (select auth.uid() as uid)
      )
  )
$$;

revoke all on function public.fc_is_mentorship_participant(uuid) from public, anon;
grant execute on function public.fc_is_mentorship_participant(uuid) to authenticated, service_role;


create or replace function public.fc_is_relationship_participant(p_relationship_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.mentorship_relationships mr
    join public.mentorships m on m.id = mr.mentorship_id
    where mr.id = p_relationship_id
      and (
        m.mentor_id = (select auth.uid() as uid)
        or m.mentee_id = (select auth.uid() as uid)
      )
  )
$$;

revoke all on function public.fc_is_relationship_participant(uuid) from public, anon;
grant execute on function public.fc_is_relationship_participant(uuid) to authenticated, service_role;


create or replace function public.fc_is_mentor_profile_owner(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.mentor_profiles mp
    where mp.id = p_profile_id
      and mp.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function public.fc_is_mentor_profile_owner(uuid) from public, anon;
grant execute on function public.fc_is_mentor_profile_owner(uuid) to authenticated, service_role;


create or replace function public.fc_is_mentee_profile_owner(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.mentee_profiles mp
    where mp.id = p_profile_id
      and mp.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function public.fc_is_mentee_profile_owner(uuid) from public, anon;
grant execute on function public.fc_is_mentee_profile_owner(uuid) to authenticated, service_role;


create or replace function public.fc_mentorship_request_user(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.mentorship_requests r
    where r.id = p_request_id
      and (
        r.requester_id = (select auth.uid() as uid)
        or r.requested_user_id = (select auth.uid() as uid)
      )
  )
$$;

revoke all on function public.fc_mentorship_request_user(uuid) from public, anon;
grant execute on function public.fc_mentorship_request_user(uuid) to authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Enable RLS
-- -----------------------------------------------------------------------------

alter table public.programs enable row level security;
alter table public.mentorship_programs enable row level security;
alter table public.mentor_profiles enable row level security;
alter table public.mentee_profiles enable row level security;
alter table public.mentorship_requests enable row level security;
alter table public.mentorships enable row level security;
alter table public.mentorship_relationships enable row level security;
alter table public.mentorship_sessions enable row level security;
alter table public.mentorship_appointments enable row level security;
alter table public.mentorship_feedback enable row level security;
alter table public.mentorship_goals enable row level security;
alter table public.mentorship_messages enable row level security;
alter table public.mentorship_plans enable row level security;
alter table public.mentorship_progress enable row level security;
alter table public.mentorship_session_feedback enable row level security;
alter table public.mentor_availability enable row level security;
alter table public.mentor_calendar_auth enable row level security;

-- -----------------------------------------------------------------------------
-- RLS policies
-- -----------------------------------------------------------------------------

-- programs

drop policy if exists programs_select on public.programs;
create policy programs_select on public.programs
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and public.fc_tenant_visible(tenant_id)
    and (status = 'active' or public.is_tenant_admin(tenant_id) or public.fc_has_active_support_access(tenant_id, 'metadata'))
  );

drop policy if exists programs_insert on public.programs;
create policy programs_insert on public.programs
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

drop policy if exists programs_update on public.programs;
create policy programs_update on public.programs
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

drop policy if exists programs_delete on public.programs;
create policy programs_delete on public.programs
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

-- mentorship_programs

drop policy if exists mentorship_programs_select on public.mentorship_programs;
create policy mentorship_programs_select on public.mentorship_programs
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and public.fc_tenant_visible(tenant_id)
    and (status = 'active' or public.is_tenant_admin(tenant_id) or public.fc_has_active_support_access(tenant_id, 'metadata'))
  );

drop policy if exists mentorship_programs_insert on public.mentorship_programs;
create policy mentorship_programs_insert on public.mentorship_programs
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

drop policy if exists mentorship_programs_update on public.mentorship_programs;
create policy mentorship_programs_update on public.mentorship_programs
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

drop policy if exists mentorship_programs_delete on public.mentorship_programs;
create policy mentorship_programs_delete on public.mentorship_programs
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

-- mentor_profiles

drop policy if exists mentor_profiles_select on public.mentor_profiles;
create policy mentor_profiles_select on public.mentor_profiles
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and public.fc_tenant_visible(tenant_id)
  );

drop policy if exists mentor_profiles_insert on public.mentor_profiles;
create policy mentor_profiles_insert on public.mentor_profiles
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and (user_id = (select auth.uid() as uid) or public.is_tenant_admin(tenant_id))
  );

drop policy if exists mentor_profiles_update on public.mentor_profiles;
create policy mentor_profiles_update on public.mentor_profiles
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and (user_id = (select auth.uid() as uid) or public.is_tenant_admin(tenant_id))
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and (user_id = (select auth.uid() as uid) or public.is_tenant_admin(tenant_id))
  );

drop policy if exists mentor_profiles_delete on public.mentor_profiles;
create policy mentor_profiles_delete on public.mentor_profiles
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and (user_id = (select auth.uid() as uid) or public.is_tenant_admin(tenant_id))
  );

-- mentee_profiles

drop policy if exists mentee_profiles_select on public.mentee_profiles;
create policy mentee_profiles_select on public.mentee_profiles
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and public.fc_tenant_visible(tenant_id)
  );

drop policy if exists mentee_profiles_insert on public.mentee_profiles;
create policy mentee_profiles_insert on public.mentee_profiles
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and (user_id = (select auth.uid() as uid) or public.is_tenant_admin(tenant_id))
  );

drop policy if exists mentee_profiles_update on public.mentee_profiles;
create policy mentee_profiles_update on public.mentee_profiles
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and (user_id = (select auth.uid() as uid) or public.is_tenant_admin(tenant_id))
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and (user_id = (select auth.uid() as uid) or public.is_tenant_admin(tenant_id))
  );

drop policy if exists mentee_profiles_delete on public.mentee_profiles;
create policy mentee_profiles_delete on public.mentee_profiles
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'mentorship')
    and tenant_id = public.current_tenant_id()
    and (user_id = (select auth.uid() as uid) or public.is_tenant_admin(tenant_id))
  );

-- mentorship_requests

drop policy if exists mentorship_requests_select on public.mentorship_requests;
create policy mentorship_requests_select on public.mentorship_requests
  for select to authenticated
  using (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorship_requests.mentorship_program_id
        and public.fc_tenant_visible(mp.tenant_id)
    )
    and (
      public.fc_mentorship_request_user(id)
      or public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorship_requests.mentorship_program_id))
      or public.fc_has_active_support_access((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorship_requests.mentorship_program_id), 'metadata')
    )
  );

drop policy if exists mentorship_requests_insert on public.mentorship_requests;
create policy mentorship_requests_insert on public.mentorship_requests
  for insert to authenticated
  with check (
    requester_id = (select auth.uid() as uid)
    and exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorship_requests.mentorship_program_id
        and mp.tenant_id = public.current_tenant_id()
        and mp.status = 'active'
    )
  );

drop policy if exists mentorship_requests_update on public.mentorship_requests;
create policy mentorship_requests_update on public.mentorship_requests
  for update to authenticated
  using (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorship_requests.mentorship_program_id
        and mp.tenant_id = public.current_tenant_id()
    )
    and (
      public.fc_mentorship_request_user(id)
      or public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorship_requests.mentorship_program_id))
    )
  )
  with check (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorship_requests.mentorship_program_id
        and mp.tenant_id = public.current_tenant_id()
    )
    and (
      public.fc_mentorship_request_user(id)
      or public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorship_requests.mentorship_program_id))
    )
  );

drop policy if exists mentorship_requests_delete on public.mentorship_requests;
create policy mentorship_requests_delete on public.mentorship_requests
  for delete to authenticated
  using (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorship_requests.mentorship_program_id
        and mp.tenant_id = public.current_tenant_id()
    )
    and (
      public.fc_mentorship_request_user(id)
      or public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorship_requests.mentorship_program_id))
    )
  );

-- mentorships

drop policy if exists mentorships_select on public.mentorships;
create policy mentorships_select on public.mentorships
  for select to authenticated
  using (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorships.mentorship_program_id
        and public.fc_tenant_visible(mp.tenant_id)
    )
    and (
      public.fc_is_mentorship_participant(id)
      or public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorships.mentorship_program_id))
      or public.fc_has_active_support_access((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorships.mentorship_program_id), 'metadata')
    )
  );

drop policy if exists mentorships_insert on public.mentorships;
create policy mentorships_insert on public.mentorships
  for insert to authenticated
  with check (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorships.mentorship_program_id
        and mp.tenant_id = public.current_tenant_id()
    )
    and (
      public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorships.mentorship_program_id))
      or mentor_id = (select auth.uid() as uid)
      or mentee_id = (select auth.uid() as uid)
    )
  );

drop policy if exists mentorships_update on public.mentorships;
create policy mentorships_update on public.mentorships
  for update to authenticated
  using (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorships.mentorship_program_id
        and mp.tenant_id = public.current_tenant_id()
    )
    and (
      public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorships.mentorship_program_id))
      or public.fc_is_mentorship_participant(id)
    )
  )
  with check (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorships.mentorship_program_id
        and mp.tenant_id = public.current_tenant_id()
    )
    and (
      public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorships.mentorship_program_id))
      or public.fc_is_mentorship_participant(id)
    )
  );

drop policy if exists mentorships_delete on public.mentorships;
create policy mentorships_delete on public.mentorships
  for delete to authenticated
  using (
    exists (
      select 1 from public.mentorship_programs mp
      where mp.id = mentorships.mentorship_program_id
        and mp.tenant_id = public.current_tenant_id()
    )
    and (
      public.is_tenant_admin((select mp.tenant_id from public.mentorship_programs mp where mp.id = mentorships.mentorship_program_id))
      or public.fc_is_mentorship_participant(id)
    )
  );

-- mentorship_relationships

drop policy if exists mentorship_relationships_select on public.mentorship_relationships;
create policy mentorship_relationships_select on public.mentorship_relationships
  for select to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      where m.id = mentorship_relationships.mentorship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        where m.id = mentorship_relationships.mentorship_id
      ))
      or public.fc_has_active_support_access((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        where m.id = mentorship_relationships.mentorship_id
      ), 'metadata')
    )
  );

drop policy if exists mentorship_relationships_insert on public.mentorship_relationships;
create policy mentorship_relationships_insert on public.mentorship_relationships
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      where m.id = mentorship_relationships.mentorship_id
    ), 'mentorship')
    and (
      public.fc_is_mentorship_participant(mentorship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        where m.id = mentorship_relationships.mentorship_id
      ))
    )
  );

drop policy if exists mentorship_relationships_update on public.mentorship_relationships;
create policy mentorship_relationships_update on public.mentorship_relationships
  for update to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      where m.id = mentorship_relationships.mentorship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        where m.id = mentorship_relationships.mentorship_id
      ))
    )
  )
  with check (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      where m.id = mentorship_relationships.mentorship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        where m.id = mentorship_relationships.mentorship_id
      ))
    )
  );

drop policy if exists mentorship_relationships_delete on public.mentorship_relationships;
create policy mentorship_relationships_delete on public.mentorship_relationships
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      where m.id = mentorship_relationships.mentorship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        where m.id = mentorship_relationships.mentorship_id
      ))
    )
  );

-- mentorship_sessions

drop policy if exists mentorship_sessions_select on public.mentorship_sessions;
create policy mentorship_sessions_select on public.mentorship_sessions
  for select to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_sessions.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_sessions.relationship_id
      ))
      or public.fc_has_active_support_access((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_sessions.relationship_id
      ), 'metadata')
    )
  );

drop policy if exists mentorship_sessions_insert on public.mentorship_sessions;
create policy mentorship_sessions_insert on public.mentorship_sessions
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_sessions.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_sessions.relationship_id
      ))
    )
  );

drop policy if exists mentorship_sessions_update on public.mentorship_sessions;
create policy mentorship_sessions_update on public.mentorship_sessions
  for update to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_sessions.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_sessions.relationship_id
      ))
    )
  )
  with check (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_sessions.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_sessions.relationship_id
      ))
    )
  );

drop policy if exists mentorship_sessions_delete on public.mentorship_sessions;
create policy mentorship_sessions_delete on public.mentorship_sessions
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_sessions.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_sessions.relationship_id
      ))
    )
  );

-- mentorship_appointments

drop policy if exists mentorship_appointments_select on public.mentorship_appointments;
create policy mentorship_appointments_select on public.mentorship_appointments
  for select to authenticated
  using (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_appointments.relationship_id
    ))
    or public.fc_has_active_support_access((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_appointments.relationship_id
    ), 'metadata')
  );

drop policy if exists mentorship_appointments_insert on public.mentorship_appointments;
create policy mentorship_appointments_insert on public.mentorship_appointments
  for insert to authenticated
  with check (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_appointments.relationship_id
    ))
  );

drop policy if exists mentorship_appointments_update on public.mentorship_appointments;
create policy mentorship_appointments_update on public.mentorship_appointments
  for update to authenticated
  using (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_appointments.relationship_id
    ))
  )
  with check (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_appointments.relationship_id
    ))
  );

drop policy if exists mentorship_appointments_delete on public.mentorship_appointments;
create policy mentorship_appointments_delete on public.mentorship_appointments
  for delete to authenticated
  using (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_appointments.relationship_id
    ))
  );

-- mentorship_feedback

drop policy if exists mentorship_feedback_select on public.mentorship_feedback;
create policy mentorship_feedback_select on public.mentorship_feedback
  for select to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_feedback.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or from_user_id = (select auth.uid() as uid)
      or to_user_id = (select auth.uid() as uid)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_feedback.relationship_id
      ))
      or public.fc_has_active_support_access((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_feedback.relationship_id
      ), 'metadata')
    )
  );

drop policy if exists mentorship_feedback_insert on public.mentorship_feedback;
create policy mentorship_feedback_insert on public.mentorship_feedback
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_feedback.relationship_id
    ), 'mentorship')
    and from_user_id = (select auth.uid() as uid)
    and public.fc_is_relationship_participant(relationship_id)
  );

drop policy if exists mentorship_feedback_delete on public.mentorship_feedback;
create policy mentorship_feedback_delete on public.mentorship_feedback
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_feedback.relationship_id
    ), 'mentorship')
    and (
      from_user_id = (select auth.uid() as uid)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_feedback.relationship_id
      ))
    )
  );

-- mentorship_goals

drop policy if exists mentorship_goals_select on public.mentorship_goals;
create policy mentorship_goals_select on public.mentorship_goals
  for select to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_goals.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_goals.relationship_id
      ))
      or public.fc_has_active_support_access((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_goals.relationship_id
      ), 'metadata')
    )
  );

drop policy if exists mentorship_goals_insert on public.mentorship_goals;
create policy mentorship_goals_insert on public.mentorship_goals
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_goals.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_goals.relationship_id
      ))
    )
  );

drop policy if exists mentorship_goals_update on public.mentorship_goals;
create policy mentorship_goals_update on public.mentorship_goals
  for update to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_goals.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_goals.relationship_id
      ))
    )
  )
  with check (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_goals.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_goals.relationship_id
      ))
    )
  );

drop policy if exists mentorship_goals_delete on public.mentorship_goals;
create policy mentorship_goals_delete on public.mentorship_goals
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_goals.relationship_id
    ), 'mentorship')
    and (
      public.fc_is_relationship_participant(relationship_id)
      or public.is_tenant_admin((
        select mp.tenant_id
        from public.mentorship_programs mp
        join public.mentorships m on m.mentorship_program_id = mp.id
        join public.mentorship_relationships mr on mr.mentorship_id = m.id
        where mr.id = mentorship_goals.relationship_id
      ))
    )
  );

-- mentorship_messages

drop policy if exists mentorship_messages_select on public.mentorship_messages;
create policy mentorship_messages_select on public.mentorship_messages
  for select to authenticated
  using (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_messages.relationship_id
    ))
    or public.fc_has_active_support_access((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_messages.relationship_id
    ), 'metadata')
  );

drop policy if exists mentorship_messages_insert on public.mentorship_messages;
create policy mentorship_messages_insert on public.mentorship_messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_relationship_participant(relationship_id)
  );

drop policy if exists mentorship_messages_update on public.mentorship_messages;
create policy mentorship_messages_update on public.mentorship_messages
  for update to authenticated
  using (
    sender_id = (select auth.uid() as uid)
  )
  with check (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_relationship_participant(relationship_id)
  );

drop policy if exists mentorship_messages_delete on public.mentorship_messages;
create policy mentorship_messages_delete on public.mentorship_messages
  for delete to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_messages.relationship_id
    ))
  );

-- mentorship_plans

drop policy if exists mentorship_plans_select on public.mentorship_plans;
create policy mentorship_plans_select on public.mentorship_plans
  for select to authenticated
  using (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_plans.relationship_id
    ))
    or public.fc_has_active_support_access((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_plans.relationship_id
    ), 'metadata')
  );

drop policy if exists mentorship_plans_insert on public.mentorship_plans;
create policy mentorship_plans_insert on public.mentorship_plans
  for insert to authenticated
  with check (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_plans.relationship_id
    ))
  );

drop policy if exists mentorship_plans_update on public.mentorship_plans;
create policy mentorship_plans_update on public.mentorship_plans
  for update to authenticated
  using (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_plans.relationship_id
    ))
  )
  with check (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_plans.relationship_id
    ))
  );

drop policy if exists mentorship_plans_delete on public.mentorship_plans;
create policy mentorship_plans_delete on public.mentorship_plans
  for delete to authenticated
  using (
    public.fc_is_relationship_participant(relationship_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      where mr.id = mentorship_plans.relationship_id
    ))
  );

-- mentorship_progress

drop policy if exists mentorship_progress_select on public.mentorship_progress;
create policy mentorship_progress_select on public.mentorship_progress
  for select to authenticated
  using (
    public.fc_is_relationship_participant((
      select g.relationship_id
      from public.mentorship_goals g
      where g.id = mentorship_progress.goal_id
    ))
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_goals g on g.relationship_id = mr.id
      where g.id = mentorship_progress.goal_id
    ))
    or public.fc_has_active_support_access((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_goals g on g.relationship_id = mr.id
      where g.id = mentorship_progress.goal_id
    ), 'metadata')
  );

drop policy if exists mentorship_progress_insert on public.mentorship_progress;
create policy mentorship_progress_insert on public.mentorship_progress
  for insert to authenticated
  with check (
    public.fc_is_relationship_participant((
      select g.relationship_id
      from public.mentorship_goals g
      where g.id = mentorship_progress.goal_id
    ))
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_goals g on g.relationship_id = mr.id
      where g.id = mentorship_progress.goal_id
    ))
  );

drop policy if exists mentorship_progress_update on public.mentorship_progress;
create policy mentorship_progress_update on public.mentorship_progress
  for update to authenticated
  using (
    public.fc_is_relationship_participant((
      select g.relationship_id
      from public.mentorship_goals g
      where g.id = mentorship_progress.goal_id
    ))
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_goals g on g.relationship_id = mr.id
      where g.id = mentorship_progress.goal_id
    ))
  )
  with check (
    public.fc_is_relationship_participant((
      select g.relationship_id
      from public.mentorship_goals g
      where g.id = mentorship_progress.goal_id
    ))
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_goals g on g.relationship_id = mr.id
      where g.id = mentorship_progress.goal_id
    ))
  );

drop policy if exists mentorship_progress_delete on public.mentorship_progress;
create policy mentorship_progress_delete on public.mentorship_progress
  for delete to authenticated
  using (
    public.fc_is_relationship_participant((
      select g.relationship_id
      from public.mentorship_goals g
      where g.id = mentorship_progress.goal_id
    ))
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_goals g on g.relationship_id = mr.id
      where g.id = mentorship_progress.goal_id
    ))
  );

-- mentorship_session_feedback

drop policy if exists mentorship_session_feedback_select on public.mentorship_session_feedback;
create policy mentorship_session_feedback_select on public.mentorship_session_feedback
  for select to authenticated
  using (
    public.fc_is_relationship_participant((
      select s.relationship_id
      from public.mentorship_sessions s
      where s.id = mentorship_session_feedback.session_id
    ))
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_sessions s on s.relationship_id = mr.id
      where s.id = mentorship_session_feedback.session_id
    ))
    or public.fc_has_active_support_access((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_sessions s on s.relationship_id = mr.id
      where s.id = mentorship_session_feedback.session_id
    ), 'metadata')
  );

drop policy if exists mentorship_session_feedback_insert on public.mentorship_session_feedback;
create policy mentorship_session_feedback_insert on public.mentorship_session_feedback
  for insert to authenticated
  with check (
    from_user_id = (select auth.uid() as uid)
    and public.fc_is_relationship_participant((
      select s.relationship_id
      from public.mentorship_sessions s
      where s.id = mentorship_session_feedback.session_id
    ))
  );

drop policy if exists mentorship_session_feedback_delete on public.mentorship_session_feedback;
create policy mentorship_session_feedback_delete on public.mentorship_session_feedback
  for delete to authenticated
  using (
    from_user_id = (select auth.uid() as uid)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentorship_programs mp
      join public.mentorships m on m.mentorship_program_id = mp.id
      join public.mentorship_relationships mr on mr.mentorship_id = m.id
      join public.mentorship_sessions s on s.relationship_id = mr.id
      where s.id = mentorship_session_feedback.session_id
    ))
  );

-- mentor_availability

drop policy if exists mentor_availability_select on public.mentor_availability;
create policy mentor_availability_select on public.mentor_availability
  for select to authenticated
  using (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_availability.mentor_profile_id
    ))
    or public.fc_has_active_support_access((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_availability.mentor_profile_id
    ), 'metadata')
  );

drop policy if exists mentor_availability_insert on public.mentor_availability;
create policy mentor_availability_insert on public.mentor_availability
  for insert to authenticated
  with check (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_availability.mentor_profile_id
    ))
  );

drop policy if exists mentor_availability_update on public.mentor_availability;
create policy mentor_availability_update on public.mentor_availability
  for update to authenticated
  using (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_availability.mentor_profile_id
    ))
  )
  with check (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_availability.mentor_profile_id
    ))
  );

drop policy if exists mentor_availability_delete on public.mentor_availability;
create policy mentor_availability_delete on public.mentor_availability
  for delete to authenticated
  using (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_availability.mentor_profile_id
    ))
  );

-- mentor_calendar_auth

drop policy if exists mentor_calendar_auth_select on public.mentor_calendar_auth;
create policy mentor_calendar_auth_select on public.mentor_calendar_auth
  for select to authenticated
  using (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_calendar_auth.mentor_profile_id
    ))
    or public.fc_has_active_support_access((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_calendar_auth.mentor_profile_id
    ), 'metadata')
  );

drop policy if exists mentor_calendar_auth_insert on public.mentor_calendar_auth;
create policy mentor_calendar_auth_insert on public.mentor_calendar_auth
  for insert to authenticated
  with check (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_calendar_auth.mentor_profile_id
    ))
  );

drop policy if exists mentor_calendar_auth_update on public.mentor_calendar_auth;
create policy mentor_calendar_auth_update on public.mentor_calendar_auth
  for update to authenticated
  using (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_calendar_auth.mentor_profile_id
    ))
  )
  with check (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_calendar_auth.mentor_profile_id
    ))
  );

drop policy if exists mentor_calendar_auth_delete on public.mentor_calendar_auth;
create policy mentor_calendar_auth_delete on public.mentor_calendar_auth
  for delete to authenticated
  using (
    public.fc_is_mentor_profile_owner(mentor_profile_id)
    or public.is_tenant_admin((
      select mp.tenant_id
      from public.mentor_profiles mp
      where mp.id = mentor_calendar_auth.mentor_profile_id
    ))
  );
