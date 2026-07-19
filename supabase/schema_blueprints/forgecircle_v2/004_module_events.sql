-- =============================================================================
-- ForgeCircle V2 Module 004: Events
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
-- Depends: 000_bootstrap_core.sql, 001_module_identity_admin.sql
--
-- Purpose:
--   Extends core `events` and `event_rsvps` with attendees, feedback, payment
--   records, payment settings, and event-to-group links. Tier 1 root is events;
--   Tier 2 children inherit the tenant through the event parent.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Ensure core events / rsvps have all required columns
-- -----------------------------------------------------------------------------

-- Visibility lets events honor public/tenant/private boundaries.
alter table public.events add column if not exists visibility text not null default 'tenant';

alter table public.events drop constraint if exists events_visibility_check;
alter table public.events add constraint events_visibility_check check (visibility in ('public','tenant','private'));

-- event_rsvps needs updated_at because the RSVP status is mutable.
alter table public.event_rsvps add column if not exists updated_at timestamptz not null default now();


-- -----------------------------------------------------------------------------
-- 2. Event module tables
-- -----------------------------------------------------------------------------

create table if not exists public.event_attendees (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'registered',
  attended_at timestamptz,
  checked_in_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (event_id, user_id),
  constraint event_attendees_status_check check (status in ('registered','attended','cancelled','no_show'))
);

create index if not exists idx_event_attendees_event_id on public.event_attendees(event_id);
create index if not exists idx_event_attendees_user_id on public.event_attendees(user_id);
create index if not exists idx_event_attendees_checked_in_by on public.event_attendees(checked_in_by);


create table if not exists public.event_feedback (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  rating integer,
  comments text,
  is_public boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (event_id, user_id)
);

create index if not exists idx_event_feedback_event_id on public.event_feedback(event_id);
create index if not exists idx_event_feedback_user_id on public.event_feedback(user_id);


create table if not exists public.event_payment_records (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(12,2) not null,
  currency text not null default 'INR',
  status text not null default 'pending',
  transaction_ref text,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint event_payment_records_status_check check (status in ('pending','completed','failed','refunded'))
);

create index if not exists idx_event_payment_records_event_id on public.event_payment_records(event_id);
create index if not exists idx_event_payment_records_user_id on public.event_payment_records(user_id);


create table if not exists public.event_payment_settings (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  event_id uuid references public.events(id) on delete cascade,
  payment_provider text not null default 'razorpay',
  settings jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, event_id)
);

create index if not exists idx_event_payment_settings_tenant_id on public.event_payment_settings(tenant_id);
create index if not exists idx_event_payment_settings_event_id on public.event_payment_settings(event_id);


create table if not exists public.event_groups (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  event_id uuid not null references public.events(id) on delete cascade,
  group_id uuid not null references public.groups(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, event_id, group_id)
);

create index if not exists idx_event_groups_tenant_id on public.event_groups(tenant_id);
create index if not exists idx_event_groups_event_id on public.event_groups(event_id);
create index if not exists idx_event_groups_group_id on public.event_groups(group_id);


-- -----------------------------------------------------------------------------
-- 3. Enable RLS
-- -----------------------------------------------------------------------------

alter table public.event_attendees enable row level security;
alter table public.event_feedback enable row level security;
alter table public.event_payment_records enable row level security;
alter table public.event_payment_settings enable row level security;
alter table public.event_groups enable row level security;

-- Core tables may already be enabled; this is idempotent.
alter table public.events enable row level security;
alter table public.event_rsvps enable row level security;


-- -----------------------------------------------------------------------------
-- 4. Helper expression for event tenant
-- -----------------------------------------------------------------------------
create or replace function public._event_tenant_id(p_event_id uuid)
returns uuid
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select e.tenant_id
  from public.events e
  where e.id = p_event_id
  limit 1
$$;

revoke all on function public._event_tenant_id(uuid) from public, anon;
grant execute on function public._event_tenant_id(uuid) to authenticated, service_role;


-- -----------------------------------------------------------------------------
-- 5. Tier 1 root: events
-- -----------------------------------------------------------------------------
-- Read: tenant members see public/tenant events; private events limited to admins
-- and the creator. Write: tenant admin or event creator.

drop policy if exists events_select on public.events;
create policy events_select on public.events
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'events') and (
      public.fc_has_active_support_access(tenant_id, 'metadata')
      or public.is_tenant_admin(tenant_id)
      or (
        public.fc_tenant_visible(tenant_id)
        and visibility in ('public','tenant')
      )
      or (
        public.fc_tenant_visible(tenant_id)
        and visibility = 'private'
        and created_by = (select auth.uid() as uid)
      )
    )
  );

drop policy if exists events_insert on public.events;
create policy events_insert on public.events
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'events') and (
      public.is_tenant_admin(tenant_id)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );

drop policy if exists events_update on public.events;
create policy events_update on public.events
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'events') and (
      public.is_tenant_admin(tenant_id)
      or created_by = (select auth.uid() as uid)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'events') and (
      public.is_tenant_admin(tenant_id)
      or created_by = (select auth.uid() as uid)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );

drop policy if exists events_delete on public.events;
create policy events_delete on public.events
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'events') and (
      public.is_tenant_admin(tenant_id)
      or created_by = (select auth.uid() as uid)
      or public.fc_has_active_support_access(tenant_id, 'sensitive')
    )
  );


