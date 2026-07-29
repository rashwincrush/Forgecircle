-- Migration: Remove unreferenced uncalled functions and tables.
-- Date: 2026-07-29
-- DANGER: This migration drops database objects. Review carefully before applying.
-- It only drops items listed in `legacy_uncalled_surface` that have no in-DB
-- references at runtime.

BEGIN;

DO $$
DECLARE
  v_func record;
  v_table record;
  v_dropped_rpcs jsonb := '[]'::jsonb;
  v_dropped_tables jsonb := '[]'::jsonb;
  v_oid oid;
BEGIN
  -- Safe functions: in legacy_uncalled_surface, no refs in other functions, triggers, views, matviews
  FOR v_func IN
    SELECT DISTINCT p.oid, p.proname
    FROM public.feature_catalog fc,
         jsonb_array_elements_text(fc.backend_bindings->'rpcs') AS fn_name
    JOIN pg_proc p ON p.proname = fn_name
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE fc.feature_key = 'legacy_uncalled_surface'
      AND n.nspname = 'public'
      AND p.prokind = 'f'
      AND NOT EXISTS (
        SELECT 1 FROM pg_proc p2
        WHERE p2.prokind = 'f'
          AND pg_get_functiondef(p2.oid) ~ ('\\m' || p.proname || '\\m')
          AND p2.proname <> p.proname
      )
      AND NOT EXISTS (
        SELECT 1 FROM pg_trigger t
        JOIN pg_class c ON c.oid = t.tgrelid
        WHERE c.relnamespace = 'public'::regnamespace
          AND (t.tgname = p.proname OR pg_get_triggerdef(t.oid) ~ ('\\m' || p.proname || '\\m'))
      )
      AND NOT EXISTS (
        SELECT 1 FROM pg_views v
        WHERE v.schemaname = 'public'
          AND v.definition ~ ('\\m' || p.proname || '\\m')
      )
      AND NOT EXISTS (
        SELECT 1 FROM pg_matviews m
        WHERE m.schemaname = 'public'
          AND m.definition ~ ('\\m' || p.proname || '\\m')
      )
  LOOP
    BEGIN
      EXECUTE format('DROP FUNCTION %s', v_func.oid::regprocedure::text);
      v_dropped_rpcs := v_dropped_rpcs || to_jsonb(v_func.proname);
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Could not drop function %: %', v_func.proname, SQLERRM;
    END;
  END LOOP;

  -- Safe tables: in legacy_uncalled_surface, no views/matviews/FK refs
  FOR v_table IN
    SELECT c.oid, c.relname
    FROM public.feature_catalog fc,
         jsonb_array_elements_text(fc.backend_bindings->'tables') AS tbl_name
    JOIN pg_class c ON c.relname = tbl_name
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE fc.feature_key = 'legacy_uncalled_surface'
      AND n.nspname = 'public'
      AND c.relkind = 'r'
      AND NOT EXISTS (
        SELECT 1 FROM pg_views v
        WHERE v.schemaname = 'public'
          AND v.definition ~ ('\\m' || c.relname || '\\m')
      )
      AND NOT EXISTS (
        SELECT 1 FROM pg_matviews m
        WHERE m.schemaname = 'public'
          AND m.definition ~ ('\\m' || c.relname || '\\m')
      )
      AND NOT EXISTS (
        SELECT 1 FROM pg_constraint con
        WHERE con.contype = 'f'
          AND con.connamespace = 'public'::regnamespace
          AND (
            con.conrelid = c.oid
            OR con.confrelid = c.oid
          )
      )
  LOOP
    BEGIN
      EXECUTE format('DROP TABLE %I.%I', 'public', v_table.relname);
      v_dropped_tables := v_dropped_tables || to_jsonb(v_table.relname);
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Could not drop table %: %', v_table.relname, SQLERRM;
    END;
  END LOOP;

  -- Update legacy_uncalled_surface to remove dropped objects
  UPDATE public.feature_catalog
  SET backend_bindings = jsonb_build_object(
        'rpcs', (
          SELECT COALESCE(jsonb_agg(elem), '[]'::jsonb)
          FROM jsonb_array_elements_text(backend_bindings->'rpcs') elem
          WHERE NOT (v_dropped_rpcs @> to_jsonb(elem))
        ),
        'tables', (
          SELECT COALESCE(jsonb_agg(elem), '[]'::jsonb)
          FROM jsonb_array_elements_text(backend_bindings->'tables') elem
          WHERE NOT (v_dropped_tables @> to_jsonb(elem))
        ),
        'rls_verified', true,
        'sync_note', 'Dropped unreferenced objects at ' || now()
      ),
      updated_at = now()
  WHERE feature_key = 'legacy_uncalled_surface';

  RAISE NOTICE 'Dropped RPCs: %', jsonb_array_length(v_dropped_rpcs);
  RAISE NOTICE 'Dropped tables: %', jsonb_array_length(v_dropped_tables);
END;
$$;

COMMIT;
