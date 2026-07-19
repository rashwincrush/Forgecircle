-- =============================================================================
-- ForgeCircle V2 — Module 011: Audit Support & Legacy Audit Merge
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
--
-- Extends core tables from 000_bootstrap_core.sql:
--   - audit_events
--   - support_access_sessions
--
-- Adds support tickets:
--   - support_tickets
--   - support_ticket_messages
--
-- Legacy audit tables map to canonical audit_events via disposition merge.
-- Example compatibility view + migration note provided below.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Enums
-- ---------------------------------------------------------------------------

do $$ begin
  create type public.support_ticket_status_enum as enum (
    'open', 'pending', 'resolved', 'closed'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.support_ticket_priority_enum as enum (
    'low', 'medium', 'high', 'critical'
  );
exception when duplicate_object then null;
end $$;

-- ---------------------------------------------------------------------------
-- 2. support_tickets (Tier 1 tenant root)
-- ---------------------------------------------------------------------------

create table if not exists public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  requester_id uuid not null references public.profiles(id),
  assignee_id uuid references public.profiles(id),
  status public.support_ticket_status_enum not null default 'open',
  priority public.support_ticket_priority_enum not null default 'medium',
  subject text not null,
  description text,
  category text,
  source text default 'app',
  resolved_at timestamptz,
  closed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_support_tickets_tenant_id
  on public.support_tickets(tenant_id);
create index if not exists idx_support_tickets_requester_id
  on public.support_tickets(requester_id);
create index if not exists idx_support_tickets_assignee_id
  on public.support_tickets(assignee_id);
create index if not exists idx_support_tickets_status
  on public.support_tickets(status);

comment on table public.support_tickets is
'Tenant-scoped support tickets. Tier 1 root. Requester, tenant admin, assignee and platform admin may access.';

-- ---------------------------------------------------------------------------
-- 3. support_ticket_messages (Tier 2 child of support_tickets)
-- ---------------------------------------------------------------------------

create table if not exists public.support_ticket_messages (
  id uuid primary key default gen_random_uuid(),
  support_ticket_id uuid not null references public.support_tickets(id) on delete cascade,
  author_id uuid not null references public.profiles(id),
  is_internal boolean not null default false,
  body text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_support_ticket_messages_ticket_id
  on public.support_ticket_messages(support_ticket_id);
create index if not exists idx_support_ticket_messages_author_id
  on public.support_ticket_messages(author_id);

comment on table public.support_ticket_messages is
'Messages on a support ticket. Tier 2: parent-join RLS to support_tickets. Internal notes visible only to admins/assignee.';

-- ---------------------------------------------------------------------------
-- 4. RLS for support tickets
-- ---------------------------------------------------------------------------

alter table public.support_tickets enable row level security;
alter table public.support_ticket_messages enable row level security;

-- support_tickets

drop policy if exists support_tickets_select_visible on public.support_tickets;
create policy support_tickets_select_visible on public.support_tickets
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'audit_support')
    and (
      requester_id = (select auth.uid() as uid)
      or assignee_id = (select auth.uid() as uid)
      or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
      or (tenant_id is not null and public.fc_has_active_support_access(tenant_id, 'metadata'))
    )
  );

