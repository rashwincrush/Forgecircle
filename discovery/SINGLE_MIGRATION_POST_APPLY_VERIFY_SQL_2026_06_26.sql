-- Read-only verification: confirm the placement_drives_student_select policy exists.
-- This query selects only from the catalog (pg_policies) and reveals no user data or secrets.

SELECT
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'placement_drives'
  AND policyname = 'placement_drives_student_select';
