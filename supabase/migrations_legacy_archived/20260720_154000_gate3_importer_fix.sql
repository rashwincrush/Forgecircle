-- ============================================================================
-- Gate 3 Importer Fix
-- Date: 2026-07-18
-- Scope: CSV importer backend/schema P0-P1 fixes
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. Helpers (idempotent, self-contained)
-- ----------------------------------------------------------------------------

-- current_tenant_id() with explicit default-tenant fallback.
-- Mirrors the Gate 1 definition so this migration can run without archived files.
CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public'
AS $$
  SELECT CASE
    WHEN NOT COALESCE(
      (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'),
      false
    )
    THEN '00000000-0000-0000-0000-000000000001'::uuid
    ELSE (
      SELECT tm.tenant_id
      FROM public.tenant_memberships tm
      WHERE tm.user_id = auth.uid()
        AND tm.is_active = true
        AND tm.is_default = true
      LIMIT 1
    )
  END;
$$;

REVOKE EXECUTE ON FUNCTION public.current_tenant_id() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.current_tenant_id() TO authenticated, service_role;

-- Reusable immutability guard. 20260720 created the function but did not attach
-- it to csv_import_history, so we define it here to be safe.
CREATE OR REPLACE FUNCTION public.prevent_audit_modification()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $function$
BEGIN
  RAISE EXCEPTION 'Audit table % is immutable: UPDATE and DELETE are not permitted', TG_TABLE_NAME
    USING ERRCODE = 'P0001';
  RETURN NULL;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.prevent_audit_modification() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.prevent_audit_modification() TO authenticated, service_role;

-- Defensive: 20260720 storage policies call public.is_site_admin(auth.uid()),
-- but the one-arg overload does not exist. Create it so those policies compile.
CREATE OR REPLACE FUNCTION public.is_site_admin(p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'auth', 'extensions'
AS $$
  SELECT public.is_admin(p_user_id);
$$;

REVOKE EXECUTE ON FUNCTION public.is_site_admin(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_site_admin(uuid) TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 1. csv_files storage bucket (idempotent)
-- ----------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'csv_files',
  'csv_files',
  false,
  10485760,
  ARRAY[
    'text/csv',
    'application/vnd.ms-excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  ]
)
ON CONFLICT (id) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 2. Corrected storage policies for csv_files bucket
--    Uses public.is_admin(auth.uid()) (one-arg function exists).
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "csv_files_upload_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_read_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_delete_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_admin_select" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_admin_insert" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_admin_update" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_admin_delete" ON storage.objects;

CREATE POLICY "csv_files_admin_select"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_admin(auth.uid())
  );

CREATE POLICY "csv_files_admin_insert"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'csv_files'
    AND public.is_admin(auth.uid())
  );

CREATE POLICY "csv_files_admin_update"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_admin(auth.uid())
  )
  WITH CHECK (
    bucket_id = 'csv_files'
    AND public.is_admin(auth.uid())
  );

CREATE POLICY "csv_files_admin_delete"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_admin(auth.uid())
  );

-- ----------------------------------------------------------------------------
-- 3. csv_import_history fixes: tenant_id, batch_id, CHECK constraints
-- ----------------------------------------------------------------------------
ALTER TABLE public.csv_import_history
  ADD COLUMN IF NOT EXISTS tenant_id uuid,
  ADD COLUMN IF NOT EXISTS batch_id uuid;

ALTER TABLE public.csv_import_history
  DROP CONSTRAINT IF EXISTS chk_duplicate_strategy,
  DROP CONSTRAINT IF EXISTS chk_validation_mode;

ALTER TABLE public.csv_import_history
  ADD CONSTRAINT chk_duplicate_strategy
    CHECK (duplicate_strategy IN ('skip', 'update', 'error')),
  ADD CONSTRAINT chk_validation_mode
    CHECK (validation_mode IN ('strict', 'lenient', 'preview'));

-- Revoke overly broad authenticated privileges; keep SELECT/INSERT only.
REVOKE ALL ON public.csv_import_history FROM anon, PUBLIC;
GRANT SELECT, INSERT ON public.csv_import_history TO authenticated;
GRANT ALL ON public.csv_import_history TO service_role;

-- ----------------------------------------------------------------------------
-- 4. Tenant_id columns on target tables (nullable, no backfill)
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.companies ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.events ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- ----------------------------------------------------------------------------
-- 5. Import batch tables
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.import_batches (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  csv_import_history_id uuid REFERENCES public.csv_import_history(id) ON DELETE SET NULL,
  tenant_id uuid,
  created_by uuid,
  status text NOT NULL DEFAULT 'pending',
  summary jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT import_batches_status_check
    CHECK (status IN ('pending', 'dry_run', 'preview', 'completed', 'failed', 'rolled_back'))
);

