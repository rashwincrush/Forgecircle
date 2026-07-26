-- =============================================================================
-- ForgeCircle forge Schema — Module 007: Messaging
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
-- Depends: 000_bootstrap_core.sql,
--          000_rls_baseline.sql,
--          000_catalog_seed.sql,
--          001_module_identity_admin.sql,
--          002_module_alumni_directory.sql,
--          003_module_groups_community.sql,
--          006_module_mentorship.sql
--
-- Corrections from V2:
--   1. All forge. -> forge.
--   2. is_tenant_admin() -> has_tenant_permission(..., 'tenant.content.moderate')
--   3. is_platform_admin() -> has_platform_permission('platform.tenants.manage')
--   4. search_path = forge, pg_temp on all SECURITY DEFINER functions
--   5. Every FOR ALL policy has BOTH USING and WITH CHECK
-- =============================================================================

-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
-- Depends on: 000_bootstrap_core.sql
--
-- Domain rules:
--   * Tier 1 roots: conversations (group/tenant-scoped), dm_threads.
--   * Tier 2 children: messages, conversation_members, conversation_participants,
--     dm_messages, dm_participants.
--   * Read is participant-based.
--   * Group conversations are scoped to the tenant; tenant admin can read groups.
--   * DMs cannot be read by tenant admins unless an approved break-glass support
--     session is active.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Helper: approved break-glass support session for message content access.
-- -----------------------------------------------------------------------------

create or replace function forge.fc_support_can_read_messages(p_tenant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.support_access_sessions s
    where s.tenant_id = p_tenant_id
      and s.requested_by = (select auth.uid() as uid)
      and s.approved_by is not null
      and s.status = 'active'
      and (s.expires_at is null or s.expires_at > now())
      and (s.starts_at is null or s.starts_at <= now())
      and s.sensitivity_level in ('content', 'messages', 'full', 'break_glass')
  )
$$;

revoke all on function forge.fc_support_can_read_messages(uuid) from public, anon;
grant execute on function forge.fc_support_can_read_messages(uuid) to authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Tier 1 roots
-- -----------------------------------------------------------------------------

create table if not exists forge.conversations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  type text not null default 'group',
  title text not null,
  description text,
  is_public boolean not null default false,
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_conversations_tenant_id on forge.conversations(tenant_id);
create index if not exists idx_conversations_created_by on forge.conversations(created_by);

comment on table forge.conversations is
'Tenant-scoped group or channel conversation. Read is participant-based.';