drop policy if exists support_tickets_insert_own_or_admin on public.support_tickets;
create policy support_tickets_insert_own_or_admin on public.support_tickets
  for insert to authenticated
  with check (
    tenant_id is not null
    and public.fc_tenant_module_enabled(tenant_id, 'audit_support')
    and (
      (requester_id = (select auth.uid() as uid) and tenant_id = public.current_tenant_id())
      or public.is_tenant_admin(tenant_id)
      or public.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

drop policy if exists support_tickets_update_tenant_admin_or_platform on public.support_tickets;
create policy support_tickets_update_tenant_admin_or_platform on public.support_tickets
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'audit_support')
    and (
      (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
      or (tenant_id is not null and public.fc_has_active_support_access(tenant_id, 'metadata'))
      or (requester_id = (select auth.uid() as uid) and status = 'open')
    )
  )
  with check (
    tenant_id is not null
    and public.fc_tenant_module_enabled(tenant_id, 'audit_support')
    and (
      (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
      or public.fc_has_active_support_access(tenant_id, 'metadata')
      or (requester_id = (select auth.uid() as uid) and status = 'open')
    )
  );

-- support_ticket_messages: Tier 2 parent-join with internal-note guard.

drop policy if exists support_ticket_messages_select_join on public.support_ticket_messages;
create policy support_ticket_messages_select_join on public.support_ticket_messages
  for select to authenticated
  using (
    exists (
      select 1
      from public.support_tickets t
      where t.id = support_ticket_messages.support_ticket_id
        and public.fc_tenant_module_enabled(t.tenant_id, 'audit_support')
        and (
          t.requester_id = (select auth.uid() as uid)
          or t.assignee_id = (select auth.uid() as uid)
          or (t.tenant_id = public.current_tenant_id() and public.is_tenant_admin(t.tenant_id))
          or (t.tenant_id is not null and public.fc_has_active_support_access(t.tenant_id, 'metadata'))
        )
    )
    and (
      is_internal = false
      or exists (
        select 1
        from public.support_tickets t
        where t.id = support_ticket_messages.support_ticket_id
          and public.fc_tenant_module_enabled(t.tenant_id, 'audit_support')
          and (
            t.assignee_id = (select auth.uid() as uid)
            or (t.tenant_id = public.current_tenant_id() and public.is_tenant_admin(t.tenant_id))
            or (t.tenant_id is not null and public.fc_has_active_support_access(t.tenant_id, 'metadata'))
          )
      )
    )
  );

-- Replaced by two explicit policies below (public reply + internal note).
drop policy if exists support_ticket_messages_insert_join on public.support_ticket_messages;

drop policy if exists support_ticket_messages_insert_public_reply on public.support_ticket_messages;
create policy support_ticket_messages_insert_public_reply on public.support_ticket_messages
  for insert to authenticated
  with check (
    is_internal = false
    and author_id = (select auth.uid() as uid)
    and exists (
      select 1
      from public.support_tickets t
      where t.id = support_ticket_messages.support_ticket_id
        and public.fc_tenant_module_enabled(t.tenant_id, 'audit_support')
        and (
          t.requester_id = (select auth.uid() as uid)
          or t.assignee_id = (select auth.uid() as uid)
          or (t.tenant_id = public.current_tenant_id() and public.is_tenant_admin(t.tenant_id))
          or (t.tenant_id is not null and public.fc_has_active_support_access(t.tenant_id, 'metadata'))
        )
    )
  );

drop policy if exists support_ticket_messages_insert_internal_note on public.support_ticket_messages;
create policy support_ticket_messages_insert_internal_note on public.support_ticket_messages
  for insert to authenticated
  with check (
    is_internal = true
    and author_id = (select auth.uid() as uid)
    and exists (
      select 1
      from public.support_tickets t
      where t.id = support_ticket_messages.support_ticket_id
        and public.fc_tenant_module_enabled(t.tenant_id, 'audit_support')
        and (
          (t.tenant_id = public.current_tenant_id() and public.is_tenant_admin(t.tenant_id))
          or (t.tenant_id is not null and public.fc_has_active_support_access(t.tenant_id, 'metadata'))
          or t.assignee_id = (select auth.uid() as uid)
        )
    )
  );

-- ---------------------------------------------------------------------------
-- 5. Extend support_access_sessions from 000_bootstrap_core.sql
-- ---------------------------------------------------------------------------

alter table public.support_access_sessions enable row level security;

drop policy if exists support_access_sessions_select_visible on public.support_access_sessions;
create policy support_access_sessions_select_visible on public.support_access_sessions
  for select to authenticated
  using (
    requested_by = (select auth.uid() as uid)
    or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
    or (tenant_id is not null and public.is_platform_admin())
  );

drop policy if exists support_access_sessions_insert_platform on public.support_access_sessions;
create policy support_access_sessions_insert_platform on public.support_access_sessions
  for insert to authenticated
  with check (
    tenant_id is not null
    and requested_by = (select auth.uid() as uid)
    and public.is_platform_admin()
  );

drop policy if exists support_access_sessions_update_platform on public.support_access_sessions;
create policy support_access_sessions_update_platform on public.support_access_sessions
  for update to authenticated
  using (
    tenant_id is not null
    and public.is_platform_admin()
  )
  with check (
    tenant_id is not null
    and public.is_platform_admin()
  );

-- ---------------------------------------------------------------------------
-- 6. Extend audit_events from 000_bootstrap_core.sql
-- ---------------------------------------------------------------------------

alter table public.audit_events enable row level security;

-- Add a restrictive tenant baseline to prevent any cross-tenant audit leak
-- while preserving existing permissive policies from 000_bootstrap_core.sql.
drop policy if exists audit_events_tenant_baseline on public.audit_events;
create policy audit_events_tenant_baseline on public.audit_events
  as restrictive
  for all to authenticated
  using (
    tenant_id is null
    or public.fc_tenant_visible(tenant_id)
    or public.is_platform_admin()
  )
  with check (
    tenant_id is null
    or public.fc_tenant_visible(tenant_id)
    or public.is_platform_admin()
  );

-- Tenant users may see audit rows where they are the actor (own activity).
drop policy if exists audit_events_select_own_actor on public.audit_events;
create policy audit_events_select_own_actor on public.audit_events
  for select to authenticated
  using (
    actor_id = (select auth.uid() as uid)
    and (
      tenant_id is null
      or public.fc_tenant_visible(tenant_id)
    )
  );

-- ---------------------------------------------------------------------------
-- 7. Legacy audit tables → canonical audit_events (disposition merge)
-- ---------------------------------------------------------------------------

/*
Legacy audit tables from the current live DB should be merged into the single
canonical `public.audit_events` table. No legacy audit table should be recreated
as a separate physical table in V2 unless a strict regulatory need requires it.

Legacy tables to merge:
  - directory_audit_logs
  - export_audit_logs
  - feature_access_audit
  - group_audit_log
  - group_membership_audit
  - job_application_audit
  - job_portal_audit_log
  - mentorship_audit_log
  - news_audit_log
  - news_comment_audit_log
  - notification_audit
  - notification_audit_log
  - profile_approval_audit
  - profile_approval_log
  - support_ticket_status_history

Mapping convention:
  legacy_table.column          -> audit_events.column
  ---------------------------------------------
  tenant_id                    -> tenant_id
  actor_user_id / performed_by -> actor_id
  action                       -> action_code
  table_name / entity_type     -> entity_type
  record_id / entity_id        -> entity_id
  old_values / before_json     -> before_data
  new_values / after_json      -> after_data
  created_at                   -> created_at

Application code or migration scripts should backfill legacy rows into
audit_events with scope_type = 'tenant' for tenant-scoped events and
'system'/'platform' for platform-level events.
*/

-- Example compatibility view: legacy support ticket status history surfaced
-- from the canonical audit_events table. In PostgreSQL >=15 consider adding
-- WITH (security_invoker = true) to ensure row-level security on audit_events
-- is evaluated for the invoking role.
create or replace view public.legacy_support_ticket_status_history as
select
  id,
  tenant_id,
  actor_id,
  actor_platform_role,
  actor_tenant_role,
  action_code,
  entity_id as support_ticket_id,
  before_data ->> 'status' as old_status,
  after_data ->> 'status' as new_status,
  before_data,
  after_data,
  metadata,
  created_at
from public.audit_events
where entity_type = 'support_ticket'
  and action_code = 'status_changed';

comment on view public.legacy_support_ticket_status_history is
'Compatibility view mapping legacy support_ticket_status_history to canonical audit_events. Ensure the view is created with security_invoker=on in PG >=15 so RLS on audit_events is respected.';

-- =============================================================================
-- End of module 011: Audit Support & Legacy Audit Merge
-- =============================================================================
