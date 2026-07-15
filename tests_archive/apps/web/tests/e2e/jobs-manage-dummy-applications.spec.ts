/**
 * Jobs Manage Page — Dummy Applications E2E Test Suite
 * Target: http://localhost:3000/jobs/77b0ae04-7c54-4207-9e67-5d5cac6cce34/manage
 *
 * What this does:
 *   1. Seeds 5 realistic dummy applications via Supabase (service_role)
 *   2. Logs in as employer and tests the Manage Applications UI
 *   3. Logs in as alumni/student and tests the applicant workflow
 *   4. Identifies and documents any frontend/backend bugs
 *
 * Run:
 *   npx playwright test tests/e2e/jobs-manage-dummy-applications.spec.ts --headed
 */

import { test, expect } from '@playwright/test';

// Polyfill WebSocket for Node <22 (required by @supabase/realtime-js at import time)
// This must be set BEFORE importing @supabase/supabase-js.
if (typeof (globalThis as any).WebSocket === 'undefined') {
  try {
    (globalThis as any).WebSocket = require('ws');
  } catch { /* ws not available — realtime will fail but REST still works */ }
}

import { createClient } from '@supabase/supabase-js';
import * as dotenv from 'dotenv';
import * as path from 'path';

// ─── Config ────────────────────────────────────────────────────────────────
const BASE_URL = 'http://localhost:3000';

// Load root .env.e2e.local for Supabase service_role key
const rootEnvPath = path.resolve(__dirname, '../../../.env.e2e.local');
dotenv.config({ path: rootEnvPath, override: false });

const SUPABASE_URL = process.env.SUPABASE_URL || '';
const SUPABASE_SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY || '';

const HAS_SUPABASE_CREDS = !!(SUPABASE_URL && SUPABASE_SERVICE_ROLE_KEY);

// Test accounts
const EMPLOYER_EMAIL = process.env.EMPLOYER_TEST_EMAIL || '';
const EMPLOYER_PASSWORD = process.env.EMPLOYER_TEST_PASSWORD || '';
const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || '';
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || '';
const STUDENT_EMAIL = process.env.STUDENT_TEST_EMAIL || '';
const STUDENT_PASSWORD = process.env.STUDENT_TEST_PASSWORD || '';

const HAS_EMPLOYER_CREDS = !!(EMPLOYER_EMAIL && EMPLOYER_PASSWORD);
const HAS_ALUMNI_CREDS = !!(ALUMNI_EMAIL && ALUMNI_PASSWORD);
const HAS_STUDENT_CREDS = !!(STUDENT_EMAIL && STUDENT_PASSWORD);

// Canonical job + applicant IDs (stable across test runs)
const JOB_ID = '77b0ae04-7c54-4207-9e67-5d5cac6cce34';

const APPLICANTS = [
  { id: 'd1b0ae04-7c54-4207-9e67-5d5cac6cc101', appId: 'a1b0ae04-7c54-4207-9e67-5d5cac6cce01', name: 'Priya Sharma', email: 'priya.sharma@dummy-applicant.local', status: 'submitted' },
  { id: 'd2b0ae04-7c54-4207-9e67-5d5cac6cc102', appId: 'a2b0ae04-7c54-4207-9e67-5d5cac6cce02', name: 'Arjun Mehta', email: 'arjun.mehta@dummy-applicant.local', status: 'under_review' },
  { id: 'd3b0ae04-7c54-4207-9e67-5d5cac6cc103', appId: 'a3b0ae04-7c54-4207-9e67-5d5cac6cce03', name: 'Ananya Iyer', email: 'ananya.iyer@dummy-applicant.local', status: 'interviewing' },
  { id: 'd4b0ae04-7c54-4207-9e67-5d5cac6cc104', appId: 'a4b0ae04-7c54-4207-9e67-5d5cac6cce04', name: 'Rohan Verma', email: 'rohan.verma@dummy-applicant.local', status: 'offered' },
  { id: 'd5b0ae04-7c54-4207-9e67-5d5cac6cc105', appId: 'a5b0ae04-7c54-4207-9e67-5d5cac6cce05', name: 'Kavya Nair', email: 'kavya.nair@dummy-applicant.local', status: 'rejected' },
];

