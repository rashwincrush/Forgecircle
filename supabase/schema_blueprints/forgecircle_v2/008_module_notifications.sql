-- =============================================================================
-- ForgeCircle V2 — Module 008: Notifications
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
--
-- Tables:
--   notifications, notification_preferences, notification_events,
--   notification_delivery_log, notification_digest_queue,
--   notification_digests, notification_provider_configs, push_tokens.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Enums
-- ---------------------------------------------------------------------------

do $$ begin
  create type public.notification_channel_enum as enum (
    'in_app', 'email', 'sms', 'push'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.notification_status_enum as enum (
    'pending', 'queued', 'sent', 'delivered', 'read', 'failed', 'cancelled'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.notification_event_severity_enum as enum (
    'info', 'warning', 'error', 'critical'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.digest_frequency_enum as enum (
    'immediate', 'hourly', 'daily', 'weekly'
  );
exception when duplicate_object then null;
end $$;

-- ---------------------------------------------------------------------------
-- 2. notifications (Tier 1 tenant root; user-targeted)
-- ---------------------------------------------------------------------------

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  channel public.notification_channel_enum not null default 'in_app',
  notification_type text not null,
  title text not null,
  body text,
  payload jsonb not null default '{}'::jsonb,
  status public.notification_status_enum not null default 'pending',
  is_read boolean not null default false,
  read_at timestamptz,
  scheduled_at timestamptz,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint notifications_read_consistency check (
    (is_read = false) or (is_read = true and read_at is not null)
  )
);

create index if not exists idx_notifications_tenant_id
  on public.notifications(tenant_id);
create index if not exists idx_notifications_user_id_created
  on public.notifications(user_id, created_at desc);
create index if not exists idx_notifications_status
  on public.notifications(status);

comment on table public.notifications is
'Tenant-root table for user-targeted notifications. Tier 1: direct tenant_id.';

-- ---------------------------------------------------------------------------
-- 3. notification_preferences (Tier 3 user-owned)
-- ---------------------------------------------------------------------------

create table if not exists public.notification_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  tenant_id uuid references public.tenants(id) on delete cascade,
  channel public.notification_channel_enum not null,
  notification_type text,
  is_enabled boolean not null default true,
  quiet_hours_start time,
  quiet_hours_end time,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, tenant_id, channel, notification_type)
);

create index if not exists idx_notification_preferences_user_id
  on public.notification_preferences(user_id);
create index if not exists idx_notification_preferences_tenant_id
  on public.notification_preferences(tenant_id);

comment on table public.notification_preferences is
'Per-user notification preferences. Tier 3: derives from user_id/profile. No user may see another user preferences.';

-- ---------------------------------------------------------------------------
-- 4. notification_events (Tier 1 tenant root; tenant-level events/log)
-- ---------------------------------------------------------------------------

