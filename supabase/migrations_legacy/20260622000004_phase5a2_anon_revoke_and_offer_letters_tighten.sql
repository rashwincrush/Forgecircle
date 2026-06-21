-- ============================================================================
-- Phase 5A.2: Revoke anon table privileges and tighten offer_letters policies
-- ============================================================================
-- Purpose:
--   1. Remove all table-level privileges from the anon role on placement-
--      sensitive tables. RLS is the primary defense, but broad table grants
--      to anon are unsafe if a policy is ever disabled or misconfigured.
--   2. Change offer_letters_read_admin from role public to authenticated.
--   3. Restrict offer_letters_read_employer to offer_source = 'employer' so
--      an employer linked to a placement-admin offer cannot see it.
--
-- Tables affected:
--   placement_drives, student_placement_profiles, job_applications,
--   offer_letters, alumni_referrals
--
-- Idempotency: DROP POLICY IF EXISTS / CREATE POLICY guards.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Revoke all anon privileges on placement-sensitive tables
-- ---------------------------------------------------------------------------
REVOKE ALL ON public.placement_drives FROM anon;
REVOKE ALL ON public.student_placement_profiles FROM anon;
REVOKE ALL ON public.placement_eligibility_rules FROM anon;
REVOKE ALL ON public.placement_eligibility_overrides FROM anon;
REVOKE ALL ON public.job_applications FROM anon;
REVOKE ALL ON public.offer_letters FROM anon;
REVOKE ALL ON public.alumni_referrals FROM anon;

-- ---------------------------------------------------------------------------
-- 2. Tighten offer_letters admin read policy to authenticated only
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    DROP POLICY IF EXISTS "offer_letters_read_admin" ON public.offer_letters;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename = 'offer_letters'
          AND policyname = 'offer_letters_read_admin'
    ) THEN
        CREATE POLICY "offer_letters_read_admin"
            ON public.offer_letters
            FOR SELECT
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            );
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 3. Restrict employer read policy to employer-source offers only
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    DROP POLICY IF EXISTS "offer_letters_read_employer" ON public.offer_letters;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename = 'offer_letters'
          AND policyname = 'offer_letters_read_employer'
    ) THEN
        CREATE POLICY "offer_letters_read_employer"
            ON public.offer_letters
            FOR SELECT
            TO authenticated
            USING (
                offer_source = 'employer'::text
                AND (
                    employer_id = auth.uid()
                    OR EXISTS (
                        SELECT 1 FROM public.profiles p
                        WHERE p.id = auth.uid()
                          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                          AND p.approval_status = 'approved'::profile_approval_status
                          AND COALESCE(p.is_deleted, false) = false
                    )
                )
            );
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 4. Rollback notes
-- ---------------------------------------------------------------------------
-- To rollback this migration:
--   -- Re-granting anon privileges is NOT recommended; if required, inspect
--   -- original migrations for the intended grant state.
--   DROP POLICY IF EXISTS "offer_letters_read_admin" ON public.offer_letters;
--   DROP POLICY IF EXISTS "offer_letters_read_employer" ON public.offer_letters;
--
--   Then recreate the original policies from the source migration file.
-- ============================================================================
