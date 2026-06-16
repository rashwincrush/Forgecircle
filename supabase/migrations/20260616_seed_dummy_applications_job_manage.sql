-- ============================================================================
-- Production-grade dummy applications for job manage page
-- Target: http://localhost:3000/jobs/77b0ae04-7c54-4207-9e67-5d5cac6cce34/manage
-- ============================================================================
--
-- What this does:
--   1. Ensures 5 realistic alumni applicant profiles exist
--   2. Cleans up any prior DUMMY_ applications for the target job
--   3. Inserts 5 rich job applications spanning the full hiring pipeline:
--      - submitted, under_review, interviewing, offered, rejected
--   4. Each application includes cover letter, internal notes, tags, and timestamps
--
-- Safe cleanup criteria: applicant email domain = @dummy-applicant.local
--
-- Prerequisites:
--   - Job 77b0ae04-7c54-4207-9e67-5d5cac6cce34 exists in public.jobs
--   - Run as service_role or superuser to bypass RLS during seeding

DO $$
DECLARE
  v_job_id          uuid := '77b0ae04-7c54-4207-9e67-5d5cac6cce34';
  v_now             timestamptz := now();
  v_3d_ago          timestamptz := v_now - interval '3 days';
  v_5d_ago          timestamptz := v_now - interval '5 days';
  v_7d_ago          timestamptz := v_now - interval '7 days';
  v_10d_ago         timestamptz := v_now - interval '10 days';
  v_2d_ago          timestamptz := v_now - interval '2 days';

  -- Applicant 1: Submitted (fresh)
  v_app1_id         uuid := 'a1b0ae04-7c54-4207-9e67-5d5cac6cce01';
  v_app1_profile    uuid := 'd1b0ae04-7c54-4207-9e67-5d5cac6cc101';

  -- Applicant 2: Under review
  v_app2_id         uuid := 'a2b0ae04-7c54-4207-9e67-5d5cac6cce02';
  v_app2_profile    uuid := 'd2b0ae04-7c54-4207-9e67-5d5cac6cc102';

  -- Applicant 3: Interviewing (shortlisted)
  v_app3_id         uuid := 'a3b0ae04-7c54-4207-9e67-5d5cac6cce03';
  v_app3_profile    uuid := 'd3b0ae04-7c54-4207-9e67-5d5cac6cc103';

  -- Applicant 4: Offered
  v_app4_id         uuid := 'a4b0ae04-7c54-4207-9e67-5d5cac6cce04';
  v_app4_profile    uuid := 'd4b0ae04-7c54-4207-9e67-5d5cac6cc104';

  -- Applicant 5: Rejected
  v_app5_id         uuid := 'a5b0ae04-7c54-4207-9e67-5d5cac6cce05';
  v_app5_profile    uuid := 'd5b0ae04-7c54-4207-9e67-5d5cac6cc105';

