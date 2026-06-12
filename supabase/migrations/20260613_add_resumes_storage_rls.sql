-- Add missing storage RLS policies for resumes bucket
-- These policies exist in schema.sql but were not applied to the remote database.
-- Without them, authenticated users cannot upload resumes (required for in-app job applications).

DROP POLICY IF EXISTS "Anyone can upload resumes" ON storage.objects;
DROP POLICY IF EXISTS "Only owners can delete resumes" ON storage.objects;
DROP POLICY IF EXISTS "Only owners can update resumes" ON storage.objects;
DROP POLICY IF EXISTS "allow_controlled_resume_reads" ON storage.objects;
DROP POLICY IF EXISTS "resumes_read_owner_private" ON storage.objects;

CREATE POLICY "Anyone can upload resumes" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'resumes' AND auth.role() = 'authenticated');

CREATE POLICY "Only owners can delete resumes" ON storage.objects
  FOR DELETE USING (bucket_id = 'resumes' AND auth.uid() = owner);

CREATE POLICY "Only owners can update resumes" ON storage.objects
  FOR UPDATE USING (bucket_id = 'resumes' AND auth.uid() = owner);

CREATE POLICY "allow_controlled_resume_reads" ON storage.objects
  FOR SELECT USING (bucket_id = 'resumes' AND public.can_read_resume(name));

CREATE POLICY "resumes_read_owner_private" ON storage.objects
  FOR SELECT TO authenticated USING (bucket_id = 'resumes' AND owner = auth.uid());
