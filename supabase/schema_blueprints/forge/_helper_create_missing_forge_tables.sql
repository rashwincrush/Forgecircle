-- _helper_create_missing_forge_tables.sql
-- Create forge tables that exist in public but are missing in the forge blueprint.
-- This is a compatibility shim for the local build; it creates columns, primary
-- keys, RLS, and grants. Module-specific files later add policies/triggers/FKs.
SET search_path = forge, public;

DO $$
DECLARE
  rec record;
BEGIN
  FOR rec IN
    SELECT t.table_name
    FROM information_schema.tables t
    WHERE t.table_schema = 'public'
      AND t.table_type = 'BASE TABLE'
      AND t.table_name NOT IN (
        -- Exclude Supabase-managed / system tables that may live in public
        'schema_migrations', 'migrations', 'seed_files', 'pg_stat_statements'
      )
    ORDER BY t.table_name
  LOOP
    -- Skip forge views / matviews that happen to share a name with a public table
    IF EXISTS (
      SELECT 1 FROM pg_class c
      JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'forge' AND c.relname = rec.table_name AND c.relkind NOT IN ('r','p')
    ) THEN
      CONTINUE;
    END IF;

    -- Create table if not already present in forge, copying public structure
    EXECUTE format(
      'CREATE TABLE IF NOT EXISTS forge.%I (LIKE public.%I INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY)',
      rec.table_name, rec.table_name
    );

    -- Add primary key on 'id' if such a column exists and no PK yet
    IF EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'forge' AND table_name = rec.table_name AND column_name = 'id'
    ) AND NOT EXISTS (
      SELECT 1 FROM information_schema.table_constraints
      WHERE table_schema = 'forge' AND table_name = rec.table_name AND constraint_type = 'PRIMARY KEY'
    ) THEN
      EXECUTE format('ALTER TABLE forge.%I ADD PRIMARY KEY (id)', rec.table_name);
    END IF;

    -- Enable RLS
    EXECUTE format('ALTER TABLE forge.%I ENABLE ROW LEVEL SECURITY', rec.table_name);

    -- Grants
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON forge.%I TO authenticated', rec.table_name);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON forge.%I TO service_role', rec.table_name);

    -- Ensure tenant_id column exists (nullable) so later module files can index/foreign-key it
    EXECUTE format('ALTER TABLE forge.%I ADD COLUMN IF NOT EXISTS tenant_id uuid', rec.table_name);

  END LOOP;
END $$;
