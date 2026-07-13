-- Rollback: Restore original connections state machine + remove RPC wrapper
DROP FUNCTION IF EXISTS public.update_connection_status(uuid, text);

-- Restore original trigger function (only blocked and removed enforcement)
CREATE OR REPLACE FUNCTION public.connections_enforce_status_transitions()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public'
AS $$
begin
  if tg_op = 'UPDATE' then
    if old.status = 'blocked' and new.status <> old.status then
      raise exception 'Cannot change status once connection is %', old.status
        using errcode = '42501';
    end if;
    if old.status = 'removed' and new.status <> old.status then
      if new.status <> 'pending' then
        raise exception 'Cannot change status once connection is %', old.status
          using errcode = '42501';
      end if;
    end if;
  end if;
  return new;
end;
$$;

DROP TRIGGER IF EXISTS trg_connections_enforce_status_transitions ON public.connections;
CREATE TRIGGER trg_connections_enforce_status_transitions
  BEFORE UPDATE ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION public.connections_enforce_status_transitions();
