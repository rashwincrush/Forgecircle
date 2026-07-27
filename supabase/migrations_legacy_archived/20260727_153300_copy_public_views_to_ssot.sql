-- Migration: copy_public_views_to_ssot
-- Date: 2026-07-27
-- Purpose: Copy public views that do not yet exist in forgecircle_ssot into
--   forgecircle_ssot so the final schema rename/cutover leaves the new public
--   schema with a complete view surface. Definitions are rewritten from
--   public.<name> to unqualified names that resolve to forgecircle_ssot under
--   the target search_path.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DO $$
DECLARE
  v record;
  v_def text;
  v_done int := 0;
  v_remaining int;
  i int;
  v_failed text[] := ARRAY[]::text[];
BEGIN
  FOR i IN 1..10 LOOP
    v_remaining := 0;

    FOR v IN
      SELECT c.relname AS view_name, pg_get_viewdef(c.oid, true) AS view_def
      FROM pg_class c
      JOIN pg_namespace n ON c.relnamespace = n.oid
      WHERE n.nspname = 'public'
        AND c.relkind = 'v'
        AND NOT EXISTS (
          SELECT 1 FROM pg_class c2
          JOIN pg_namespace n2 ON c2.relnamespace = n2.oid
          WHERE n2.nspname = 'forgecircle_ssot'
            AND c2.relname = c.relname
            AND c2.relkind = 'v'
        )
      ORDER BY c.relname
    LOOP
      v_def := regexp_replace(v.view_def, 'public\.([a-zA-Z_][a-zA-Z0-9_]*)', '\1', 'g');

      BEGIN
        EXECUTE 'CREATE OR REPLACE VIEW forgecircle_ssot.' || quote_ident(v.view_name) || ' AS ' || v_def;
        v_done := v_done + 1;
      EXCEPTION WHEN OTHERS THEN
        v_remaining := v_remaining + 1;
        v_failed := array_append(v_failed, v.view_name || ': ' || SQLERRM);
      END;
    END LOOP;

    RAISE NOTICE 'Pass %: copied % views, % remaining', i, v_done, v_remaining;
    EXIT WHEN v_remaining = 0;
  END LOOP;

  IF array_length(v_failed, 1) > 0 THEN
    RAISE NOTICE 'Views that failed to copy after all passes: %', v_failed;
  END IF;
END $$;
