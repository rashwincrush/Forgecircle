/**
 * Seed Jobs via Employer UI (Batch 4C-2D)
 * Creates 10 production-quality mock jobs through the actual Post Job form.
 *
 * Prerequisites:
 *   - Frontend dev server running on http://localhost:3000
 *   - Employer account approved and able to post jobs
 *
 * Run:
 *   EMPLOYER_TEST_EMAIL=forgeash83@gmail.com EMPLOYER_TEST_PASSWORD=Ashwin@12345 \
 *     npx playwright test tests/e2e/seed-jobs-ui.spec.ts --headed
 *
 * Or with .env.e2e.local populated, simply:
 *   npx playwright test tests/e2e/seed-jobs-ui.spec.ts --headed
 */

import { test, expect } from '@playwright/test';

const BASE_URL = 'http://localhost:3001';

const EMPLOYER_EMAIL = process.env.EMPLOYER_TEST_EMAIL || '';
const EMPLOYER_PASSWORD = process.env.EMPLOYER_TEST_PASSWORD || '';
const HAS_CREDS = !!(EMPLOYER_EMAIL && EMPLOYER_PASSWORD);

/* ─── 10 Production Mock Jobs ─── */
const MOCK_JOBS = [
  {
    title: 'Senior Software Engineer — Cloud Infra',
    company_name: 'Google',
    location: 'Remote',
    job_type: 'Full-time',
    experience_level: 'Senior',
    description:
      'We are looking for a Senior Software Engineer to join our Cloud Infrastructure team. You will design and build scalable distributed systems serving billions of requests daily. Work with cutting-edge technologies including Kubernetes, TensorFlow, and our custom TPUs.',
    requirements:
      '• 5+ years of software engineering experience\n• Strong proficiency in Python, Go, or Java\n• Experience with distributed systems and cloud infrastructure\n• BS/MS in Computer Science or equivalent',
    nice_to_have_skills: 'Python, Kubernetes, Distributed Systems, Go, TensorFlow, gRPC',
    department: 'Engineering',
    industry: 'Technology',
    salary_min: '4500000',
    salary_max: '8000000',
    deadlineDays: 45,
    education_requirements: 'masters',
    contact_name: 'Google Hiring Team',
    contact_email: 'careers@google.com',
    contact_phone: '+91 80 1234 5678',
  },
  {
    title: 'Product Manager — Growth',
    company_name: 'Swiggy',
    location: 'Bengaluru, Karnataka (Hybrid)',
    job_type: 'Full-time',
    experience_level: 'Mid',
    description:
      'Drive user acquisition and retention for India\'s largest food delivery platform. You will lead cross-functional pods of engineers, designers, and data scientists to launch experiments, analyse funnels, and build viral growth loops.',
    requirements:
      '• 4+ years in product management at a consumer-tech company\n• Deep understanding of A/B testing, cohort analysis, and funnel optimization\n• Experience working with data teams and running SQL queries',
    nice_to_have_skills: 'Product Management, A/B Testing, SQL, Growth Hacking, Data Analytics',
    department: 'Product',
    industry: 'Food Tech',
    salary_min: '3500000',
    salary_max: '6000000',
    deadlineDays: 21,
    education_requirements: 'masters',
    contact_name: 'Swiggy Product Hiring',
    contact_email: 'pm-jobs@swiggy.in',
    contact_phone: '+91 80 9876 5432',
  },
  {
    title: 'Data Science Intern — Summer 2026',
    company_name: 'JPMorgan Chase',
    location: 'Mumbai, Maharashtra',
    job_type: 'Internship',
    experience_level: 'Entry',
    description:
      'Join our AI Research Lab for a 10-week summer internship. Work on real-world fraud detection models processing millions of transactions per second. You will build end-to-end ML pipelines, from data cleaning to model deployment.',
    requirements:
      '• Currently pursuing a Master\'s or PhD in Computer Science, Statistics, or related field\n• Strong programming skills in Python and familiarity with PyTorch or TensorFlow\n• Coursework in machine learning, probability, and linear algebra',
    nice_to_have_skills: 'Python, PyTorch, Machine Learning, SQL, Fraud Detection, XGBoost',
    department: 'AI Research',
    industry: 'Banking',
    salary_min: '80000',
    salary_max: '120000',
    deadlineDays: 60,
    education_requirements: 'masters',
    contact_name: 'JPMC Campus Recruiting',
    contact_email: 'campus.in@jpmorgan.com',
    contact_phone: '+91 22 1234 5678',
  },
  {
    title: 'UX/UI Designer — Design Systems',
    company_name: 'Razorpay',
    location: 'Remote',
    job_type: 'Full-time',
    experience_level: 'Senior',
    description:
      'Razorpay is building the financial backbone of Indian internet businesses. We need a senior designer to own and evolve our multi-product design system — from Figma libraries to React component tokens.',
    requirements:
      '• 6+ years of product design experience with at least 2 years focused on design systems\n• Expert-level Figma skills including auto-layout, variants, and component properties\n• Familiarity with React, Tailwind CSS, and token-based theming',
    nice_to_have_skills: 'Figma, Design Systems, React, Tailwind CSS, User Research, Design Tokens',
    department: 'Design',
    industry: 'Fintech',
    salary_min: '2500000',
    salary_max: '4500000',
    deadlineDays: 14,
    education_requirements: 'bachelors',
    contact_name: 'Razorpay Design Team',
    contact_email: 'design-careers@razorpay.com',
    contact_phone: '+91 80 1111 2222',
  },
  {
    title: 'Frontend Engineer — React/Next.js',
    company_name: 'Zerodha',
    location: 'Bengaluru, Karnataka (Hybrid)',
    job_type: 'Full-time',
    experience_level: 'Mid',
    description:
      'Zerodha is India\'s largest stockbroker by active retail clients. Our frontend team builds trading platforms used by 10M+ users. You will work on high-performance charting libraries, real-time WebSocket data feeds, and complex state management.',
    requirements:
      '• 3+ years building production web apps with React\n• Deep understanding of browser rendering, JavaScript performance, and memory management\n• Experience with WebSockets, Canvas/SVG rendering, and real-time data viz',
    nice_to_have_skills: 'React, Next.js, TypeScript, WebSockets, Canvas, Performance Optimization',
    department: 'Engineering',
    industry: 'Fintech',
    salary_min: '1800000',
    salary_max: '3500000',
    deadlineDays: 30,
    education_requirements: 'bachelors',
    contact_name: 'Zerodha Engineering',
    contact_email: 'tech-hiring@zerodha.com',
    contact_phone: '+91 80 3333 4444',
  },
  {
    title: 'DevOps Engineer — SRE',
    company_name: 'PhonePe',
    location: 'Bengaluru, Karnataka',
    job_type: 'Full-time',
    experience_level: 'Senior',
    description:
      'PhonePe processes 4+ billion transactions monthly. Our SRE team ensures 99.99% uptime for payments, insurance, and wealth products. You will build internal developer platforms, chaos engineering frameworks, and automated incident response pipelines.',
    requirements:
      '• 4+ years in DevOps, SRE, or Platform Engineering roles\n• Expert-level Linux administration and networking\n• Strong IaC skills: Terraform, Ansible, CloudFormation\n• Experience with Kubernetes at scale (1000+ nodes)',
    nice_to_have_skills: 'Kubernetes, Terraform, AWS, Linux, Observability, SRE',
    department: 'Platform Engineering',
    industry: 'Fintech',
    salary_min: '3000000',
    salary_max: '5500000',
    deadlineDays: 7,
    education_requirements: 'masters',
    contact_name: 'PhonePe SRE Team',
    contact_email: 'sre-hiring@phonepe.com',
    contact_phone: '+91 80 5555 6666',
  },
  {
    title: 'Marketing Analyst — Performance Marketing',
    company_name: 'Meesho',
    location: 'Bengaluru, Karnataka (Hybrid)',
    job_type: 'Full-time',
    experience_level: 'Mid',
    description:
      'Meesho empowers 15M+ individual entrepreneurs across India. As a Performance Marketing Analyst, you will manage multi-crore monthly ad budgets across Meta, Google, and programmatic channels. Build attribution models, optimise CAC/LTV ratios, and identify new growth channels.',
    requirements:
      '• 2–4 years in performance marketing, growth analytics, or related roles\n• Expert in Google Ads, Meta Ads Manager, and programmatic platforms\n• Proficient in SQL, Excel, and data visualization',
    nice_to_have_skills: 'Google Ads, Meta Ads, SQL, Attribution Modeling, Excel, Growth Analytics',
    department: 'Growth',
    industry: 'E-commerce',
    salary_min: '1200000',
    salary_max: '2200000',
    deadlineDays: 18,
    education_requirements: 'bachelors',
    contact_name: 'Meesho Growth Team',
    contact_email: 'growth-jobs@meesho.com',
    contact_phone: '+91 80 7777 8888',
  },
  {
    title: 'Backend Engineer — Payments',
    company_name: 'CRED',
    location: 'Remote',
    job_type: 'Contract',
    experience_level: 'Senior',
    description:
      'CRED is redefining credit card payments for India\'s top 1%. We need a backend engineer to scale our UPI and card payment rails. Build idempotent APIs, reconcile settlements across PSPs, and ensure PCI-DSS compliance. 6-month contract with strong conversion possibility.',
    requirements:
      '• 3+ years building high-throughput backend systems in Java, Kotlin, or Go\n• Deep understanding of payment systems: UPI, NEFT, RTGS, card tokenization\n• Experience with event-driven architectures (Kafka, NATS) and saga patterns',
    nice_to_have_skills: 'Java, Kotlin, UPI, Kafka, Payment Systems, API Design',
    department: 'Payments',
    industry: 'Fintech',
    salary_min: '200000',
    salary_max: '300000',
    deadlineDays: 10,
    education_requirements: 'masters',
    contact_name: 'CRED Payments Team',
    contact_email: 'payments-eng@cred.club',
    contact_phone: '+91 80 9999 0000',
  },
  {
    title: 'Mobile Engineer — iOS',
    company_name: 'Dream11',
    location: 'Mumbai, Maharashtra',
    job_type: 'Full-time',
    experience_level: 'Senior',
    description:
      'Dream11 is India\'s biggest fantasy sports platform with 200M+ users. Our iOS app handles massive traffic spikes during IPL and World Cup matches. You will build real-time match update systems, custom animations, and SwiftUI-based features.',
    requirements:
      '• 4+ years of native iOS development (Swift, Objective-C)\n• Published apps on the App Store with 100K+ active users\n• Deep knowledge of Core Animation, Combine, and Swift Concurrency',
    nice_to_have_skills: 'Swift, iOS, SwiftUI, Combine, Core Animation, Real-time Systems',
    department: 'Mobile Engineering',
    industry: 'Gaming / Sports',
    salary_min: '2500000',
    salary_max: '5000000',
    deadlineDays: 28,
    education_requirements: 'bachelors',
    contact_name: 'Dream11 Mobile Team',
    contact_email: 'mobile-hiring@dream11.com',
    contact_phone: '+91 22 4444 5555',
  },
  {
    title: 'Content Strategist',
    company_name: 'REMOVED',
    location: 'Remote',
    job_type: 'Part-time',
    experience_level: 'Entry',
    description:
      'REMOVED is looking for a part-time content strategist to grow our India community. Create blog posts, video scripts, and workshop curricula that help students, developers, and startups get the most out of REMOVED. 20 hours/week, fully flexible.',
    requirements:
      '• Exceptional written English with a warm, approachable voice\n• Active REMOVED user with 2+ years of experience building workspaces\n• Comfortable creating content across formats: long-form articles, short videos, and interactive templates',
    nice_to_have_skills: 'Content Writing, REMOVED, SEO, Video Scripts, Community Building, Social Media',
    department: 'Marketing',
    industry: 'SaaS',
    salary_min: '40000',
    salary_max: '80000',
    deadlineDays: 90,
    education_requirements: '',
    contact_name: 'REMOVED Community Team',
    contact_email: 'REMOVED@example.com',
    contact_phone: '+1 415 555 0199',
  },
];

