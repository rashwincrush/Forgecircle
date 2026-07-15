-- ============================================================================
-- FC-017 ROLLBACK: Job Application Lifecycle Hardening
-- Date: 2026-07-15
-- Reverses: 20260715_223000_fc017_p1_job_application_lifecycle_hardening.sql
-- ============================================================================

-- P1-1 ROLLBACK: Re-create the leaky policy (NOT recommended — only for emergency rollback)
CREATE POLICY "job_applications_update_applicant" ON "public"."job_applications" FOR UPDATE TO "authenticated"
    USING (("applicant_id" = "auth"."uid"()))
    WITH CHECK (("applicant_id" = "auth"."uid"()));

-- P1-3 ROLLBACK: Re-create the permissive INSERT policy
CREATE POLICY "ja_insert_applicant_v2" ON "public"."job_applications" FOR INSERT TO "authenticated"
    WITH CHECK ((("applicant_id" = ( SELECT "auth"."uid"() AS "uid")) AND "public"."fc_is_fully_approved"(( SELECT "auth"."uid"() AS "uid"))));

-- Note: P1-2 (withdraw_application) and P2-1 (set_application_status) rollback
-- requires re-creating the original function bodies without the fixes.
-- See the baseline schema for the original definitions.
-- These are not included here because re-introducing the bugs is dangerous.
-- If rollback is needed, restore from the baseline schema function definitions.