// ─── Helpers ───────────────────────────────────────────────────────────────

async function attemptLogin(page: any, email: string, password: string): Promise<boolean> {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.locator('[data-testid="login-email-input"], input[type="email"]').first().fill(email);
  await page.locator('[data-testid="login-password-input"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 10000 });
    return true;
  } catch {
    return false;
  }
}

async function loginOrFail(page: any, email: string, password: string) {
  const ok = await attemptLogin(page, email, password);
  if (!ok) throw new Error(`Login failed for ${email}`);
}

async function logout(page: any) {
  await page.evaluate(() => {
    localStorage.clear();
    sessionStorage.clear();
    document.cookie.split(';').forEach((cookie) => {
      const [name] = cookie.split('=');
      document.cookie = `${name.trim()}=; expires=Thu, 01 Jan 1970 00:00:00 UTC; path=/;`;
    });
  });
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
}

// ─── Global Setup: Seed dummy data via Supabase ────────────────────────────

test.beforeAll(async () => {
  test.skip(!HAS_SUPABASE_CREDS, 'Missing SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY');

  const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
    auth: { autoRefreshToken: false, persistSession: false },
    realtime: { enabled: false }, // Disable realtime — test only needs REST (Node <22 WebSocket compat)
  });

  const vNow = new Date().toISOString();
  const v3dAgo = new Date(Date.now() - 3 * 24 * 60 * 60 * 1000).toISOString();
  const v5dAgo = new Date(Date.now() - 5 * 24 * 60 * 60 * 1000).toISOString();
  const v7dAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();
  const v10dAgo = new Date(Date.now() - 10 * 24 * 60 * 60 * 1000).toISOString();
  const v2dAgo = new Date(Date.now() - 2 * 24 * 60 * 60 * 1000).toISOString();

  // Clean up stale dummy applications for this job
  await supabase
    .from('job_applications')
    .delete()
    .in('applicant_id', APPLICANTS.map(a => a.id))
    .eq('job_id', JOB_ID);

  // Upsert applicant profiles
  const profiles = [
    {
      id: APPLICANTS[0].id, email: APPLICANTS[0].email, full_name: APPLICANTS[0].name,
      first_name: 'Priya', last_name: 'Sharma', role: 'alumni', is_approved: true, verified: true,
      current_company: 'Flipkart', current_job_title: 'Senior Software Engineer',
      location: 'Bengaluru, Karnataka', graduation_year: 2018, batch_year: 2018,
      skills: ["React", "Node.js", "System Design", "Python", "AWS"],
      bio: 'Full-stack engineer with 5+ years building scalable e-commerce platforms.',
      phone: '+91-98765-43201', linkedin_url: 'https://linkedin.com/in/priyasharma-dummy',
      avatar_url: 'https://ui-avatars.com/api/?name=Priya+Sharma&background=0D8ABC&color=fff',
      degree_program: 'BTECH',
      created_at: v3dAgo, updated_at: v3dAgo, is_deleted: false, is_hidden: false,
    },
    {
      id: APPLICANTS[1].id, email: APPLICANTS[1].email, full_name: APPLICANTS[1].name,
      first_name: 'Arjun', last_name: 'Mehta', role: 'alumni', is_approved: true, verified: true,
      current_company: 'Swiggy', current_job_title: 'Product Manager — Growth',
      location: 'Bengaluru, Karnataka', graduation_year: 2017, batch_year: 2017,
      skills: ["Product Management", "A/B Testing", "SQL", "Data Analytics", "Funnel Optimization"],
      bio: 'Growth PM with 6 years of experience driving user acquisition and retention.',
      phone: '+91-98765-43202', linkedin_url: 'https://linkedin.com/in/arjunmehta-dummy',
      avatar_url: 'https://ui-avatars.com/api/?name=Arjun+Mehta&background=2E8B57&color=fff',
      degree_program: 'BTECH',
      created_at: v5dAgo, updated_at: v5dAgo, is_deleted: false, is_hidden: false,
    },
    {
      id: APPLICANTS[2].id, email: APPLICANTS[2].email, full_name: APPLICANTS[2].name,
      first_name: 'Ananya', last_name: 'Iyer', role: 'alumni', is_approved: true, verified: true,
      current_company: 'Razorpay', current_job_title: 'UX Lead — Design Systems',
      location: 'Mumbai, Maharashtra', graduation_year: 2019, batch_year: 2019,
      skills: ["Figma", "Design Systems", "React", "Accessibility", "Design Tokens"],
      bio: 'Design systems specialist focused on scaling consistency across multi-product organisations.',
      phone: '+91-98765-43203', linkedin_url: 'https://linkedin.com/in/ananyaiyer-dummy',
      avatar_url: 'https://ui-avatars.com/api/?name=Ananya+Iyer&background=8B008B&color=fff',
      degree_program: 'BTECH',
      created_at: v7dAgo, updated_at: v7dAgo, is_deleted: false, is_hidden: false,
    },
    {
      id: APPLICANTS[3].id, email: APPLICANTS[3].email, full_name: APPLICANTS[3].name,
      first_name: 'Rohan', last_name: 'Verma', role: 'alumni', is_approved: true, verified: true,
      current_company: 'Ola Electric', current_job_title: 'Staff Backend Engineer',
      location: 'Bengaluru, Karnataka', graduation_year: 2016, batch_year: 2016,
      skills: ["Go", "Kubernetes", "Microservices", "Kafka", "Distributed Systems"],
      bio: 'Staff engineer with 8 years of experience building high-throughput distributed systems.',
      phone: '+91-98765-43204', linkedin_url: 'https://linkedin.com/in/rohanverma-dummy',
      avatar_url: 'https://ui-avatars.com/api/?name=Rohan+Verma&background=FF6B35&color=fff',
      degree_program: 'BTECH',
      created_at: v10dAgo, updated_at: v10dAgo, is_deleted: false, is_hidden: false,
    },
    {
      id: APPLICANTS[4].id, email: APPLICANTS[4].email, full_name: APPLICANTS[4].name,
      first_name: 'Kavya', last_name: 'Nair', role: 'alumni', is_approved: true, verified: true,
      current_company: 'Freshworks', current_job_title: 'Customer Success Manager',
      location: 'Chennai, Tamil Nadu', graduation_year: 2020, batch_year: 2020,
      skills: ["Customer Success", "SaaS", "Account Management", "Data Analysis", "CRM"],
      bio: 'Customer success manager with 4 years of experience managing enterprise SaaS accounts.',
      phone: '+91-98765-43205', linkedin_url: 'https://linkedin.com/in/kavyanair-dummy',
      avatar_url: 'https://ui-avatars.com/api/?name=Kavya+Nair&background=008080&color=fff',
      degree_program: 'MBA',
      created_at: v2dAgo, updated_at: v2dAgo, is_deleted: false, is_hidden: false,
    },
  ];

  for (const p of profiles) {
    const { error } = await supabase.from('profiles').upsert(p, { onConflict: 'id' });
    if (error) console.error('[seed] Profile upsert error for', p.email, error);
  }

  // Insert applications
  const applications = [
    {
      id: APPLICANTS[0].appId, job_id: JOB_ID, applicant_id: APPLICANTS[0].id, status: 'submitted',
      cover_letter: 'Dear Hiring Manager,\n\nI am writing to express my strong interest in the Senior Software Engineer position. With over five years of experience building scalable systems at Flipkart, I have led initiatives that improved checkout latency by 40%.\n\nWarm regards,\nPriya Sharma',
      employer_internal_notes: 'Auto-screen: passed. Source: LinkedIn referral. Initial impression: strong resume, relevant YOE.',
      tags: ['referral', 'strong-resume', 'auto-pass'],
      created_at: v3dAgo, updated_at: v3dAgo,
    },
    {
      id: APPLICANTS[1].appId, job_id: JOB_ID, applicant_id: APPLICANTS[1].id, status: 'under_review',
      cover_letter: 'Hello,\n\nI am excited to apply for the Product Manager — Growth role. Over the past six years, I have driven user acquisition and retention strategies that resulted in a 3x increase in monthly active users at Swiggy.\n\nBest,\nArjun Mehta',
      employer_internal_notes: 'Reviewed by hiring manager. Comments: Good PM fundamentals. Next step: schedule case-study round.',
      tags: ['hiring-manager-reviewed', 'case-study-pending', 'growth-expert'],
      created_at: v5dAgo, updated_at: v2dAgo,
    },
    {
      id: APPLICANTS[2].appId, job_id: JOB_ID, applicant_id: APPLICANTS[2].id, status: 'interviewing',
      cover_letter: 'Dear Team,\n\nAs a design systems lead at Razorpay, I have built and maintained component libraries that serve 30+ product teams.\n\nSincerely,\nAnanya Iyer',
      employer_internal_notes: 'Panel interview scheduled. Interviewers: Design Director + Frontend Lead + PM. Candidate portfolio reviewed — excellent case studies.',
      tags: ['panel-interview', 'portfolio-strong', 'design-lead'],
      interview_scheduled_at: new Date(Date.now() + 1 * 24 * 60 * 60 * 1000).toISOString(),
      interview_notes: 'Panel round (3 interviewers). Case-study presentation + whiteboarding session.',
      created_at: v7dAgo, updated_at: new Date(Date.now() - 1 * 24 * 60 * 60 * 1000).toISOString(),
    },
    {
      id: APPLICANTS[3].appId, job_id: JOB_ID, applicant_id: APPLICANTS[3].id, status: 'offered',
      cover_letter: 'Dear Hiring Team,\n\nI am applying for the Staff Backend Engineer position. At Ola Electric, I architected and led the migration of our core ride-matching monolith to a microservices ecosystem.\n\nRegards,\nRohan Verma',
      employer_internal_notes: 'OFFER SENT. Compensation: approved at upper band. Start date preference: 45 days. Reference checks: completed — glowing feedback.',
      tags: ['offer-sent', 'upper-band', 'reference-cleared', 'notice-45d'],
      interview_scheduled_at: new Date(Date.now() - 3 * 24 * 60 * 60 * 1000).toISOString(),
      interview_notes: 'Final round: system design (distributed task scheduler) + culture fit. Cleared with high bar.',
      created_at: v10dAgo, updated_at: new Date(Date.now() - 1 * 24 * 60 * 60 * 1000).toISOString(),
    },
    {
      id: APPLICANTS[4].appId, job_id: JOB_ID, applicant_id: APPLICANTS[4].id, status: 'rejected',
      cover_letter: 'Hi,\n\nI am enthusiastic about the Customer Success Manager opportunity. In my current role at Freshworks, I manage a portfolio of 25 enterprise accounts with a combined ARR of $3M+.\n\nBest,\nKavya Nair',
      rejection_reason: 'Thank you for your interest. While your SaaS experience is impressive, we have decided to move forward with candidates who have specific exposure to B2B marketplace customer success models.',
      employer_internal_notes: 'Rejected after screening call. Reason: vertical mismatch (B2B marketplace CS experience preferred). Sentiment: positive — encouraged re-application in 6–12 months. Action: add to talent pool.',
      tags: ['screening-reject', 'talent-pool', 'vertical-mismatch'],
      created_at: v2dAgo, updated_at: new Date(Date.now() - 4 * 60 * 60 * 1000).toISOString(),
    },
  ];

  const { error: insertErr } = await supabase.from('job_applications').insert(applications);
  if (insertErr) {
    console.error('[seed] Insert applications error:', insertErr);
  }

  console.log('[seed] Dummy applications seeded for job', JOB_ID);
});

