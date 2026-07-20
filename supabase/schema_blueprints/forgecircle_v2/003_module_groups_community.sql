-- =============================================================================
-- ForgeCircle V2 Module 003: Groups & Community
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
-- Depends: 000_bootstrap_core.sql, 001_module_identity_admin.sql
--
-- Purpose:
--   Extends the core `groups` / `group_members` tables with posts, comments,
--   polls, resources, invitations, and networking groups. Tier 1 roots own a
--   tenant_id; Tier 2 children inherit the tenant through their parent.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Ensure core child tables are mutable where needed
-- -----------------------------------------------------------------------------

alter table public.group_members add column if not exists updated_at timestamptz not null default now();


-- -----------------------------------------------------------------------------
-- 2. Group content and networking tables
-- -----------------------------------------------------------------------------

create table if not exists public.group_posts (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  parent_post_id uuid references public.group_posts(id) on delete cascade,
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

create index if not exists idx_group_posts_group_id on public.group_posts(group_id);
create index if not exists idx_group_posts_author_id on public.group_posts(author_id);
create index if not exists idx_group_posts_parent_id on public.group_posts(parent_post_id);
create index if not exists idx_group_posts_group_created on public.group_posts(group_id, created_at desc);


create table if not exists public.group_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.group_posts(id) on delete cascade,
  parent_comment_id uuid references public.group_comments(id),
  author_id uuid not null references public.profiles(id) on delete cascade,
  content text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_group_comments_post_id on public.group_comments(post_id);
create index if not exists idx_group_comments_parent on public.group_comments(parent_comment_id);
create index if not exists idx_group_comments_author_id on public.group_comments(author_id);


create table if not exists public.group_polls (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  question text not null,
  description text,
  ends_at timestamptz,
  status text not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint group_polls_status_check check (status in ('active','closed','archived'))
);

create index if not exists idx_group_polls_group_id on public.group_polls(group_id);
create index if not exists idx_group_polls_author_id on public.group_polls(author_id);


create table if not exists public.group_poll_options (
  id uuid primary key default gen_random_uuid(),
  poll_id uuid not null references public.group_polls(id) on delete cascade,
  option_text text not null,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_group_poll_options_poll_id on public.group_poll_options(poll_id);


create table if not exists public.group_poll_votes (
  id uuid primary key default gen_random_uuid(),
  option_id uuid not null references public.group_poll_options(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (option_id, user_id)
);

create index if not exists idx_group_poll_votes_option_id on public.group_poll_votes(option_id);
create index if not exists idx_group_poll_votes_user_id on public.group_poll_votes(user_id);


create table if not exists public.group_post_reactions (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.group_posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  reaction_type text not null default 'like',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (post_id, user_id)
);

create index if not exists idx_group_post_reactions_post_id on public.group_post_reactions(post_id);
create index if not exists idx_group_post_reactions_user_id on public.group_post_reactions(user_id);


create table if not exists public.group_resources (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  title text not null,
  description text,
  resource_url text,
  file_url text,
  created_by uuid references public.profiles(id),
  visibility text not null default 'tenant',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint group_resources_visibility_check check (visibility in ('public','tenant','private'))
);

create index if not exists idx_group_resources_group_id on public.group_resources(group_id);
create index if not exists idx_group_resources_created_by on public.group_resources(created_by);


create table if not exists public.group_documents (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  file_name text not null,
  file_url text not null,
  file_type text,
  file_size bigint,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_group_documents_group_id on public.group_documents(group_id);
create index if not exists idx_group_documents_created_by on public.group_documents(created_by);


create table if not exists public.group_invitations (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  email text not null,
  invited_by uuid not null references public.profiles(id),
  role text not null default 'member',
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (group_id, email),
  constraint group_invitations_status_check check (status in ('pending','accepted','rejected','revoked'))
);

create index if not exists idx_group_invitations_group_id on public.group_invitations(group_id);
create index if not exists idx_group_invitations_invited_by on public.group_invitations(invited_by);


-- Richer group membership lifecycle (pending/approved/rejected). This is a
-- separate table from the core group_members snapshot and is intended for
-- membership-request workflows.
create table if not exists public.group_memberships (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member',
  status text not null default 'pending',
  requested_at timestamptz not null default now(),
  approved_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (group_id, user_id),
  constraint group_memberships_status_check check (status in ('pending','approved','rejected','removed'))
);

create index if not exists idx_group_memberships_group_id on public.group_memberships(group_id);
create index if not exists idx_group_memberships_user_id on public.group_memberships(user_id);
create index if not exists idx_group_memberships_approved_by on public.group_memberships(approved_by);


create table if not exists public.networking_groups (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  name text not null,
  description text,
  visibility text not null default 'tenant',
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint networking_groups_visibility_check check (visibility in ('public','tenant','private'))
);

create index if not exists idx_networking_groups_tenant_id on public.networking_groups(tenant_id);
create index if not exists idx_networking_groups_created_by on public.networking_groups(created_by);


create table if not exists public.networking_group_members (
  id uuid primary key default gen_random_uuid(),
  networking_group_id uuid not null references public.networking_groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member',
  status text not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (networking_group_id, user_id),
  constraint networking_group_members_status_check check (status in ('active','inactive','removed'))
);

create index if not exists idx_networking_group_members_group_id on public.networking_group_members(networking_group_id);
create index if not exists idx_networking_group_members_user_id on public.networking_group_members(user_id);


-- -----------------------------------------------------------------------------
-- 3. Enable RLS
-- -----------------------------------------------------------------------------

alter table public.group_posts enable row level security;
alter table public.group_comments enable row level security;
alter table public.group_polls enable row level security;
alter table public.group_poll_options enable row level security;
alter table public.group_poll_votes enable row level security;
alter table public.group_post_reactions enable row level security;
alter table public.group_resources enable row level security;
alter table public.group_documents enable row level security;
alter table public.group_invitations enable row level security;
alter table public.group_memberships enable row level security;
alter table public.networking_groups enable row level security;
alter table public.networking_group_members enable row level security;


-- -----------------------------------------------------------------------------
-- 4. Helper functions
-- -----------------------------------------------------------------------------
-- Return true if the caller is an explicit member of a given group.
create or replace function public._is_group_member(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.group_members gm
    where gm.group_id = p_group_id
      and gm.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function public._is_group_member(uuid) from public, anon;
grant execute on function public._is_group_member(uuid) to authenticated, service_role;

-- Return true if the caller is an explicit member of a networking group.
create or replace function public._is_networking_group_member(p_networking_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.networking_group_members ngm
    where ngm.networking_group_id = p_networking_group_id
      and ngm.user_id = (select auth.uid() as uid)
      and ngm.status = 'active'
  )
$$;

revoke all on function public._is_networking_group_member(uuid) from public, anon;
grant execute on function public._is_networking_group_member(uuid) to authenticated, service_role;


-- -----------------------------------------------------------------------------
-- 5. Tier 1 root policies: groups and networking_groups
-- -----------------------------------------------------------------------------

-- Core groups: replace the core sample policies with visibility-aware versions.
drop policy if exists groups_tenant_select on public.groups;
drop policy if exists groups_tenant_insert on public.groups;
drop policy if exists groups_tenant_update on public.groups;

drop policy if exists groups_select_public_tenant on public.groups;
create policy groups_select_public_tenant on public.groups
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      public.fc_has_active_support_access(tenant_id, 'metadata')
      or public.is_tenant_admin(tenant_id)
      or (
        visibility in ('public','tenant')
        and public.fc_tenant_visible(tenant_id)
      )
      or (
        visibility = 'private'
        and public.fc_tenant_visible(tenant_id)
        and public._is_group_member(id)
      )
    )
  );

drop policy if exists groups_insert_tenant_admin on public.groups;
create policy groups_insert_tenant_admin on public.groups
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and public.is_tenant_admin(tenant_id)
  );

drop policy if exists groups_update_tenant_admin_or_creator on public.groups;
create policy groups_update_tenant_admin_or_creator on public.groups
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      public.is_tenant_admin(tenant_id)
      or created_by = (select auth.uid() as uid)
    )
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      public.is_tenant_admin(tenant_id)
      or created_by = (select auth.uid() as uid)
    )
  );