create table if not exists public.notification_events (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  event_type text not null,
  severity public.notification_event_severity_enum not null default 'info',
  payload jsonb not null default '{}'::jsonb,
  triggered_by uuid references public.profiles(id),
  processed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_notification_events_tenant_id
  on public.notification_events(tenant_id);
create index if not exists idx_notification_events_created
  on public.notification_events(created_at desc);

comment on table public.notification_events is
'Tenant-level notification events and operational log. Tenant admin visible.';

-- ---------------------------------------------------------------------------
-- 5. notification_delivery_log (Tier 2 child of notifications)
-- ---------------------------------------------------------------------------

create table if not exists public.notification_delivery_log (
  id uuid primary key default gen_random_uuid(),
  notification_id uuid not null references public.notifications(id) on delete cascade,
  channel public.notification_channel_enum not null,
  provider text,
  status public.notification_status_enum not null,
  provider_response jsonb,
  sent_at timestamptz,
  delivered_at timestamptz,
  failed_at timestamptz,
  error_message text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_notification_delivery_log_notification_id
  on public.notification_delivery_log(notification_id);
create index if not exists idx_notification_delivery_log_status
  on public.notification_delivery_log(status);

comment on table public.notification_delivery_log is
'Per-channel delivery attempts for a notification. Tier 2: parent-join RLS to notifications.';

-- ---------------------------------------------------------------------------
-- 6. notification_digest_queue (Tier 1 tenant root; user-scoped job queue)
-- ---------------------------------------------------------------------------

create table if not exists public.notification_digest_queue (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  digest_type text not null,
  scheduled_for timestamptz not null,
  processed_at timestamptz,
  status text not null default 'queued',
  result jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_notification_digest_queue_tenant_scheduled
  on public.notification_digest_queue(tenant_id, scheduled_for)
  where processed_at is null;
create index if not exists idx_notification_digest_queue_user_id
  on public.notification_digest_queue(user_id);

comment on table public.notification_digest_queue is
'Pending digest generation jobs. Tier 1 tenant root scoped to user_id.';

-- ---------------------------------------------------------------------------
-- 7. notification_digests (Tier 1 tenant root; user-scoped)
-- ---------------------------------------------------------------------------

create table if not exists public.notification_digests (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  digest_type text not null,
  frequency public.digest_frequency_enum not null,
  last_digest_at timestamptz,
  next_digest_at timestamptz,
  is_enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, user_id, digest_type)
);

create index if not exists idx_notification_digests_tenant_id
  on public.notification_digests(tenant_id);
create index if not exists idx_notification_digests_user_id
  on public.notification_digests(user_id);

comment on table public.notification_digests is
'Digest subscriptions per user/tenant. Tier 1 tenant root.';

-- ---------------------------------------------------------------------------
-- 8. notification_provider_configs (Tier 1 tenant root)
-- ---------------------------------------------------------------------------

create table if not exists public.notification_provider_configs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  channel public.notification_channel_enum not null,
  provider text not null,
  config jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, channel, provider)
);

create index if not exists idx_notification_provider_configs_tenant_id
  on public.notification_provider_configs(tenant_id);

comment on table public.notification_provider_configs is
'Tenant-scoped notification provider configuration (SMTP, SMS gateway, push). Tier 1 tenant root.';

-- ---------------------------------------------------------------------------
-- 9. push_tokens (Tier 3 user-owned; tenant-scoped)
-- ---------------------------------------------------------------------------

create table if not exists public.push_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  token text not null,
  device_type text,
  device_id text,
  is_active boolean not null default true,
  last_used_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, token)
);

create index if not exists idx_push_tokens_user_id
  on public.push_tokens(user_id);
create index if not exists idx_push_tokens_tenant_id
  on public.push_tokens(tenant_id);

comment on table public.push_tokens is
'Per-user push notification tokens. Tier 3: derives from user_id/profile.';

-- ---------------------------------------------------------------------------
-- 10. RLS
-- ---------------------------------------------------------------------------

alter table public.notifications enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.notification_events enable row level security;
alter table public.notification_delivery_log enable row level security;
alter table public.notification_digest_queue enable row level security;
alter table public.notification_digests enable row level security;
alter table public.notification_provider_configs enable row level security;
alter table public.push_tokens enable row level security;

-- notifications: user sees own; tenant admin sees tenant-level.
drop policy if exists notifications_select_own_or_tenant_admin on public.notifications;
create policy notifications_select_own_or_tenant_admin on public.notifications
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and (
      user_id = (select auth.uid() as uid)
      or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
      or public.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

drop policy if exists notifications_insert_tenant_admin on public.notifications;
create policy notifications_insert_tenant_admin on public.notifications
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

drop policy if exists notifications_update_tenant_admin on public.notifications;
create policy notifications_update_tenant_admin on public.notifications
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

-- Users may mark their own notifications read.
drop policy if exists notifications_update_own_read on public.notifications;
create policy notifications_update_own_read on public.notifications
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    user_id = (select auth.uid() as uid)
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    user_id = (select auth.uid() as uid)
    and tenant_id = public.current_tenant_id()
  );

-- notification_preferences: only own user. No cross-tenant/user visibility.
drop policy if exists notification_preferences_select_own on public.notification_preferences;
create policy notification_preferences_select_own on public.notification_preferences
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    user_id = (select auth.uid() as uid)
  );

drop policy if exists notification_preferences_insert_own on public.notification_preferences;
create policy notification_preferences_insert_own on public.notification_preferences
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    user_id = (select auth.uid() as uid)
    and (tenant_id is null or tenant_id = public.current_tenant_id())
  );

