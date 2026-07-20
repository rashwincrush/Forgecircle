-- =============================================================================
-- ForgeCircle V2 — Deterministic Seed Fixture
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Isolated V2 environments ONLY. Safe to review; do NOT apply to the
--       live/production database.
--
-- Purpose:
--   Provide an idempotent, fixed-UUID seed data set for a greenfield V2
--   Supabase branch/project. Load this file AFTER 000_bootstrap_core.sql
--   (and any future module DDL).
--
-- Idempotency:
--   All INSERT statements use ON CONFLICT DO NOTHING.
--   Domain module tables missing from the current bootstrap are created with
--   CREATE TABLE IF NOT EXISTS so this fixture is self-contained in an
--   isolated branch.
-- =============================================================================

-- Make sure pgcrypto is available for auth.users password hashing.
create extension if not exists "pgcrypto" with schema extensions;

-- =============================================================================
-- Seed data load
-- =============================================================================
-- This fixture assumes 000_bootstrap_core.sql and all V2 module DDL files
-- (001-011) have already been applied in an isolated branch/project.

-- Pilot compatibility: ensure the legacy onboarding/profile-completion columns
-- the frontend expects exist on the V2 profiles table. These are idempotent and
-- safe to skip if 000_bootstrap_core.sql already defined them.
alter table public.profiles
  add column if not exists first_name text,
  add column if not exists last_name text,
  add column if not exists graduation_year integer,
  add column if not exists expected_graduation_year integer,
  add column if not exists degree_program text,
  add column if not exists degree_code text,
  add column if not exists department_id uuid,
  add column if not exists company_name text,
  add column if not exists current_job_title text,
  add column if not exists current_position text,
  add column if not exists company_size text,
  add column if not exists industry text,
  add column if not exists location text,
  add column if not exists linkedin_url text,
  add column if not exists twitter_url text,
  add column if not exists website_url text,
  add column if not exists company_website text,
  add column if not exists resume_url text,
  add column if not exists about text,
  add column if not exists bio text,
  add column if not exists headline text,
  add column if not exists phone text,
  add column if not exists phone_number text,
  add column if not exists is_profile_complete boolean,
  add column if not exists onboarding_completed_at timestamptz,
  add column if not exists onboarding_skipped boolean not null default false,
  add column if not exists onboarding_completed boolean not null default false,
  add column if not exists show_in_directory boolean not null default true,
  add column if not exists is_available_for_mentorship boolean not null default false,
  add column if not exists is_private boolean not null default false,
  add column if not exists show_email boolean not null default true,
  add column if not exists show_phone boolean not null default true,
  add column if not exists show_contact_info boolean not null default true,
  add column if not exists searchable_in_directory boolean not null default true,
  add column if not exists profile_visibility text not null default 'all_alumni',
  add column if not exists wants_job_alerts boolean not null default false,
  add column if not exists mentorship_topics text[];

-- Pilot compatibility: legacy group display/moderation fields.
alter table public.groups
  add column if not exists is_private boolean not null default false,
  add column if not exists is_approved boolean not null default true,
  add column if not exists is_archived boolean not null default false,
  add column if not exists is_admin_only_posts boolean not null default false,
  add column if not exists alumni_only boolean not null default false,
  add column if not exists tags text[] default '{}',
  add column if not exists group_avatar_url text;

-- Pilot compatibility: group_posts needs a parent_post_id for comments/replies.
alter table public.group_posts
  add column if not exists parent_post_id uuid references public.group_posts(id) on delete cascade;

