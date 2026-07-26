-- =============================================================================
-- ForgeCircle forge Schema — Module 009: Imports
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
-- Depends: 000_bootstrap_core.sql,
--          000_rls_baseline.sql,
--          000_catalog_seed.sql,
--          001_module_identity_admin.sql,
--          005_module_jobs_placements.sql,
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
  create type forge.import_status_enum as enum (
    'pending', 'validating', 'processing', 'completed', 'failed', 'cancelled'
  );
exception when duplicate_object then null;
end $$;

-- Expand the enum so the importer processor and legacy status values can be stored.
-- This must run after the type exists; it is idempotent and safe to re-run.
do $$
declare
  v_values text[] := array[
    'dry_run', 'preview', 'rolled_back',
    'inserted', 'updated', 'skipped', 'duplicate', 'error'
  ];
  v_val text;
  v_exists boolean;
begin
  foreach v_val in array v_values loop
    select exists(
      select 1
      from pg_enum e
      join pg_type t on e.enumtypid = t.oid
      where t.typname = 'import_status_enum'
        and e.enumlabel = v_val
    ) into v_exists;
    if not v_exists then
      execute format('alter type forge.import_status_enum add value %L', v_val);
    end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- 2. import_batches (Tier 1 tenant root)
-- ---------------------------------------------------------------------------

create table if not exists forge.import_batches (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  module_key text not null,
  source text not null,
  original_filename text,
  file_url text,
  status forge.import_status_enum not null default 'pending',
  row_count integer,
  processed_count integer not null default 0,
  success_count integer not null default 0,
  error_count integer not null default 0,
  metadata jsonb not null default '{}'::jsonb,
  initiated_by uuid references forge.profiles(id),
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
  on forge.import_batches(tenant_id);
create index if not exists idx_import_batches_tenant_status
  on forge.import_batches(tenant_id, status);
create index if not exists idx_import_batches_initiated_by
  on forge.import_batches(initiated_by);

comment on table forge.import_batches is
'Tenant-owned import job root. Tier 1: direct tenant_id. Admin-only write.';

-- ---------------------------------------------------------------------------
-- 3. import_batch_rows (Tier 2 child via parent-join)
-- ---------------------------------------------------------------------------

create table if not exists forge.import_batch_rows (
  id uuid primary key default gen_random_uuid(),
  import_batch_id uuid not null references forge.import_batches(id) on delete cascade,
  -- Do NOT add tenant_id to this child table and do not trust denormalized copies.
  -- Tenant is always derived from the parent import_batches through RLS EXISTS join.
  row_number integer not null,
  raw_data jsonb not null default '{}'::jsonb,
  normalized_data jsonb,
  status forge.import_status_enum not null default 'pending',
  error_messages text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (import_batch_id, row_number)
);

create index if not exists idx_import_batch_rows_import_batch_id
  on forge.import_batch_rows(import_batch_id);
create index if not exists idx_import_batch_rows_status
  on forge.import_batch_rows(status);

comment on table forge.import_batch_rows is
'Child rows of an import batch. Tier 2: inherits tenant via EXISTS join to import_batches. Never trust a denormalized tenant_id on this table.';

-- ---------------------------------------------------------------------------
-- 4. csv_import_history (user-scoped import log)
-- ---------------------------------------------------------------------------

create table if not exists forge.csv_import_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references forge.profiles(id) on delete cascade,
  tenant_id uuid not null references forge.tenants(id) on delete cascade,
  file_name text,
  file_size_bytes integer,
  row_count integer,
  status forge.import_status_enum not null default 'pending',
  import_batch_id uuid references forge.import_batches(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_csv_import_history_user_id
  on forge.csv_import_history(user_id, created_at desc);
create index if not exists idx_csv_import_history_tenant_id
  on forge.csv_import_history(tenant_id);
create index if not exists idx_csv_import_history_import_batch_id
  on forge.csv_import_history(import_batch_id);

comment on table forge.csv_import_history is
'User-visible CSV import history. Users can see own history; tenant/platform admins may see tenant-level.';

-- ---------------------------------------------------------------------------
-- 5. RLS
-- ---------------------------------------------------------------------------

alter table forge.import_batches enable row level security;
alter table forge.import_batch_rows enable row level security;
alter table forge.csv_import_history enable row level security;

-- Tier 1 root: import_batches direct tenant_id. Admin-only write.
drop policy if exists import_batches_select_tenant on forge.import_batches;
create policy import_batches_select_tenant on forge.import_batches
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'imports')
    and forge.fc_tenant_visible(tenant_id)
  );

drop policy if exists import_batches_insert_admin on forge.import_batches;
create policy import_batches_insert_admin on forge.import_batches
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'imports')
    and tenant_id = forge.current_tenant_id()
    and forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
  );

drop policy if exists import_batches_update_admin on forge.import_batches;
create policy import_batches_update_admin on forge.import_batches
  for update to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'imports')
    and tenant_id = forge.current_tenant_id()
    and forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
  )
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'imports')
    and tenant_id = forge.current_tenant_id()
    and forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
  );

drop policy if exists import_batches_delete_admin on forge.import_batches;
create policy import_batches_delete_admin on forge.import_batches
  for delete to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'imports')
    and tenant_id = forge.current_tenant_id()
    and forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
  );