/* ─── Helpers ─── */

async function loginEmployer(page: any) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"]').first().fill(EMPLOYER_EMAIL);
  await page.locator('input[type="password"]').first().fill(EMPLOYER_PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
}

function fmtDate(daysFromNow: number): string {
  const d = new Date();
  d.setDate(d.getDate() + daysFromNow);
  return d.toISOString().split('T')[0]; // YYYY-MM-DD
}

async function fillMuiSelect(page: any, label: string, value: string) {
  // MUI Select: click the combobox, then click the option
  await page.getByRole('combobox', { name: label }).click();
  await page.getByRole('option', { name: value }).click();
}

async function postSingleJob(page: any, job: typeof MOCK_JOBS[0], index: number) {
  // Clear any draft/localStorage to ensure the selection screen appears
  await page.evaluate(() => localStorage.clear());

  await page.goto(`${BASE_URL}/jobs/post`);
  await page.waitForLoadState('networkidle');

  // ── Selection Screen ──
  await page.locator('text=Complete Job Form').click();
  await page.waitForTimeout(300);

  // ── Step 0: Core Info ──
  await page.locator('input[name="title"]').fill(job.title);
  await page.locator('input[name="company_name"]').fill(job.company_name);
  await page.locator('input[name="location"]').fill(job.location);
  await fillMuiSelect(page, 'Job Type', job.job_type);
  await fillMuiSelect(page, 'Experience Level', job.experience_level);

  await page.locator('button:has-text("Next Step")').click();
  await page.waitForTimeout(500);

  // ── Step 1: Job Content ──
  await page.locator('textarea[name="description"]').fill(job.description);
  await page.locator('textarea[name="requirements"]').fill(job.requirements);
  await page.locator('input[name="nice_to_have_skills"]').fill(job.nice_to_have_skills);

  await page.locator('button:has-text("Next Step")').click();
  await page.waitForTimeout(500);

  // ── Step 2: Details & Contact ──
  await page.locator('input[name="department"]').fill(job.department);
  await page.locator('input[name="industry"]').fill(job.industry);
  await page.locator('input[name="salary_min"]').fill(job.salary_min);
  await page.locator('input[name="salary_max"]').fill(job.salary_max);
  await page.locator('input[name="deadline"]').fill(fmtDate(job.deadlineDays));

  if (job.education_requirements) {
    await fillMuiSelect(page, 'Minimum Education Required',
      job.education_requirements === 'bachelors' ? "Bachelor's Degree" :
      job.education_requirements === 'masters' ? "Master's Degree" :
      job.education_requirements === 'phd' ? 'Ph.D.' :
      job.education_requirements === 'diploma' ? 'Diploma' :
      job.education_requirements === 'other' ? 'High School' :
      'Not specified'
    );
  }

  await page.locator('input[name="contact_name"]').fill(job.contact_name);
  await page.locator('input[name="contact_email"]').fill(job.contact_email);
  await page.locator('input[name="contact_phone"]').fill(job.contact_phone);

  // ── Submit ──
  const publishBtn = page.locator('button:has-text("Publish Job")');
  await expect(publishBtn).toBeVisible({ timeout: 5000 });

  // Clear localStorage one more time right before submit to dodge any draft blockers
  await page.evaluate(() => localStorage.clear());

  await publishBtn.click();

  // Wait for navigation away from /jobs/post (usually to /jobs)
  await page.waitForURL((url: URL) => !url.pathname.includes('/post'), { timeout: 20000 });

  // Small buffer for toast / DB commit
  await page.waitForTimeout(1500);

  console.log(`  ✅ [${index + 1}/10] Created: ${job.title}`);
}

