-- =============================================================================
-- ForgeCircle forge Schema — Module 004: Events
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
-- Depends: 000_bootstrap_core.sql, 000_rls_baseline.sql, 000_catalog_seed.sql,
--          001_module_identity_admin.sql
--
-- Purpose:
--   Extends core `events` and `event_rsvps` with attendees, feedback, payment
--   records, payment settings, and event-to-group links. Tier 1 root is events;
--   Tier 2 children inherit the tenant through the event parent.
--
-- Corrections from V2 module 004:
--   1. All public. → forge.
--   2. is_tenant_admin() → has_tenant_permission(..., 'tenant.members.manage')
--   3. search_path = forge, pg_temp on _event_tenant_id helper
--   4. Every FOR ALL policy has BOTH USING and WITH CHECK
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Ensure core events / rsvps have all required columns
-- -----------------------------------------------------------------------------

alter table forge.events add column if not exists visibility text not null default 'tenant';

alter table forge.events drop constraint if exists events_visibility_check;
alter table forge.events add constraint events_visibility_check check (visibility in ('public','tenant','private'));

alter table forge.event_rsvps add column if not exists updated_at timestamptz not null default now();


-- -----------------------------------------------------------------------------
-- 2. Event module tables
-- -----------------------------------------------------------------------------

create table if not exists forge.event_attendees (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references forge.events(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  status text not null default 'registered',
  attended_at timestamptz,
  checked_in_by uuid references forge.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (event_id, user_id),
  constraint event_attendees_status_check check (status in ('registered','attended','cancelled','no_show'))
);

create index if not exists idx_event_attendees_event_id on forge.event_attendees(event_id);
create index if not exists idx_event_attendees_user_id on forge.event_attendees(user_id);
create index if not exists idx_event_attendees_checked_in_by on forge.event_attendees(checked_in_by);


create table if not exists forge.event_feedback (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references forge.events(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  rating integer,
  comments text,
  is_public boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (event_id, user_id)
);

create index if not exists idx_event_feedback_event_id on forge.event_feedback(event_id);
create index if not exists idx_event_feedback_user_id on forge.event_feedback(user_id);


create table if not exists forge.event_payment_records (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references forge.events(id) on delete cascade,
  user_id uuid not null references forge.profiles(id) on delete cascade,
  amount numeric(12,2) not null,
  currency text not null default 'INR',
  status text not null default 'pending',
  transaction_ref text,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint event_payment_records_status_check check (status in ('pending','completed','failed','refunded'))
);

create index if not exists idx_event_payment_records_event_id on forge.event_payment_records(event_id);
create index if not exists idx_event_payment_records_user_id on forge.event_payment_records(user_id);


create table if not exists forge.event_payment_settings (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  event_id uuid references forge.events(id) on delete cascade,
  payment_provider text not null default 'razorpay',
  settings jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, event_id)
);

create index if not exists idx_event_payment_settings_tenant_id on forge.event_payment_settings(tenant_id);
create index if not exists idx_event_payment_settings_event_id on forge.event_payment_settings(event_id);


create table if not exists forge.event_groups (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  event_id uuid not null references forge.events(id) on delete cascade,
  group_id uuid not null references forge.groups(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, event_id, group_id)
);

create index if not exists idx_event_groups_tenant_id on forge.event_groups(tenant_id);
create index if not exists idx_event_groups_event_id on forge.event_groups(event_id);
create index if not exists idx_event_groups_group_id on forge.event_groups(group_id);


-- -----------------------------------------------------------------------------
-- 3. Enable RLS
-- -----------------------------------------------------------------------------

alter table forge.event_attendees enable row level security;
alter table forge.event_feedback enable row level security;
alter table forge.event_payment_records enable row level security;
alter table forge.event_payment_settings enable row level security;
alter table forge.event_groups enable row level security;

-- Core tables may already be enabled; this is idempotent.
alter table forge.events enable row level security;
alter table forge.event_rsvps enable row level security;


-- -----------------------------------------------------------------------------
-- 4. Helper expression for event tenant
-- -----------------------------------------------------------------------------

create or replace function forge._event_tenant_id(p_event_id uuid)
returns uuid
language sql
stable
security definer
set search_path = forge, pg_temp
as $$
  select e.tenant_id
  from forge.events e
  where e.id = p_event_id
  limit 1
$$;

revoke all on function forge._event_tenant_id(uuid) from public, anon;
grant execute on function forge._event_tenant_id(uuid) to authenticated, service_role;


-- -----------------------------------------------------------------------------
-- 5. Tier 1 root: events — drop baseline policies and replace with full set
-- -----------------------------------------------------------------------------

drop policy if exists events_select on forge.events;

create policy events_select on forge.events
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'events') and (
      forge.fc_has_active_support_access(tenant_id, 'metadata')
      or forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or (
        forge.fc_tenant_visible(tenant_id)
        and visibility in ('public','tenant')
      )
      or (
        forge.fc_tenant_visible(tenant_id)
        and visibility = 'private'
        and created_by = (select auth.uid() as uid)
      )
    )
  );

