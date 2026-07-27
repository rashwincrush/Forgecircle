-- Migration: unqualify_forgecircle_ssot_function_refs
-- Date: 2026-07-27
-- Purpose: Remove explicit `forgecircle_ssot.` schema qualifiers from inside target
--   function bodies so they resolve through search_path both before cutover
--   (forgecircle_ssot first) and after cutover (public first). The CREATE header
--   is protected so functions are recreated in the same schema.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DO $$
DECLARE
  rec record;
  v_def text;
BEGIN
  FOR rec IN
    SELECT p.oid AS fn_oid
    FROM pg_proc p
    JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'forgecircle_ssot'
      AND p.prokind = 'f'
  LOOP
    v_def := pg_get_functiondef(rec.fn_oid);
    -- Protect schema-qualified function name in the CREATE header
    v_def := regexp_replace(v_def, '^(CREATE\s+OR\s+REPLACE\s+FUNCTION\s+)forgecircle_ssot[.]', '\1__FN_SCHEMA__', 'n');
    -- Unqualify all remaining forgecircle_ssot. references in the body
    v_def := replace(v_def, 'forgecircle_ssot.', '');
    -- Restore the header schema qualification
    v_def := replace(v_def, '__FN_SCHEMA__', 'forgecircle_ssot.');
    EXECUTE v_def;
  END LOOP;
END $$;
