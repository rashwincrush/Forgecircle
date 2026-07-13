-- P1 Fix: Complete connections state machine + add RPC wrapper
-- The existing trigger only blocks blocked->* and removed->* (except removed->pending).
-- This migration adds a full transition matrix and an RPC for all status changes
-- so the frontend can stop using direct table updates.

-- 1. Replace the trigger function with a complete transition matrix
CREATE OR REPLACE FUNCTION public.connections_enforce_status_transitions()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public'
AS $$
begin
  IF TG_OP = 'UPDATE' THEN
    -- Same status = no transition, always allow
    IF OLD.status = NEW.status THEN
      RETURN NEW;
    END IF;

    -- blocked is terminal (except admin override — not handled here)
    IF OLD.status = 'blocked' AND NEW.status <> OLD.status THEN
      RAISE EXCEPTION 'Cannot change status once connection is %', OLD.status
        USING ERRCODE = '42501';
    END IF;

    -- removed can only go to pending (reconnect flow)
    IF OLD.status = 'removed' AND NEW.status <> 'pending' THEN
      RAISE EXCEPTION 'Cannot change status once connection is %', OLD.status
        USING ERRCODE = '42501';
    END IF;

    -- pending can go to: accepted, declined, cancelled
    IF OLD.status = 'pending' AND NEW.status NOT IN ('accepted', 'declined', 'cancelled', 'removed') THEN
      RAISE EXCEPTION 'Invalid transition from pending to %', NEW.status
        USING ERRCODE = '23514';
    END IF;

    -- accepted can go to: removed, blocked
    IF OLD.status = 'accepted' AND NEW.status NOT IN ('removed', 'blocked') THEN
      RAISE EXCEPTION 'Invalid transition from accepted to %', NEW.status
        USING ERRCODE = '23514';
    END IF;

    -- declined can go to: pending (re-request), removed
    IF OLD.status = 'declined' AND NEW.status NOT IN ('pending', 'removed') THEN
      RAISE EXCEPTION 'Invalid transition from declined to %', NEW.status
        USING ERRCODE = '23514';
    END IF;

    -- cancelled can go to: pending (re-request), removed
    IF OLD.status = 'cancelled' AND NEW.status NOT IN ('pending', 'removed') THEN
      RAISE EXCEPTION 'Invalid transition from cancelled to %', NEW.status
        USING ERRCODE = '23514';
    END IF;
  END IF;

  RETURN NEW;
end;
$$;

-- Recreate the trigger (drop and recreate to pick up new function body)
DROP TRIGGER IF EXISTS trg_connections_enforce_status_transitions ON public.connections;
CREATE TRIGGER trg_connections_enforce_status_transitions
  BEFORE UPDATE ON public.connections
  FOR EACH ROW
  EXECUTE FUNCTION public.connections_enforce_status_transitions();

-- 2. RPC wrapper for connection status changes
-- Frontend should call this instead of direct table updates
CREATE OR REPLACE FUNCTION public.update_connection_status(
  p_connection_id uuid,
  p_new_status text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
declare
  v_conn record;
begin
  SELECT * INTO v_conn FROM public.connections WHERE id = p_connection_id FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Connection not found: %', p_connection_id
      USING ERRCODE = 'P0002';
  END IF;

  -- Authorization: only requester or recipient can update
  IF auth.uid() IS DISTINCT FROM v_conn.requester_id
     AND auth.uid() IS DISTINCT FROM v_conn.recipient_id
     AND NOT public.is_site_admin() THEN
    RAISE EXCEPTION 'Not authorized to update this connection'
      USING ERRCODE = '42501';
  END IF;

  -- The trigger will enforce valid transitions
  UPDATE public.connections
    SET status = p_new_status, updated_at = now()
    WHERE id = p_connection_id;
end;
$$;

GRANT EXECUTE ON FUNCTION public.update_connection_status(uuid, text) TO authenticated;

COMMENT ON FUNCTION public.update_connection_status(uuid, text) IS
  'RPC wrapper for connection status changes. Enforces authorization (requester/recipient/admin only). Trigger enforces valid state transitions.';