drop policy if exists groups_delete_tenant_admin on public.groups;
create policy groups_delete_tenant_admin on public.groups
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and public.is_tenant_admin(tenant_id)
  );


-- Networking groups
drop policy if exists networking_groups_select on public.networking_groups;
create policy networking_groups_select on public.networking_groups
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      public.fc_has_active_support_access(tenant_id, 'metadata')
      or public.is_tenant_admin(tenant_id)
      or (
        visibility in ('public','tenant')
        and public.fc_tenant_visible(tenant_id)
      )
      or (
        visibility = 'private'
        and public.fc_tenant_visible(tenant_id)
        and public._is_networking_group_member(id)
      )
    )
  );

drop policy if exists networking_groups_insert on public.networking_groups;
create policy networking_groups_insert on public.networking_groups
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      public.is_tenant_admin(tenant_id)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );

drop policy if exists networking_groups_update on public.networking_groups;
create policy networking_groups_update on public.networking_groups
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      public.is_tenant_admin(tenant_id)
      or created_by = (select auth.uid() as uid)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      public.is_tenant_admin(tenant_id)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
      or created_by = (select auth.uid() as uid)
    )
  );

drop policy if exists networking_groups_delete on public.networking_groups;
create policy networking_groups_delete on public.networking_groups
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'groups')
    and (
      public.is_tenant_admin(tenant_id)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );


-- -----------------------------------------------------------------------------
-- 6. Tier 2 child policies: group membership and content
-- -----------------------------------------------------------------------------

-- Core group_members (child of groups)
drop policy if exists group_members_tenant_select on public.group_members;
drop policy if exists group_members_tenant_insert on public.group_members;

drop policy if exists group_members_select on public.group_members;
create policy group_members_select on public.group_members
  for select to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_members.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or public._is_group_member(g.id)
          or public.is_tenant_admin(g.tenant_id)
        )
    )
  );

drop policy if exists group_members_insert on public.group_members;
create policy group_members_insert on public.group_members
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_members.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            user_id = (select auth.uid() as uid)
            and g.visibility in ('public','tenant')
          )
        )
    )
  );

drop policy if exists group_members_update on public.group_members;
create policy group_members_update on public.group_members
  for update to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_members.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  )
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_members.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  );

drop policy if exists group_members_delete on public.group_members;
create policy group_members_delete on public.group_members
  for delete to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_members.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or user_id = (select auth.uid() as uid)
        )
    )
  );


-- group_posts
drop policy if exists group_posts_select on public.group_posts;
create policy group_posts_select on public.group_posts
  for select to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_posts.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or public._is_group_member(g.id)
          or public.is_tenant_admin(g.tenant_id)
        )
    )
  );

drop policy if exists group_posts_insert on public.group_posts;
create policy group_posts_insert on public.group_posts
  for insert to authenticated
  with check (
    author_id = (select auth.uid() as uid)
    and exists (
      select 1
      from public.groups g
      where g.id = group_posts.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (public._is_group_member(g.id) or public.is_tenant_admin(g.tenant_id) or g.visibility in ('public','tenant'))
    )
  );

drop policy if exists group_posts_update on public.group_posts;
create policy group_posts_update on public.group_posts
  for update to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_posts.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          author_id = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_posts.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          author_id = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );

drop policy if exists group_posts_delete on public.group_posts;
create policy group_posts_delete on public.group_posts
  for delete to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_posts.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          author_id = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );


-- group_comments
drop policy if exists group_comments_select on public.group_comments;
create policy group_comments_select on public.group_comments
  for select to authenticated
  using (
    exists (
      select 1
      from public.group_posts gp
      join public.groups g on g.id = gp.group_id
      where gp.id = group_comments.post_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or public._is_group_member(g.id)
          or public.is_tenant_admin(g.tenant_id)
        )
    )
  );

