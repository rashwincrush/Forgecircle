-- ============================================================================
-- P0: Company Audit Trail + Status Transition State Machine
-- Fixes: P0 #2 (no audit trail) + P0 #3 (no state machine)
--
-- Adds 'company' to activity_entity_type enum, creates a trigger that:
--   1. Validates verification_status and relationship_status transitions
--   2. Logs all status changes to activity_events (audit trail)
--
-- State machine rules:
--   verification_status: pending→verified, pending→rejected, verified→pending, rejected→pending
--   relationship_status: prospect→partner, partner→inactive, inactive→partner,
--                         any→blocked, blocked→prospect
-- ============================================================================

-- Step 1: Add 'company' to activity_entity_type enum
ALTER TYPE public.activity_entity_type ADD VALUE IF NOT EXISTS 'company';

-- Step 2: Create the trigger function
CREATE OR REPLACE FUNCTION public.log_company_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor_id uuid;
  v_actor_role text;
  v_changes jsonb := '{}'::jsonb;
  v_old_values jsonb := '{}'::jsonb;
  v_new_values jsonb := '{}'::jsonb;
  v_action_code text;
  v_action_label text;
  v_has_status_change boolean := false;
BEGIN
  -- Get the actor from the session
  v_actor_id := auth.uid();
  IF v_actor_id IS NOT NULL THEN
    SELECT role INTO v_actor_role FROM profiles WHERE id = v_actor_id LIMIT 1;
  END IF;

  -- ─── State machine: verification_status ───
  IF NEW.verification_status IS DISTINCT FROM OLD.verification_status THEN
    v_has_status_change := true;
    v_old_values := v_old_values || jsonb_build_object('verification_status', OLD.verification_status);
    v_new_values := v_new_values || jsonb_build_object('verification_status', NEW.verification_status);

    -- Validate allowed transitions
    IF NOT (
      (OLD.verification_status = 'pending' AND NEW.verification_status IN ('verified', 'rejected'))
      OR (OLD.verification_status = 'verified' AND NEW.verification_status = 'pending')
      OR (OLD.verification_status = 'rejected' AND NEW.verification_status = 'pending')
    ) THEN
      RAISE EXCEPTION 'Invalid verification_status transition: % → %',
        OLD.verification_status, NEW.verification_status
        USING ERRCODE = 'P0003';
    END IF;
  END IF;

  -- ─── State machine: relationship_status ───
  IF NEW.relationship_status IS DISTINCT FROM OLD.relationship_status THEN
    v_has_status_change := true;
    v_old_values := v_old_values || jsonb_build_object('relationship_status', OLD.relationship_status);
    v_new_values := v_new_values || jsonb_build_object('relationship_status', NEW.relationship_status);

    -- Validate allowed transitions
    IF NOT (
      (OLD.relationship_status = 'prospect' AND NEW.relationship_status IN ('partner', 'blocked'))
      OR (OLD.relationship_status = 'partner' AND NEW.relationship_status IN ('inactive', 'blocked'))
      OR (OLD.relationship_status = 'inactive' AND NEW.relationship_status = 'partner')
      OR (OLD.relationship_status = 'blocked' AND NEW.relationship_status = 'prospect')
    ) THEN
      RAISE EXCEPTION 'Invalid relationship_status transition: % → %',
        OLD.relationship_status, NEW.relationship_status
        USING ERRCODE = 'P0003';
    END IF;
  END IF;

  -- ─── Track is_deleted and is_public changes ───
  IF NEW.is_deleted IS DISTINCT FROM OLD.is_deleted THEN
    v_has_status_change := true;
    v_old_values := v_old_values || jsonb_build_object('is_deleted', OLD.is_deleted);
    v_new_values := v_new_values || jsonb_build_object('is_deleted', NEW.is_deleted);
  END IF;

  IF NEW.is_public IS DISTINCT FROM OLD.is_public THEN
    v_has_status_change := true;
    v_old_values := v_old_values || jsonb_build_object('is_public', OLD.is_public);
    v_new_values := v_new_values || jsonb_build_object('is_public', NEW.is_public);
  END IF;

  -- ─── Log to activity_events if any tracked field changed ───
  IF v_has_status_change THEN
    v_action_code := 'company_status_update';
    v_action_label := 'Company status changed: ' || COALESCE(NEW.name, 'Unknown');

    INSERT INTO public.activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, entity_name,
      old_values, new_values, source, metadata
    ) VALUES (
      v_actor_id, v_actor_role, 'placement', v_action_code, v_action_label,
      'company', NEW.id, NEW.name,
      v_old_values, v_new_values, 'trigger',
      jsonb_build_object('company_id', NEW.id, 'company_name', NEW.name)
    );
  END IF;

  RETURN NEW;
END;
$$;

-- Step 3: Attach the trigger to companies table
DROP TRIGGER IF EXISTS trg_company_status_audit ON public.companies;
CREATE TRIGGER trg_company_status_audit
  AFTER UPDATE ON public.companies
  FOR EACH ROW
  EXECUTE FUNCTION public.log_company_status_change();

-- Step 4: Grant execute on the trigger function (trigger functions run as owner)
-- No additional grants needed — trigger functions execute with table owner privileges

-- Step 5: Verify the trigger is active
-- (Run this manually after applying to confirm)
-- SELECT tgname, tgrelid::regclass, tgenabled FROM pg_trigger WHERE tgname = 'trg_company_status_audit';