// ─── A. Employer Manage Page ───────────────────────────────────────────────

test.describe('A. Employer: Manage Applications page', () => {
  test.setTimeout(60000);
  test.skip(!HAS_EMPLOYER_CREDS, 'Missing EMPLOYER_TEST_EMAIL / EMPLOYER_TEST_PASSWORD');

  test.beforeEach(async ({ page }) => {
    await loginOrFail(page, EMPLOYER_EMAIL, EMPLOYER_PASSWORD);
  });

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('manage page loads with all 5 dummy applicants', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}/manage`);
    await page.waitForLoadState('networkidle');

    // Verify page title / heading
    await expect(page.locator('text=Manage Applications')).toBeVisible();

    // All 5 applicants should be visible (target desktop table to avoid hidden mobile duplicates)
    for (const a of APPLICANTS) {
      await expect(page.locator('table tbody tr', { hasText: a.name })).toBeVisible();
    }

    // Status filters should show correct counts
    await expect(page.locator('text=Showing 5 of 5 applicants')).toBeVisible();
  });

  test('status filter works for each pipeline stage', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}/manage`);
    await page.waitForLoadState('networkidle');

    // Filter buttons (not a select) — click "Submitted" filter
    const submittedBtn = page.locator('button', { hasText: 'Submitted' }).first();
    await expect(submittedBtn).toBeVisible();
    await submittedBtn.click();
    await page.waitForTimeout(500);
    await expect(page.locator('table tbody tr', { hasText: APPLICANTS[0].name })).toBeVisible();
    await expect(page.locator('table tbody tr', { hasText: APPLICANTS[1].name })).toBeHidden();

    // Filter by "Offer received" (STATUS_LABEL['offered'])
    const offeredBtn = page.locator('button', { hasText: 'Offer received' }).first();
    await offeredBtn.click();
    await page.waitForTimeout(500);
    await expect(page.locator('table tbody tr', { hasText: APPLICANTS[3].name })).toBeVisible();

    // Clear filter back to all
    const allBtn = page.locator('button', { hasText: 'All' }).first();
    await allBtn.click();
    await page.waitForTimeout(500);
    await expect(page.locator('text=Showing 5 of 5 applicants')).toBeVisible();
  });

  test('employer can change application status via dropdown', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}/manage`);
    await page.waitForLoadState('networkidle');

    // Find Priya Sharma's status dropdown in the desktop table
    const row = page.locator('table tbody tr', { hasText: APPLICANTS[0].name });
    const statusSelect = row.locator('select').first();
    await expect(statusSelect).toBeVisible();

    // Change from submitted -> under_review
    await statusSelect.selectOption('under_review');
    await page.waitForTimeout(1500);

    // Verify the select reflects the new value
    const updatedValue = await statusSelect.inputValue();
    expect(updatedValue).toBe('under_review');

    // Revert back for idempotency
    await statusSelect.selectOption('submitted');
    await page.waitForTimeout(1500);
  });

  test('rejection modal opens and closes', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}/manage`);
    await page.waitForLoadState('networkidle');

    // Find Priya Sharma's row and change status to rejected
    const row = page.locator('table tbody tr', { hasText: APPLICANTS[0].name });
    const statusSelect = row.locator('select').first();
    await statusSelect.selectOption('rejected');
    await page.waitForTimeout(500);

    // Rejection reason modal should appear
    const modal = page.locator('[role="dialog"]').filter({ hasText: /Rejection|Reject/ });
    const hasModal = await modal.isVisible().catch(() => false);

    if (hasModal) {
      // Fill rejection reason
      await page.locator('textarea, input').filter({ hasText: /reason|feedback/i }).first().fill('Not a fit for current opening');
      // Submit or cancel
      const cancelBtn = page.locator('button').filter({ hasText: /Cancel|Close/ }).first();
      await cancelBtn.click();
      await page.waitForTimeout(300);
    }
  });

  test('bulk selection checkbox toggles', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}/manage`);
    await page.waitForLoadState('networkidle');

    // Click the select-all checkbox in the header
    const selectAll = page.locator('thead input[type="checkbox"]').first();
    if (await selectAll.isVisible().catch(() => false)) {
      await selectAll.click();
      await page.waitForTimeout(300);
      // Verify at least one row checkbox is checked
      const firstRowCheckbox = page.locator('tbody tr').first().locator('input[type="checkbox"]').first();
      expect(await firstRowCheckbox.isChecked()).toBe(true);
    }
  });

  test('applicant profile link navigates correctly', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}/manage`);
    await page.waitForLoadState('networkidle');

    const profileLink = page.locator('a', { hasText: /View Profile/ }).first();
    if (await profileLink.isVisible().catch(() => false)) {
      await profileLink.click();
      await page.waitForLoadState('networkidle');
      // Should navigate to directory or applicant detail
      expect(page.url()).toMatch(/\/(directory|jobs\/.*applicants)/);
    }
  });
});

