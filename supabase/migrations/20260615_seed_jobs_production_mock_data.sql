-- Batch 4C-2C: Seed production-quality mock jobs for E2E visual testing & demo
--
-- Prerequisites:
--   - Employer test account: employer@test.local (id: 145c2450-bd7d-4e23-a0ba-19a8dd214527)
--   - Alumni test account: alumni.dual@test.local (id: 794c944f-7d8b-40e5-9448-43853ea1dafd)
--
-- What this does:
--   1. Cleans up prior MOCK_ demo jobs (leaves E2E_TEST_ jobs untouched)
--   2. Inserts 10 realistic, varied job postings covering:
--      - Multiple job types (Full-time, Internship, Contract, Part-time)
--      - Multiple locations (Remote, Hybrid, On-site cities)
--      - Multiple experience levels (Entry, Mid, Senior, Director+)
--      - Mix of in-app and quick-link application flows
--      - Realistic skills arrays, salary ranges, and descriptions
--      - Varied deadline dates for sorting/filtering tests
--
-- Safe cleanup criteria: title starts with 'MOCK_'

DO $$
DECLARE
  v_employer_id  uuid := '145c2450-bd7d-4e23-a0ba-19a8dd214527';
  v_alumni_id    uuid := '794c944f-7d8b-40e5-9448-43853ea1dafd';
BEGIN
  -- Step 1: Clean up prior MOCK_ demo jobs only (preserve E2E_TEST_*)
  DELETE FROM public.job_bookmarks
  WHERE job_id IN (
    SELECT id FROM public.jobs WHERE title LIKE 'MOCK_%'
  );

  DELETE FROM public.job_applications
  WHERE job_id IN (
    SELECT id FROM public.jobs WHERE title LIKE 'MOCK_%'
  );

  DELETE FROM public.jobs WHERE title LIKE 'MOCK_%';

  -- Step 2: Temporarily disable triggers
  ALTER TABLE public.jobs DISABLE TRIGGER ALL;

  -- =============================================
  -- Job 1: Senior Software Engineer (In-app, Full-time, Remote)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_SENIOR_SOFTWARE_ENGINEER',
    'Google',
    'Remote',
    'full-time',
    'We are looking for a Senior Software Engineer to join our Cloud Infrastructure team. You will design and build scalable distributed systems serving billions of requests daily. Work with cutting-edge technologies including Kubernetes, TensorFlow, and our custom TPUs. This role offers mentorship opportunities, conference budgets, and the chance to publish research at top-tier venues.',
    '• 5+ years of software engineering experience
• Strong proficiency in Python, Go, or Java
• Experience with distributed systems and cloud infrastructure
• BS/MS in Computer Science or equivalent practical experience
• Excellent communication and collaboration skills',
    4500000, 8000000, '₹45L – ₹80L per annum',
    'careers@google.com', 'Google Hiring Team',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '45 days'), (now() + interval '45 days'),
    'approved', v_employer_id, now(),
    ARRAY['B.Tech', 'M.Tech', 'PhD'],
    ARRAY['Python', 'Kubernetes', 'Distributed Systems', 'Go', 'TensorFlow', 'gRPC'],
    'senior',
    now(), now()
  );

  -- =============================================
  -- Job 2: Product Manager — Growth (In-app, Full-time, Hybrid)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_PRODUCT_MANAGER_GROWTH',
    'Swiggy',
    'Bengaluru, Karnataka (Hybrid)',
    'full-time',
    'Drive user acquisition and retention for India''s largest food delivery platform. You will lead cross-functional pods of engineers, designers, and data scientists to launch experiments, analyze funnels, and build viral growth loops. Own the roadmap for referral programs, gamification, and partner integrations.',
    '• 4+ years in product management at a consumer-tech company
