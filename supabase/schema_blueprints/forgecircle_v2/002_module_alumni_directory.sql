-- =============================================================================
-- ForgeCircle V2 Module 002: Alumni Directory
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
-- Depends: 000_bootstrap_core.sql, 001_module_identity_admin.sql
--
-- Purpose:
--   Tier 3 user-owned profile enrichment tables. Every record derives its tenant
--   from the linked profile's tenant_id. Visibility is per-record and evaluated
--   inside the tenant boundary.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Alumni directory tables
-- -----------------------------------------------------------------------------

create table if not exists public.education_history (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  institution_name text not null,
  degree_earned text,
  field_of_study text,
  start_year integer,
  end_year integer,
  is_current boolean not null default false,
  grade text,
  description text,
  visibility text not null default 'tenant',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint education_history_visibility_check check (visibility in ('private','tenant','public'))
);

create index if not exists idx_education_history_profile_id
  on public.education_history(profile_id);


create table if not exists public.profile_degrees (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  degree_name text not null,
  field_of_study text,
  institution_name text,
  start_year integer,
  end_year integer,
  is_verified boolean not null default false,
  visibility text not null default 'tenant',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profile_degrees_visibility_check check (visibility in ('private','tenant','public'))
);

create index if not exists idx_profile_degrees_profile_id
  on public.profile_degrees(profile_id);


create table if not exists public.user_resumes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  file_name text,
  file_url text,
  parsed_text text,
  is_default boolean not null default false,
  visibility text not null default 'tenant',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint user_resumes_visibility_check check (visibility in ('private','tenant','public'))
);

create index if not exists idx_user_resumes_user_id
  on public.user_resumes(user_id);


create table if not exists public.profile_achievements (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  description text,
  issuer text,
  date_achieved date,
  url text,
  visibility text not null default 'tenant',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profile_achievements_visibility_check check (visibility in ('private','tenant','public'))
);

create index if not exists idx_profile_achievements_profile_id
  on public.profile_achievements(profile_id);


create table if not exists public.social_links (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  platform text not null,
  url text not null,
  visibility text not null default 'public',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint social_links_platform_check check (platform in ('linkedin','twitter','github','website','other')),
  constraint social_links_visibility_check check (visibility in ('private','tenant','public'))
);

create index if not exists idx_social_links_profile_id
  on public.social_links(profile_id);


create table if not exists public.profile_bookmarks (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  bookmarked_profile_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (profile_id, bookmarked_profile_id),
  constraint profile_bookmarks_no_self check (profile_id <> bookmarked_profile_id)
);

create index if not exists idx_profile_bookmarks_profile_id
  on public.profile_bookmarks(profile_id);
create index if not exists idx_profile_bookmarks_bookmarked_profile_id
  on public.profile_bookmarks(bookmarked_profile_id);


create table if not exists public.profile_views (
  id uuid primary key default gen_random_uuid(),
  viewer_profile_id uuid not null references public.profiles(id) on delete cascade,
  viewed_profile_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profile_views_no_self check (viewer_profile_id <> viewed_profile_id)
);

create index if not exists idx_profile_views_viewer
  on public.profile_views(viewer_profile_id);
create index if not exists idx_profile_views_viewed
  on public.profile_views(viewed_profile_id);


create table if not exists public.resume_profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  resume_id uuid not null references public.user_resumes(id) on delete cascade,
  profile_summary text,
  skills jsonb not null default '[]'::jsonb,
  experience jsonb not null default '[]'::jsonb,
  education jsonb not null default '[]'::jsonb,
  visibility text not null default 'tenant',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint resume_profiles_visibility_check check (visibility in ('private','tenant','public'))
);

create index if not exists idx_resume_profiles_user_id
  on public.resume_profiles(user_id);
create index if not exists idx_resume_profiles_resume_id
  on public.resume_profiles(resume_id);


create table if not exists public.alumni_profiles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  graduation_year int,
  degree text,
  current_company text,
  current_job_title text,
  location text,
  is_public boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, profile_id)
);

create index if not exists idx_alumni_profiles_tenant_id
  on public.alumni_profiles(tenant_id);
create index if not exists idx_alumni_profiles_profile_id
  on public.alumni_profiles(profile_id);

comment on table public.alumni_profiles is
'Public alumni profile card scoped to a tenant. Tier 3: tenant derived from profile_id.';


-- -----------------------------------------------------------------------------
-- 2. Enable RLS
-- -----------------------------------------------------------------------------


alter table public.education_history enable row level security;
alter table public.profile_degrees enable row level security;
alter table public.user_resumes enable row level security;
alter table public.profile_achievements enable row level security;
alter table public.social_links enable row level security;
alter table public.profile_bookmarks enable row level security;
alter table public.profile_views enable row level security;
alter table public.resume_profiles enable row level security;
alter table public.alumni_profiles enable row level security;


-- -----------------------------------------------------------------------------
-- 3. Reusable helpers for Tier 3 tenant derivation
-- -----------------------------------------------------------------------------
-- These small stable expressions are used inside policies to map a profile
-- record to its tenant and to test caller membership/authority.

-- Profile tenant for a given profile_id.
create or replace function public._profile_tenant_id(p_profile_id uuid)
returns uuid
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select p.tenant_id
  from public.profiles p
  where p.id = p_profile_id
  limit 1
$$;

revoke all on function public._profile_tenant_id(uuid) from public, anon;
grant execute on function public._profile_tenant_id(uuid) to authenticated, service_role;


-- -----------------------------------------------------------------------------
-- 4. RLS policies
-- -----------------------------------------------------------------------------