/* ─── Test ─── */

test.describe('Seed 10 production mock jobs via employer UI', () => {
  test.setTimeout(300000); // 5 minutes total

  test.skip('create all 10 mock jobs', async ({ page }) => {
    if (!HAS_CREDS) {
      test.skip(true, 'EMPLOYER_TEST_EMAIL and EMPLOYER_TEST_PASSWORD must be set');
      return;
    }

    // Log in
    await loginEmployer(page);
    console.log('🔐 Logged in as employer');

    // Post each job
    for (let i = 0; i < MOCK_JOBS.length; i++) {
      try {
        await postSingleJob(page, MOCK_JOBS[i], i);
      } catch (err: any) {
        console.error(`  ❌ [${i + 1}/10] FAILED: ${MOCK_JOBS[i].title}`);
        console.error(`     Error: ${err.message}`);
        // Take a screenshot for debugging
        await page.screenshot({ path: `tests/e2e/screenshots/seed-job-fail-${i + 1}.png`, fullPage: true });
        throw err; // Fail fast — don\'t continue if one breaks
      }
    }

    // Final verification: all 10 titles should appear on the jobs grid
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    for (const job of MOCK_JOBS) {
      const locator = page.locator(`text=${job.title}`).first();
      await expect(locator).toBeVisible({ timeout: 10000 });
    }

    console.log('\n🎉 All 10 mock jobs successfully created and verified!');
  });
});
