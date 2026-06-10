-- Rollback helper for ACTIVITY_LOGS_AND_JOB_LEAD_POLICY_FOUNDATION_GATE.
-- Use only if the job-lead model columns must be removed before data depends on them.

begin;

ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_application_management_origin_chk;
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_job_origin_chk;

ALTER TABLE public.jobs
  DROP COLUMN IF EXISTS archived_by,
  DROP COLUMN IF EXISTS archived_at,
  DROP COLUMN IF EXISTS external_apply_url,
  DROP COLUMN IF EXISTS application_management_enabled,
  DROP COLUMN IF EXISTS employer_owner_id,
  DROP COLUMN IF EXISTS job_origin,
  DROP COLUMN IF EXISTS raw_job_text,
  DROP COLUMN IF EXISTS shared_by_profile_id;

DROP FUNCTION IF EXISTS public.app_can_manage_job_applications(uuid, uuid);

commit;
