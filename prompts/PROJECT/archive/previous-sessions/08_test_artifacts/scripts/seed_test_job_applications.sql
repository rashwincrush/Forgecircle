-- ============================================================================
-- Test Job Applications Seed Script
-- ============================================================================
-- Purpose: Create 8 test job applications for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Applications Created:
-- - student.approved applies to all 5 jobs (5 applications)
-- - student.pending applies to 3 jobs (3 applications)
-- - Different statuses: pending, accepted, rejected
--
-- USAGE:
-- Run this script after seeding test jobs
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Application IDs
  v_app1_id UUID;
  v_app2_id UUID;
  v_app3_id UUID;
  v_app4_id UUID;
  v_app5_id UUID;
  v_app6_id UUID;
  v_app7_id UUID;
  v_app8_id UUID;
  
  -- Job IDs (from test jobs)
  v_job1_id UUID;
  v_job2_id UUID;
  v_job3_id UUID;
  v_job4_id UUID;
  v_job5_id UUID;
  
  -- Applicant IDs (from golden test users)
  v_student_approved_id UUID;
  v_student_pending_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test Job Applications Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get job IDs
  SELECT id INTO v_job1_id FROM public.jobs WHERE title = 'Senior Engineer - Backend' AND e2e_run_id = v_e2e_run_id;
  SELECT id INTO v_job2_id FROM public.jobs WHERE title = 'Product Manager Internship' AND e2e_run_id = v_e2e_run_id;
  SELECT id INTO v_job3_id FROM public.jobs WHERE title = 'Data Scientist' AND e2e_run_id = v_e2e_run_id;
  SELECT id INTO v_job4_id FROM public.jobs WHERE title = 'Marketing Coordinator' AND e2e_run_id = v_e2e_run_id;
  SELECT id INTO v_job5_id FROM public.jobs WHERE title = 'Junior Developer' AND e2e_run_id = v_e2e_run_id;
  
  -- Get applicant IDs
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_student_pending_id FROM public.profiles WHERE email = 'student.pending.e2e.20260605@alumni-test.local';
  
  IF v_job1_id IS NULL OR v_job2_id IS NULL OR v_job3_id IS NULL OR 
     v_job4_id IS NULL OR v_job5_id IS NULL THEN
    RAISE EXCEPTION 'Required jobs not found. Please run seed_test_jobs.sql first.';
  END IF;
  
  IF v_student_approved_id IS NULL OR v_student_pending_id IS NULL THEN
    RAISE EXCEPTION 'Required users not found. Please run seed_golden_test_users.sql first.';
  END IF;
  
  -- ============================================================================
  -- Student Approved - Applies to all 5 jobs
  -- ============================================================================
  
  -- Application 1: Senior Engineer - Backend (pending)
  v_app1_id := gen_random_uuid();
  
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    cover_letter,
    resume_url,
    applied_at,
    updated_at,
    e2e_run_id
  ) VALUES (
    v_app1_id,
    v_job1_id,
    v_student_approved_id,
    'pending',
    'I am excited to apply for the Senior Backend Engineer position. With my strong background in Node.js and microservices architecture, I believe I would be a great fit for your team. I have 5 years of experience building scalable backend systems and am eager to contribute to your innovative projects.',
    'resumes/e2e/e2e_20260605_golden_001/student_approved_resume.pdf',
    v_timestamp,
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created Application 1: student.approved -> Senior Engineer (pending)';
  
  -- Application 2: Product Manager Internship (accepted)
  v_app2_id := gen_random_uuid();
  
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    cover_letter,
    resume_url,
    applied_at,
    updated_at,
    e2e_run_id
  ) VALUES (
    v_app2_id,
    v_job2_id,
    v_student_approved_id,
    'accepted',
    'As an MBA student with a strong interest in product management, I am thrilled to apply for the Product Manager Internship. My analytical skills and passion for technology make me an ideal candidate. I am eager to learn from your experienced team and contribute to meaningful product decisions.',
    'resumes/e2e/e2e_20260605_golden_001/student_approved_resume.pdf',
    v_timestamp - interval '2 days',
    v_timestamp - interval '1 day',
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created Application 2: student.approved -> Product Manager Internship (accepted)';
  
  -- Application 3: Data Scientist (rejected)
  v_app3_id := gen_random_uuid();
  
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    cover_letter,
    resume_url,
    applied_at,
    updated_at,
    e2e_run_id
  ) VALUES (
    v_app3_id,
    v_job3_id,
    v_student_approved_id,
    'rejected',
    'I am applying for the Data Scientist position with great enthusiasm. My background in Python and machine learning, combined with my experience in statistical analysis, aligns well with your requirements. I am excited about the opportunity to work on large-scale data analysis and ML model deployment.',
    'resumes/e2e/e2e_20260605_golden_001/student_approved_resume.pdf',
    v_timestamp - interval '5 days',
    v_timestamp - interval '3 days',
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created Application 3: student.approved -> Data Scientist (rejected)';
  
  -- Application 4: Marketing Coordinator (pending)
  v_app4_id := gen_random_uuid();
  
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    cover_letter,
    resume_url,
    applied_at,
    updated_at,
    e2e_run_id
  ) VALUES (
    v_app4_id,
    v_job4_id,
    v_student_approved_id,
    'pending',
    'I am writing to express my interest in the Marketing Coordinator position. With my strong communication skills and creative mindset, I am confident in my ability to support your marketing initiatives effectively. I am particularly excited about the opportunity to work with a technology company like AI Labs.',
    'resumes/e2e/e2e_20260605_golden_001/student_approved_resume.pdf',
    v_timestamp,
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created Application 4: student.approved -> Marketing Coordinator (pending)';
  
  -- Application 5: Junior Developer (pending)
  v_app5_id := gen_random_uuid();
  
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    cover_letter,
    resume_url,
    applied_at,
    updated_at,
    e2e_run_id
  ) VALUES (
    v_app5_id,
    v_job5_id,
    v_student_approved_id,
    'pending',
    'As a recent Computer Science graduate, I am excited to apply for the Junior Developer position. My strong programming skills in JavaScript/TypeScript and knowledge of React make me well-suited for this role. I am eager to learn from your senior engineers and contribute to your web applications.',
    'resumes/e2e/e2e_20260605_golden_001/student_approved_resume.pdf',
    v_timestamp,
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created Application 5: student.approved -> Junior Developer (pending)';
  
  -- ============================================================================
  -- Student Pending - Applies to 3 jobs
  -- ============================================================================
  
  -- Application 6: Product Manager Internship (pending)
  v_app6_id := gen_random_uuid();
  
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    cover_letter,
    resume_url,
    applied_at,
    updated_at,
    e2e_run_id
  ) VALUES (
    v_app6_id,
    v_job2_id,
    v_student_pending_id,
    'pending',
    'I am currently pursuing my MBA and am very interested in the Product Manager Internship. My analytical skills and passion for technology make me a strong candidate. I am eager to gain hands-on experience in product management and learn from your experienced team.',
    'resumes/e2e/e2e_20260605_golden_001/student_pending_resume.pdf',
    v_timestamp,
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created Application 6: student.pending -> Product Manager Internship (pending)';
  
  -- Application 7: Marketing Coordinator (pending)
  v_app7_id := gen_random_uuid();
  
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    cover_letter,
    resume_url,
    applied_at,
    updated_at,
    e2e_run_id
  ) VALUES (
    v_app7_id,
    v_job4_id,
    v_student_pending_id,
    'pending',
    'I am applying for the Marketing Coordinator position with great enthusiasm. My strong writing skills and creative approach to marketing make me a good fit for this role. I am excited about the opportunity to work with AI Labs and contribute to your marketing initiatives.',
    'resumes/e2e/e2e_20260605_golden_001/student_pending_resume.pdf',
    v_timestamp,
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created Application 7: student.pending -> Marketing Coordinator (pending)';
  
  -- Application 8: Junior Developer (pending)
  v_app8_id := gen_random_uuid();
  
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    cover_letter,
    resume_url,
    applied_at,
    updated_at,
    e2e_run_id
  ) VALUES (
    v_app8_id,
    v_job5_id,
    v_student_pending_id,
    'pending',
    'As a Mechanical Engineering student with a passion for software development, I am excited to apply for the Junior Developer position. I have been self-learning JavaScript and React and am eager to start my career in software development with mentorship from your senior engineers.',
    'resumes/e2e/e2e_20260605_golden_001/student_pending_resume.pdf',
    v_timestamp,
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created Application 8: student.pending -> Junior Developer (pending)';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Job Applications Seed Complete ===';
  RAISE NOTICE 'Total Applications Created: 8';
  RAISE NOTICE 'student.approved: 5 applications';
  RAISE NOTICE 'student.pending: 3 applications';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
