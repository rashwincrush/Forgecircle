-- ============================================================================
-- FC-P1: Sync is_approved boolean with approval_status enum
-- Finding: #5
-- Risk: is_approved (boolean) and approval_status (enum) can get out of sync.
--        app_profile_is_approved() uses OR logic, so is_approved=true with
--        approval_status='rejected' would still pass.
-- Fix: Add a trigger that keeps is_approved in sync with approval_status.
--      approval_status becomes the single source of truth.
-- Safety: Additive. The trigger only sets is_approved = (approval_status =
--         'approved'). Existing data is backfilled. No data loss.
-- ============================================================================

BEGIN;

-- 1. Backfill existing rows: set is_approved based on approval_status
UPDATE public.profiles
SET is_approved = (approval_status = 'approved')
WHERE is_approved != (approval_status = 'approved');

-- 2. Create trigger function to keep is_approved in sync with approval_status
CREATE OR REPLACE FUNCTION public.sync_is_approved_with_approval_status()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  -- Whenever approval_status changes (or is set on INSERT), sync is_approved
  NEW.is_approved := (NEW.approval_status = 'approved');
  RETURN NEW;
END;
$$;

-- 3. Create the trigger
DROP TRIGGER IF EXISTS trg_sync_approval_status ON public.profiles;
CREATE TRIGGER trg_sync_approval_status
  BEFORE INSERT OR UPDATE OF approval_status ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_is_approved_with_approval_status();

-- 4. Tighten app_profile_is_approved to use AND logic instead of OR
--    Now that they're guaranteed in sync, AND is correct and safer.
--    (If somehow they diverge, both must be true to pass.)
CREATE OR REPLACE FUNCTION public.app_profile_is_approved()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.is_approved = true
      AND p.approval_status = 'approved'::public.profile_approval_status
  );
$$;

COMMENT ON FUNCTION public.app_profile_is_approved() IS
  'FC-P1 fix: Uses AND logic (was OR). is_approved and approval_status are kept in sync by trg_sync_approval_status.';

COMMIT;