• Deep understanding of A/B testing, cohort analysis, and funnel optimization
• Experience working with data teams and running SQL queries
• Proven track record of shipping features that drove 10%+ metric improvement
• MBA or equivalent from a top-tier institution preferred',
    3500000, 6000000, '₹35L – ₹60L per annum',
    'pm-jobs@swiggy.in', 'Swiggy Product Hiring',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '21 days'), (now() + interval '21 days'),
    'approved', v_employer_id, now(),
    ARRAY['MBA', 'B.Tech'],
    ARRAY['Product Management', 'A/B Testing', 'SQL', 'Growth Hacking', 'Data Analytics', 'Funnel Optimization'],
    'mid',
    now(), now()
  );

  -- =============================================
  -- Job 3: Data Science Intern — Summer 2026 (In-app, Internship, On-site)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_DATA_SCIENCE_INTERN_2026',
    'JPMorgan Chase',
    'Mumbai, Maharashtra',
    'internship',
    'Join our AI Research Lab for a 10-week summer internship. Work on real-world fraud detection models processing millions of transactions per second. You will build end-to-end ML pipelines, from data cleaning to model deployment. Past interns have published papers and filed patents. Return offers available for top performers.',
    '• Currently pursuing a Master''s or PhD in Computer Science, Statistics, or related field
• Strong programming skills in Python and familiarity with PyTorch or TensorFlow
• Coursework in machine learning, probability, and linear algebra
• Prior research or Kaggle competition experience is a plus
• Available full-time from May–July 2026',
    80000, 120000, '₹80K – ₹1.2L per month',
    'campus.in@jpmorgan.com', 'JPMC Campus Recruiting',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '60 days'), (now() + interval '60 days'),
    'approved', v_employer_id, now(),
    ARRAY['M.Tech', 'PhD', 'MS'],
    ARRAY['Python', 'PyTorch', 'Machine Learning', 'SQL', 'Fraud Detection', 'XGBoost'],
    'entry',
    now(), now()
  );

  -- =============================================
  -- Job 4: UX/UI Designer — Design Systems (Quick-link, Full-time, Remote)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    application_url, education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_UX_DESIGNER_DESIGN_SYSTEMS',
    'Razorpay',
    'Remote',
    'full-time',
    'Razorpay is building the financial backbone of Indian internet businesses. We need a senior designer to own and evolve our multi-product design system — from Figma libraries to React component tokens. You will work across Payments, Capital, and Payroll teams to ensure consistency at scale while allowing product-specific expression.',
    '• 6+ years of product design experience with at least 2 years focused on design systems
• Expert-level Figma skills including auto-layout, variants, and component properties
• Familiarity with React, Tailwind CSS, and token-based theming (Style Dictionary)
• Portfolio demonstrating system thinking and cross-platform consistency
• Experience conducting design QA and developer handoff workflows',
    2500000, 4500000, '₹25L – ₹45L per annum',
    'design-careers@razorpay.com', 'Razorpay Design Team',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '14 days'), (now() + interval '14 days'),
    'approved', v_employer_id, now(),
    'https://razorpay.com/careers/ux-designer-design-systems',
    ARRAY['B.Des', 'M.Des'],
    ARRAY['Figma', 'Design Systems', 'React', 'Tailwind CSS', 'User Research', 'Design Tokens'],
    'senior',
    now(), now()
  );

  -- =============================================
  -- Job 5: Frontend Engineer — React/Next.js (In-app, Full-time, Hybrid)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_FRONTEND_ENGINEER_REACT',
    'Zerodha',
    'Bengaluru, Karnataka (Hybrid)',
    'full-time',
    'Zerodha is India''s largest stockbroker by active retail clients. Our frontend team builds trading platforms used by 10M+ users. You will work on high-performance charting libraries, real-time WebSocket data feeds, and complex state management for multi-asset portfolios. Performance and accessibility are non-negotiable.',
    '• 3+ years building production web apps with React