-- -----------------------------------------------------------------------------
-- 6. Core Tier 2 child: event_rsvps
-- -----------------------------------------------------------------------------

drop policy if exists event_rsvps_select on public.event_rsvps;
create policy event_rsvps_select on public.event_rsvps
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'metadata')
    or public.fc_tenant_visible(public._event_tenant_id(event_id))
  );

comment on policy event_rsvps_select on public.event_rsvps is
'RSVPs are visible to the attendee, tenant admins, and all members of the host tenant.';

drop policy if exists event_rsvps_insert on public.event_rsvps;
create policy event_rsvps_insert on public.event_rsvps
  for insert to authenticated
  with check (
    (user_id = (select auth.uid() as uid) and public.fc_tenant_visible(public._event_tenant_id(event_id)))
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
  );

drop policy if exists event_rsvps_update on public.event_rsvps;
create policy event_rsvps_update on public.event_rsvps
  for update to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
  )
  with check (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
  );

drop policy if exists event_rsvps_delete on public.event_rsvps;
create policy event_rsvps_delete on public.event_rsvps
  for delete to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
  );


-- -----------------------------------------------------------------------------
-- 7. New Tier 2 event children
-- -----------------------------------------------------------------------------

-- event_attendees
drop policy if exists event_attendees_select on public.event_attendees;
create policy event_attendees_select on public.event_attendees
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'metadata')
    or public.fc_tenant_visible(public._event_tenant_id(event_id))
  );

drop policy if exists event_attendees_write on public.event_attendees;
create policy event_attendees_write on public.event_attendees
  for all to authenticated
  using (
    public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
    or (
      exists (
        select 1
        from public.events e
        where e.id = event_attendees.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  )
  with check (
    public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
    or (
      exists (
        select 1
        from public.events e
        where e.id = event_attendees.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );


-- event_feedback
drop policy if exists event_feedback_select on public.event_feedback;
create policy event_feedback_select on public.event_feedback
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'metadata')
    or (
      is_public = true
      and public.fc_tenant_visible(public._event_tenant_id(event_id))
    )
  );

drop policy if exists event_feedback_insert on public.event_feedback;
create policy event_feedback_insert on public.event_feedback
  for insert to authenticated
  with check (
    (user_id = (select auth.uid() as uid) and public.fc_tenant_visible(public._event_tenant_id(event_id)))
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
  );

drop policy if exists event_feedback_update on public.event_feedback;
create policy event_feedback_update on public.event_feedback
  for update to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
  )
  with check (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
  );

drop policy if exists event_feedback_delete on public.event_feedback;
create policy event_feedback_delete on public.event_feedback
  for delete to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
  );


-- event_payment_records
drop policy if exists event_payment_records_select on public.event_payment_records;
create policy event_payment_records_select on public.event_payment_records
  for select to authenticated
  using (
    user_id = (select auth.uid() as uid)
    or public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'metadata')
  );

drop policy if exists event_payment_records_write on public.event_payment_records;
create policy event_payment_records_write on public.event_payment_records
  for all to authenticated
  using (
    public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
    or (
      exists (
        select 1
        from public.events e
        where e.id = event_payment_records.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  )
  with check (
    public.is_tenant_admin(public._event_tenant_id(event_id))
    or public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive')
    or (
      exists (
        select 1
        from public.events e
        where e.id = event_payment_records.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );


-- event_payment_settings (Tier 1 with tenant_id)
drop policy if exists event_payment_settings_select on public.event_payment_settings;
create policy event_payment_settings_select on public.event_payment_settings
  for select to authenticated
  using (
    public.fc_tenant_visible(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'metadata')
  );

drop policy if exists event_payment_settings_write on public.event_payment_settings;
create policy event_payment_settings_write on public.event_payment_settings
  for all to authenticated
  using (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  )
  with check (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
  );


-- event_groups (linking table with tenant_id)
drop policy if exists event_groups_select on public.event_groups;
create policy event_groups_select on public.event_groups
  for select to authenticated
  using (
    public.fc_tenant_visible(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'metadata')
  );

drop policy if exists event_groups_insert on public.event_groups;
create policy event_groups_insert on public.event_groups
  for insert to authenticated
  with check (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
    or (
      exists (
        select 1
        from public.events e
        where e.id = event_groups.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );

drop policy if exists event_groups_update on public.event_groups;
create policy event_groups_update on public.event_groups
  for update to authenticated
  using (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
    or (
      exists (
        select 1
        from public.events e
        where e.id = event_groups.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  )
  with check (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
    or (
      exists (
        select 1
        from public.events e
        where e.id = event_groups.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );

drop policy if exists event_groups_delete on public.event_groups;
create policy event_groups_delete on public.event_groups
  for delete to authenticated
  using (
    public.is_tenant_admin(tenant_id)
    or public.fc_has_active_support_access(tenant_id, 'sensitive')
    or (
      exists (
        select 1
        from public.events e
        where e.id = event_groups.event_id
          and e.created_by = (select auth.uid() as uid)
      )
    )
  );


-- =============================================================================
-- End of V2 Module 004: Events
-- =============================================================================