create policy events_insert on forge.events
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'events') and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );

create policy events_update on forge.events
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'events') and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or created_by = (select auth.uid() as uid)
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'events') and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or created_by = (select auth.uid() as uid)
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );

create policy events_delete on forge.events
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'events') and (
      forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
      or created_by = (select auth.uid() as uid)
      or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );


-- -----------------------------------------------------------------------------
-- 6. Core Tier 2 child: event_rsvps — drop baseline and replace
-- -----------------------------------------------------------------------------

drop policy if exists event_rsvps_select on forge.event_rsvps;
drop policy if exists event_rsvps_insert on forge.event_rsvps;
drop policy if exists event_rsvps_update on forge.event_rsvps;
drop policy if exists event_rsvps_delete on forge.event_rsvps;

create policy event_rsvps_select on forge.event_rsvps
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'metadata')
    or forge.fc_tenant_visible(forge._event_tenant_id(event_id))
  );

create policy event_rsvps_insert on forge.event_rsvps
  for insert to authenticated
  with check (
    (user_id = (select auth.uid() as uid) and forge.fc_tenant_visible(forge._event_tenant_id(event_id)))
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
  );

create policy event_rsvps_update on forge.event_rsvps
  for update to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
  )
  with check (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
  );

create policy event_rsvps_delete on forge.event_rsvps
  for delete to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
  );


-- -----------------------------------------------------------------------------
-- 7. New Tier 2 event children
-- -----------------------------------------------------------------------------

-- event_attendees
create policy event_attendees_select on forge.event_attendees
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'metadata')
    or forge.fc_tenant_visible(forge._event_tenant_id(event_id))
  );

create policy event_attendees_write on forge.event_attendees
  for all to authenticated
  using (
    forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
    or (
      exists (
        select 1
        from forge.events e
        where e.id = event_attendees.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  )
  with check (
    forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
    or (
      exists (
        select 1
        from forge.events e
        where e.id = event_attendees.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );


-- event_feedback
create policy event_feedback_select on forge.event_feedback
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'metadata')
    or (
      is_public = true
      and forge.fc_tenant_visible(forge._event_tenant_id(event_id))
    )
  );

create policy event_feedback_insert on forge.event_feedback
  for insert to authenticated
  with check (
    (user_id = (select auth.uid() as uid) and forge.fc_tenant_visible(forge._event_tenant_id(event_id)))
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
  );

create policy event_feedback_update on forge.event_feedback
  for update to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
  )
  with check (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
  );

create policy event_feedback_delete on forge.event_feedback
  for delete to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
  );


-- event_payment_records
create policy event_payment_records_select on forge.event_payment_records
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'metadata')
  );

create policy event_payment_records_write on forge.event_payment_records
  for all to authenticated
  using (
    forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
    or (
      exists (
        select 1
        from forge.events e
        where e.id = event_payment_records.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  )
  with check (
    forge.has_tenant_permission(forge._event_tenant_id(event_id), 'tenant.members.manage')
    or forge.fc_has_active_support_access(forge._event_tenant_id(event_id), 'sensitive')
    or (
      exists (
        select 1
        from forge.events e
        where e.id = event_payment_records.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );


-- event_payment_settings (Tier 1 with tenant_id)
create policy event_payment_settings_select on forge.event_payment_settings
  for select to authenticated
  using (
    forge.fc_tenant_visible(tenant_id)
    or forge.fc_has_active_support_access(tenant_id, 'metadata')
  );

create policy event_payment_settings_write on forge.event_payment_settings
  for all to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
  )
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
  );


-- event_groups (linking table with tenant_id)
create policy event_groups_select on forge.event_groups
  for select to authenticated
  using (
    forge.fc_tenant_visible(tenant_id)
    or forge.fc_has_active_support_access(tenant_id, 'metadata')
  );

create policy event_groups_insert on forge.event_groups
  for insert to authenticated
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or (
      exists (
        select 1
        from forge.events e
        where e.id = event_groups.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );

create policy event_groups_update on forge.event_groups
  for update to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or (
      exists (
        select 1
        from forge.events e
        where e.id = event_groups.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  )
  with check (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or (
      exists (
        select 1
        from forge.events e
        where e.id = event_groups.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );

create policy event_groups_delete on forge.event_groups
  for delete to authenticated
  using (
    forge.has_tenant_permission(tenant_id, 'tenant.members.manage')
    or forge.fc_has_active_support_access(tenant_id, 'sensitive')
    or (
      exists (
        select 1
        from forge.events e
        where e.id = event_groups.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );


-- =============================================================================
-- End of forge Module 004: Events
-- =============================================================================