create table if not exists forge.dm_threads (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  created_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_dm_threads_tenant_id on forge.dm_threads(tenant_id);
create index if not exists idx_dm_threads_created_by on forge.dm_threads(created_by);

comment on table forge.dm_threads is
'One-to-one or small direct-message thread. Tenant admin read requires break-glass support session.';

-- -----------------------------------------------------------------------------
-- Tier 2 children
-- -----------------------------------------------------------------------------

create table if not exists forge.conversation_members (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references forge.conversations(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  role text not null default 'member',
  joined_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (conversation_id, user_id)
);

create index if not exists idx_conversation_members_conversation_id on forge.conversation_members(conversation_id);
create index if not exists idx_conversation_members_user_id on forge.conversation_members(user_id);

comment on table forge.conversation_members is
'Role-based membership for group conversations.';


create table if not exists forge.conversation_participants (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references forge.conversations(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  last_read_at timestamptz,
  is_muted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (conversation_id, user_id)
);

create index if not exists idx_conversation_participants_conversation_id on forge.conversation_participants(conversation_id);
create index if not exists idx_conversation_participants_user_id on forge.conversation_participants(user_id);

comment on table forge.conversation_participants is
'Participation/read-state for group conversations.';


create table if not exists forge.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references forge.conversations(id) on delete cascade,
  sender_id uuid not null references forge.profiles(id) on delete cascade,
  content text not null,
  sent_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists idx_messages_conversation_id on forge.messages(conversation_id);
create index if not exists idx_messages_sender_id on forge.messages(sender_id);
create index if not exists idx_messages_sent_at on forge.messages(sent_at desc);

comment on table forge.messages is
'Group conversation messages.';


create table if not exists forge.dm_participants (
  id uuid primary key default gen_random_uuid(),
  dm_thread_id uuid not null references forge.dm_threads(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (dm_thread_id, user_id)
);

create index if not exists idx_dm_participants_thread_id on forge.dm_participants(dm_thread_id);
create index if not exists idx_dm_participants_user_id on forge.dm_participants(user_id);

comment on table forge.dm_participants is
'Participants of a DM thread.';


create table if not exists forge.dm_messages (
  id uuid primary key default gen_random_uuid(),
  dm_thread_id uuid not null references forge.dm_threads(id) on delete cascade,
  sender_id uuid not null references forge.profiles(id) on delete cascade,
  content text not null,
  sent_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists idx_dm_messages_thread_id on forge.dm_messages(dm_thread_id);
create index if not exists idx_dm_messages_sender_id on forge.dm_messages(sender_id);
create index if not exists idx_dm_messages_sent_at on forge.dm_messages(sent_at desc);

comment on table forge.dm_messages is
'DM thread messages.';

-- -----------------------------------------------------------------------------
-- Participant / admin helper functions
-- -----------------------------------------------------------------------------

create or replace function forge.fc_is_conversation_participant(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.conversation_participants cp
    where cp.conversation_id = p_conversation_id
      and cp.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function forge.fc_is_conversation_participant(uuid) from public, anon;
grant execute on function forge.fc_is_conversation_participant(uuid) to authenticated, service_role;


create or replace function forge.fc_is_conversation_admin(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.conversation_members cm
    where cm.conversation_id = p_conversation_id
      and cm.user_id = (select auth.uid() as uid)
      and cm.role in ('owner', 'admin')
  )
$$;

revoke all on function forge.fc_is_conversation_admin(uuid) from public, anon;
grant execute on function forge.fc_is_conversation_admin(uuid) to authenticated, service_role;


create or replace function forge.fc_is_dm_participant(p_dm_thread_id uuid)
returns boolean
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select exists (
    select 1
    from forge.dm_participants dp
    where dp.dm_thread_id = p_dm_thread_id
      and dp.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function forge.fc_is_dm_participant(uuid) from public, anon;
grant execute on function forge.fc_is_dm_participant(uuid) to authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Enable RLS
-- -----------------------------------------------------------------------------

alter table forge.conversations enable row level security;
alter table forge.dm_threads enable row level security;
alter table forge.conversation_members enable row level security;
alter table forge.conversation_participants enable row level security;
alter table forge.messages enable row level security;
alter table forge.dm_participants enable row level security;
alter table forge.dm_messages enable row level security;

-- -----------------------------------------------------------------------------
-- RLS policies
-- -----------------------------------------------------------------------------

-- conversations

drop policy if exists conversations_select on forge.conversations;
create policy conversations_select on forge.conversations
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and forge.fc_tenant_visible(tenant_id)
    and (
      is_public = true
      or forge.fc_is_conversation_participant(id)
      or forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
      or forge.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

drop policy if exists conversations_insert on forge.conversations;
create policy conversations_insert on forge.conversations
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = forge.current_tenant_id()
    and created_by = (select auth.uid() as uid)
  );

drop policy if exists conversations_update on forge.conversations;
create policy conversations_update on forge.conversations
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = forge.current_tenant_id()
    and (
      created_by = (select auth.uid() as uid)
      or forge.fc_is_conversation_admin(id)
      or forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    )
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = forge.current_tenant_id()
    and (
      created_by = (select auth.uid() as uid)
      or forge.fc_is_conversation_admin(id)
      or forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    )
  );

drop policy if exists conversations_delete on forge.conversations;
create policy conversations_delete on forge.conversations
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = forge.current_tenant_id()
    and (
      created_by = (select auth.uid() as uid)
      or forge.fc_is_conversation_admin(id)
      or forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    )
  );

-- conversation_members

drop policy if exists conversation_members_select on forge.conversation_members;
create policy conversation_members_select on forge.conversation_members
  for select to authenticated
  using (
    exists (
      select 1 from forge.conversations c
      where c.id = conversation_members.conversation_id
        and forge.fc_tenant_visible(c.tenant_id)
        and (
          c.is_public = true
          or forge.fc_is_conversation_participant(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
          or forge.fc_has_active_support_access(c.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists conversation_members_insert on forge.conversation_members;
create policy conversation_members_insert on forge.conversation_members
  for insert to authenticated
  with check (
    exists (
      select 1 from forge.conversations c
      where c.id = conversation_members.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          c.created_by = (select auth.uid() as uid)
          or forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
        )
    )
  );

drop policy if exists conversation_members_update on forge.conversation_members;
create policy conversation_members_update on forge.conversation_members
  for update to authenticated
  using (
    exists (
      select 1 from forge.conversations c
      where c.id = conversation_members.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
        )
    )
  )
  with check (
    exists (
      select 1 from forge.conversations c
      where c.id = conversation_members.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
        )
    )
  );

drop policy if exists conversation_members_delete on forge.conversation_members;
create policy conversation_members_delete on forge.conversation_members
  for delete to authenticated
  using (
    exists (
      select 1 from forge.conversations c
      where c.id = conversation_members.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          c.created_by = (select auth.uid() as uid)
          or forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
        )
    )
  );

-- conversation_participants

drop policy if exists conversation_participants_select on forge.conversation_participants;
create policy conversation_participants_select on forge.conversation_participants
  for select to authenticated
  using (
    exists (
      select 1 from forge.conversations c
      where c.id = conversation_participants.conversation_id
        and forge.fc_tenant_visible(c.tenant_id)
        and (
          c.is_public = true
          or forge.fc_is_conversation_participant(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
          or forge.fc_has_active_support_access(c.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists conversation_participants_insert on forge.conversation_participants;
create policy conversation_participants_insert on forge.conversation_participants
  for insert to authenticated
  with check (
    exists (
      select 1 from forge.conversations c
      where c.id = conversation_participants.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          c.created_by = (select auth.uid() as uid)
          or forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
        )
    )
  );

drop policy if exists conversation_participants_update on forge.conversation_participants;
create policy conversation_participants_update on forge.conversation_participants
  for update to authenticated
  using (
    (
      user_id = (select auth.uid() as uid)
      and exists (
        select 1 from forge.conversations c
        where c.id = conversation_participants.conversation_id
          and forge.fc_tenant_visible(c.tenant_id)
      )
    )
    or exists (
      select 1 from forge.conversations c
      where c.id = conversation_participants.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
        )
    )
  )
  with check (
    exists (
      select 1 from forge.conversations c
      where c.id = conversation_participants.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
          or (conversation_participants.user_id = (select auth.uid() as uid))
        )
    )
  );

drop policy if exists conversation_participants_delete on forge.conversation_participants;
create policy conversation_participants_delete on forge.conversation_participants
  for delete to authenticated
  using (
    (
      user_id = (select auth.uid() as uid)
      and exists (
        select 1 from forge.conversations c
        where c.id = conversation_participants.conversation_id
          and forge.fc_tenant_visible(c.tenant_id)
      )
    )
    or exists (
      select 1 from forge.conversations c
      where c.id = conversation_participants.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
        )
    )
  );

-- messages

drop policy if exists messages_select on forge.messages;
create policy messages_select on forge.messages
  for select to authenticated
  using (
    exists (
      select 1 from forge.conversations c
      where c.id = messages.conversation_id
        and forge.fc_tenant_visible(c.tenant_id)
        and (
          forge.fc_is_conversation_participant(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
          or forge.fc_has_active_support_access(c.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists messages_insert on forge.messages;
create policy messages_insert on forge.messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid() as uid)
    and forge.fc_is_conversation_participant(conversation_id)
  );

drop policy if exists messages_update on forge.messages;
create policy messages_update on forge.messages
  for update to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    and forge.fc_is_conversation_participant(conversation_id)
  )
  with check (
    sender_id = (select auth.uid() as uid)
    and forge.fc_is_conversation_participant(conversation_id)
  );

drop policy if exists messages_delete on forge.messages;
create policy messages_delete on forge.messages
  for delete to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    or exists (
      select 1 from forge.conversations c
      where c.id = messages.conversation_id
        and c.tenant_id = forge.current_tenant_id()
        and (
          forge.fc_is_conversation_admin(c.id)
          or forge.has_tenant_permission(c.tenant_id, 'tenant.content.moderate')
        )
    )
  );

-- dm_threads

drop policy if exists dm_threads_select on forge.dm_threads;
create policy dm_threads_select on forge.dm_threads
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and (
      forge.fc_is_dm_participant(id)
      or (
        forge.fc_support_can_read_messages(tenant_id)
        and (forge.has_tenant_permission(tenant_id, 'tenant.content.moderate') or forge.fc_has_active_support_access(tenant_id, 'metadata'))
      )
    )
  );

drop policy if exists dm_threads_insert on forge.dm_threads;
create policy dm_threads_insert on forge.dm_threads
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = forge.current_tenant_id()
    and created_by = (select auth.uid() as uid)
  );

drop policy if exists dm_threads_update on forge.dm_threads;
create policy dm_threads_update on forge.dm_threads
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and (
      forge.fc_is_dm_participant(id)
      or (
        forge.fc_support_can_read_messages(tenant_id)
        and (forge.has_tenant_permission(tenant_id, 'tenant.content.moderate') or forge.fc_has_active_support_access(tenant_id, 'sensitive'))
      )
    )
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and (
      forge.fc_is_dm_participant(id)
      or (
        forge.fc_support_can_read_messages(tenant_id)
        and (forge.has_tenant_permission(tenant_id, 'tenant.content.moderate') or forge.fc_has_active_support_access(tenant_id, 'sensitive'))
      )
    )
  );

drop policy if exists dm_threads_delete on forge.dm_threads;
create policy dm_threads_delete on forge.dm_threads
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'messaging')
    and (
      forge.fc_is_dm_participant(id)
      or (
        forge.fc_support_can_read_messages(tenant_id)
        and (forge.has_tenant_permission(tenant_id, 'tenant.content.moderate') or forge.fc_has_active_support_access(tenant_id, 'sensitive'))
      )
    )
  );

-- dm_participants

drop policy if exists dm_participants_select on forge.dm_participants;
create policy dm_participants_select on forge.dm_participants
  for select to authenticated
  using (
    exists (
      select 1 from forge.dm_threads dt
      where dt.id = dm_participants.dm_thread_id
        and (
          forge.fc_is_dm_participant(dt.id)
          or (
            forge.fc_support_can_read_messages(dt.tenant_id)
            and (forge.has_tenant_permission(dt.tenant_id, 'tenant.content.moderate') or forge.fc_has_active_support_access(dt.tenant_id, 'metadata'))
          )
        )
    )
  );

drop policy if exists dm_participants_insert on forge.dm_participants;
create policy dm_participants_insert on forge.dm_participants
  for insert to authenticated
  with check (
    exists (
      select 1 from forge.dm_threads dt
      where dt.id = dm_participants.dm_thread_id
        and dt.tenant_id = forge.current_tenant_id()
        and dt.created_by = (select auth.uid() as uid)
    )
  );

drop policy if exists dm_participants_delete on forge.dm_participants;
create policy dm_participants_delete on forge.dm_participants
  for delete to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or exists (
      select 1 from forge.dm_threads dt
      where dt.id = dm_participants.dm_thread_id
        and dt.created_by = (select auth.uid() as uid)
    )
  );

-- dm_messages

drop policy if exists dm_messages_select on forge.dm_messages;
create policy dm_messages_select on forge.dm_messages
  for select to authenticated
  using (
    exists (
      select 1 from forge.dm_threads dt
      where dt.id = dm_messages.dm_thread_id
        and (
          forge.fc_is_dm_participant(dt.id)
          or (
            forge.fc_support_can_read_messages(dt.tenant_id)
            and (forge.has_tenant_permission(dt.tenant_id, 'tenant.content.moderate') or forge.fc_has_active_support_access(dt.tenant_id, 'metadata'))
          )
        )
    )
  );

drop policy if exists dm_messages_insert on forge.dm_messages;
create policy dm_messages_insert on forge.dm_messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid() as uid)
    and forge.fc_is_dm_participant(dm_thread_id)
  );

drop policy if exists dm_messages_update on forge.dm_messages;
create policy dm_messages_update on forge.dm_messages
  for update to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    and forge.fc_is_dm_participant(dm_thread_id)
  )
  with check (
    sender_id = (select auth.uid() as uid)
    and forge.fc_is_dm_participant(dm_thread_id)
  );

drop policy if exists dm_messages_delete on forge.dm_messages;
create policy dm_messages_delete on forge.dm_messages
  for delete to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    and forge.fc_is_dm_participant(dm_thread_id)
  );