drop policy if exists group_comments_write on public.group_comments;
create policy group_comments_write on public.group_comments
  for all to authenticated
  using (
    exists (
      select 1
      from public.group_posts gp
      join public.groups g on g.id = gp.group_id
      where gp.id = group_comments.post_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            author_id = (select auth.uid() as uid)
            and (g.visibility in ('public','tenant') or public._is_group_member(g.id))
          )
        )
    )
  )
  with check (
    exists (
      select 1
      from public.group_posts gp
      join public.groups g on g.id = gp.group_id
      where gp.id = group_comments.post_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            author_id = (select auth.uid() as uid)
            and (g.visibility in ('public','tenant') or public._is_group_member(g.id))
          )
        )
    )
  );


-- group_polls
drop policy if exists group_polls_select on public.group_polls;
create policy group_polls_select on public.group_polls
  for select to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_polls.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or public._is_group_member(g.id)
          or public.is_tenant_admin(g.tenant_id)
        )
    )
  );

drop policy if exists group_polls_write on public.group_polls;
create policy group_polls_write on public.group_polls
  for all to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_polls.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            author_id = (select auth.uid() as uid)
            and (g.visibility in ('public','tenant') or public._is_group_member(g.id))
          )
        )
    )
  )
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_polls.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or (
            author_id = (select auth.uid() as uid)
            and (g.visibility in ('public','tenant') or public._is_group_member(g.id))
          )
        )
    )
  );


-- group_poll_options
drop policy if exists group_poll_options_select on public.group_poll_options;
create policy group_poll_options_select on public.group_poll_options
  for select to authenticated
  using (
    exists (
      select 1
      from public.group_polls gp
      join public.groups g on g.id = gp.group_id
      where gp.id = group_poll_options.poll_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or public._is_group_member(g.id)
          or public.is_tenant_admin(g.tenant_id)
        )
    )
  );

drop policy if exists group_poll_options_write on public.group_poll_options;
create policy group_poll_options_write on public.group_poll_options
  for all to authenticated
  using (
    exists (
      select 1
      from public.group_polls gp
      join public.groups g on g.id = gp.group_id
      where gp.id = group_poll_options.poll_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or gp.author_id = (select auth.uid() as uid)
        )
    )
  )
  with check (
    exists (
      select 1
      from public.group_polls gp
      join public.groups g on g.id = gp.group_id
      where gp.id = group_poll_options.poll_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
          or gp.author_id = (select auth.uid() as uid)
        )
    )
  );


-- group_poll_votes
drop policy if exists group_poll_votes_select on public.group_poll_votes;
create policy group_poll_votes_select on public.group_poll_votes
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin((select g.tenant_id from public.group_poll_options gpo join public.group_polls gp on gp.id = gpo.poll_id join public.groups g on g.id = gp.group_id where gpo.id = group_poll_votes.option_id))
    or public.fc_has_active_support_access((select g.tenant_id from public.group_poll_options gpo join public.group_polls gp on gp.id = gpo.poll_id join public.groups g on g.id = gp.group_id where gpo.id = group_poll_votes.option_id), 'metadata')
  );

drop policy if exists group_poll_votes_write on public.group_poll_votes;
create policy group_poll_votes_write on public.group_poll_votes
  for all to authenticated
  using (
    user_id = (select auth.uid() as uid)
  )
  with check (
    user_id = (select auth.uid() as uid)
    and exists (
      select 1
      from public.group_poll_options gpo
      join public.group_polls gp on gp.id = gpo.poll_id
      join public.groups g on g.id = gp.group_id
      where gpo.id = group_poll_votes.option_id
        and public.fc_tenant_visible(g.tenant_id)
        and (g.visibility in ('public','tenant') or public._is_group_member(g.id))
    )
  );


-- group_post_reactions
drop policy if exists group_post_reactions_select on public.group_post_reactions;
create policy group_post_reactions_select on public.group_post_reactions
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin((select g.tenant_id from public.group_posts gp join public.groups g on g.id = gp.group_id where gp.id = group_post_reactions.post_id))
    or public.fc_has_active_support_access((select g.tenant_id from public.group_posts gp join public.groups g on g.id = gp.group_id where gp.id = group_post_reactions.post_id), 'metadata')
  );

