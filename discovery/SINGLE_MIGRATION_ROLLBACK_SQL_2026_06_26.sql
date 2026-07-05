-- Rollback: only the placement_drives_student_select policy created by this P1 fix.
-- Does not delete data, alter other policies, or touch other tables.

DROP POLICY IF EXISTS "placement_drives_student_select" ON public.placement_drives;
