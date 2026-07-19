-- =============================================================================
-- ForgeCircle V2 — Module 009: Imports
-- =============================================================================
-- Date: 2026-07-19
-- Project: PROJ-FORGECIRCLE
-- Mode: Blueprint only. Do not apply to production directly.
--
-- Tables:
--   import_batches (Tier 1 root), import_batch_rows (Tier 2 child),
--   csv_import_history.
--
-- RLS rule:
--   - Tier 2 children MUST use EXISTS parent-join; do not trust denormalized
--     tenant_id without parent consistency.
--   - Admin-only write; users can see own import history.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Enums
-- ---------------------------------------------------------------------------

do $$ begin
  create type public.import_status_enum as enum (
    'pending', 'validating', 'processing', 'completed', 'failed', 'cancelled'
  );
exception when duplicate_object then null;
end $$;

-- ---------------------------------------------------------------------------
-- 2. import_batches (Tier 1 tenant root)
-- ---------------------------------------------------------------------------

create table if not exists public.import_batches (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  module_key text not null,
  source text not null,
  original_filename text,
  file_url text,
  status public.import_status_enum not null default 'pending',
  row_count integer,
  processed_count integer not null default 0,
  success_count integer not null default 0,
  error_count integer not null default 0,
  metadata jsonb not null default '{}'::jsonb,
  initiated_by uuid references public.profiles(id),
  started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint import_batches_counts_non_negative check (
    coalesce(row_count, 0) >= 0
    and processed_count >= 0
    and success_count >= 0
    and error_count >= 0
  )
);

create index if not exists idx_import_batches_tenant_id
  on public.import_batches(tenant_id);
create index if not exists idx_import_batches_tenant_status
  on public.import_batches(tenant_id, status);
create index if not exists idx_import_batches_initiated_by
  on public.import_batches(initiated_by);

comment on table public.import_batches is
'Tenant-owned import job root. Tier 1: direct tenant_id. Admin-only write.';

-- ---------------------------------------------------------------------------
-- 3. import_batch_rows (Tier 2 child via parent-join)
-- ---------------------------------------------------------------------------

create table if not exists public.import_batch_rows (
  id uuid primary key default gen_random_uuid(),
  import_batch_id uuid not null references public.import_batches(id) on delete cascade,
  -- Do NOT add tenant_id to this child table and do not trust denormalized copies.
  -- Tenant is always derived from the parent import_batches through RLS EXISTS join.
  row_number integer not null,
  raw_data jsonb not null default '{}'::jsonb,
  normalized_data jsonb,
  status public.import_status_enum not null default 'pending',
  error_messages text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (import_batch_id, row_number)
);

create index if not exists idx_import_batch_rows_import_batch_id
  on public.import_batch_rows(import_batch_id);
create index if not exists idx_import_batch_rows_status
  on public.import_batch_rows(status);

comment on table public.import_batch_rows is
'Child rows of an import batch. Tier 2: inherits tenant via EXISTS join to import_batches. Never trust a denormalized tenant_id on this table.';

-- ---------------------------------------------------------------------------
-- 4. csv_import_history (user-scoped import log)
-- ---------------------------------------------------------------------------

create table if not exists public.csv_import_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  file_name text,
  file_size_bytes integer,
  row_count integer,
  status public.import_status_enum not null default 'pending',
  import_batch_id uuid references public.import_batches(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_csv_import_history_user_id
  on public.csv_import_history(user_id, created_at desc);
create index if not exists idx_csv_import_history_tenant_id
  on public.csv_import_history(tenant_id);
create index if not exists idx_csv_import_history_import_batch_id
  on public.csv_import_history(import_batch_id);

comment on table public.csv_import_history is
'User-visible CSV import history. Users can see own history; tenant/platform admins may see tenant-level.';

-- ---------------------------------------------------------------------------
-- 5. RLS
-- ---------------------------------------------------------------------------

alter table public.import_batches enable row level security;
alter table public.import_batch_rows enable row level security;
alter table public.csv_import_history enable row level security;

-- Tier 1 root: import_batches direct tenant_id. Admin-only write.
drop policy if exists import_batches_select_tenant on public.import_batches;
create policy import_batches_select_tenant on public.import_batches
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'imports')
    and public.fc_tenant_visible(tenant_id)
  );

drop policy if exists import_batches_insert_admin on public.import_batches;
create policy import_batches_insert_admin on public.import_batches
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'imports')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

drop policy if exists import_batches_update_admin on public.import_batches;
create policy import_batches_update_admin on public.import_batches
  for update to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'imports')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  )
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'imports')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

drop policy if exists import_batches_delete_admin on public.import_batches;
create policy import_batches_delete_admin on public.import_batches
  for delete to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'imports')
    and tenant_id = public.current_tenant_id()
    and public.is_tenant_admin(tenant_id)
  );

-- Tier 2 child: import_batch_rows ALWAYS uses EXISTS parent-join.
-- Do NOT write policies using a denormalized tenant_id column on this table.
drop policy if exists import_batch_rows_select_parent_join on public.import_batch_rows;
create policy import_batch_rows_select_parent_join on public.import_batch_rows
  for select to authenticated
  using (
    exists (
      select 1
      from public.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and public.fc_tenant_visible(b.tenant_id)
    )
  );

drop policy if exists import_batch_rows_insert_parent_join on public.import_batch_rows;
create policy import_batch_rows_insert_parent_join on public.import_batch_rows
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and b.tenant_id = public.current_tenant_id()
        and public.is_tenant_admin(b.tenant_id)
    )
  );

drop policy if exists import_batch_rows_update_parent_join on public.import_batch_rows;
create policy import_batch_rows_update_parent_join on public.import_batch_rows
  for update to authenticated
  using (
    exists (
      select 1
      from public.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and b.tenant_id = public.current_tenant_id()
        and public.is_tenant_admin(b.tenant_id)
    )
  )
  with check (
    exists (
      select 1
      from public.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and b.tenant_id = public.current_tenant_id()
        and public.is_tenant_admin(b.tenant_id)
    )
  );

drop policy if exists import_batch_rows_delete_parent_join on public.import_batch_rows;
create policy import_batch_rows_delete_parent_join on public.import_batch_rows
  for delete to authenticated
  using (
    exists (
      select 1
      from public.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and b.tenant_id = public.current_tenant_id()
        and public.is_tenant_admin(b.tenant_id)
    )
  );

-- csv_import_history: users can see own import history.
drop policy if exists csv_import_history_select_own_or_admin on public.csv_import_history;
create policy csv_import_history_select_own_or_admin on public.csv_import_history
  for select to authenticated
  using (
    public.fc_tenant_module_enabled(tenant_id, 'imports')
    and (
      user_id = (select auth.uid() as uid)
      or (tenant_id = public.current_tenant_id() and public.is_tenant_admin(tenant_id))
      or public.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

drop policy if exists csv_import_history_insert_own on public.csv_import_history;
create policy csv_import_history_insert_own on public.csv_import_history
  for insert to authenticated
  with check (
    public.fc_tenant_module_enabled(tenant_id, 'imports')
    and user_id = (select auth.uid() as uid)
    and tenant_id = public.current_tenant_id()
  );

-- =============================================================================
-- End of module 009: Imports
-- =============================================================================