do $$
declare
  v_tenant_a                 uuid := '00000000-0000-0000-0000-000000000001'::uuid;
  v_tenant_b                 uuid := '00000000-0000-0000-0000-000000000002'::uuid;

  v_ashwin                   uuid := '00000000-0000-0000-0000-000000000003'::uuid; -- platform_owner
  v_platform_admin           uuid := '00000000-0000-0000-0000-000000000004'::uuid;

  v_acme_owner               uuid := '00000000-0000-0000-0000-000000000005'::uuid;
  v_acme_admin               uuid := '00000000-0000-0000-0000-000000000006'::uuid;
  v_acme_placement           uuid := '00000000-0000-0000-0000-000000000007'::uuid;
  v_acme_alumni              uuid := '00000000-0000-0000-0000-000000000008'::uuid;
  v_acme_student             uuid := '00000000-0000-0000-0000-000000000009'::uuid;
  v_acme_member              uuid := '00000000-0000-0000-0000-00000000000a'::uuid;

  v_beta_owner               uuid := '00000000-0000-0000-0000-00000000000b'::uuid;
  v_beta_admin               uuid := '00000000-0000-0000-0000-00000000000c'::uuid;
  v_beta_placement           uuid := '00000000-0000-0000-0000-00000000000d'::uuid;
  v_beta_alumni              uuid := '00000000-0000-0000-0000-00000000000e'::uuid;
  v_beta_student             uuid := '00000000-0000-0000-0000-00000000000f'::uuid;
  v_beta_member              uuid := '00000000-0000-0000-0000-000000000010'::uuid;

  v_mod_alumni_directory     uuid := '00000000-0000-0000-0000-000000000011'::uuid;
  v_mod_groups               uuid := '00000000-0000-0000-0000-000000000012'::uuid;
  v_mod_events               uuid := '00000000-0000-0000-0000-000000000013'::uuid;
  v_mod_jobs                 uuid := '00000000-0000-0000-0000-000000000014'::uuid;
  v_mod_mentorship           uuid := '00000000-0000-0000-0000-000000000015'::uuid;
  v_mod_messaging            uuid := '00000000-0000-0000-0000-000000000016'::uuid;
  v_mod_notifications        uuid := '00000000-0000-0000-0000-000000000017'::uuid;
  v_mod_imports              uuid := '00000000-0000-0000-0000-000000000018'::uuid;
  v_mod_audit_support        uuid := '00000000-0000-0000-0000-000000000019'::uuid;

  v_group_a                  uuid := '00000000-0000-0000-0000-00000000003a'::uuid;
  v_group_b                  uuid := '00000000-0000-0000-0000-00000000003b'::uuid;
  v_event_a                  uuid := '00000000-0000-0000-0000-000000000040'::uuid;
  v_event_b                  uuid := '00000000-0000-0000-0000-000000000041'::uuid;
  v_job_a                    uuid := '00000000-0000-0000-0000-000000000044'::uuid;
  v_job_b                    uuid := '00000000-0000-0000-0000-000000000045'::uuid;
  v_mentorship_a             uuid := '00000000-0000-0000-0000-000000000049'::uuid;
  v_conv_a                   uuid := '00000000-0000-0000-0000-00000000004a'::uuid;
  v_conv_b                   uuid := '00000000-0000-0000-0000-00000000004b'::uuid;
  v_import_a                 uuid := '00000000-0000-0000-0000-000000000054'::uuid;
  v_import_b                 uuid := '00000000-0000-0000-0000-000000000055'::uuid;
  v_support_session          uuid := '00000000-0000-0000-0000-00000000005d'::uuid;
