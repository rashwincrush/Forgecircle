-- ============================================================================
-- Test Jobs Seed Script
-- ============================================================================
-- Purpose: Create 5 test job postings for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Jobs Created:
-- 1. Senior Engineer - Backend (by employer.verified)
-- 2. Product Manager Internship (by alumni.mentor1)
-- 3. Data Science Role (by employer.unverified)
-- 4. Marketing Coordinator (by alumni.mentor2)
-- 5. Junior Developer (by employer.verified)
--
-- USAGE:
-- Run this script after seeding golden test users
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Job IDs
  v_job1_id UUID;
  v_job2_id UUID;
  v_job3_id UUID;
  v_job4_id UUID;
  v_job5_id UUID;
  
  -- Poster IDs (from golden test users)
  v_employer_verified_id UUID;
  v_alumni_mentor1_id UUID;
  v_employer_unverified_id UUID;
  v_alumni_mentor2_id;
  
  -- Get user IDs from profiles
BEGIN
  RAISE NOTICE '=== Test Jobs Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get user IDs
  SELECT id INTO v_employer_verified_id 
  FROM public.profiles 
  WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  SELECT id INTO v_alumni_mentor1_id 
  FROM public.profiles 
  WHERE email = 'alumni.mentor1.e2e.20260605@alumni-test.local';
  
  SELECT id INTO v_employer_unverified_id 
  FROM public.profiles 
  WHERE email = 'employer.unverified.e2e.20260605@alumni-test.local';
  
  SELECT id INTO v_alumni_mentor2_id 
  FROM public.profiles 
  WHERE email = 'alumni.mentor2.e2e.20260605@alumni-test.local';
  
  IF v_employer_verified_id IS NULL OR v_alumni_mentor1_id IS NULL OR 
     v_employer_unverified_id IS NULL OR v_alumni_mentor2_id IS NULL THEN
    RAISE EXCEPTION 'Required users not found. Please run seed_golden_test_users.sql first.';
  END IF;
  
  -- ============================================================================
  -- Job 1: Senior Engineer - Backend (by employer.verified)
  -- ============================================================================
  
  v_job1_id := gen_random_uuid();
  
  INSERT INTO public.jobs (
    id,
    title,
    company_name,
    location,
    job_type,
    experience_level,
    department,
    industry,
    salary_min,
    salary_max,
    description,
    requirements,
    responsibilities,
    benefits,
    is_remote,
    external_link,
    status,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_job1_id,
    'Senior Engineer - Backend',
    'Verified Company Inc',
    'Chennai',
    'full-time',
    'senior',
    'Engineering',
    'Technology',
    1500000,
    2500000,
    'We are looking for a Senior Backend Engineer to join our team. You will be responsible for designing and implementing scalable backend systems, mentoring junior developers, and collaborating with cross-functional teams to deliver high-quality software solutions.',
    '5+ years of experience in backend development, Strong proficiency in Node.js, Python, or Java, Experience with microservices architecture, Knowledge of database design and optimization, Excellent problem-solving skills, Strong communication and leadership abilities',
    'Design and implement scalable backend systems, Lead technical decisions and architecture, Mentor junior developers, Collaborate with product and frontend teams, Ensure code quality and best practices, Participate in code reviews, Troubleshoot and resolve production issues',
    'Competitive salary, Health insurance, Flexible work hours, Remote work options, Professional development budget, Annual bonus, Stock options',
    true,
    NULL,
    'active',
    v_employer_verified_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Job 1: Senior Engineer - Backend';
  
  -- ============================================================================
  -- Job 2: Product Manager Internship (by alumni.mentor1)
  -- ============================================================================
  
  v_job2_id := gen_random_uuid();
  
  INSERT INTO public.jobs (
    id,
    title,
    company_name,
    location,
    job_type,
    experience_level,
    department,
    industry,
    salary_min,
    salary_max,
    description,
    requirements,
    responsibilities,
    benefits,
    is_remote,
    external_link,
    status,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_job2_id,
    'Product Manager Internship',
    'Tech Corp',
    'Bangalore',
    'internship',
    'entry',
    'Product',
    'Technology',
    25000,
    40000,
    'Join our product team as an intern and gain hands-on experience in product management. You will work closely with senior product managers, conduct market research, analyze user feedback, and contribute to product roadmap decisions.',
    'Currently pursuing MBA or related field, Strong analytical skills, Interest in product management, Excellent communication skills, Basic understanding of technology, Ability to work independently and in teams',
    'Conduct market research and competitive analysis, Gather and analyze user feedback, Assist in creating product requirements, Collaborate with engineering and design teams, Prepare presentations and reports, Support product launch activities',
    'Stipend, Mentorship from senior PMs, Real-world project experience, Networking opportunities, Flexible hours, Certificate of completion',
    true,
    NULL,
    'active',
    v_alumni_mentor1_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Job 2: Product Manager Internship';
  
  -- ============================================================================
  -- Job 3: Data Science Role (by employer.unverified)
  -- ============================================================================
  
  v_job3_id := gen_random_uuid();
  
  INSERT INTO public.jobs (
    id,
    title,
    company_name,
    location,
    job_type,
    experience_level,
    department,
    industry,
    salary_min,
    salary_max,
    description,
    requirements,
    responsibilities,
    benefits,
    is_remote,
    external_link,
    status,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_job3_id,
    'Data Scientist',
    'Unverified Company LLC',
    'Hyderabad',
    'full-time',
    'mid',
    'Data Science',
    'Technology',
    800000,
    1500000,
    'We are seeking a talented Data Scientist to join our growing analytics team. You will work on large-scale data analysis, build machine learning models, and provide actionable insights to drive business decisions.',
    '3+ years of experience in data science, Strong programming skills in Python, Experience with ML frameworks (TensorFlow, PyTorch), Knowledge of statistical analysis, Experience with SQL and big data technologies, Strong problem-solving skills, Good communication skills',
    'Analyze large datasets to identify trends and patterns, Build and deploy machine learning models, Collaborate with data engineering team, Create data visualizations and reports, Present findings to stakeholders, Stay updated with latest ML techniques',
    'Competitive salary, Health benefits, Work from home options, Learning and development budget, Conference attendance, Team outings',
    true,
    NULL,
    'active',
    v_employer_unverified_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Job 3: Data Scientist';
  
  -- ============================================================================
  -- Job 4: Marketing Coordinator (by alumni.mentor2)
  -- ============================================================================
  
  v_job4_id := gen_random_uuid();
  
  INSERT INTO public.jobs (
    id,
    title,
    company_name,
    location,
    job_type,
    experience_level,
    department,
    industry,
    salary_min,
    salary_max,
    description,
    requirements,
    responsibilities,
    benefits,
    is_remote,
    external_link,
    status,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_job4_id,
    'Marketing Coordinator',
    'AI Labs',
    'Mumbai',
    'full-time',
    'entry',
    'Marketing',
    'Technology',
    400000,
    600000,
    'We are looking for a Marketing Coordinator to support our marketing initiatives. You will assist in campaign execution, social media management, content creation, and event coordination.',
    'Bachelor''s degree in Marketing or related field, 1-2 years of experience in marketing, Strong writing and communication skills, Proficiency in social media platforms, Basic knowledge of digital marketing tools, Creative mindset, Ability to multitask',
    'Assist in planning and executing marketing campaigns, Manage social media accounts, Create marketing content and copy, Coordinate marketing events and webinars, Track and report marketing metrics, Support the marketing team in daily activities',
    'Competitive salary, Health insurance, Paid time off, Professional development opportunities, Dynamic work environment',
    false,
    NULL,
    'active',
    v_alumni_mentor2_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Job 4: Marketing Coordinator';
  
  -- ============================================================================
  -- Job 5: Junior Developer (by employer.verified)
  -- ============================================================================
  
  v_job5_id := gen_random_uuid();
  
  INSERT INTO public.jobs (
    id,
    title,
    company_name,
    location,
    job_type,
    experience_level,
    department,
    industry,
    salary_min,
    salary_max,
    description,
    requirements,
    responsibilities,
    benefits,
    is_remote,
    external_link,
    status,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_job5_id,
    'Junior Developer',
    'Verified Company Inc',
    'Chennai',
    'full-time',
    'entry',
    'Engineering',
    'Technology',
    600000,
    900000,
    'We are looking for a passionate Junior Developer to join our engineering team. This is an excellent opportunity for recent graduates to start their career in software development with mentorship from senior engineers.',
    'Bachelor''s degree in Computer Science or related field, Strong programming skills in JavaScript/TypeScript, Knowledge of React or similar frameworks, Understanding of REST APIs, Eagerness to learn and grow, Good problem-solving skills, Team player attitude',
    'Develop and maintain web applications, Collaborate with senior developers on features, Write clean and maintainable code, Participate in code reviews, Debug and fix issues, Learn new technologies and best practices',
    'Competitive salary, Health insurance, Mentorship program, Learning budget, Flexible work hours, Team building activities',
    true,
    NULL,
    'active',
    v_employer_verified_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Job 5: Junior Developer';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Jobs Seed Complete ===';
  RAISE NOTICE 'Total Jobs Created: 5';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
