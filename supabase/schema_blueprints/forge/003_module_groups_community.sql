-- =============================================================================
-- ForgeCircle forge Schema — Module 003: Groups & Community
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
-- Depends: 000_bootstrap_core.sql, 000_rls_baseline.sql, 000_catalog_seed.sql,
--          001_module_identity_admin.sql
--
-- Purpose:
--   Extends the core `groups` / `group_members` tables with posts, comments,
--   polls, resources, invitations, and networking groups. Tier 1 roots own a
--   tenant_id; Tier 2 children inherit the tenant through their parent.
--
-- Corrections from V2 module 003:
--   1. All public. → forge.
--   2. is_tenant_admin() → has_tenant_permission(..., 'tenant.members.manage')
--   3. is_platform_admin() / is_platform_owner() → has_platform_permission(...)
--   4. search_path = forge, pg_temp on helpers
--   5. Every FOR ALL policy has BOTH USING and WITH CHECK
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Ensure core child tables are mutable where needed
-- -----------------------------------------------------------------------------

alter table forge.group_members add column if not exists updated_at timestamptz not null default now();

-- -----------------------------------------------------------------------------
-- 2. Group content and networking tables
-- -----------------------------------------------------------------------------

create table if not exists forge.group_posts (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references forge.groups(id) on delete cascade,
  author_id uuid not null references forge.profiles(id) on delete cascade,
  parent_post_id uuid references forge.group_posts(id) on delete cascade,
  title text not null,
  content text,
  visibility text not null default 'tenant',
  is_pinned boolean not null default false,
  status text not null default 'published',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint group_posts_visibility_check check (visibility in ('public','tenant','private')),
  constraint group_posts_status_check check (status in ('published','draft','archived'))
);

create index if not exists idx_group_posts_group_id on forge.group_posts(group_id);
create index if not exists idx_group_posts_author_id on forge.group_posts(author_id);
create index if not exists idx_group_posts_parent_id on forge.group_posts(parent_post_id);
create index if not exists idx_group_posts_group_created on forge.group_posts(group_id, created_at desc);


create table if not exists forge.group_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references forge.group_posts(id) on delete cascade,
  parent_comment_id uuid references forge.group_comments(id),
  author_id uuid not null references forge.profiles(id) on delete cascade,
  content text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_group_comments_post_id on forge.group_comments(post_id);
create index if not exists idx_group_comments_parent on forge.group_comments(parent_comment_id);
create index if not exists idx_group_comments_author_id on forge.group_comments(author_id);


create table if not exists forge.group_polls (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references forge.groups(id) on delete cascade,
  author_id uuid not null references forge.profiles(id) on delete cascade,
  question text not null,
  description text,
  ends_at timestamptz,
  status text not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint group_polls_status_check check (status in ('active','closed','archived'))
);

create index if not exists idx_group_polls_group_id on forge.group_polls(group_id);
create index if not exists idx_group_polls_author_id on forge.group_polls(author_id);