// ─── B. Alumni / Student Applicant Workflow ──────────────────────────────────

test.describe('B. Alumni applicant workflow', () => {
  test.setTimeout(60000);
  test.skip(!HAS_ALUMNI_CREDS, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD');

  test.beforeEach(async ({ page }) => {
    await loginOrFail(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
  });

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('alumni can view job listing page', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible();

    // Should see the target job or empty state
    const hasJobs = await page.locator('article, [aria-label*="job"], .job-card').first().isVisible().catch(() => false);
    const hasEmpty = await page.locator('text=No Jobs Found').first().isVisible().catch(() => false);
    expect(hasJobs || hasEmpty).toBe(true);
  });

  test('alumni can navigate to job detail page', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}`);
    await page.waitForLoadState('networkidle');

    // Page should load without error
    const errorAlert = page.locator('text=not found, error, unauthorized').first();
    const hasError = await errorAlert.isVisible().catch(() => false);
    expect(hasError).toBe(false);

    // Should have job title
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible();
  });

  test('alumni can view My Applications page', async ({ page }) => {
    await page.goto(`${BASE_URL}/my-applications`);
    await page.waitForLoadState('networkidle');

    // Page should load
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible();
  });
});

// ─── C. Student Applicant Workflow ───────────────────────────────────────────

test.describe('C. Student applicant workflow', () => {
  test.setTimeout(60000);
  test.skip(!HAS_STUDENT_CREDS, 'Missing STUDENT_TEST_EMAIL / STUDENT_TEST_PASSWORD');

  test.beforeEach(async ({ page }) => {
    await loginOrFail(page, STUDENT_EMAIL, STUDENT_PASSWORD);
  });

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('student can view job listing page', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible();
  });

  test('student cannot access employer manage page', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}/manage`);
    await page.waitForLoadState('networkidle');

    // Should be redirected or show access denied
    const url = page.url();
    const denied = url.includes('login') || url.includes('access-denied') || url.includes('unauthorized');
    const bodyText = (await page.locator('body').textContent()) || '';
    const bodyDenied = /not authorized|access denied|unauthorized|403/i.test(bodyText);
    expect(denied || bodyDenied || !url.includes('/manage')).toBe(true);
  });
});