drop policy if exists group_post_reactions_write on public.group_post_reactions;
create policy group_post_reactions_write on public.group_post_reactions
  for all to authenticated
  using (
    user_id = (select auth.uid() as uid)
  )
  with check (
    user_id = (select auth.uid() as uid)
    and exists (
      select 1
      from public.group_posts gp
      join public.groups g on g.id = gp.group_id
      where gp.id = group_post_reactions.post_id
        and public.fc_tenant_visible(g.tenant_id)
        and (g.visibility in ('public','tenant') or public._is_group_member(g.id))
    )
  );


-- group_resources
drop policy if exists group_resources_select on public.group_resources;
create policy group_resources_select on public.group_resources
  for select to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_resources.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or public._is_group_member(g.id)
          or public.is_tenant_admin(g.tenant_id)
        )
    )
  );

drop policy if exists group_resources_write on public.group_resources;
create policy group_resources_write on public.group_resources
  for all to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_resources.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          created_by = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_resources.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          created_by = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );


-- group_documents
drop policy if exists group_documents_select on public.group_documents;
create policy group_documents_select on public.group_documents
  for select to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_documents.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          g.visibility in ('public','tenant')
          or public._is_group_member(g.id)
          or public.is_tenant_admin(g.tenant_id)
        )
    )
  );

drop policy if exists group_documents_write on public.group_documents;
create policy group_documents_write on public.group_documents
  for all to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_documents.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          created_by = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_documents.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          created_by = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );


-- group_invitations
drop policy if exists group_invitations_select on public.group_invitations;
create policy group_invitations_select on public.group_invitations
  for select to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_invitations.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          invited_by = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists group_invitations_write on public.group_invitations;
create policy group_invitations_write on public.group_invitations
  for all to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_invitations.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (public.is_tenant_admin(g.tenant_id) or public.fc_has_active_support_access(g.tenant_id, 'sensitive'))
    )
  )
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_invitations.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (public.is_tenant_admin(g.tenant_id) or public.fc_has_active_support_access(g.tenant_id, 'sensitive'))
    )
  );


-- group_memberships (richer membership lifecycle)
drop policy if exists group_memberships_select on public.group_memberships;
create policy group_memberships_select on public.group_memberships
  for select to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_memberships.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists group_memberships_insert on public.group_memberships;
create policy group_memberships_insert on public.group_memberships
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_memberships.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );

drop policy if exists group_memberships_update on public.group_memberships;
create policy group_memberships_update on public.group_memberships
  for update to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_memberships.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from public.groups g
      where g.id = group_memberships.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );

drop policy if exists group_memberships_delete on public.group_memberships;
create policy group_memberships_delete on public.group_memberships
  for delete to authenticated
  using (
    exists (
      select 1
      from public.groups g
      where g.id = group_memberships.group_id
        and public.fc_tenant_visible(g.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or public.is_tenant_admin(g.tenant_id)
          or public.fc_has_active_support_access(g.tenant_id, 'sensitive')
        )
    )
  );


-- networking_group_members
drop policy if exists networking_group_members_select on public.networking_group_members;
create policy networking_group_members_select on public.networking_group_members
  for select to authenticated
  using (
    exists (
      select 1
      from public.networking_groups ng
      where ng.id = networking_group_members.networking_group_id
        and public.fc_tenant_visible(ng.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or public._is_networking_group_member(ng.id)
          or public.is_tenant_admin(ng.tenant_id)
          or public.fc_has_active_support_access(ng.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists networking_group_members_write on public.networking_group_members;
create policy networking_group_members_write on public.networking_group_members
  for all to authenticated
  using (
    exists (
      select 1
      from public.networking_groups ng
      where ng.id = networking_group_members.networking_group_id
        and public.fc_tenant_visible(ng.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or public.is_tenant_admin(ng.tenant_id)
          or public.fc_has_active_support_access(ng.tenant_id, 'sensitive')
        )
    )
  )
  with check (
    exists (
      select 1
      from public.networking_groups ng
      where ng.id = networking_group_members.networking_group_id
        and public.fc_tenant_visible(ng.tenant_id)
        and (
          user_id = (select auth.uid() as uid)
          or public.is_tenant_admin(ng.tenant_id)
          or public.fc_has_active_support_access(ng.tenant_id, 'sensitive')
        )
    )
  );


-- =============================================================================
-- End of V2 Module 003: Groups & Community
-- =============================================================================