create table if not exists forge.group_poll_options (
  id uuid primary key default gen_random_uuid(),
  poll_id uuid not null references forge.group_polls(id) on delete cascade,
  option_text text not null,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_group_poll_options_poll_id on forge.group_poll_options(poll_id);


create table if not exists forge.group_poll_votes (
  id uuid primary key default gen_random_uuid(),
  option_id uuid not null references forge.group_poll_options(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (option_id, user_id)
);

create index if not exists idx_group_poll_votes_option_id on forge.group_poll_votes(option_id);
create index if not exists idx_group_poll_votes_user_id on forge.group_poll_votes(user_id);


create table if not exists forge.group_post_reactions (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references forge.group_posts(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  reaction_type text not null default 'like',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (post_id, user_id)
);

create index if not exists idx_group_post_reactions_post_id on forge.group_post_reactions(post_id);
create index if not exists idx_group_post_reactions_user_id on forge.group_post_reactions(user_id);


create table if not exists forge.group_resources (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references forge.groups(id) on delete cascade,
  title text not null,
  description text,
  resource_url text,
  file_url text,
  created_by uuid references forge.profiles(id),
  visibility text not null default 'tenant',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint group_resources_visibility_check check (visibility in ('public','tenant','private'))
);

create index if not exists idx_group_resources_group_id on forge.group_resources(group_id);
create index if not exists idx_group_resources_created_by on forge.group_resources(created_by);


create table if not exists forge.group_documents (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references forge.groups(id) on delete cascade,
  file_name text not null,
  file_url text not null,
  file_type text,
  file_size bigint,
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_group_documents_group_id on forge.group_documents(group_id);
create index if not exists idx_group_documents_created_by on forge.group_documents(created_by);


create table if not exists forge.group_invitations (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references forge.groups(id) on delete cascade,
  email text not null,
  invited_by uuid not null references forge.profiles(id),
  role text not null default 'member',
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (group_id, email),
  constraint group_invitations_status_check check (status in ('pending','accepted','rejected','revoked'))
);

create index if not exists idx_group_invitations_group_id on forge.group_invitations(group_id);
create index if not exists idx_group_invitations_invited_by on forge.group_invitations(invited_by);


-- Richer group membership lifecycle (pending/approved/rejected). This is a
-- separate table from the core group_members snapshot and is intended for
-- membership-request workflows.
create table if not exists forge.group_memberships (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references forge.groups(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  role text not null default 'member',
  status text not null default 'pending',
  requested_at timestamptz not null default now(),
  approved_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (group_id, user_id),
  constraint group_memberships_status_check check (status in ('pending','approved','rejected','removed'))
);

create index if not exists idx_group_memberships_group_id on forge.group_memberships(group_id);
create index if not exists idx_group_memberships_user_id on forge.group_memberships(user_id);
create index if not exists idx_group_memberships_approved_by on forge.group_memberships(approved_by);


create table if not exists forge.networking_groups (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  name text not null,
  description text,
  created_by uuid not null references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_networking_groups_tenant_id on forge.networking_groups(tenant_id);
create index if not exists idx_networking_groups_created_by on forge.networking_groups(created_by);


create table if not exists forge.networking_group_members (
  id uuid primary key default gen_random_uuid(),
  networking_group_id uuid not null references forge.networking_groups(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  role text not null default 'member',
  joined_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (networking_group_id, user_id)
);

create index if not exists idx_networking_group_members_group_id on forge.networking_group_members(networking_group_id);
create index if not exists idx_networking_group_members_user_id on forge.networking_group_members(user_id);


-- -----------------------------------------------------------------------------
-- 3. Enable RLS
-- -----------------------------------------------------------------------------

alter table forge.group_posts enable row level security;
alter table forge.group_comments enable row level security;
alter table forge.group_polls enable row level security;
alter table forge.group_poll_options enable row level security;
alter table forge.group_poll_votes enable row level security;
alter table forge.group_post_reactions enable row level security;
alter table forge.group_resources enable row level security;
alter table forge.group_documents enable row level security;
alter table forge.group_invitations enable row level security;
alter table forge.group_memberships enable row level security;
alter table forge.networking_groups enable row level security;
alter table forge.networking_group_members enable row level security;

-- Also enable RLS on core groups + group_members (override baseline policies)
-- The baseline policies from 000_rls_baseline.sql will be dropped and replaced below.


-- -----------------------------------------------------------------------------
-- 4. Reusable helpers
-- -----------------------------------------------------------------------------

create or replace function forge._is_group_member(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.group_members gm
    where gm.group_id = p_group_id
      and gm.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function forge._is_group_member(uuid) from public, anon;
grant execute on function forge._is_group_member(uuid) to authenticated, service_role;


create or replace function forge._is_networking_group_member(p_networking_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.networking_group_members ngm
    where ngm.networking_group_id = p_networking_group_id
      and ngm.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function forge._is_networking_group_member(uuid) from public, anon;
grant execute on function forge._is_networking_group_member(uuid) to authenticated, service_role;


-- Helper: tenant_id for a group (used in child policies)
create or replace function forge._group_tenant_id(p_group_id uuid)
returns uuid
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select g.tenant_id from forge.groups g where g.id = p_group_id
$$;

revoke all on function forge._group_tenant_id(uuid) from public, anon;
grant execute on function forge._group_tenant_id(uuid) to authenticated, service_role;


-- -----------------------------------------------------------------------------
-- 5. Tier 1 root policies: groups + networking_groups
-- -----------------------------------------------------------------------------
-- Drop baseline groups policies from 000_rls_baseline.sql and replace with
-- the complete set including module-enabled checks.
-- -----------------------------------------------------------------------------

drop policy if exists groups_tenant_select on forge.groups;
drop policy if exists groups_tenant_insert on forge.groups;
drop policy if exists groups_tenant_update on forge.groups;

create policy groups_select_public_tenant on forge.groups
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      forge.fc_tenant_visible(tenant_id)
      or visibility in ('public','tenant')
    )
  );

create policy groups_insert_tenant_admin on forge.groups
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and tenant_id = forge.current_tenant_id()
    and forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

create policy groups_update_tenant_admin_or_creator on forge.groups
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or created_by = (select auth.uid() as uid)
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or created_by = (select auth.uid() as uid)
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );

create policy groups_delete_tenant_admin on forge.groups
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );


-- networking_groups
drop policy if exists networking_groups_select on forge.networking_groups;
drop policy if exists networking_groups_insert on forge.networking_groups;
drop policy if exists networking_groups_update on forge.networking_groups;
drop policy if exists networking_groups_delete on forge.networking_groups;

create policy networking_groups_select on forge.networking_groups
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and forge.fc_tenant_visible(tenant_id)
  );

create policy networking_groups_insert on forge.networking_groups
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and tenant_id = forge.current_tenant_id()
    and forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

create policy networking_groups_update on forge.networking_groups
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or created_by = (select auth.uid() as uid)
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or created_by = (select auth.uid() as uid)
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );

create policy networking_groups_delete on forge.networking_groups
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );


-- -----------------------------------------------------------------------------
-- 6. Tier 2 child policies: group membership and content
-- -----------------------------------------------------------------------------

-- Core group_members (child of groups) — drop baseline and replace
drop policy if exists group_members_tenant_select on forge.group_members;
drop policy if exists group_members_tenant_insert on forge.group_members;

create policy group_members_select on forge.group_members
  for select to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_members.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or forge._is_group_member(g.id)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
        )
    )
  );

