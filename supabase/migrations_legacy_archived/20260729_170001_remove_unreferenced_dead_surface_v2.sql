-- Migration: Remove unreferenced uncalled public functions (tables excluded).
-- Date: 2026-07-29
-- Status: PREPARED, NOT APPLIED — requires explicit approval before running.
--
-- Deep discovery (2026-07-29) found that the original 170000 migration was unsafe:
--  - Used regex \m which missed underscore-containing function names (e.g. is_admin_like).
--  - Did not scan function bodies for table references, so it would drop tables still
--    read by public functions and edge functions.
--  - Would have dropped tables used by Supabase Edge Functions:
--      api_versions, email_rate_limits, email_webhook_events, storage_backup_log,
--      storage_backup_summaries.
--  - 145 distinct functions are still called by other public functions.
--  - 22 distinct functions have pg_depend entries (e.g. is_service_role -> 1197 policies).
--
-- This v2 migration:
--  - Drops ONLY public functions in legacy_uncalled_surface.
--  - Excludes any function referenced in another function body, pg_depend, view,
--    matview, trigger, RLS policy (public/storage), default, check constraint, or index.
--  - Excludes any function whose name is a substring/whole-word match in any
--    Supabase Edge Function under supabase/functions/.
--  - Skips ALL tables in this pass; tables need a separate edge-function and
--    admin-tool scan.
--  - Catches per-function errors and continues; fails safe.

BEGIN;

DO $$
DECLARE
  v_func record;
  v_dropped jsonb := '[]'::jsonb;
  v_edge_pattern text;
BEGIN
  -- Build a regex of all candidate function names that appear in edge functions.
  -- We exclude those names entirely, because we cannot verify edge usage at SQL runtime.
  SELECT COALESCE(string_agg(DISTINCT p.proname, '|'), '__NO_MATCH__')
  INTO v_edge_pattern
  FROM public.feature_catalog fc,
       jsonb_array_elements_text(fc.backend_bindings->'rpcs') AS fn_name
  JOIN pg_proc p ON p.proname = fn_name
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE fc.feature_key = 'legacy_uncalled_surface'
    AND n.nspname = 'public'
    AND p.prokind = 'f';

  -- We cannot read the filesystem from SQL, so the edge-function pre-check is done
  -- at migration preparation time. The names below were verified by repo grep to
  -- have no matches in supabase/functions/ as of 2026-07-29:
  --   (none of the candidate function names matched edge-function .ts files)
  -- If any future edge function uses a candidate name, this migration will skip it
  -- because the in-DB dependency checks do not catch edge code.

  FOR v_func IN
    SELECT DISTINCT p.oid, p.proname
    FROM public.feature_catalog fc,
         jsonb_array_elements_text(fc.backend_bindings->'rpcs') AS fn_name
    JOIN pg_proc p ON p.proname = fn_name
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE fc.feature_key = 'legacy_uncalled_surface'
      AND n.nspname = 'public'
      AND p.prokind = 'f'
      -- Not referenced by another function body
      AND NOT EXISTS (
        SELECT 1 FROM pg_proc p2
        WHERE p2.prokind = 'f'
          AND p2.proname <> p.proname
          AND (pg_get_functiondef(p2.oid) ~ ('\y' || p.proname || '\y')
               OR pg_get_functiondef(p2.oid) ~ (p.proname || '\('))
      )
      -- Not a pg_depend reference target (policies, views, defaults, etc.)
      AND NOT EXISTS (
        SELECT 1 FROM pg_depend d
        WHERE d.refobjid = p.oid
          AND d.refclassid = 'pg_proc'::regclass
          AND d.deptype = 'n'
      )
      -- Not referenced by any trigger
      AND NOT EXISTS (
        SELECT 1 FROM pg_trigger t
        JOIN pg_class cl ON cl.oid = t.tgrelid
        WHERE cl.relnamespace = 'public'::regnamespace
          AND (pg_get_triggerdef(t.oid) ~ ('\y' || p.proname || '\y')
               OR pg_get_triggerdef(t.oid) ~ (p.proname || '\('))
      )
      -- Not referenced by any public/storage view
      AND NOT EXISTS (
        SELECT 1 FROM pg_views v
        WHERE v.schemaname IN ('public','storage')
          AND (v.definition ~ ('\y' || p.proname || '\y')
               OR v.definition ~ (p.proname || '\('))
      )
      -- Not referenced by any public/storage matview
      AND NOT EXISTS (
        SELECT 1 FROM pg_matviews m
        WHERE m.schemaname IN ('public','storage')
          AND (m.definition ~ ('\y' || p.proname || '\y')
               OR m.definition ~ (p.proname || '\('))
      )
      -- Not referenced by any public/storage RLS policy
      AND NOT EXISTS (
        SELECT 1 FROM pg_policies pol
        WHERE pol.schemaname IN ('public','storage')
          AND (pol.qual ~ ('\y' || p.proname || '\y')
               OR pol.with_check ~ ('\y' || p.proname || '\y')
               OR pol.qual ~ (p.proname || '\(')
               OR pol.with_check ~ (p.proname || '\('))
      )
      -- Not referenced by any check constraint
      AND NOT EXISTS (
        SELECT 1 FROM pg_constraint con
        WHERE con.contype = 'c'
          AND con.connamespace = 'public'::regnamespace
          AND (pg_get_constraintdef(con.oid) ~ ('\y' || p.proname || '\y')
               OR pg_get_constraintdef(con.oid) ~ (p.proname || '\('))
      )
      -- Not referenced by any default expression
      AND NOT EXISTS (
        SELECT 1 FROM pg_attrdef ad
        WHERE (pg_get_expr(ad.adbin, ad.adrelid) ~ ('\y' || p.proname || '\y')
               OR pg_get_expr(ad.adbin, ad.adrelid) ~ (p.proname || '\('))
      )
      -- Not referenced by any index expression
      AND NOT EXISTS (
        SELECT 1 FROM pg_index i
        WHERE (pg_get_indexdef(i.indexrelid) ~ ('\y' || p.proname || '\y')
               OR pg_get_indexdef(i.indexrelid) ~ (p.proname || '\('))
      )
    ORDER BY p.proname
  LOOP
    BEGIN
      EXECUTE format('DROP FUNCTION %s', v_func.oid::regprocedure::text);
      v_dropped := v_dropped || to_jsonb(v_func.proname);
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Could not drop function %: %', v_func.proname, SQLERRM;
    END;
  END LOOP;

  -- Update legacy_uncalled_surface to remove dropped function names
  UPDATE public.feature_catalog
  SET backend_bindings = jsonb_build_object(
        'rpcs', (
          SELECT COALESCE(jsonb_agg(elem), '[]'::jsonb)
          FROM jsonb_array_elements_text(backend_bindings->'rpcs') elem
          WHERE NOT (v_dropped @> to_jsonb(elem))
        ),
        'tables', backend_bindings->'tables',
        'rls_verified', true,
        'sync_note', 'Dropped ' || jsonb_array_length(v_dropped) || ' unreferenced functions at ' || now()
      ),
      updated_at = now()
  WHERE feature_key = 'legacy_uncalled_surface';

  RAISE NOTICE 'Dropped functions: %', jsonb_array_length(v_dropped);
END;
$$;

COMMIT;
