-- Migration: update_realtime_publication_after_cutover
-- Date: 2026-07-27
-- Purpose: After the schema rename, the supabase_realtime publication still
--   points to public_legacy.* tables. Re-point it to the new public.* tables
--   so realtime subscriptions continue to work.

DO $$
DECLARE
  v_add text;
  v_drop text;
  v_tables text[];
BEGIN
  SELECT array_agg(quote_ident(pt.tablename)) INTO v_tables
  FROM pg_publication_tables pt
  WHERE pt.pubname = 'supabase_realtime'
    AND pt.schemaname = 'public_legacy';

  IF v_tables IS NOT NULL AND array_length(v_tables, 1) > 0 THEN
    v_add := 'ALTER PUBLICATION supabase_realtime ADD TABLE ' || array_to_string((SELECT array_agg('public.' || t) FROM unnest(v_tables) t), ', ') || ';';
    v_drop := 'ALTER PUBLICATION supabase_realtime DROP TABLE ' || array_to_string((SELECT array_agg('public_legacy.' || t) FROM unnest(v_tables) t), ', ') || ';';

    EXECUTE v_add;
    EXECUTE v_drop;

    RAISE NOTICE 'Updated supabase_realtime publication: added % new public tables, dropped legacy tables', array_length(v_tables, 1);
  ELSE
    RAISE NOTICE 'No public_legacy tables found in supabase_realtime publication';
  END IF;
END $$;