create policy group_members_insert on forge.group_members
  for insert to authenticated
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_members.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            user_id = (select auth.uid() as uid)
            and g.visibility in ('public','tenant')
          )
        )
    )
  );

create policy group_members_update on forge.group_members
  for update to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_members.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_members.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  );

create policy group_members_delete on forge.group_members
  for delete to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_members.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  );


-- group_posts
create policy group_posts_select on forge.group_posts
  for select to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_posts.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or forge._is_group_member(g.id)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
        )
    )
  );

create policy group_posts_insert on forge.group_posts
  for insert to authenticated
  with check (
    author_id = (select auth.uid() as uid)
    and exists (
      select 1
      from forge.groups g
      where g.id = group_posts.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (forge._is_group_member(g.id) or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage') or g.visibility in ('public','tenant'))
    )
  );

create policy group_posts_update on forge.group_posts
  for update to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_posts.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          author_id = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_posts.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          author_id = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );

create policy group_posts_delete on forge.group_posts
  for delete to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_posts.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          author_id = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );


-- group_comments
create policy group_comments_select on forge.group_comments
  for select to authenticated
  using (
    exists (
      select 1
      from forge.group_posts gp
      join forge.groups g on g.id = gp.group_id
      where gp.id = group_comments.post_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or forge._is_group_member(g.id)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
        )
    )
  );

create policy group_comments_write on forge.group_comments
  for all to authenticated
  using (
    exists (
      select 1
      from forge.group_posts gp
      join forge.groups g on g.id = gp.group_id
      where gp.id = group_comments.post_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            author_id = (select auth.uid() as uid)
            and (g.visibility in ('public','tenant') or forge._is_group_member(g.id))
          )
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.group_posts gp
      join forge.groups g on g.id = gp.group_id
      where gp.id = group_comments.post_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            author_id = (select auth.uid() as uid)
            and (g.visibility in ('public','tenant') or forge._is_group_member(g.id))
          )
        )
    )
  );


-- group_polls
create policy group_polls_select on forge.group_polls
  for select to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_polls.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or forge._is_group_member(g.id)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
        )
    )
  );

create policy group_polls_write on forge.group_polls
  for all to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_polls.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            author_id = (select auth.uid() as uid)
            and (g.visibility in ('public','tenant') or forge._is_group_member(g.id))
          )
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_polls.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            author_id = (select auth.uid() as uid)
            and (g.visibility in ('public','tenant') or forge._is_group_member(g.id))
          )
        )
    )
  );


-- group_poll_options
create policy group_poll_options_select on forge.group_poll_options
  for select to authenticated
  using (
    exists (
      select 1
      from forge.group_polls gp
      join forge.groups g on g.id = gp.group_id
      where gp.id = group_poll_options.poll_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or forge._is_group_member(g.id)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
        )
    )
  );

create policy group_poll_options_write on forge.group_poll_options
  for all to authenticated
  using (
    exists (
      select 1
      from forge.group_polls gp
      join forge.groups g on g.id = gp.group_id
      where gp.id = group_poll_options.poll_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or gp.author_id = (select auth.uid() as uid)
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.group_polls gp
      join forge.groups g on g.id = gp.group_id
      where gp.id = group_poll_options.poll_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or gp.author_id = (select auth.uid() as uid)
        )
    )
  );


