-- ============================================================================
-- ROLLBACK: FC-P1 approval status sync
-- ============================================================================

BEGIN;

-- 1. Drop the sync trigger and function
DROP TRIGGER IF EXISTS trg_sync_approval_status ON public.profiles;
DROP FUNCTION IF EXISTS public.sync_is_approved_with_approval_status();

-- 2. Revert app_profile_is_approved to original OR logic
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
      AND (
        p.is_approved = true
        OR p.approval_status = 'approved'::public.profile_approval_status
      )
  );
$$;

-- Note: The backfilled is_approved values are NOT reverted, as they now
-- correctly reflect the approval_status. This is intentional.

COMMIT;