drop policy if exists notification_preferences_update_own on public.notification_preferences;
create policy notification_preferences_update_own on public.notification_preferences
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    user_id = (select auth.uid() as uid)
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    user_id = (select auth.uid() as uid)
  );

-- notification_events: tenant admin can see tenant-level events.
drop policy if exists notification_events_select_tenant_admin on public.notification_events;
create policy notification_events_select_tenant_admin on public.notification_events
  for select to authenticated
  using (
    public.fc_has_active_support_access(tenant_id, 'metadata')
    or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
  );

drop policy if exists notification_events_insert_tenant_admin on public.notification_events;
create policy notification_events_insert_tenant_admin on public.notification_events
  for insert to authenticated
  with check (
    tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

-- notification_delivery_log: Tier 2 parent-join through notifications.
drop policy if exists notification_delivery_log_select_join on public.notification_delivery_log;
create policy notification_delivery_log_select_join on public.notification_delivery_log
  for select to authenticated
  using (
    exists (
      select 1
      from public.notifications n
      where n.id = notification_delivery_log.notification_id
        and (
          n.user_id = (select auth.uid() as uid)
          or (n.tenant_id = public.current_tenant_id() and public.is_tenant_admin(n.tenant_id))
          or public.fc_has_active_support_access(n.tenant_id, 'metadata')
        )
    )
  );

drop policy if exists notification_delivery_log_insert_join on public.notification_delivery_log;
create policy notification_delivery_log_insert_join on public.notification_delivery_log
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.notifications n
      where n.id = notification_delivery_log.notification_id
        and n.tenant_id = public.current_tenant_id()
        and public.is_tenant_admin(n.tenant_id)
    )
  );

-- notification_digest_queue: tenant/user scoped.
drop policy if exists notification_digest_queue_select_user_or_admin on public.notification_digest_queue;
create policy notification_digest_queue_select_user_or_admin on public.notification_digest_queue
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and (
      user_id = (select auth.uid() as uid)
      or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
      or public.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

drop policy if exists notification_digest_queue_insert_admin on public.notification_digest_queue;
create policy notification_digest_queue_insert_admin on public.notification_digest_queue
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'notifications') and
    tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

-- notification_digests: user sees own; tenant admin/platform admin see all.
drop policy if exists notification_digests_select_user_or_admin on public.notification_digests;
create policy notification_digests_select_user_or_admin on public.notification_digests
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
    or public.fc_has_active_support_access(tenant_id, 'metadata')
  );

drop policy if exists notification_digests_insert_admin on public.notification_digests;
create policy notification_digests_insert_admin on public.notification_digests
  for insert to authenticated
  with check (
    tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

-- notification_provider_configs: tenant admin / platform admin only.
drop policy if exists notification_provider_configs_select_admin on public.notification_provider_configs;
create policy notification_provider_configs_select_admin on public.notification_provider_configs
  for select to authenticated
  using (
    (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
    or public.fc_has_active_support_access(tenant_id, 'metadata')
  );

drop policy if exists notification_provider_configs_write_admin on public.notification_provider_configs;
create policy notification_provider_configs_write_admin on public.notification_provider_configs
  for all to authenticated
  using (
    tenant_id is not null
    and (
      public.is_tenant_admin(tenant_id)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  )
  with check (
    tenant_id is not null
    and (
      public.is_tenant_admin(tenant_id)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );

-- push_tokens: user owns own tokens.
drop policy if exists push_tokens_select_own on public.push_tokens;
create policy push_tokens_select_own on public.push_tokens
  for select to authenticated
  using (user_id = (select auth.uid() as uid));

drop policy if exists push_tokens_insert_own on public.push_tokens;
create policy push_tokens_insert_own on public.push_tokens
  for insert to authenticated
  with check (
    user_id = (select auth.uid() as uid)
    and tenant_id = public.current_tenant_id()
  );

drop policy if exists push_tokens_update_own on public.push_tokens;
create policy push_tokens_update_own on public.push_tokens
  for update to authenticated
  using (user_id = (select auth.uid() as uid))
  with check (
    user_id = (select auth.uid() as uid)
    and tenant_id = public.current_tenant_id()
  );

-- =============================================================================
-- End of module 008: Notifications
-- =============================================================================
