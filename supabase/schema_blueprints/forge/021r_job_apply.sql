-- 021r_job_apply.sql
-- Forge-schema version of job_apply.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.job_apply(
  p_job_id uuid,
  p_resume_path text DEFAULT NULL,
  p_cover_letter text DEFAULT NULL
)
RETURNS forge.job_applications
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_uid             uuid := auth.uid();
  v_role            text;
  v_row             forge.job_applications;
  v_already_applied boolean;
  v_job             record;
  v_rate            jsonb;
BEGIN
  -- 0) Server-side rate limit: 5 job applications per minute
  v_rate := forge.check_rate_limit(auth.uid(), 'job_apply', 5, 60);
  IF NOT (v_rate->>'allowed')::boolean THEN
    RAISE EXCEPTION 'Rate limit exceeded. Max 5 job applications per minute.'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  v_role := forge.get_user_role(v_uid);
  IF v_role NOT IN ('alumni','student') THEN
    RAISE EXCEPTION 'Only alumni and students can apply to jobs'
      USING ERRCODE = '42501';
  END IF;

  IF NOT forge.fc_is_fully_approved(v_uid) THEN
    RAISE EXCEPTION 'Your account is not fully approved to apply for jobs'
      USING ERRCODE = '42501';
  END IF;

  SELECT
    j.id,
    CASE
      WHEN COALESCE(j.apply_url, j.application_url, j.external_apply_url) IS NOT NULL THEN
        CASE
          WHEN j.apply_url IS NOT NULL OR j.application_url IS NOT NULL THEN 'in_app'
          ELSE 'quick_link'
        END
      ELSE NULL
    END AS source_type,
    j.application_url,
    j.external_apply_url AS external_url,
    j.apply_url,
    j.is_rejected,
    j.is_approved,
    j.is_active,
    COALESCE(j.closes_at, j.application_deadline) AS deadline,
    j.closes_at AS expires_at,
    j.status
  INTO v_job
  FROM forge.jobs j
  WHERE j.id = p_job_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.is_rejected, false) = true THEN
    RAISE EXCEPTION 'Job has been rejected'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.is_approved, false) = false THEN
    RAISE EXCEPTION 'Job is not approved'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.is_active IS NOT NULL AND v_job.is_active = false THEN
    RAISE EXCEPTION 'Job is not active'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.status IS NOT NULL AND lower(v_job.status) <> 'active' THEN
    RAISE EXCEPTION 'Job is not open for applications'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.deadline IS NOT NULL AND v_job.deadline < now() THEN
    RAISE EXCEPTION 'Job application deadline has passed'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.expires_at IS NOT NULL AND v_job.expires_at < now() THEN
    RAISE EXCEPTION 'Job has expired'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.source_type = 'quick_link' THEN
    RAISE EXCEPTION 'This job only accepts applications via the employer''s external site'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.application_url, '') <> ''
     OR COALESCE(v_job.external_url, '') <> ''
     OR COALESCE(v_job.apply_url, '') <> '' THEN
    RAISE EXCEPTION 'This job only accepts applications via the employer''s external site'
      USING ERRCODE = 'P0001';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM forge.job_applications ja
    WHERE ja.job_id = p_job_id
      AND ja.user_id = v_uid
  ) INTO v_already_applied;

  IF v_already_applied THEN
    RAISE EXCEPTION 'You have already applied to this job'
      USING ERRCODE = '23505';
  END IF;

  INSERT INTO forge.job_applications (
    job_id,
    user_id,
    resume_url,
    cover_letter
  )
  VALUES (
    p_job_id,
    v_uid,
    p_resume_path,
    NULLIF(p_cover_letter, '')
  )
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

REVOKE ALL ON FUNCTION forge.job_apply(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.job_apply(uuid, text, text) TO authenticated, service_role;