• Deep understanding of browser rendering, JavaScript performance, and memory management
• Experience with WebSockets, Canvas/SVG rendering, and real-time data viz
• Familiarity with Next.js App Router, Server Components, and edge caching
• Strong eye for detail — pixel perfection matters when users trade on your UI',
    1800000, 3500000, '₹18L – ₹35L per annum',
    'tech-hiring@zerodha.com', 'Zerodha Engineering',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '30 days'), (now() + interval '30 days'),
    'approved', v_employer_id, now(),
    ARRAY['B.Tech', 'BCA'],
    ARRAY['React', 'Next.js', 'TypeScript', 'WebSockets', 'Canvas', 'Performance Optimization'],
    'mid',
    now(), now()
  );

  -- =============================================
  -- Job 6: DevOps Engineer — SRE (Quick-link, Full-time, On-site)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    application_url, education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_DEVOPS_ENGINEER_SRE',
    'PhonePe',
    'Bengaluru, Karnataka',
    'full-time',
    'PhonePe processes 4+ billion transactions monthly. Our SRE team ensures 99.99% uptime for payments, insurance, and wealth products. You will build internal developer platforms, chaos engineering frameworks, and automated incident response pipelines. We run multi-region active-active setups on AWS and our own DCs.',
    '• 4+ years in DevOps, SRE, or Platform Engineering roles
• Expert-level Linux administration and networking (TCP/IP, DNS, Load Balancing)
• Strong IaC skills: Terraform, Ansible, CloudFormation
• Experience with Kubernetes at scale (1000+ nodes), including cluster autoscaling and multi-tenancy
• On-call rotation experience with mature incident management (PagerDuty, Blameless postmortems)',
    3000000, 5500000, '₹30L – ₹55L per annum',
    'sre-hiring@phonepe.com', 'PhonePe SRE Team',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '7 days'), (now() + interval '7 days'),
    'approved', v_employer_id, now(),
    'https://phonepe.com/careers/devops-sre',
    ARRAY['B.Tech', 'M.Tech'],
    ARRAY['Kubernetes', 'Terraform', 'AWS', 'Linux', 'Observability', 'SRE'],
    'senior',
    now(), now()
  );

  -- =============================================
  -- Job 7: Marketing Analyst — Performance Marketing (In-app, Full-time, Hybrid)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_MARKETING_ANALYST_PERFORMANCE',
    'Meesho',
    'Bengaluru, Karnataka (Hybrid)',
    'full-time',
    'Meesho empowers 15M+ individual entrepreneurs across India. As a Performance Marketing Analyst, you will manage multi-crore monthly ad budgets across Meta, Google, and programmatic channels. Build attribution models, optimise CAC/LTV ratios, and identify new growth channels. Direct exposure to founders and P&L ownership.',
    '• 2–4 years in performance marketing, growth analytics, or related roles
• Expert in Google Ads, Meta Ads Manager, and programmatic platforms (DV360, The Trade Desk)
• Proficient in SQL, Excel, and data visualization (Tableau, Looker, or Metabase)
• Experience building multi-touch attribution models and incrementality tests
• Strong business acumen — ability to translate data into actionable growth levers',
    1200000, 2200000, '₹12L – ₹22L per annum',
    'growth-jobs@meesho.com', 'Meesho Growth Team',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '18 days'), (now() + interval '18 days'),
    'approved', v_employer_id, now(),
    ARRAY['BBA', 'MBA', 'B.Tech'],
    ARRAY['Google Ads', 'Meta Ads', 'SQL', 'Attribution Modeling', 'Excel', 'Growth Analytics'],
    'mid',
    now(), now()
  );

  -- =============================================
  -- Job 8: Backend Engineer — Payments (In-app, Contract, Remote)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_BACKEND_ENGINEER_PAYMENTS',
    'CRED',
    'Remote',
    'contract',
    'CRED is redefining credit card payments for India''s top 1%. We need a backend engineer to scale our UPI and card payment rails. Build idempotent APIs, reconcile settlements across PSPs, and ensure PCI-DSS compliance. 6-month contract with strong conversion possibility for exceptional performers.',
    '• 3+ years building high-throughput backend systems in Java, Kotlin, or Go
