-- ============================================================================
-- Contact Submissions Table
-- Allows unauthenticated visitors to submit contact form inquiries.
-- Separate from support_tickets (which require auth + approval).
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.contact_submissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  email text NOT NULL,
  role text DEFAULT NULL,
  subject text NOT NULL,
  message text NOT NULL,
  status text NOT NULL DEFAULT 'new',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Index for admin sorting
CREATE INDEX IF NOT EXISTS idx_contact_submissions_status_created
  ON public.contact_submissions (status, created_at DESC);

-- Updated-at trigger
CREATE OR REPLACE FUNCTION public.trg_contact_submissions_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_contact_submissions_updated_at ON public.contact_submissions;
CREATE TRIGGER trg_contact_submissions_updated_at
  BEFORE UPDATE ON public.contact_submissions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_contact_submissions_updated_at();

-- ============================================================================
-- RLS: Allow anonymous INSERT, admin-only SELECT/UPDATE/DELETE
-- ============================================================================
ALTER TABLE public.contact_submissions ENABLE ROW LEVEL SECURITY;

-- Anonymous users can insert (contact form is public)
-- P3 note (DB-004): Intentional anon INSERT for public contact form.
-- Rate limiting is handled at the edge function layer.
-- If abuse occurs, consider adding a CHECK constraint on email format or adding CAPTCHA verification.
DROP POLICY IF EXISTS "contact_submissions_insert_anon" ON public.contact_submissions;
CREATE POLICY "contact_submissions_insert_anon"
  ON public.contact_submissions FOR INSERT
  TO anon, authenticated
  WITH CHECK (true);

-- Only admins can read
DROP POLICY IF EXISTS "contact_submissions_select_admin" ON public.contact_submissions;
CREATE POLICY "contact_submissions_select_admin"
  ON public.contact_submissions FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
      AND p.role IN ('admin', 'super_admin')
    )
  );

-- Only admins can update status
DROP POLICY IF EXISTS "contact_submissions_update_admin" ON public.contact_submissions;
CREATE POLICY "contact_submissions_update_admin"
  ON public.contact_submissions FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
      AND p.role IN ('admin', 'super_admin')
    )
  );

-- Only super_admin can delete
DROP POLICY IF EXISTS "contact_submissions_delete_super" ON public.contact_submissions;
CREATE POLICY "contact_submissions_delete_super"
  ON public.contact_submissions FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
      AND p.role = 'super_admin'
    )
  );

COMMENT ON TABLE public.contact_submissions IS 'Public contact form submissions from unauthenticated visitors. Admin-visible only.';
