-- Batch 4C-2A: Seed safe E2E test data for Job Portal
--
-- Prerequisites:
--   - Employer test account exists: employer@test.local (id: 145c2450-bd7d-4e23-a0ba-19a8dd214527)
--   - Alumni test account exists: alumni.dual@test.local (id: 794c944f-7d8b-40e5-9448-43853ea1dafd)
--
-- What this does:
--   1. Removes prior E2E test jobs (by title prefix) and their dependent data
--   2. Creates one fresh in-app job visible to alumni for bookmark + apply tests
--
-- Safe cleanup criteria: title starts with 'E2E_TEST_'

DO $$
DECLARE
  v_employer_id uuid := '145c2450-bd7d-4e23-a0ba-19a8dd214527';
  v_alumni_id   uuid := '794c944f-7d8b-40e5-9448-43853ea1dafd';
  v_job_id      uuid := gen_random_uuid();
BEGIN
  -- Step 0: Verify prerequisite test profiles exist; otherwise skip seeding
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = v_employer_id
  ) OR NOT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = v_alumni_id
  ) THEN
    RAISE NOTICE 'Prerequisite E2E profiles not found; skipping job seed.';
    RETURN;
  END IF;

  -- Step 1: Clean up prior E2E seed state
  DELETE FROM public.job_bookmarks
  WHERE job_id IN (
    SELECT id FROM public.jobs WHERE title LIKE 'E2E_TEST_%'
  );

  DELETE FROM public.job_applications
  WHERE job_id IN (
    SELECT id FROM public.jobs WHERE title LIKE 'E2E_TEST_%'
  );

  DELETE FROM public.jobs WHERE title LIKE 'E2E_TEST_%';

  -- Step 2: Temporarily disable USER triggers on jobs so we can seed from service_role context
  -- (DISABLE TRIGGER ALL would require superuser because it disables system FK triggers.)
  ALTER TABLE public.jobs DISABLE TRIGGER USER;

  -- Step 3: Insert a fresh in-app job (no apply_url / application_url / external_url)
  -- All trigger-populated fields (posted_by, created_by, user_id, logo_url, etc.) are set explicitly.
  INSERT INTO public.jobs (
    id,
    title,
    company_name,
    location,
    job_type,
    description,
    requirements,
    salary_range,
    contact_email,
    contact_name,
    posted_by,
    created_by,
    user_id,
    is_active,
    is_approved,
    is_rejected,
    is_verified,
    status,
    deadline,
    expires_at,
    approval_status,
    reviewed_by,
    reviewed_at,
    education_requirements,
    skills,
    created_at,
    updated_at
  ) VALUES (
    v_job_id,
    'E2E_TEST_IN_APP_JOB_APPLY',
    'E2E Test Company',
    'Remote',
    'Full-time',
    'E2E test job for in-app application flow. Safe to delete.',
    'None — test data only',
    '0 - 0',
    'e2e-test@example.com',
    'E2E Test Contact',
    v_employer_id,
    v_employer_id,
    v_employer_id,
    true,
    true,
    false,
    false,
    'active',
    (now() + interval '30 days'),
    (now() + interval '30 days'),
    'approved',
    v_employer_id,
    now(),
    '{}',
    '{}',
    now(),
    now()
  );

  -- Step 4: Re-enable user triggers
  ALTER TABLE public.jobs ENABLE TRIGGER USER;

  -- Step 5: Ensure no stale application exists for this alumni + job combo
  DELETE FROM public.job_applications
  WHERE job_id = v_job_id AND applicant_id = v_alumni_id;

  -- Step 5b: Create a fresh application so employer status tests have data
  INSERT INTO public.job_applications (
    job_id, applicant_id, status, created_at, updated_at
  ) VALUES (
    v_job_id, v_alumni_id, 'submitted', now(), now()
  );

  -- Step 6: Ensure no stale bookmark exists for this alumni + job combo
  DELETE FROM public.job_bookmarks
  WHERE job_id = v_job_id AND user_id = v_alumni_id;

END $$;
