-- CIRCLE-265: Add rate limiting and spam controls to contact_submissions
-- The anon INSERT policy is intentional (public contact form) but needs abuse controls.

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'contact_submissions_email_check' AND conrelid = 'public.contact_submissions'::regclass) THEN
    ALTER TABLE public.contact_submissions ADD CONSTRAINT contact_submissions_email_check 
      CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'contact_submissions_message_length_check' AND conrelid = 'public.contact_submissions'::regclass) THEN
    ALTER TABLE public.contact_submissions ADD CONSTRAINT contact_submissions_message_length_check
      CHECK (length(message) >= 10 AND length(message) <= 5000);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'contact_submissions_name_length_check' AND conrelid = 'public.contact_submissions'::regclass) THEN
    ALTER TABLE public.contact_submissions ADD CONSTRAINT contact_submissions_name_length_check
      CHECK (length(name) >= 2 AND length(name) <= 200);
  END IF;
END $$;

DROP POLICY IF EXISTS contact_submissions_insert_anon ON public.contact_submissions;
CREATE POLICY contact_submissions_insert_anon ON public.contact_submissions
  FOR INSERT TO anon, authenticated
  WITH CHECK (
    (name IS NOT NULL) AND 
    (email IS NOT NULL) AND 
    (message IS NOT NULL) AND
    public.check_ip_rate_limit('contact_submissions', 5, 60)
  );

CREATE INDEX IF NOT EXISTS idx_contact_submissions_created_at ON public.contact_submissions (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_contact_submissions_email ON public.contact_submissions (email);