• Deep understanding of payment systems: UPI, NEFT, RTGS, card tokenization, and reconciliation
• Experience with event-driven architectures (Kafka, NATS) and saga patterns
• Strong grasp of ACID transactions, optimistic locking, and idempotency keys
• Prior fintech or banking experience strongly preferred',
    200000, 300000, '₹2L – ₹3L per month (contract)',
    'payments-eng@cred.club', 'CRED Payments Team',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '10 days'), (now() + interval '10 days'),
    'approved', v_employer_id, now(),
    ARRAY['B.Tech', 'M.Tech'],
    ARRAY['Java', 'Kotlin', 'UPI', 'Kafka', 'Payment Systems', 'API Design'],
    'senior',
    now(), now()
  );

  -- =============================================
  -- Job 9: Mobile Engineer — iOS (Quick-link, Full-time, On-site)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    application_url, education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_MOBILE_ENGINEER_IOS',
    'Dream11',
    'Mumbai, Maharashtra',
    'full-time',
    'Dream11 is India''s biggest fantasy sports platform with 200M+ users. Our iOS app handles massive traffic spikes during IPL and World Cup matches. You will build real-time match update systems, custom animations, and SwiftUI-based features. Work directly with product, design, and data science in tight weekly sprint cycles.',
    '• 4+ years of native iOS development (Swift, Objective-C)
• Published apps on the App Store with 100K+ active users
• Deep knowledge of Core Animation, Combine, and Swift Concurrency
• Experience with real-time data via WebSockets and background fetch
• Understanding of App Store review guidelines, push notification strategies, and in-app purchase flows',
    2500000, 5000000, '₹25L – ₹50L per annum',
    'mobile-hiring@dream11.com', 'Dream11 Mobile Team',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '28 days'), (now() + interval '28 days'),
    'approved', v_employer_id, now(),
    'https://dream11.com/careers/ios-engineer',
    ARRAY['B.Tech', 'B.Sc'],
    ARRAY['Swift', 'iOS', 'SwiftUI', 'Combine', 'Core Animation', 'Real-time Systems'],
    'senior',
    now(), now()
  );

  -- =============================================
  -- Job 10: Content Strategist — Part-time (In-app, Part-time, Remote)
  -- =============================================
  INSERT INTO public.jobs (
    id, title, company_name, location, job_type, description, requirements,
    salary_min, salary_max, salary_range, contact_email, contact_name,
    posted_by, created_by, user_id, is_active, is_approved, is_rejected, is_verified,
    status, deadline, expires_at, approval_status, reviewed_by, reviewed_at,
    education_requirements, skills, experience_level, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    'MOCK_CONTENT_STRATEGIST',
    'Notion',
    'Remote',
    'part-time',
    'Notion is looking for a part-time content strategist to grow our India community. Create blog posts, video scripts, and workshop curricula that help students, developers, and startups get the most out of Notion. 20 hours/week, fully flexible. This is an ideal role for a current student or someone exploring a portfolio career.',
    '• Exceptional written English with a warm, approachable voice
• Active Notion user with 2+ years of experience building workspaces
• Comfortable creating content across formats: long-form articles, short videos, and interactive templates
• Understanding of SEO basics and content distribution channels
• Portfolio of published work (blog, newsletter, YouTube, or Twitter threads accepted)',
    40000, 80000, '₹40K – ₹80K per month (part-time)',
    'community@notion.so', 'Notion Community Team',
    v_employer_id, v_employer_id, v_employer_id,
    true, true, false, true,
    'active',
    (now() + interval '90 days'), (now() + interval '90 days'),
    'approved', v_employer_id, now(),
    ARRAY['Any Graduate', 'Current Student'],
    ARRAY['Content Writing', 'Notion', 'SEO', 'Video Scripts', 'Community Building', 'Social Media'],
    'entry',
    now(), now()
  );

  -- Step 3: Re-enable triggers
  ALTER TABLE public.jobs ENABLE TRIGGER ALL;

  -- Step 4: Log result
  RAISE NOTICE 'Seeded 10 production-quality mock jobs (prefix: MOCK_)';

END $$;