CREATE TABLE IF NOT EXISTS public.import_batch_rows (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  batch_id uuid REFERENCES public.import_batches(id) ON DELETE CASCADE,
  tenant_id uuid,
  source_row_index int NOT NULL,
  raw_data jsonb NOT NULL DEFAULT '{}'::jsonb,
  status text NOT NULL DEFAULT 'pending',
  error_message text,
  target_table text,
  target_id uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT import_batch_rows_status_check
    CHECK (status IN ('pending', 'inserted', 'updated', 'skipped', 'duplicate', 'error', 'preview', 'rolled_back'))
);

-- ----------------------------------------------------------------------------
-- 6. RLS on import tables
-- ----------------------------------------------------------------------------
ALTER TABLE public.csv_import_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.import_batches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.import_batch_rows ENABLE ROW LEVEL SECURITY;

-- csv_import_history: allow creator insert/select and admin tenant-scoped access.
-- tenant_id may be NULL for rows created by the UI before the processor runs.
DROP POLICY IF EXISTS "Import history visible to creator" ON public.csv_import_history;
DROP POLICY IF EXISTS "User can insert import history" ON public.csv_import_history;
DROP POLICY IF EXISTS "csv_import_history_select" ON public.csv_import_history;
DROP POLICY IF EXISTS "csv_import_history_insert" ON public.csv_import_history;

CREATE POLICY "csv_import_history_select" ON public.csv_import_history
  FOR SELECT TO authenticated
  USING (
    (user_id = auth.uid() OR public.is_admin(auth.uid()))
    AND (
      tenant_id IS NULL
      OR tenant_id = public.current_tenant_id()
    )
  );

CREATE POLICY "csv_import_history_insert" ON public.csv_import_history
  FOR INSERT TO authenticated
  WITH CHECK (
    (user_id = auth.uid() OR public.is_admin(auth.uid()))
    AND (
      tenant_id IS NULL
      OR tenant_id = public.current_tenant_id()
    )
  );

-- DELETE-only immutability trigger on csv_import_history.
-- The import processor must UPDATE status, batch_id, and validation_summary.
DROP TRIGGER IF EXISTS csv_import_history_immutable ON public.csv_import_history;
CREATE TRIGGER csv_import_history_immutable
  BEFORE DELETE ON public.csv_import_history
  FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();

-- import_batches / import_batch_rows: admin-only, tenant-scoped.
DROP POLICY IF EXISTS "import_batches_admin_all" ON public.import_batches;
CREATE POLICY "import_batches_admin_all" ON public.import_batches
  FOR ALL TO authenticated
  USING (
    public.is_admin(auth.uid())
    AND tenant_id = public.current_tenant_id()
  )
  WITH CHECK (
    public.is_admin(auth.uid())
    AND tenant_id = public.current_tenant_id()
  );

DROP POLICY IF EXISTS "import_batch_rows_admin_all" ON public.import_batch_rows;
CREATE POLICY "import_batch_rows_admin_all" ON public.import_batch_rows
  FOR ALL TO authenticated
  USING (
    public.is_admin(auth.uid())
    AND tenant_id = public.current_tenant_id()
  )
  WITH CHECK (
    public.is_admin(auth.uid())
    AND tenant_id = public.current_tenant_id()
  );

-- ----------------------------------------------------------------------------
-- 7. Grants
-- ----------------------------------------------------------------------------
GRANT ALL ON public.import_batches TO service_role;
GRANT SELECT, INSERT ON public.import_batches TO authenticated;

GRANT ALL ON public.import_batch_rows TO service_role;
GRANT SELECT, INSERT ON public.import_batch_rows TO authenticated;

-- ----------------------------------------------------------------------------
-- 8. get_table_columns: admin-only + importable allow-list
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_table_columns(p_table_name text)
RETURNS TABLE(
  column_name text,
  data_type text,
  is_nullable boolean,
  column_default text
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $function$
DECLARE
  allowed_tables text[] := ARRAY[
    'profiles',
    'events',
    'companies',
    'jobs',
    'mentee_profiles',
    'mentor_profiles',
    'student_placement_profiles'
  ];
BEGIN
  IF NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  IF p_table_name IS NULL OR NOT (p_table_name = ANY(allowed_tables)) THEN
    RAISE EXCEPTION 'Table % is not importable', p_table_name USING ERRCODE = '22023';
  END IF;

  RETURN QUERY
  SELECT
    c.column_name::text,
    c.data_type::text,
    (c.is_nullable = 'YES')::boolean,
    c.column_default::text
  FROM information_schema.columns c
  WHERE c.table_schema = 'public'
    AND c.table_name = p_table_name
  ORDER BY c.ordinal_position;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.get_table_columns(text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_table_columns(text) TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 9. Refresh PostgREST schema cache
-- ----------------------------------------------------------------------------
NOTIFY pgrst, 'reload schema';
