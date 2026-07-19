-- =============================================================================
-- ForgeCircle V2 Module: Messaging (007)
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

create or replace function public.fc_support_can_read_messages(p_tenant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.support_access_sessions s
    where s.tenant_id = p_tenant_id
      and s.requested_by = (select auth.uid() as uid)
      and s.approved_by is not null
      and s.status = 'active'
      and (s.expires_at is null or s.expires_at > now())
      and (s.starts_at is null or s.starts_at <= now())
      and s.sensitivity_level in ('content', 'messages', 'full', 'break_glass')
  )
$$;

revoke all on function public.fc_support_can_read_messages(uuid) from public, anon;
grant execute on function public.fc_support_can_read_messages(uuid) to authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Tier 1 roots
-- -----------------------------------------------------------------------------

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  type text not null default 'group',
  title text not null,
  description text,
  is_public boolean not null default false,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_conversations_tenant_id on public.conversations(tenant_id);
create index if not exists idx_conversations_created_by on public.conversations(created_by);

comment on table public.conversations is
'Tenant-scoped group or channel conversation. Read is participant-based.';


create table if not exists public.dm_threads (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_dm_threads_tenant_id on public.dm_threads(tenant_id);
create index if not exists idx_dm_threads_created_by on public.dm_threads(created_by);

comment on table public.dm_threads is
'One-to-one or small direct-message thread. Tenant admin read requires break-glass support session.';

-- -----------------------------------------------------------------------------
-- Tier 2 children
-- -----------------------------------------------------------------------------

create table if not exists public.conversation_members (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member',
  joined_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (conversation_id, user_id)
);

create index if not exists idx_conversation_members_conversation_id on public.conversation_members(conversation_id);
create index if not exists idx_conversation_members_user_id on public.conversation_members(user_id);

comment on table public.conversation_members is
'Role-based membership for group conversations.';


create table if not exists public.conversation_participants (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  last_read_at timestamptz,
  is_muted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (conversation_id, user_id)
);

create index if not exists idx_conversation_participants_conversation_id on public.conversation_participants(conversation_id);
create index if not exists idx_conversation_participants_user_id on public.conversation_participants(user_id);

comment on table public.conversation_participants is
'Participation/read-state for group conversations.';


create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  content text not null,
  sent_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists idx_messages_conversation_id on public.messages(conversation_id);
create index if not exists idx_messages_sender_id on public.messages(sender_id);
create index if not exists idx_messages_sent_at on public.messages(sent_at desc);

comment on table public.messages is
'Group conversation messages.';


create table if not exists public.dm_participants (
  id uuid primary key default gen_random_uuid(),
  dm_thread_id uuid not null references public.dm_threads(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (dm_thread_id, user_id)
);

create index if not exists idx_dm_participants_thread_id on public.dm_participants(dm_thread_id);
create index if not exists idx_dm_participants_user_id on public.dm_participants(user_id);

comment on table public.dm_participants is
'Participants of a DM thread.';


create table if not exists public.dm_messages (
  id uuid primary key default gen_random_uuid(),
  dm_thread_id uuid not null references public.dm_threads(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  content text not null,
  sent_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists idx_dm_messages_thread_id on public.dm_messages(dm_thread_id);
create index if not exists idx_dm_messages_sender_id on public.dm_messages(sender_id);
create index if not exists idx_dm_messages_sent_at on public.dm_messages(sent_at desc);

comment on table public.dm_messages is
'DM thread messages.';

-- -----------------------------------------------------------------------------
-- Participant / admin helper functions
-- -----------------------------------------------------------------------------

create or replace function public.fc_is_conversation_participant(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = p_conversation_id
      and cp.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function public.fc_is_conversation_participant(uuid) from public, anon;
grant execute on function public.fc_is_conversation_participant(uuid) to authenticated, service_role;


create or replace function public.fc_is_conversation_admin(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.conversation_members cm
    where cm.conversation_id = p_conversation_id
      and cm.user_id = (select auth.uid() as uid)
      and cm.role in ('owner', 'admin')
  )
$$;

revoke all on function public.fc_is_conversation_admin(uuid) from public, anon;
grant execute on function public.fc_is_conversation_admin(uuid) to authenticated, service_role;


create or replace function public.fc_is_dm_participant(p_dm_thread_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.dm_participants dp
    where dp.dm_thread_id = p_dm_thread_id
      and dp.user_id = (select auth.uid() as uid)
  )
$$;

revoke all on function public.fc_is_dm_participant(uuid) from public, anon;
grant execute on function public.fc_is_dm_participant(uuid) to authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Enable RLS
-- -----------------------------------------------------------------------------

alter table public.conversations enable row level security;
alter table public.dm_threads enable row level security;
alter table public.conversation_members enable row level security;
alter table public.conversation_participants enable row level security;
alter table public.messages enable row level security;
alter table public.dm_participants enable row level security;
alter table public.dm_messages enable row level security;

-- -----------------------------------------------------------------------------
-- RLS policies
-- -----------------------------------------------------------------------------

-- conversations

drop policy if exists conversations_select on public.conversations;
create policy conversations_select on public.conversations
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and public.fc_tenant_visible(tenant_id)
    and (
      is_public = true
      or public.fc_is_conversation_participant(id)
      or public.is_tenant_admin(tenant_id)
      or public.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

drop policy if exists conversations_insert on public.conversations;
create policy conversations_insert on public.conversations
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = public.current_tenant_id()
    and created_by = (select auth.uid() as uid)
  );

drop policy if exists conversations_update on public.conversations;
create policy conversations_update on public.conversations
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = public.current_tenant_id()
    and (
      created_by = (select auth.uid() as uid)
      or public.fc_is_conversation_admin(id)
      or public.is_tenant_admin(tenant_id)
    )
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = public.current_tenant_id()
    and (
      created_by = (select auth.uid() as uid)
      or public.fc_is_conversation_admin(id)
      or public.is_tenant_admin(tenant_id)
    )
  );

drop policy if exists conversations_delete on public.conversations;
create policy conversations_delete on public.conversations
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = public.current_tenant_id()
    and (
      created_by = (select auth.uid() as uid)
      or public.fc_is_conversation_admin(id)
      or public.is_tenant_admin(tenant_id)
    )
  );

-- conversation_members

drop policy if exists conversation_members_select on public.conversation_members;
create policy conversation_members_select on public.conversation_members
  for select to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_members.conversation_id
        and public.fc_tenant_visible(c.tenant_id)
        and (
          c.is_public = true
          or public.fc_is_conversation_participant(c.id)
          or public.is_tenant_admin(c.tenant_id)
          or public.fc_has_active_support_access(c.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists conversation_members_insert on public.conversation_members;
create policy conversation_members_insert on public.conversation_members
  for insert to authenticated
  with check (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_members.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          c.created_by = (select auth.uid() as uid)
          or public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
        )
    )
  );

drop policy if exists conversation_members_update on public.conversation_members;
create policy conversation_members_update on public.conversation_members
  for update to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_members.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
        )
    )
  )
  with check (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_members.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
        )
    )
  );

