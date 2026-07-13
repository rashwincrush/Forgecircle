-- Rollback: Restore original Directory and Events RLS policies

-- 1. Restore profiles_select_directory (without employer block)
DROP POLICY IF EXISTS "profiles_select_directory" ON public.profiles;
CREATE POLICY "profiles_select_directory"
  ON public.profiles
  FOR SELECT TO authenticated
  USING (
    id = auth.uid()
    OR (
      COALESCE(show_in_directory, true) = true
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND (is_approved = true OR approval_status = 'approved')
    )
  );

-- 2. Restore events_select_public_or_owned (without employer block)
DROP POLICY IF EXISTS "events_select_public_or_owned" ON public.events;
CREATE POLICY "events_select_public_or_owned"
  ON public.events
  FOR SELECT TO authenticated
  USING (
    approval_status = 'approved'
    AND COALESCE(is_public, true)
    AND COALESCE(is_published, true)
    OR organizer_id = auth.uid()
  );
