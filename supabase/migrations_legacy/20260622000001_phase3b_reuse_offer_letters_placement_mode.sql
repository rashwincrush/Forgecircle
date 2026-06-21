-- Phase 3B: Extend offer_letters for placement admin reuse
-- Backward-compatible: all columns nullable with safe defaults
-- Existing employer offers continue working unchanged

-- 1. Add offer_source to distinguish employer vs placement admin offers
ALTER TABLE public.offer_letters
  ADD COLUMN IF NOT EXISTS offer_source TEXT NOT NULL DEFAULT 'employer'
  CHECK (offer_source IN ('employer', 'placement_admin'));

-- 2. Add placement-specific offer metadata (all nullable for backward compat)
ALTER TABLE public.offer_letters
  ADD COLUMN IF NOT EXISTS ctc NUMERIC(12,2),
  ADD COLUMN IF NOT EXISTS role TEXT,
  ADD COLUMN IF NOT EXISTS location TEXT,
  ADD COLUMN IF NOT EXISTS joining_date DATE;

-- 3. Add index for efficient filtering by drive (via job_id join) and offer_source
CREATE INDEX IF NOT EXISTS idx_offer_letters_offer_source
  ON public.offer_letters(offer_source);

CREATE INDEX IF NOT EXISTS idx_offer_letters_job_id
  ON public.offer_letters(job_id);

-- 4. Update offer_letters RLS to allow admin/super_admin to SELECT all offers
-- (existing policies already allow applicant and employer; we add admin SELECT)
-- Note: INSERT is handled by RPC (send_offer_letter) which uses SECURITY DEFINER or admin check.
-- We ensure admin can read placement offers for management.

DO $$
BEGIN
  -- Drop and recreate the admin SELECT policy if it exists to ensure consistency
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'offer_letters'
      AND policyname = 'offer_letters_read_admin'
  ) THEN
    DROP POLICY offer_letters_read_admin ON public.offer_letters;
  END IF;

  CREATE POLICY offer_letters_read_admin ON public.offer_letters
    FOR SELECT
    USING (
      EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
      )
    );
END
$$;