-- group_poll_votes
create policy group_poll_votes_select on forge.group_poll_votes
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(
      (select g.tenant_id from forge.group_poll_options gpo join forge.group_polls gp on gp.id = gpo.poll_id join forge.groups g on g.id = gp.group_id where gpo.id = group_poll_votes.option_id),
      'tenant.members.manage'
    )
    or forge.fc_has_active_support_access(
      (select g.tenant_id from forge.group_poll_options gpo join forge.group_polls gp on gp.id = gpo.poll_id join forge.groups g on g.id = gp.group_id where gpo.id = group_poll_votes.option_id),
      'metadata'
    )
  );

create policy group_poll_votes_write on forge.group_poll_votes
  for all to authenticated
  using (
    user_id = (select auth.uid() as uid)
  )
  with check (
    user_id = (select auth.uid() as uid)
    and exists (
      select 1
      from forge.group_poll_options gpo
      join forge.group_polls gp on gp.id = gpo.poll_id
      join forge.groups g on g.id = gp.group_id
      where gpo.id = group_poll_votes.option_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (g.visibility in ('public','tenant') or forge._is_group_member(g.id))
    )
  );


-- group_post_reactions
create policy group_post_reactions_select on forge.group_post_reactions
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(
      (select g.tenant_id from forge.group_posts gp join forge.groups g on g.id = gp.group_id where gp.id = group_post_reactions.post_id),
      'tenant.members.manage'
    )
    or forge.fc_has_active_support_access(
      (select g.tenant_id from forge.group_posts gp join forge.groups g on g.id = gp.group_id where gp.id = group_post_reactions.post_id),
      'metadata'
    )
  );

create policy group_post_reactions_write on forge.group_post_reactions
  for all to authenticated
  using (
    user_id = (select auth.uid() as uid)
  )
  with check (
    user_id = (select auth.uid() as uid)
    and exists (
      select 1
      from forge.group_posts gp
      join forge.groups g on g.id = gp.group_id
      where gp.id = group_post_reactions.post_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (g.visibility in ('public','tenant') or forge._is_group_member(g.id))
    )
  );


-- group_resources
create policy group_resources_select on forge.group_resources
  for select to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_resources.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or forge._is_group_member(g.id)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
        )
    )
  );

create policy group_resources_write on forge.group_resources
  for all to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_resources.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          created_by = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_resources.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          created_by = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );


-- group_documents
create policy group_documents_select on forge.group_documents
  for select to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_documents.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or forge._is_group_member(g.id)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
        )
    )
  );

create policy group_documents_write on forge.group_documents
  for all to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_documents.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          created_by = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_documents.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          created_by = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );


-- group_invitations
create policy group_invitations_select on forge.group_invitations
  for select to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_invitations.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          invited_by = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'metadata')
        )
    )
  );

create policy group_invitations_write on forge.group_invitations
  for all to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_invitations.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          invited_by = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_invitations.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          invited_by = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );


-- group_memberships
create policy group_memberships_select on forge.group_memberships
  for select to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_memberships.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'metadata')
        )
    )
  );

create policy group_memberships_insert on forge.group_memberships
  for insert to authenticated
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_memberships.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );

create policy group_memberships_update on forge.group_memberships
  for update to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_memberships.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.groups g
      where g.id = group_memberships.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  );

create policy group_memberships_delete on forge.group_memberships
  for delete to authenticated
  using (
    exists (
      select 1
      from forge.groups g
      where g.id = group_memberships.group_id
        and forge.fc_tenant_visible(g.tenant_id)
        and (
          forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  );


-- networking_group_members
drop policy if exists networking_group_members_select on forge.networking_group_members;
drop policy if exists networking_group_members_write on forge.networking_group_members;

create policy networking_group_members_select on forge.networking_group_members
  for select to authenticated
  using (
    exists (
      select 1
      from forge.networking_groups ng
      where ng.id = networking_group_members.networking_group_id
        and forge.fc_tenant_visible(ng.tenant_id)
        and (
          forge._is_networking_group_member(ng.id)
          or forge.has_tenant_permission(ng.tenant_id, 'tenant.members.manage')
        )
    )
  );

create policy networking_group_members_write on forge.networking_group_members
  for all to authenticated
  using (
    exists (
      select 1
      from forge.networking_groups ng
      where ng.id = networking_group_members.networking_group_id
        and forge.fc_tenant_visible(ng.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or forge.has_tenant_permission(ng.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(ng.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from forge.networking_groups ng
      where ng.id = networking_group_members.networking_group_id
        and forge.fc_tenant_visible(ng.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or forge.has_tenant_permission(ng.tenant_id, 'tenant.members.manage')
          or forge.fc_has_active_support_access(ng.tenant_id, 'sensitive')
        )
    )
  );


-- =============================================================================
-- End of forge Module 003: Groups & Community
-- =============================================================================