-- Education history
drop policy if exists education_history_select on public.education_history;
create policy education_history_select on public.education_history
  for select to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or (
      visibility in ('tenant','public')
      and public.fc_tenant_visible(public._profile_tenant_id(profile_id))
    )
  );

drop policy if exists education_history_write on public.education_history;
create policy education_history_write on public.education_history
  for all to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  )
  with check (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  );


-- Profile degrees
drop policy if exists profile_degrees_select on public.profile_degrees;
create policy profile_degrees_select on public.profile_degrees
  for select to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or (
      visibility in ('tenant','public')
      and public.fc_tenant_visible(public._profile_tenant_id(profile_id))
    )
  );

drop policy if exists profile_degrees_write on public.profile_degrees;
create policy profile_degrees_write on public.profile_degrees
  for all to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  )
  with check (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  );


-- User resumes
drop policy if exists user_resumes_select on public.user_resumes;
create policy user_resumes_select on public.user_resumes
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(user_id))
    or (
      visibility in ('tenant','public')
      and public.fc_tenant_visible(public._profile_tenant_id(user_id))
    )
  );

drop policy if exists user_resumes_write on public.user_resumes;
create policy user_resumes_write on public.user_resumes
  for all to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(user_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(user_id), 'sensitive')
  )
  with check (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(user_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(user_id), 'sensitive')
  );


-- Profile achievements
drop policy if exists profile_achievements_select on public.profile_achievements;
create policy profile_achievements_select on public.profile_achievements
  for select to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or (
      visibility in ('tenant','public')
      and public.fc_tenant_visible(public._profile_tenant_id(profile_id))
    )
  );

drop policy if exists profile_achievements_write on public.profile_achievements;
create policy profile_achievements_write on public.profile_achievements
  for all to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  )
  with check (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  );


-- Social links
drop policy if exists social_links_select on public.social_links;
create policy social_links_select on public.social_links
  for select to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or (
      visibility in ('tenant','public')
      and public.fc_tenant_visible(public._profile_tenant_id(profile_id))
    )
  );

drop policy if exists social_links_write on public.social_links;
create policy social_links_write on public.social_links
  for all to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  )
  with check (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  );


-- Profile bookmarks
drop policy if exists profile_bookmarks_select on public.profile_bookmarks;
create policy profile_bookmarks_select on public.profile_bookmarks
  for select to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'metadata')
  );

drop policy if exists profile_bookmarks_insert on public.profile_bookmarks;
create policy profile_bookmarks_insert on public.profile_bookmarks
  for insert to authenticated
  with check (
    profile_id = (select auth.uid() as uid)
    and public.fc_tenant_visible(public._profile_tenant_id(bookmarked_profile_id))
  );

drop policy if exists profile_bookmarks_update on public.profile_bookmarks;
create policy profile_bookmarks_update on public.profile_bookmarks
  for update to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  )
  with check (
    profile_id = (select auth.uid() as uid)
    and public.fc_tenant_visible(public._profile_tenant_id(bookmarked_profile_id))
  );

drop policy if exists profile_bookmarks_delete on public.profile_bookmarks;
create policy profile_bookmarks_delete on public.profile_bookmarks
  for delete to authenticated
  using (
    profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive')
  );


-- Profile views
drop policy if exists profile_views_select on public.profile_views;
create policy profile_views_select on public.profile_views
  for select to authenticated
  using (
    viewer_profile_id = (select auth.uid() as uid)
    or viewed_profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(viewer_profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(viewer_profile_id), 'metadata')
  );

drop policy if exists profile_views_insert on public.profile_views;
create policy profile_views_insert on public.profile_views
  for insert to authenticated
  with check (
    viewer_profile_id = (select auth.uid() as uid)
    and public.fc_tenant_visible(public._profile_tenant_id(viewed_profile_id))
  );

drop policy if exists profile_views_delete on public.profile_views;
create policy profile_views_delete on public.profile_views
  for delete to authenticated
  using (
    viewer_profile_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(viewer_profile_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(viewer_profile_id), 'sensitive')
  );


-- Resume profiles
drop policy if exists resume_profiles_select on public.resume_profiles;
create policy resume_profiles_select on public.resume_profiles
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(user_id))
    or (
      visibility in ('tenant','public')
      and public.fc_tenant_visible(public._profile_tenant_id(user_id))
    )
  );

drop policy if exists resume_profiles_write on public.resume_profiles;
create policy resume_profiles_write on public.resume_profiles
  for all to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(user_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(user_id), 'sensitive')
  )
  with check (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._profile_tenant_id(user_id))
    or public.fc_has_active_support_access(public._profile_tenant_id(user_id), 'sensitive')
  );


-- Alumni profiles
drop policy if exists alumni_profiles_select on public.alumni_profiles;
create policy alumni_profiles_select on public.alumni_profiles
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'alumni_directory')
    and (
      profile_id = (select auth.uid() as uid)
      or public.is_tenant_admin(public._profile_tenant_id(profile_id))
      or (
        is_public = true
        and public.fc_tenant_visible(public._profile_tenant_id(profile_id))
      )
      or public.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

drop policy if exists alumni_profiles_write on public.alumni_profiles;
create policy alumni_profiles_write on public.alumni_profiles
  for all to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'alumni_directory')
    and (
      profile_id = (select auth.uid() as uid)
      or public.is_tenant_admin(public._profile_tenant_id(profile_id))
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'alumni_directory')
    and (
      profile_id = (select auth.uid() as uid)
      or public.is_tenant_admin(public._profile_tenant_id(profile_id))
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );


-- =============================================================================
-- End of V2 Module 002: Alumni Directory
-- =============================================================================
