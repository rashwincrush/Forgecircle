-- Batch 4C-2B: Seed additional E2E test data to close skipped tests
--
-- Prerequisites:
--   - Employer test account exists: employer@test.local (id: 145c2450-bd7d-4e23-a0ba-19a8dd214527)
--   - Alumni test account exists: alumni.dual@test.local (id: 794c944f-7d8b-40e5-9448-43853ea1dafd)
--
-- What this does:
--   1. Creates a quick-link job for the external-apply-safety E2E test
--   2. Creates a job alert for the alumni account so delete-alert test has data
--
-- Safe cleanup criteria: title starts with 'E2E_TEST_' or alert_name starts with 'E2E_TEST_'

DO $$
DECLARE
  v_employer_id uuid := '145c2450-bd7d-4e23-a0ba-19a8dd214527';
  v_alumni_id   uuid := '794c944f-7d8b-40e5-9448-43853ea1dafd';
  v_quick_job_id uuid := gen_random_uuid();
  v_alert_id    uuid := gen_random_uuid();
BEGIN
  -- Step 1: Clean up prior E2E seed state for quick-link job
  DELETE FROM public.job_bookmarks
  WHERE job_id IN (
    SELECT id FROM public.jobs WHERE title LIKE 'E2E_TEST_%'
  );

  DELETE FROM public.job_applications
  WHERE job_id IN (
    SELECT id FROM public.jobs WHERE title LIKE 'E2E_TEST_%'
  );

  DELETE FROM public.jobs WHERE title LIKE 'E2E_TEST_%';

  -- Step 2: Delete prior E2E alerts
  DELETE FROM public.job_alerts WHERE alert_name LIKE 'E2E_TEST_%';

  -- Step 3: Temporarily disable ALL triggers on jobs so we can seed from service_role context
  ALTER TABLE public.jobs DISABLE TRIGGER ALL;

  -- Step 4: Insert a quick-link job (has application_url for external-apply safety test)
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
    application_url,
    education_requirements,
    skills,
    created_at,
    updated_at
  ) VALUES (
    v_quick_job_id,
    'E2E_TEST_QUICK_LINK_JOB',
    'E2E Quick Link Company',
    'Remote',
    'Full-time',
    'E2E test quick-link job for external apply safety test. Safe to delete.',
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
    'https://example.com/apply',
    '{}',
    '{}',
    now(),
    now()
  );

  -- Step 5: Insert an in-app job (no application_url)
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
    gen_random_uuid(),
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

  -- Step 6: Re-enable all triggers
  ALTER TABLE public.jobs ENABLE TRIGGER ALL;

  -- Step 7: Ensure no stale application exists for the alumni + quick-link job combo
  DELETE FROM public.job_applications
  WHERE job_id = v_quick_job_id AND applicant_id = v_alumni_id;

  -- Step 8: Create a fresh application so employer status tests have data
  INSERT INTO public.job_applications (
    job_id, applicant_id, status, created_at, updated_at
  ) VALUES (
    v_quick_job_id, v_alumni_id, 'submitted', now(), now()
  );

  -- Step 9: Ensure no stale bookmark exists
  DELETE FROM public.job_bookmarks
  WHERE job_id = v_quick_job_id AND user_id = v_alumni_id;

  -- Step 10: Create a job alert for the alumni account (for delete-alert test)
  INSERT INTO public.job_alerts (
    id,
    user_id,
    alert_name,
    keywords,
    location,
    job_type,
    experience_level,
    min_salary,
    max_salary,
    frequency,
    is_active,
    created_at,
    updated_at
  ) VALUES (
    v_alert_id,
    v_alumni_id,
    'E2E_TEST_ALERT_DELETE_ME',
    ARRAY['engineer'],
    'Remote',
    'Full-time',
    'mid',
    0,
    1000000,
    'weekly',
    true,
    now(),
    now()
  );

END $$;