BEGIN
  -- ============================================================================
  -- STEP 1: Clean up prior dummy applications for this job
  -- ============================================================================
  DELETE FROM public.job_applications
  WHERE job_id = v_job_id
    AND applicant_id IN (
      v_app1_profile, v_app2_profile, v_app3_profile, v_app4_profile, v_app5_profile
    );

  -- ============================================================================
  -- STEP 2: Upsert realistic applicant profiles (idempotent)
  -- ============================================================================
  -- Note: We use a fictional email domain so these never collide with real users.
  -- The profiles are marked is_approved = true, role = 'alumni', verified = true.

  INSERT INTO public.profiles (
    id, email, full_name, first_name, last_name, role, is_approved, verified,
    current_company, current_job_title, location, graduation_year, batch_year,
    skills, bio, phone, linkedin_url, avatar_url,
    created_at, updated_at, is_deleted, is_hidden
  ) VALUES
    (
      v_app1_profile, 'priya.sharma@dummy-applicant.local',
      'Priya Sharma', 'Priya', 'Sharma',
      'alumni', true, true,
      'Flipkart', 'Senior Software Engineer', 'Bengaluru, Karnataka',
      2018, 2018,
      '["React", "Node.js", "System Design", "Python", "AWS"]',
      'Full-stack engineer with 5+ years building scalable e-commerce platforms. Passionate about clean architecture and mentoring junior developers.',
      '+91-98765-43201', 'https://linkedin.com/in/priyasharma-dummy',
      'https://ui-avatars.com/api/?name=Priya+Sharma&background=0D8ABC&color=fff',
      v_3d_ago, v_3d_ago, false, false
    ),
    (
      v_app2_profile, 'arjun.mehta@dummy-applicant.local',
      'Arjun Mehta', 'Arjun', 'Mehta',
      'alumni', true, true,
      'Swiggy', 'Product Manager — Growth', 'Bengaluru, Karnataka',
      2017, 2017,
      '["Product Management", "A/B Testing", "SQL", "Data Analytics", "Funnel Optimization"]',
      'Growth PM with 6 years of experience driving user acquisition and retention at consumer-tech startups. Strong data storytelling and cross-functional leadership.',
      '+91-98765-43202', 'https://linkedin.com/in/arjunmehta-dummy',
      'https://ui-avatars.com/api/?name=Arjun+Mehta&background=2E8B57&color=fff',
      v_5d_ago, v_5d_ago, false, false
    ),
    (
      v_app3_profile, 'ananya.iyer@dummy-applicant.local',
      'Ananya Iyer', 'Ananya', 'Iyer',
      'alumni', true, true,
      'Razorpay', 'UX Lead — Design Systems', 'Mumbai, Maharashtra',
      2019, 2019,
      '["Figma", "Design Systems", "React", "Accessibility", "Design Tokens"]',
      'Design systems specialist focused on scaling consistency across multi-product organisations. Advocate for inclusive design and developer handoff automation.',
      '+91-98765-43203', 'https://linkedin.com/in/ananyaiyer-dummy',
      'https://ui-avatars.com/api/?name=Ananya+Iyer&background=8B008B&color=fff',
      v_7d_ago, v_7d_ago, false, false
    ),
    (
      v_app4_profile, 'rohan.verma@dummy-applicant.local',
      'Rohan Verma', 'Rohan', 'Verma',
      'alumni', true, true,
      'Ola Electric', 'Staff Backend Engineer', 'Bengaluru, Karnataka',
      2016, 2016,
      '["Go", "Kubernetes", "Microservices", "Kafka", "Distributed Systems"]',
      'Staff engineer with 8 years of experience building high-throughput distributed systems. Led the migration of a monolith to microservices serving 10M+ daily rides.',
      '+91-98765-43204', 'https://linkedin.com/in/rohanverma-dummy',
      'https://ui-avatars.com/api/?name=Rohan+Verma&background=FF6B35&color=fff',
      v_10d_ago, v_10d_ago, false, false
    ),
    (
      v_app5_profile, 'kavya.nair@dummy-applicant.local',
      'Kavya Nair', 'Kavya', 'Nair',
      'alumni', true, true,
      'Freshworks', 'Customer Success Manager', 'Chennai, Tamil Nadu',
      2020, 2020,
      '["Customer Success", "SaaS", "Account Management", "Data Analysis", "CRM"]',
      'Customer success manager with 4 years of experience managing enterprise SaaS accounts. Track record of reducing churn by 25% through proactive engagement strategies.',
      '+91-98765-43205', 'https://linkedin.com/in/kavyanair-dummy',
      'https://ui-avatars.com/api/?name=Kavya+Nair&background=008080&color=fff',
      v_2d_ago, v_2d_ago, false, false
    )
  ON CONFLICT (id) DO UPDATE SET
    email                 = EXCLUDED.email,
    full_name             = EXCLUDED.full_name,
    first_name            = EXCLUDED.first_name,
    last_name             = EXCLUDED.last_name,
    role                  = EXCLUDED.role,
    is_approved           = EXCLUDED.is_approved,
    verified              = EXCLUDED.verified,
    current_company       = EXCLUDED.current_company,
    current_job_title     = EXCLUDED.current_job_title,
    location              = EXCLUDED.location,
    graduation_year       = EXCLUDED.graduation_year,
    batch_year            = EXCLUDED.batch_year,
    skills                = EXCLUDED.skills,
    bio                   = EXCLUDED.bio,
    phone                 = EXCLUDED.phone,
    linkedin_url          = EXCLUDED.linkedin_url,
    avatar_url            = EXCLUDED.avatar_url,
    updated_at            = v_now,
    is_deleted            = false,
    is_hidden             = false;

  -- ============================================================================
  -- STEP 3: Insert production-grade dummy applications
  -- ============================================================================

  INSERT INTO public.job_applications (
    id, job_id, applicant_id, status,
    cover_letter, resume_url,
    rejection_reason, employer_internal_notes,
    tags, interview_scheduled_at, interview_notes,
    last_status_changed_at, status_changed_by,
    created_at, updated_at
  ) VALUES
    -- App 1: Submitted (fresh application, 3 days ago)
    (
      v_app1_id, v_job_id, v_app1_profile, 'submitted',
      E'Dear Hiring Manager,\n\nI am writing to express my strong interest in the Senior Software Engineer position. With over five years of experience building scalable systems at Flipkart, I have led initiatives that improved checkout latency by 40% and mentored a team of four junior engineers.\n\nMy expertise spans React, Node.js, Python, and cloud infrastructure on AWS. I am particularly drawn to this role because of the emphasis on distributed systems and the opportunity to contribute to open-source tooling.\n\nI would welcome the opportunity to discuss how my background in e-commerce platform engineering can add value to your team.\n\nWarm regards,\nPriya Sharma',
      NULL,
      NULL,
      E'Auto-screen: passed.\nSource: LinkedIn referral.\nInitial impression: strong resume, relevant YOE.',
      ARRAY['referral', 'strong-resume', 'auto-pass'],
      NULL,
      NULL,
      v_3d_ago,
      NULL,
      v_3d_ago, v_3d_ago
    ),
    -- App 2: Under review (5 days ago, moved to review 2 days ago)
    (
      v_app2_id, v_job_id, v_app2_profile, 'under_review',
      E'Hello,\n\nI am excited to apply for the Product Manager — Growth role. Over the past six years, I have driven user acquisition and retention strategies that resulted in a 3x increase in monthly active users at Swiggy.\n\nI specialise in A/B testing, cohort analysis, and building viral growth loops. My approach combines quantitative rigour with deep user empathy, and I have a proven track record of shipping features that move key metrics by 10% or more.\n\nI am eager to bring my growth expertise to your platform and would love to discuss how we can accelerate user adoption together.\n\nBest,\nArjun Mehta',
      NULL,
      NULL,
      E'Reviewed by hiring manager on ' || (v_now - interval '2 days')::date || E'.\nComments: Good PM fundamentals. Need to validate data-fluency in technical interview.\nNext step: schedule case-study round.',
      ARRAY['hiring-manager-reviewed', 'case-study-pending', 'growth-expert'],
      NULL,
      NULL,
      v_2d_ago,
      NULL,
      v_5d_ago, v_2d_ago
    ),
    -- App 3: Interviewing (shortlisted, 7 days ago, interview scheduled tomorrow)
    (
      v_app3_id, v_job_id, v_app3_profile, 'interviewing',
      E'Dear Team,\n\nAs a design systems lead at Razorpay, I have built and maintained component libraries that serve 30+ product teams across payments, capital, and payroll. I am passionate about creating accessible, token-based design systems that scale without sacrificing product expression.\n\nMy technical toolkit includes Figma auto-layout, React, Tailwind CSS, and Style Dictionary. I have also established design QA workflows and developer handoff automation that reduced design-dev friction by 50%.\n\nI am excited about the opportunity to bring system-thinking and cross-platform consistency to your design organisation.\n\nSincerely,\nAnanya Iyer',
      NULL,
      NULL,
      E'Panel interview scheduled for ' || (v_now + interval '1 day')::date || E' at 14:00 IST.\nInterviewers: Design Director + Frontend Lead + PM.\nFocus areas: system architecture, accessibility roadmap, stakeholder management.\nCandidate portfolio reviewed — excellent case studies.',
      ARRAY['panel-interview', 'portfolio-strong', 'design-lead'],
      v_now + interval '1 day',
      E'Panel round (3 interviewers). Case-study presentation + whiteboarding session.',
      v_now - interval '1 day',
      NULL,
      v_7d_ago, v_now - interval '1 day'
    ),
    -- App 4: Offered (10 days ago, offer sent 1 day ago)
    (
      v_app4_id, v_job_id, v_app4_profile, 'offered',
      E'Dear Hiring Team,\n\nI am applying for the Staff Backend Engineer position. At Ola Electric, I architected and led the migration of our core ride-matching monolith to a microservices ecosystem handling 10M+ daily transactions with 99.99% availability.\n\nMy technical depth spans Go, Kubernetes, Kafka, and distributed systems design. I am passionate about building resilient infrastructure and have a strong record of reducing MTTR by 60% through observability investments and runbook automation.\n\nI am particularly excited about the scale challenges this role presents and would welcome the chance to contribute to your platform''s next phase of growth.\n\nRegards,\nRohan Verma',
      NULL,
      NULL,
      E'OFFER SENT on ' || (v_now - interval '1 day')::date || E'.\nCompensation: approved at upper band.\nStart date preference: 45 days (current notice period).\nHR follow-up: send welcome kit and onboarding calendar.\nReference checks: completed — glowing feedback from former manager.',
      ARRAY['offer-sent', 'upper-band', 'reference-cleared', 'notice-45d'],
      v_now - interval '3 days',
      E'Final round: system design (distributed task scheduler) + culture fit. Cleared with high bar.',
      v_now - interval '1 day',
      NULL,
      v_10d_ago, v_now - interval '1 day'
    ),
    -- App 5: Rejected (2 days ago, rejected today with feedback)
    (
      v_app5_id, v_job_id, v_app5_profile, 'rejected',
      E'Hi,\n\nI am enthusiastic about the Customer Success Manager opportunity. In my current role at Freshworks, I manage a portfolio of 25 enterprise accounts with a combined ARR of $3M+, achieving a 120% net revenue retention rate.\n\nI specialise in churn prediction, proactive health scoring, and executive business reviews that align customer goals with product roadmaps. I am confident that my SaaS experience and data-driven approach to customer success will make me a strong addition to your team.\n\nThank you for considering my application.\n\nBest,\nKavya Nair',
      NULL,
      E'Thank you for your interest. While your SaaS experience is impressive, we have decided to move forward with candidates who have specific exposure to B2B marketplace customer success models. We encourage you to apply again in 6–12 months as we expand our enterprise vertical.',
      E'Rejected after screening call.\nReason: vertical mismatch (B2B marketplace CS experience preferred).\nSentiment: positive — encouraged re-application in 6–12 months.\nAction: add to talent pool for future openings.',
      ARRAY['screening-reject', 'talent-pool', 'vertical-mismatch'],
      NULL,
      NULL,
      v_now - interval '4 hours',
      NULL,
      v_2d_ago, v_now - interval '4 hours'
    );

  -- ============================================================================
  -- STEP 4: Verification summary
  -- ============================================================================
  RAISE NOTICE 'Dummy applications seeded for job %', v_job_id;
  RAISE NOTICE '  -> Priya Sharma    (submitted)';
  RAISE NOTICE '  -> Arjun Mehta     (under_review)';
  RAISE NOTICE '  -> Ananya Iyer     (interviewing)';
  RAISE NOTICE '  -> Rohan Verma     (offered)';
  RAISE NOTICE '  -> Kavya Nair      (rejected)';

END $$;