-- Tier 2 child: import_batch_rows ALWAYS uses EXISTS parent-join.
-- Do NOT write policies using a denormalized tenant_id column on this table.
drop policy if exists import_batch_rows_select_parent_join on forge.import_batch_rows;
create policy import_batch_rows_select_parent_join on forge.import_batch_rows
  for select to authenticated
  using (
    exists (
      select 1
      from forge.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and forge.fc_tenant_visible(b.tenant_id)
    )
  );

drop policy if exists import_batch_rows_insert_parent_join on forge.import_batch_rows;
create policy import_batch_rows_insert_parent_join on forge.import_batch_rows
  for insert to authenticated
  with check (
    exists (
      select 1
      from forge.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and b.tenant_id = forge.current_tenant_id()
        and forge.has_tenant_permission(b.tenant_id, 'tenant.content.moderate')
    )
  );

drop policy if exists import_batch_rows_update_parent_join on forge.import_batch_rows;
create policy import_batch_rows_update_parent_join on forge.import_batch_rows
  for update to authenticated
  using (
    exists (
      select 1
      from forge.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and b.tenant_id = forge.current_tenant_id()
        and forge.has_tenant_permission(b.tenant_id, 'tenant.content.moderate')
    )
  )
  with check (
    exists (
      select 1
      from forge.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and b.tenant_id = forge.current_tenant_id()
        and forge.has_tenant_permission(b.tenant_id, 'tenant.content.moderate')
    )
  );

drop policy if exists import_batch_rows_delete_parent_join on forge.import_batch_rows;
create policy import_batch_rows_delete_parent_join on forge.import_batch_rows
  for delete to authenticated
  using (
    exists (
      select 1
      from forge.import_batches b
      where b.id = import_batch_rows.import_batch_id
        and b.tenant_id = forge.current_tenant_id()
        and forge.has_tenant_permission(b.tenant_id, 'tenant.content.moderate')
    )
  );

-- csv_import_history: users can see own import history.
drop policy if exists csv_import_history_select_own_or_admin on forge.csv_import_history;
create policy csv_import_history_select_own_or_admin on forge.csv_import_history
  for select to authenticated
  using (
    forge.fc_tenant_module_enabled(tenant_id, 'imports')
    and (
      user_id = (select auth.uid() as uid)
      or (tenant_id = forge.current_tenant_id() and forge.has_tenant_permission(tenant_id, 'tenant.content.moderate'))
      or forge.fc_has_active_support_access(tenant_id, 'metadata')
    )
  );

drop policy if exists csv_import_history_insert_own on forge.csv_import_history;
create policy csv_import_history_insert_own on forge.csv_import_history
  for insert to authenticated
  with check (
    forge.fc_tenant_module_enabled(tenant_id, 'imports')
    and user_id = (select auth.uid() as uid)
    and tenant_id = forge.current_tenant_id()
  );

-- ---------------------------------------------------------------------------
-- 6. Helper RPC for column mapping in the import UI
-- ---------------------------------------------------------------------------

create or replace function forge.get_table_columns(table_name text)
returns table (
  column_name text,
  data_type text,
  is_nullable boolean,
  column_default text
)
language plpgsql
stable
security definer
set search_path = 'forge', 'pg_temp'
as $$
declare
  v_allowed_tables text[] := array[
    'profiles', 'events', 'companies', 'jobs',
    'mentee_profiles', 'mentor_profiles', 'student_placement_profiles'
  ];
begin
  if not forge.has_tenant_permission(forge.current_tenant_id(), 'tenant.content.moderate') then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  if $1 is null or not ($1 = any(v_allowed_tables)) then
    raise exception 'Table % is not importable', $1 using errcode = '22023';
  end if;

  return query
  select
    c.column_name::text,
    c.data_type::text,
    (c.is_nullable = 'YES')::boolean,
    c.column_default::text
  from information_schema.columns c
  where c.table_schema = 'forge'
    and c.table_name = $1
  order by c.ordinal_position;
end;
$$;

revoke all on function forge.get_table_columns(text) from anon, public;
grant execute on function forge.get_table_columns(text) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 7. Storage bucket for uploaded CSV files
-- ---------------------------------------------------------------------------

-- Storage schema is managed by Supabase; only create the bucket/policies if the
-- storage tables exist. This keeps the blueprint safe when run outside Supabase.
do $$
begin
  if exists (
    select 1 from information_schema.schemata where schema_name = 'storage'
  ) then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    values (
      'csv_files',
      'csv_files',
      false,
      10485760,
      array[
        'text/csv',
        'application/vnd.ms-excel',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
      ]
    )
    on conflict (id) do update set
      public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

    drop policy if exists "csv_files_upload_admin" on storage.objects;
    create policy "csv_files_upload_admin" on storage.objects
      for insert to authenticated
      with check (
        bucket_id = 'csv_files'
        and forge.has_tenant_permission(forge.current_tenant_id(), 'tenant.content.moderate')
      );

    drop policy if exists "csv_files_select_admin" on storage.objects;
    create policy "csv_files_select_admin" on storage.objects
      for select to authenticated
      using (
        bucket_id = 'csv_files'
        and forge.has_tenant_permission(forge.current_tenant_id(), 'tenant.content.moderate')
      );

    drop policy if exists "csv_files_delete_admin" on storage.objects;
    create policy "csv_files_delete_admin" on storage.objects
      for delete to authenticated
      using (
        bucket_id = 'csv_files'
        and forge.has_tenant_permission(forge.current_tenant_id(), 'tenant.content.moderate')
      );
  end if;
end $$;

-- =============================================================================
-- End of module 009: Imports
-- =============================================================================
