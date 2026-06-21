-- Rollback helper for ACTIVITY_LOGS_AND_JOB_LEAD_POLICY_FOUNDATION_GATE.
-- Use only if the job-lead model columns must be removed before data depends on them.

begin;

ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_application_management_origin_chk;
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_job_origin_chk;

-- Drop each column with CASCADE so dependent policies/indexes/constraints are removed automatically
ALTER TABLE public.jobs DROP COLUMN IF EXISTS archived_by CASCADE;
ALTER TABLE public.jobs DROP COLUMN IF EXISTS archived_at CASCADE;
ALTER TABLE public.jobs DROP COLUMN IF EXISTS external_apply_url CASCADE;
ALTER TABLE public.jobs DROP COLUMN IF EXISTS application_management_enabled CASCADE;
ALTER TABLE public.jobs DROP COLUMN IF EXISTS employer_owner_id CASCADE;
ALTER TABLE public.jobs DROP COLUMN IF EXISTS job_origin CASCADE;
ALTER TABLE public.jobs DROP COLUMN IF EXISTS raw_job_text CASCADE;
ALTER TABLE public.jobs DROP COLUMN IF EXISTS shared_by_profile_id CASCADE;

DROP FUNCTION IF EXISTS public.app_can_manage_job_applications(uuid, uuid);

commit;