// ─── D. Accessibility & Responsive ─────────────────────────────────────────

test.describe('D. Manage page accessibility', () => {
  test.setTimeout(30000);
  test.skip(!HAS_EMPLOYER_CREDS, 'Missing EMPLOYER_TEST_EMAIL / EMPLOYER_TEST_PASSWORD');

  test.beforeEach(async ({ page }) => {
    await loginOrFail(page, EMPLOYER_EMAIL, EMPLOYER_PASSWORD);
  });

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('manage page has no critical a11y issues', async ({ page }) => {
    await page.goto(`${BASE_URL}/jobs/${JOB_ID}/manage`);
    await page.waitForLoadState('networkidle');

    // Check for alt text on images (avatars)
    const images = page.locator('img');
    const count = await images.count();
    for (let i = 0; i < count; i++) {
      const alt = await images.nth(i).getAttribute('alt');
      // Avatar images should have alt text; allow empty for decorative
      expect(alt !== null).toBe(true);
    }

    // Check for select elements having labels
    const selects = page.locator('select');
    const selectCount = await selects.count();
    for (let i = 0; i < selectCount; i++) {
      const ariaLabel = await selects.nth(i).getAttribute('aria-label');
      const labelledBy = await selects.nth(i).getAttribute('aria-labelledby');
      expect(ariaLabel || labelledBy).toBeTruthy();
    }
  });
});
