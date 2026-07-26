-- Allow ON DELETE SET NULL (and similar FK-driven nullification) on audit tables
-- while keeping audit rows otherwise immutable.
--
-- The strict prevent_audit_modification() trigger blocked any UPDATE/DELETE on
-- public.activity_events. That prevented cleaning up stale test profiles because
-- profiles.id is referenced by activity_events.actor_id with ON DELETE SET NULL,
-- and deleting a profile requires NULLing the child FK column.

CREATE OR REPLACE FUNCTION public.prevent_audit_modification()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  col text;
  changed boolean;
  changed_cols text[] := ARRAY[]::text[];
BEGIN
  IF TG_OP = 'UPDATE' THEN
    FOR col IN
      SELECT a.attname
      FROM pg_attribute a
      WHERE a.attrelid = TG_RELID
        AND a.attnum > 0
        AND NOT a.attisdropped
        AND a.attname NOT IN ('tableoid', 'cmax', 'xmax', 'cmin', 'xmin', 'ctid')
    LOOP
      EXECUTE format('SELECT ($1).%I IS DISTINCT FROM ($2).%I', col, col)
        USING OLD, NEW
        INTO changed;
      IF changed THEN
        changed_cols := array_append(changed_cols, col);
      END IF;
    END LOOP;

    -- Permit FK-driven nullification: only one column changed, it is actor_id,
    -- and it is being set from a non-null value to NULL.
    IF array_length(changed_cols, 1) = 1
       AND changed_cols[1] = 'actor_id'
       AND OLD.actor_id IS NOT NULL
       AND NEW.actor_id IS NULL THEN
      RETURN NEW;
    END IF;
  END IF;

  RAISE EXCEPTION 'Audit table % is immutable: UPDATE and DELETE are not permitted', TG_TABLE_NAME
    USING ERRCODE = 'P0001';
  RETURN NULL;
END;
$$;

NOTIFY pgrst, 'reload schema';
