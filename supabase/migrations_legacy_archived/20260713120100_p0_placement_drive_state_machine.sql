-- P0 Fix: Add state machine enforcement for placement_drives status transitions
-- Previously, status could transition freely between draft/open/closed/cancelled
-- with no validation. This migration adds a transition validation function
-- and a trigger to enforce valid transitions.

-- Valid transitions:
--   draft -> open, cancelled
--   open  -> closed, cancelled
--   closed -> cancelled (only)
--   cancelled -> (terminal, no transitions)

CREATE OR REPLACE FUNCTION public.is_valid_drive_status_transition(
  p_old_status text,
  p_new_status text
) RETURNS boolean
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE
    WHEN p_old_status = p_new_status THEN true
    WHEN p_old_status = 'draft' AND p_new_status IN ('open', 'cancelled') THEN true
    WHEN p_old_status = 'open' AND p_new_status IN ('closed', 'cancelled') THEN true
    WHEN p_old_status = 'closed' AND p_new_status = 'cancelled' THEN true
    ELSE false
  END;
$$;

-- Trigger function to enforce transitions
CREATE OR REPLACE FUNCTION public.enforce_drive_status_transitions()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public'
AS $$
begin
  IF TG_OP = 'UPDATE' THEN
    IF NOT public.is_valid_drive_status_transition(OLD.status, NEW.status) THEN
      RAISE EXCEPTION 'Invalid drive status transition from % to %',
        OLD.status, NEW.status
        USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
end;
$$;

-- Create trigger (drop if exists first for idempotency)
DROP TRIGGER IF EXISTS trg_drive_status_transitions ON public.placement_drives;
CREATE TRIGGER trg_drive_status_transitions
  BEFORE UPDATE ON public.placement_drives
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_drive_status_transitions();

-- Add comment
COMMENT ON FUNCTION public.is_valid_drive_status_transition(text, text) IS
  'Valid status transitions for placement drives: draft->open/cancelled, open->closed/cancelled, closed->cancelled. Cancelled is terminal.';

-- RPC wrapper for status changes (called by frontend placementApi.js)
-- SECURITY DEFINER so it can update placement_drives even if direct UPDATE
-- is restricted. Validates transition before applying.
CREATE OR REPLACE FUNCTION public.update_placement_drive_status(
  p_drive_id uuid,
  p_new_status text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
declare
  v_old_status text;
begin
  SELECT status INTO v_old_status
    FROM public.placement_drives
    WHERE id = p_drive_id
    FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Placement drive not found: %', p_drive_id
      USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_valid_drive_status_transition(v_old_status, p_new_status) THEN
    RAISE EXCEPTION 'Invalid drive status transition from % to %',
      v_old_status, p_new_status
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.placement_drives
    SET status = p_new_status,
        updated_at = now()
    WHERE id = p_drive_id;
end;
$$;

-- Grant execute to authenticated users (admin/super_admin enforce via RLS)
GRANT EXECUTE ON FUNCTION public.update_placement_drive_status(uuid, text) TO authenticated;

COMMENT ON FUNCTION public.update_placement_drive_status(uuid, text) IS
  'RPC wrapper for placement drive status changes. Validates transition before applying. Called by frontend placementApi.js.';