drop policy if exists conversation_members_delete on public.conversation_members;
create policy conversation_members_delete on public.conversation_members
  for delete to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_members.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          c.created_by = (select auth.uid() as uid)
          or public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
        )
    )
  );

-- conversation_participants

drop policy if exists conversation_participants_select on public.conversation_participants;
create policy conversation_participants_select on public.conversation_participants
  for select to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_participants.conversation_id
        and public.fc_tenant_visible(c.tenant_id)
        and (
          c.is_public = true
          or public.fc_is_conversation_participant(c.id)
          or public.is_tenant_admin(c.tenant_id)
          or public.fc_has_active_support_access(c.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists conversation_participants_insert on public.conversation_participants;
create policy conversation_participants_insert on public.conversation_participants
  for insert to authenticated
  with check (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_participants.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          c.created_by = (select auth.uid() as uid)
          or public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
        )
    )
  );

drop policy if exists conversation_participants_update on public.conversation_participants;
create policy conversation_participants_update on public.conversation_participants
  for update to authenticated
  using (
    (
      user_id = (select auth.uid() as uid)
      and exists (
        select 1 from public.conversations c
        where c.id = conversation_participants.conversation_id
          and public.fc_tenant_visible(c.tenant_id)
      )
    )
    or exists (
      select 1 from public.conversations c
      where c.id = conversation_participants.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
        )
    )
  )
  with check (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_participants.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
          or (conversation_participants.user_id = (select auth.uid() as uid))
        )
    )
  );

drop policy if exists conversation_participants_delete on public.conversation_participants;
create policy conversation_participants_delete on public.conversation_participants
  for delete to authenticated
  using (
    (
      user_id = (select auth.uid() as uid)
      and exists (
        select 1 from public.conversations c
        where c.id = conversation_participants.conversation_id
          and public.fc_tenant_visible(c.tenant_id)
      )
    )
    or exists (
      select 1 from public.conversations c
      where c.id = conversation_participants.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
        )
    )
  );

-- messages

drop policy if exists messages_select on public.messages;
create policy messages_select on public.messages
  for select to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = messages.conversation_id
        and public.fc_tenant_visible(c.tenant_id)
        and (
          public.fc_is_conversation_participant(c.id)
          or public.is_tenant_admin(c.tenant_id)
          or public.fc_has_active_support_access(c.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_conversation_participant(conversation_id)
  );

drop policy if exists messages_update on public.messages;
create policy messages_update on public.messages
  for update to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_conversation_participant(conversation_id)
  )
  with check (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_conversation_participant(conversation_id)
  );

