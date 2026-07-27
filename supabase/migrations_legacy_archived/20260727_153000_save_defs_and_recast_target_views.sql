-- Migration: save_defs_and_recast_target_views
-- Date: 2026-07-27
-- Purpose: Before dropping and recreating the target wrapper views so their enum
--   columns expose forgecircle_ssot enum types, save all forgecircle_ssot
--   function definitions. Then drop the views CASCADE and recreate them with
--   explicit ::text::<target_enum> casts.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DROP TABLE IF EXISTS _ssot_function_defs;
CREATE TABLE _ssot_function_defs (
  func_name text,
  identity_args text,
  def text,
  is_created boolean DEFAULT false,
  last_error text
);

INSERT INTO _ssot_function_defs (func_name, identity_args, def)
SELECT p.proname, pg_get_function_identity_arguments(p.oid), pg_get_functiondef(p.oid)
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'forgecircle_ssot'
  AND p.prokind = 'f';

DO $$
DECLARE
  v record;
  cols text;
  view_count int := 0;
  view_failed text[] := ARRAY[]::text[];
BEGIN
  FOR v IN
    SELECT c.relname AS view_name
    FROM pg_class c
    JOIN pg_namespace n ON c.relnamespace = n.oid
    WHERE n.nspname = 'forgecircle_ssot'
      AND c.relkind = 'v'
      AND c.relname IN (
        'admin_bell_notifications','alumni_directory_public','bell_notifications',
        'directory_profiles_base','directory_profiles_public','mentors_directory',
        'placement_funnel_mv','public_profiles_view_v2','v_directory_connection_states',
        'v_mentors_public','v_profiles_directory_card'
      )
  LOOP
    SELECT string_agg(
      CASE
        WHEN col.data_type = 'USER-DEFINED'
          AND col.udt_schema = 'public'
          AND EXISTS (
            SELECT 1 FROM pg_type tt
            JOIN pg_namespace nn ON tt.typnamespace = nn.oid
            WHERE nn.nspname = 'forgecircle_ssot' AND tt.typname = col.udt_name
          )
        THEN quote_ident(col.column_name) || '::text::' || quote_ident('forgecircle_ssot') || '.' || quote_ident(col.udt_name) || ' AS ' || quote_ident(col.column_name)
        ELSE quote_ident(col.column_name)
      END,
      ', ' ORDER BY col.ordinal_position
    )
    INTO cols
    FROM information_schema.columns col
    WHERE col.table_schema = 'forgecircle_ssot' AND col.table_name = v.view_name;

    BEGIN
      EXECUTE 'DROP VIEW IF EXISTS forgecircle_ssot.' || quote_ident(v.view_name) || ' CASCADE';
      EXECUTE 'CREATE VIEW forgecircle_ssot.' || quote_ident(v.view_name) || ' AS SELECT ' || cols || ' FROM public.' || quote_ident(v.view_name);
      view_count := view_count + 1;
    EXCEPTION WHEN OTHERS THEN
      view_failed := array_append(view_failed, v.view_name || ': ' || SQLERRM);
    END;
  END LOOP;

  RAISE NOTICE 'Re-cast % target views. Failed: %', view_count, view_failed;
END $$;
