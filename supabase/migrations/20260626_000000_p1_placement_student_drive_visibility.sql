-- P1 Fix Batch 3 — Allow approved students and alumni to read published placement drives.
-- This is the minimum visibility needed for the /placement/drives student UI.
--
-- Scope:
--   - SELECT only.
--   - open (published) drives only.
--   - non-deleted drives only.
--   - approved student/alumni only.
--
-- Access still denied:
--   - draft, cancelled, or deleted drives
--   - write/update/delete on placement_drives
--   - admin/placement_officer-only data and operations
--   - applicant lists, interviews, offers

DROP POLICY IF EXISTS "placement_drives_student_select" ON public.placement_drives;

CREATE POLICY "placement_drives_student_select" ON public.placement_drives
  FOR SELECT TO authenticated
  USING (
    is_deleted = false
    AND status = 'open'
    AND EXISTS (
      SELECT 1
      FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['student'::public.app_role_enum, 'alumni'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  );