drop policy if exists messages_delete on public.messages;
create policy messages_delete on public.messages
  for delete to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    or exists (
      select 1 from public.conversations c
      where c.id = messages.conversation_id
        and c.tenant_id = public.current_tenant_id()
        and (
          public.fc_is_conversation_admin(c.id)
          or public.is_tenant_admin(c.tenant_id)
        )
    )
  );

-- dm_threads

drop policy if exists dm_threads_select on public.dm_threads;
create policy dm_threads_select on public.dm_threads
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and (
      public.fc_is_dm_participant(id)
      or (
        public.fc_support_can_read_messages(tenant_id)
        and (public.is_tenant_admin(tenant_id) or public.fc_has_active_support_access(tenant_id, 'metadata'))
      )
    )
  );

drop policy if exists dm_threads_insert on public.dm_threads;
create policy dm_threads_insert on public.dm_threads
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and tenant_id = public.current_tenant_id()
    and created_by = (select auth.uid() as uid)
  );

drop policy if exists dm_threads_update on public.dm_threads;
create policy dm_threads_update on public.dm_threads
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and (
      public.fc_is_dm_participant(id)
      or (
        public.fc_support_can_read_messages(tenant_id)
        and (public.is_tenant_admin(tenant_id) or public.fc_has_active_support_access(tenant_id, 'sensitive'))
      )
    )
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and (
      public.fc_is_dm_participant(id)
      or (
        public.fc_support_can_read_messages(tenant_id)
        and (public.is_tenant_admin(tenant_id) or public.fc_has_active_support_access(tenant_id, 'sensitive'))
      )
    )
  );

drop policy if exists dm_threads_delete on public.dm_threads;
create policy dm_threads_delete on public.dm_threads
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'messaging')
    and (
      public.fc_is_dm_participant(id)
      or (
        public.fc_support_can_read_messages(tenant_id)
        and (public.is_tenant_admin(tenant_id) or public.fc_has_active_support_access(tenant_id, 'sensitive'))
      )
    )
  );

-- dm_participants

drop policy if exists dm_participants_select on public.dm_participants;
create policy dm_participants_select on public.dm_participants
  for select to authenticated
  using (
    exists (
      select 1 from public.dm_threads dt
      where dt.id = dm_participants.dm_thread_id
        and (
          public.fc_is_dm_participant(dt.id)
          or (
            public.fc_support_can_read_messages(dt.tenant_id)
            and (public.is_tenant_admin(dt.tenant_id) or public.fc_has_active_support_access(dt.tenant_id, 'metadata'))
          )
        )
    )
  );

drop policy if exists dm_participants_insert on public.dm_participants;
create policy dm_participants_insert on public.dm_participants
  for insert to authenticated
  with check (
    exists (
      select 1 from public.dm_threads dt
      where dt.id = dm_participants.dm_thread_id
        and dt.tenant_id = public.current_tenant_id()
        and dt.created_by = (select auth.uid() as uid)
    )
  );

drop policy if exists dm_participants_delete on public.dm_participants;
create policy dm_participants_delete on public.dm_participants
  for delete to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or exists (
      select 1 from public.dm_threads dt
      where dt.id = dm_participants.dm_thread_id
        and dt.created_by = (select auth.uid() as uid)
    )
  );

-- dm_messages

drop policy if exists dm_messages_select on public.dm_messages;
create policy dm_messages_select on public.dm_messages
  for select to authenticated
  using (
    exists (
      select 1 from public.dm_threads dt
      where dt.id = dm_messages.dm_thread_id
        and (
          public.fc_is_dm_participant(dt.id)
          or (
            public.fc_support_can_read_messages(dt.tenant_id)
            and (public.is_tenant_admin(dt.tenant_id) or public.fc_has_active_support_access(dt.tenant_id, 'metadata'))
          )
        )
    )
  );

drop policy if exists dm_messages_insert on public.dm_messages;
create policy dm_messages_insert on public.dm_messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_dm_participant(dm_thread_id)
  );

drop policy if exists dm_messages_update on public.dm_messages;
create policy dm_messages_update on public.dm_messages
  for update to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_dm_participant(dm_thread_id)
  )
  with check (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_dm_participant(dm_thread_id)
  );

drop policy if exists dm_messages_delete on public.dm_messages;
create policy dm_messages_delete on public.dm_messages
  for delete to authenticated
  using (
    sender_id = (select auth.uid() as uid)
    and public.fc_is_dm_participant(dm_thread_id)
  );
