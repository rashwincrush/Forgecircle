-- Rollback: contact_submissions table
DROP POLICY IF EXISTS "contact_submissions_delete_super" ON public.contact_submissions;
DROP POLICY IF EXISTS "contact_submissions_update_admin" ON public.contact_submissions;
DROP POLICY IF EXISTS "contact_submissions_select_admin" ON public.contact_submissions;
DROP POLICY IF EXISTS "contact_submissions_insert_anon" ON public.contact_submissions;
DROP TRIGGER IF EXISTS trg_contact_submissions_updated_at ON public.contact_submissions;
DROP FUNCTION IF EXISTS public.trg_contact_submissions_updated_at();
DROP INDEX IF EXISTS idx_contact_submissions_status_created;
DROP TABLE IF EXISTS public.contact_submissions;