begin
  -- ---------------------------------------------------------------------------
  -- 1. Auth users (public.profiles FK requires matching auth.users rows)
  -- ---------------------------------------------------------------------------
  insert into auth.users (
    id, instance_id, aud, role, email, email_confirmed_at,
    confirmation_token, recovery_token, email_change_token_new, email_change_token_current, reauthentication_token,
    email_change, created_at, updated_at
  ) values
    (v_ashwin,         '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'platform.owner@forgecircle.test',  now(), '', '', '', '', '', '', now(), now()),
    (v_platform_admin, '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'platform.admin@forgecircle.test',  now(), '', '', '', '', '', '', now(), now()),
    (v_acme_owner,     '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'acme.owner@forgecircle.test',      now(), '', '', '', '', '', '', now(), now()),
    (v_acme_admin,     '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'acme.admin@forgecircle.test',      now(), '', '', '', '', '', '', now(), now()),
    (v_acme_placement, '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'acme.placement@forgecircle.test',  now(), '', '', '', '', '', '', now(), now()),
    (v_acme_alumni,    '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'acme.alumni@forgecircle.test',     now(), '', '', '', '', '', '', now(), now()),
    (v_acme_student,   '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'acme.student@forgecircle.test',    now(), '', '', '', '', '', '', now(), now()),
    (v_acme_member,    '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'acme.member@forgecircle.test',     now(), '', '', '', '', '', '', now(), now()),
    (v_beta_owner,     '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'beta.owner@forgecircle.test',      now(), '', '', '', '', '', '', now(), now()),
    (v_beta_admin,     '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'beta.admin@forgecircle.test',      now(), '', '', '', '', '', '', now(), now()),
    (v_beta_placement, '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'beta.placement@forgecircle.test',  now(), '', '', '', '', '', '', now(), now()),
    (v_beta_alumni,    '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'beta.alumni@forgecircle.test',     now(), '', '', '', '', '', '', now(), now()),
    (v_beta_student,   '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'beta.student@forgecircle.test',    now(), '', '', '', '', '', '', now(), now()),
    (v_beta_member,    '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated', 'beta.member@forgecircle.test',     now(), '', '', '', '', '', '', now(), now())
  on conflict (id) do update set
    instance_id = EXCLUDED.instance_id,
    aud = EXCLUDED.aud,
    role = EXCLUDED.role,
    email = EXCLUDED.email,
    email_confirmed_at = EXCLUDED.email_confirmed_at,
    confirmation_token = EXCLUDED.confirmation_token,
    recovery_token = EXCLUDED.recovery_token,
    email_change_token_new = EXCLUDED.email_change_token_new,
    email_change_token_current = EXCLUDED.email_change_token_current,
    reauthentication_token = EXCLUDED.reauthentication_token,
    email_change = EXCLUDED.email_change,
    updated_at = EXCLUDED.updated_at;

  -- ---------------------------------------------------------------------------
  -- 2. Tenants (owner/audit FKs are populated after profiles are inserted)
  -- ---------------------------------------------------------------------------
  insert into public.tenants (
    id, slug, legal_name, display_name, status, primary_domain, country_code, timezone,
    onboarding_owner_id, created_by, approved_by, activated_at, created_at, updated_at
  ) values
    (v_tenant_a, 'tenant-a', 'Acme College',   'Acme College',   'active', 'acme.forgecircle.test',  'IN', 'Asia/Kolkata', null, null, null, now(), now(), now()),
    (v_tenant_b, 'tenant-b', 'Beta Institute', 'Beta Institute', 'active', 'beta.forgecircle.test',  'IN', 'Asia/Kolkata', null, null, null, now(), now(), now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 3. Profiles
  -- ---------------------------------------------------------------------------
  insert into public.profiles (
    id, tenant_id, email, full_name, lifecycle_status, is_deleted, default_tenant_id, created_at, updated_at
  ) values
    (v_ashwin,         v_tenant_a, 'platform.owner@forgecircle.test', 'Ashwin (Platform Owner)', 'active', false, v_tenant_a, now(), now()),
    (v_platform_admin, v_tenant_a, 'platform.admin@forgecircle.test', 'Priya Platform Admin',    'active', false, v_tenant_a, now(), now()),
    (v_acme_owner,     v_tenant_a, 'acme.owner@forgecircle.test',     'Ravi Acme Owner',         'active', false, v_tenant_a, now(), now()),
    (v_acme_admin,     v_tenant_a, 'acme.admin@forgecircle.test',     'Sneha Acme Admin',        'active', false, v_tenant_a, now(), now()),
    (v_acme_placement, v_tenant_a, 'acme.placement@forgecircle.test', 'Arun Acme Placement',     'active', false, v_tenant_a, now(), now()),
    (v_acme_alumni,    v_tenant_a, 'acme.alumni@forgecircle.test',    'Meera Acme Alumni',       'active', false, v_tenant_a, now(), now()),
    (v_acme_student,   v_tenant_a, 'acme.student@forgecircle.test',   'Kiran Acme Student',      'active', false, v_tenant_a, now(), now()),
    (v_acme_member,    v_tenant_a, 'acme.member@forgecircle.test',    'Latha Acme Member',       'active', false, v_tenant_a, now(), now()),
    (v_beta_owner,     v_tenant_b, 'beta.owner@forgecircle.test',     'Vijay Beta Owner',        'active', false, v_tenant_b, now(), now()),
    (v_beta_admin,     v_tenant_b, 'beta.admin@forgecircle.test',     'Anita Beta Admin',        'active', false, v_tenant_b, now(), now()),
    (v_beta_placement, v_tenant_b, 'beta.placement@forgecircle.test', 'Suresh Beta Placement',   'active', false, v_tenant_b, now(), now()),
    (v_beta_alumni,    v_tenant_b, 'beta.alumni@forgecircle.test',    'Divya Beta Alumni',       'active', false, v_tenant_b, now(), now()),
    (v_beta_student,   v_tenant_b, 'beta.student@forgecircle.test',   'Nikhil Beta Student',     'active', false, v_tenant_b, now(), now()),
    (v_beta_member,    v_tenant_b, 'beta.member@forgecircle.test',    'Pooja Beta Member',       'active', false, v_tenant_b, now(), now())
  on conflict (id) do nothing;

  -- Backfill tenant ownership/audit FKs now that profiles exist.
  update public.tenants
  set
    onboarding_owner_id = case id
      when v_tenant_a then v_acme_owner
      when v_tenant_b then v_beta_owner
    end,
    created_by = v_ashwin,
    approved_by = v_ashwin
  where id in (v_tenant_a, v_tenant_b);

  -- Pilot compatibility: mark all canonical seed users as profile-complete so the
  -- frontend's ProtectedRoute does not redirect them to /onboarding.
  update public.profiles
  set
    first_name = coalesce(full_name, email),
    last_name = '',
    is_profile_complete = true,
    onboarding_completed_at = now(),
    onboarding_completed = true,
    graduation_year = 2020,
    expected_graduation_year = 2025,
    degree_program = 'B.Tech',
    company_name = 'ForgeCircle',
    current_job_title = 'Member'
  where lifecycle_status = 'active';

  -- ---------------------------------------------------------------------------
  -- 4. Platform memberships
  -- ---------------------------------------------------------------------------
  insert into public.platform_memberships (id, user_id, role, is_active, granted_by, granted_at)
  values
    ('00000000-0000-0000-0000-00000000005e'::uuid, v_ashwin,         'platform_owner', true, null,         now()),
    ('00000000-0000-0000-0000-00000000005f'::uuid, v_platform_admin, 'platform_admin', true, v_ashwin, now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 5. Module catalog
  -- ---------------------------------------------------------------------------
  insert into public.module_catalog (id, module_key, display_name, description, is_active, created_at)
  values
    (v_mod_alumni_directory, 'alumni_directory', 'Alumni Directory', 'Searchable alumni and student profiles',          true, now()),
    (v_mod_groups,           'groups',           'Groups',           'Communities, posts and resources',                true, now()),
    (v_mod_events,           'events',           'Events',           'Events, RSVPs and feedback',                       true, now()),
    (v_mod_jobs,             'jobs',             'Jobs',             'Job postings, companies and applications',      true, now()),
    (v_mod_mentorship,       'mentorship',       'Mentorship',       'Programs, relationships and sessions',            true, now()),
    (v_mod_messaging,        'messaging',        'Messaging',        'Conversations and direct messages',               true, now()),
    (v_mod_notifications,    'notifications',    'Notifications',    'User and tenant notifications',                   true, now()),
    (v_mod_imports,          'imports',          'Imports',          'Import batches and row processing',               true, now()),
    (v_mod_audit_support,    'audit_support',    'Audit & Support',  'Audit events and support access sessions',        true, now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 6. Tenant module entitlements
  -- ---------------------------------------------------------------------------
  insert into public.tenant_module_entitlements (id, tenant_id, module_key, is_enabled, source, configured_by, configured_at)
  values
    -- Acme College (tenant-a): all enabled
    ('00000000-0000-0000-0000-00000000001a'::uuid, v_tenant_a, 'alumni_directory', true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-00000000001b'::uuid, v_tenant_a, 'groups',           true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-00000000001c'::uuid, v_tenant_a, 'events',           true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-00000000001d'::uuid, v_tenant_a, 'jobs',             true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-00000000001e'::uuid, v_tenant_a, 'mentorship',       true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-00000000001f'::uuid, v_tenant_a, 'messaging',        true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000020'::uuid, v_tenant_a, 'notifications',    true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000021'::uuid, v_tenant_a, 'imports',          true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000022'::uuid, v_tenant_a, 'audit_support',    true,  'seed', v_platform_admin, now()),
    -- Beta Institute (tenant-b): subset enabled
    ('00000000-0000-0000-0000-000000000023'::uuid, v_tenant_b, 'alumni_directory', true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000024'::uuid, v_tenant_b, 'groups',           true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000025'::uuid, v_tenant_b, 'events',           true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000026'::uuid, v_tenant_b, 'jobs',             true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000027'::uuid, v_tenant_b, 'mentorship',       false, 'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000028'::uuid, v_tenant_b, 'messaging',        false, 'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-000000000029'::uuid, v_tenant_b, 'notifications',    true,  'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-00000000002a'::uuid, v_tenant_b, 'imports',          false, 'seed', v_platform_admin, now()),
    ('00000000-0000-0000-0000-00000000002b'::uuid, v_tenant_b, 'audit_support',    true,  'seed', v_platform_admin, now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 7. Tenant memberships
  -- ---------------------------------------------------------------------------
  insert into public.tenant_memberships (id, tenant_id, user_id, role, is_active, is_default, granted_by, granted_at)
  values
    -- Acme College
    ('00000000-0000-0000-0000-00000000002c'::uuid, v_tenant_a, v_acme_owner,     'tenant_owner',    true, true,  v_ashwin,     now()),
    ('00000000-0000-0000-0000-00000000002d'::uuid, v_tenant_a, v_acme_admin,     'tenant_admin',    true, true,  v_acme_owner, now()),
    ('00000000-0000-0000-0000-00000000002e'::uuid, v_tenant_a, v_acme_placement, 'placement_admin', true, true,  v_acme_owner, now()),
    ('00000000-0000-0000-0000-00000000002f'::uuid, v_tenant_a, v_acme_alumni,    'alumni',          true, true,  v_acme_owner, now()),
    ('00000000-0000-0000-0000-000000000030'::uuid, v_tenant_a, v_acme_student,   'student',         true, true,  v_acme_owner, now()),
    ('00000000-0000-0000-0000-000000000031'::uuid, v_tenant_a, v_acme_member,    'member',          true, true,  v_acme_owner, now()),
    ('00000000-0000-0000-0000-000000000032'::uuid, v_tenant_a, v_beta_admin,     'alumni',          true, false, v_acme_owner, now()), -- cross-tenant
    -- Beta Institute
    ('00000000-0000-0000-0000-000000000033'::uuid, v_tenant_b, v_beta_owner,     'tenant_owner',    true, true,  v_ashwin,     now()),
    ('00000000-0000-0000-0000-000000000034'::uuid, v_tenant_b, v_beta_admin,     'tenant_admin',    true, true,  v_beta_owner, now()),
    ('00000000-0000-0000-0000-000000000035'::uuid, v_tenant_b, v_beta_placement, 'placement_admin', true, true,  v_beta_owner, now()),
    ('00000000-0000-0000-0000-000000000036'::uuid, v_tenant_b, v_beta_alumni,    'alumni',          true, true,  v_beta_owner, now()),
    ('00000000-0000-0000-0000-000000000037'::uuid, v_tenant_b, v_beta_student,   'student',         true, true,  v_beta_owner, now()),
    ('00000000-0000-0000-0000-000000000038'::uuid, v_tenant_b, v_beta_member,    'member',          true, true,  v_beta_owner, now()),
    ('00000000-0000-0000-0000-000000000039'::uuid, v_tenant_b, v_acme_owner,     'member',          true, false, v_beta_owner, now()) -- cross-tenant
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 7b. Denormalize legacy role into profiles for current frontend compatibility
  -- ---------------------------------------------------------------------------
  update public.profiles
  set role = public.derive_legacy_role(id),
      updated_at = now()
  where id in (
    v_ashwin, v_platform_admin,
    v_acme_owner, v_acme_admin, v_acme_placement, v_acme_alumni, v_acme_student, v_acme_member,
    v_beta_owner, v_beta_admin, v_beta_placement, v_beta_alumni, v_beta_student, v_beta_member
  );

  -- ---------------------------------------------------------------------------
  -- 7c. Sync legacy role into auth.users metadata for the frontend's post-login
  --     redirect, which reads user.user_metadata.role before profile finishes loading.
  -- ---------------------------------------------------------------------------
  update auth.users
  set raw_user_meta_data = jsonb_build_object('role', public.derive_legacy_role(id))
  where id in (
    v_ashwin, v_platform_admin,
    v_acme_owner, v_acme_admin, v_acme_placement, v_acme_alumni, v_acme_student, v_acme_member,
    v_beta_owner, v_beta_admin, v_beta_placement, v_beta_alumni, v_beta_student, v_beta_member
  );

  -- ---------------------------------------------------------------------------
  -- 8. Groups and group memberships
  -- ---------------------------------------------------------------------------
  insert into public.groups (id, tenant_id, name, description, visibility, created_by, created_at, updated_at)
  values
    (v_group_a, v_tenant_a, 'Acme Alumni Network', 'Main community for Acme alumni and students', 'tenant', v_acme_owner, now(), now()),
    (v_group_b, v_tenant_b, 'Beta Tech Circle',    'Technology and career group for Beta',        'tenant', v_beta_owner, now(), now())
  on conflict (id) do nothing;

  insert into public.group_members (id, group_id, user_id, role, joined_at)
  values
    ('00000000-0000-0000-0000-00000000003c'::uuid, v_group_a, v_acme_owner,  'admin',  now()),
    ('00000000-0000-0000-0000-00000000003d'::uuid, v_group_a, v_acme_alumni, 'member', now()),
    ('00000000-0000-0000-0000-00000000003e'::uuid, v_group_b, v_beta_owner,  'admin',  now()),
    ('00000000-0000-0000-0000-00000000003f'::uuid, v_group_b, v_beta_member, 'member', now())
  on conflict (id) do nothing;

  -- Backfill legacy group display flags from the V2 visibility column.
  update public.groups
  set
    is_private = case when visibility = 'private' then true else false end,
    is_approved = true,
    is_archived = false,
    is_admin_only_posts = false,
    alumni_only = false,
    tags = '{}'
  where true;

  -- ---------------------------------------------------------------------------
  -- 9. Events and RSVPs
  -- ---------------------------------------------------------------------------
  insert into public.events (id, tenant_id, title, description, starts_at, ends_at, created_by, created_at, updated_at)
  values
    (v_event_a, v_tenant_a, 'Acme Reunion 2026', 'Annual alumni reunion',      now() + interval '7 days', now() + interval '7 days 2 hours', v_acme_owner, now(), now()),
    (v_event_b, v_tenant_b, 'Beta Career Fair',  'Campus placement event',     now() + interval '8 days', now() + interval '8 days 4 hours', v_beta_owner, now(), now())
  on conflict (id) do nothing;

  insert into public.event_rsvps (id, event_id, user_id, status, created_at)
  values
    ('00000000-0000-0000-0000-000000000042'::uuid, v_event_a, v_acme_owner, 'going', now()),
    ('00000000-0000-0000-0000-000000000043'::uuid, v_event_b, v_beta_owner,  'going', now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 10. Jobs
  -- ---------------------------------------------------------------------------
  insert into public.jobs (id, tenant_id, title, status, created_by, created_at, updated_at)
  values
    (v_job_a, v_tenant_a, 'Software Engineer — Acme Referral', 'published', v_acme_owner, now(), now()),
    (v_job_b, v_tenant_b, 'Data Analyst — Beta Track',         'published', v_beta_admin, now(), now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 11. Alumni directory records
  -- ---------------------------------------------------------------------------
  insert into public.alumni_profiles (id, tenant_id, profile_id, graduation_year, degree, current_company, current_job_title, location, is_public, created_at, updated_at)
  values
    ('00000000-0000-0000-0000-000000000046'::uuid, v_tenant_a, v_acme_alumni, 2020, 'B.Tech Computer Science', 'Acme Tech',      'Software Engineer', 'Bangalore', true, now(), now()),
    ('00000000-0000-0000-0000-000000000047'::uuid, v_tenant_a, v_beta_admin,  2021, 'B.Sc Mathematics',        'Global Corp',    'Analyst',           'Mumbai',    true, now(), now()),
    ('00000000-0000-0000-0000-000000000048'::uuid, v_tenant_b, v_beta_alumni, 2022, 'MBA',                     'Beta Solutions', 'Product Manager',   'Delhi',     true, now(), now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 12. Mentorship program
  -- ---------------------------------------------------------------------------
  insert into public.mentorship_programs (id, tenant_id, name, description, status, created_by, created_at, updated_at)
  values
    (v_mentorship_a, v_tenant_a, 'Acme Career Connect', 'Peer mentorship for final-year students and recent alumni', 'active', v_acme_owner, now(), now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 13. Messaging: conversations, participants, messages
  -- ---------------------------------------------------------------------------
  insert into public.conversations (id, tenant_id, type, title, created_by, created_at, updated_at)
  values
    (v_conv_a, v_tenant_a, 'group', 'Acme Alumni Chat', v_acme_owner, now(), now()),
    (v_conv_b, v_tenant_b, 'group', 'Beta Student Chat', v_beta_owner, now(), now())
  on conflict (id) do nothing;

  insert into public.conversation_participants (id, conversation_id, user_id, created_at, updated_at)
  values
    ('00000000-0000-0000-0000-00000000004c'::uuid, v_conv_a, v_acme_owner,  now(), now()),
    ('00000000-0000-0000-0000-00000000004d'::uuid, v_conv_a, v_acme_alumni, now(), now()),
    ('00000000-0000-0000-0000-00000000004e'::uuid, v_conv_b, v_beta_owner,  now(), now()),
    ('00000000-0000-0000-0000-00000000004f'::uuid, v_conv_b, v_beta_student, now(), now())
  on conflict (id) do nothing;

  insert into public.messages (id, conversation_id, sender_id, content, created_at)
  values
    ('00000000-0000-0000-0000-000000000050'::uuid, v_conv_a, v_acme_owner, 'Welcome to the Acme alumni network!', now()),
    ('00000000-0000-0000-0000-000000000051'::uuid, v_conv_b, v_beta_owner, 'Looking forward to the Beta career fair.', now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 14. Notifications
  -- ---------------------------------------------------------------------------
  insert into public.notifications (id, tenant_id, user_id, notification_type, title, body, is_read, created_at)
  values
    ('00000000-0000-0000-0000-000000000052'::uuid, v_tenant_a, v_acme_owner, 'job',   'New job posted',       'A new Software Engineer role is available for Acme referrals.', false, now()),
    ('00000000-0000-0000-0000-000000000053'::uuid, v_tenant_b, v_beta_owner,  'event', 'Career fair reminder',  'Beta Career Fair starts tomorrow.',                            false, now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 15. Import batches and rows
  -- ---------------------------------------------------------------------------
  insert into public.import_batches (id, tenant_id, module_key, source, original_filename, status, row_count, initiated_by, created_at, updated_at)
  values
    (v_import_a, v_tenant_a, 'alumni_directory', 'seed', 'acme_alumni_seed.csv', 'pending', 2, v_acme_owner, now(), now()),
    (v_import_b, v_tenant_b, 'jobs',             'seed', 'beta_jobs_seed.csv',   'pending', 1, v_beta_owner,  now(), now())
  on conflict (id) do nothing;

  insert into public.import_batch_rows (id, import_batch_id, row_number, raw_data, normalized_data, status, created_at)
  values
    ('00000000-0000-0000-0000-000000000056'::uuid, v_import_a, 1, jsonb_build_object('full_name', 'Seed Alumni 1', 'email', 'seed1@acme.test', 'graduation_year', 2020), '{}'::jsonb, 'pending', now()),
    ('00000000-0000-0000-0000-000000000057'::uuid, v_import_a, 2, jsonb_build_object('full_name', 'Seed Alumni 2', 'email', 'seed2@acme.test', 'graduation_year', 2021), '{}'::jsonb, 'pending', now()),
    ('00000000-0000-0000-0000-000000000058'::uuid, v_import_b, 1, jsonb_build_object('title', 'Junior Analyst', 'company', 'Beta Labs'), '{}'::jsonb, 'pending', now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 16. Audit events
  -- ---------------------------------------------------------------------------
  insert into public.audit_events (
    id, scope_type, tenant_id, actor_id, actor_platform_role, actor_tenant_role,
    action_code, entity_type, entity_id, before_data, after_data, metadata, request_id, created_at
  ) values
    ('00000000-0000-0000-0000-000000000059'::uuid, 'platform', null,       v_ashwin,     'platform_owner', null,           'tenant.created',     'tenants',          v_tenant_a, null, jsonb_build_object('slug', 'tenant-a', 'legal_name', 'Acme College', 'status', 'active'),        jsonb_build_object('source', 'v2-seed'), 'seed-001', now()),
    ('00000000-0000-0000-0000-00000000005a'::uuid, 'tenant',   v_tenant_a, v_acme_owner, null,             'tenant_owner', 'tenant.user_added',  'tenant_memberships', '00000000-0000-0000-0000-00000000002d'::uuid, null, jsonb_build_object('user_id', v_acme_admin, 'role', 'tenant_admin', 'tenant_id', v_tenant_a), jsonb_build_object('source', 'v2-seed'), 'seed-002', now()),
    ('00000000-0000-0000-0000-00000000005b'::uuid, 'tenant',   v_tenant_a, v_acme_owner, null,             'tenant_owner', 'group.created',      'groups',             v_group_a,  null, jsonb_build_object('name', 'Acme Alumni Network', 'tenant_id', v_tenant_a),              jsonb_build_object('source', 'v2-seed'), 'seed-003', now()),
    ('00000000-0000-0000-0000-00000000005c'::uuid, 'tenant',   v_tenant_b, v_beta_admin, null,             'tenant_admin', 'job.created',        'jobs',               v_job_b,    null, jsonb_build_object('title', 'Data Analyst — Beta Track', 'tenant_id', v_tenant_b),     jsonb_build_object('source', 'v2-seed'), 'seed-004', now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 17. Support access session
  -- ---------------------------------------------------------------------------
  insert into public.support_access_sessions (id, tenant_id, requested_by, approved_by, status, access_reason, sensitivity_level, starts_at, expires_at, created_at)
  values
    (v_support_session, v_tenant_a, v_acme_owner, v_ashwin, 'active', 'Onboarding support for Acme College', 'metadata', now(), now() + interval '10 years', now())
  on conflict (id) do nothing;

  -- ---------------------------------------------------------------------------
  -- 18. Support session audit event
  -- ---------------------------------------------------------------------------
  insert into public.audit_events (
    id, scope_type, tenant_id, actor_id, actor_platform_role, actor_tenant_role,
    action_code, entity_type, entity_id, before_data, after_data, metadata, request_id, created_at
  ) values
    ('00000000-0000-0000-0000-00000000005e'::uuid, 'support_session', v_tenant_a, v_ashwin, 'platform_owner', null, 'support_session_approved', 'support_access_sessions', v_support_session, null, jsonb_build_object('status', 'active', 'requested_by', v_acme_owner, 'approved_by', v_ashwin), jsonb_build_object('source', 'v2-seed'), 'seed-005', now())
  on conflict (id) do nothing;

  raise notice 'ForgeCircle V2 seed fixture loaded (or already present).';
end $$;

-- =============================================================================
-- Legacy frontend compatibility bridge
-- The current frontend still reads feature flags via get_feature_flags() and
-- can_access_feature(). The V2 schema uses module_catalog/tenant_module_entitlements,
-- but until the frontend is migrated we expose a feature_flags compatibility table
-- and helper functions that return all known feature keys as enabled for pilots.
-- =============================================================================
create table if not exists public.feature_flags (
  key text primary key,
  enabled boolean not null default true,
  description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Ensure all feature keys referenced by the current frontend are present.
insert into public.feature_flags (key, enabled)
values
  ('admin_console_enabled', true),
  ('ai_features_enabled', true),
  ('alumni_giving_analytics_export_enabled', true),
  ('alumni_giving_audit_siem_export_enabled', true),
  ('alumni_giving_enabled', true),
  ('alumni_giving_recurring_enabled', true),
  ('alumni_job_leads_enabled', true),
  ('breach_workflow_enabled', true),
  ('career_fit_enabled', true),
  ('content_reports_enabled', true),
  ('cookie_consent_enabled', true),
  ('directory_enabled', true),
  ('employer_jobs_enabled', true),
  ('event_payments_enabled', true),
  ('events_enabled', true),
  ('gdpr_rights_enabled', true),
  ('group_campaigns_enabled', true),
  ('groups_enabled', true),
  ('job_alerts_enabled', true),
  ('job_applications_enabled', true),
  ('jobs_enabled', true),
  ('mentor_match_ai_enabled', true),
  ('mentorship_enabled', true),
  ('message_search_enabled', true),
  ('messaging_enabled', true),
  ('mock_payments_enabled', true),
  ('news_enabled', true),
  ('notifications_enabled', true),
  ('offer_letters_enabled', true),
  ('payments_mock_mode_enabled', true),
  ('placements_enabled', true),
  ('priority_job_alerts_enabled', true),
  ('privacy_center_enabled', true),
  ('profile_genie_enabled', true),
  ('support_assistant_enabled', true),
  ('user_warnings_enabled', true),
  ('viewProfileAsPreview', true)
on conflict (key) do update set enabled = true;

create or replace function public.get_feature_flags()
returns table (key text, enabled boolean)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select ff.key, ff.enabled
  from public.feature_flags ff
  order by ff.key;
$$;

create or replace function public.is_internal_feature_flag(p_key text)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select false;
$$;

create or replace function public.can_access_feature(p_feature_key text, p_action text default 'read')
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(
    (select ff.enabled from public.feature_flags ff where ff.key = p_feature_key),
    true
  );
$$;

grant select, insert, update, delete on public.feature_flags to authenticated, service_role;
revoke all on function public.get_feature_flags() from public, anon;
grant execute on function public.get_feature_flags() to authenticated, service_role;
revoke all on function public.is_internal_feature_flag(text) from public, anon;
grant execute on function public.is_internal_feature_flag(text) to authenticated, service_role;
revoke all on function public.can_access_feature(text, text) from public, anon;
grant execute on function public.can_access_feature(text, text) to authenticated, service_role;

-- get_entitled_features: tenant-aware entitlement bridge.
-- Maps tenant_module_entitlements rows to the frontend feature-flag keys
-- used by useFeatureFlagChecker. Missing keys fall back to global feature_flags.
create or replace function public.get_entitled_features()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_tenant_id uuid;
  v_result jsonb := '{}'::jsonb;
begin
  v_tenant_id := public.current_tenant_id();

  if v_tenant_id is null then
    return v_result;
  end if;

  select coalesce(jsonb_object_agg(
    case tme.module_key
      when 'alumni_directory' then 'directory_enabled'
      when 'events'           then 'events_enabled'
      when 'groups'           then 'groups_enabled'
      when 'jobs'             then 'jobs_enabled'
      when 'mentorship'       then 'mentorship_enabled'
      when 'messaging'        then 'messaging_enabled'
      when 'notifications'    then 'notifications_enabled'
      when 'imports'          then 'directory_enabled'
      when 'audit_support'    then 'support_assistant_enabled'
      else tme.module_key || '_enabled'
    end,
    tme.is_enabled
  ), '{}'::jsonb)
  into v_result
  from public.tenant_module_entitlements tme
  where tme.tenant_id = v_tenant_id;

  return v_result;
end;
$$;

revoke all on function public.get_entitled_features() from public, anon;
grant execute on function public.get_entitled_features() to authenticated, service_role;

create or replace function public.create_group_and_add_admin(
  group_name text,
  group_description text default '',
  group_is_private boolean default false,
  group_tags text[] default '{}'::text[]
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_tenant_id uuid := public.current_tenant_id();
  v_user_id uuid := auth.uid();
  v_group_id uuid;
  v_visibility text := case when group_is_private then 'private' else 'tenant' end;
begin
  if v_tenant_id is null then
    raise exception 'Tenant not resolved';
  end if;

  if not public.is_tenant_admin(v_tenant_id) and not public.fc_tenant_module_enabled(v_tenant_id, 'groups') then
    raise exception 'Groups module is not enabled for this tenant';
  end if;

  insert into public.groups (tenant_id, name, description, visibility, is_private, is_approved, is_archived, is_admin_only_posts, alumni_only, tags, created_by)
  values (v_tenant_id, group_name, group_description, v_visibility, group_is_private, true, false, false, false, coalesce(group_tags, '{}'::text[]), v_user_id)
  returning id into v_group_id;

  insert into public.group_members (group_id, user_id, role)
  values (v_group_id, v_user_id, 'admin');

  return v_group_id;
end;
$$;

revoke all on function public.create_group_and_add_admin(text, text, boolean, text[]) from public, anon;
grant execute on function public.create_group_and_add_admin(text, text, boolean, text[]) to authenticated, service_role;

-- Group detail / membership RPCs used by GroupDetail.js
-- (recreate here so the V2 fixture is self-contained in isolated branches)
create or replace function public.get_group_details_secure(p_group_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_group public.groups%rowtype;
  v_is_member boolean := false;
  v_is_platform_admin boolean := public.is_platform_admin();
  v_current_tenant uuid := public.current_tenant_id();
begin
  select * into v_group from public.groups where id = p_group_id;
  if not found then
    return jsonb_build_object('status', 'not_found');
  end if;

  -- Tenant isolation: only platform admins may view groups outside their tenant.
  if not v_is_platform_admin and v_current_tenant is distinct from v_group.tenant_id then
    return jsonb_build_object('status', 'not_found');
  end if;

  if auth.uid() is not null then
    select exists(
      select 1 from public.group_members
      where group_id = p_group_id and user_id = auth.uid()
    ) into v_is_member;
  end if;

  if v_group.is_private and not v_is_member then
    return jsonb_build_object(
      'status', 'restricted',
      'group', jsonb_build_object(
        'id', v_group.id,
        'name', v_group.name,
        'description', v_group.description,
        'alumni_only', v_group.alumni_only,
        'is_private', true,
        'visibility', v_group.visibility
      )
    );
  end if;

  return jsonb_build_object(
    'status', 'ok',
    'group', to_jsonb(v_group)
  );
end;
$$;

revoke all on function public.get_group_details_secure(uuid) from public, anon;
grant execute on function public.get_group_details_secure(uuid) to authenticated, service_role;

create or replace function public.list_group_members_paged(
  p_group_id uuid,
  p_limit integer default 50,
  p_offset integer default 0
)
returns table (
  user_id uuid,
  full_name text,
  avatar_url text,
  headline text,
  role text,
  joined_at timestamptz
)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  return query
    select
      gm.user_id,
      coalesce(p.full_name, 'Unknown') as full_name,
      p.avatar_url,
      p.headline,
      gm.role,
      gm.joined_at
    from public.group_members gm
    left join public.profiles p on p.id = gm.user_id
    where gm.group_id = p_group_id
    order by
      case gm.role
        when 'owner' then 1
        when 'admin' then 2
        when 'moderator' then 3
        else 4
      end,
      gm.joined_at desc
    limit p_limit
    offset p_offset;
end;
$$;

revoke all on function public.list_group_members_paged(uuid, integer, integer) from public, anon;
grant execute on function public.list_group_members_paged(uuid, integer, integer) to authenticated, service_role;

create or replace function public.count_group_members(p_group_id uuid)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_count integer;
begin
  select count(*) into v_count
  from public.group_members
  where group_id = p_group_id;
  return v_count;
end;
$$;

revoke all on function public.count_group_members(uuid) from public, anon;
grant execute on function public.count_group_members(uuid) to authenticated, service_role;

-- =============================================================================
-- End of seed fixture. Isolated V2 environments only — do not apply to live DB.
-- =============================================================================