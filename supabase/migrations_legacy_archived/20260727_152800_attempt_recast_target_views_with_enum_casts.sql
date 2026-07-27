-- Migration: attempt_recast_target_views_with_enum_casts
-- Date: 2026-07-27
-- Purpose: Attempt to re-create the target wrapper views so that enum columns
--   expose forgecircle_ssot enum types instead of the underlying public enum
--   types. This is necessary for functions that return target enum columns
--   sourced from those views.
-- Result: CREATE OR REPLACE VIEW cannot change the column type when dependent
--   functions already reference the view's composite rowtype. A follow-up
--   migration must first drop/recreate dependent functions, then recreate the
--   views with explicit ::text::<target_enum> casts.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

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
      EXECUTE 'CREATE OR REPLACE VIEW forgecircle_ssot.' || quote_ident(v.view_name) || ' AS SELECT ' || cols || ' FROM public.' || quote_ident(v.view_name);
      view_count := view_count + 1;
    EXCEPTION WHEN OTHERS THEN
      view_failed := array_append(view_failed, v.view_name || ': ' || SQLERRM);
    END;
  END LOOP;

  RAISE NOTICE 'Re-cast % target views. Failed: %', view_count, view_failed;
END $$;
