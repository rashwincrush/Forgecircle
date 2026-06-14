/**
 * @fileoverview Standalone script to seed dummy job alerts via the real UI
 * Like an E2E test, but creates persistent dummy data for demo/manual QA.
 *
 * Usage:
 *   cd frontend
 *   CANONICAL_TEST_PASSWORD=yourpassword npx ts-node tests/e2e/seed-job-alerts.ts
 */

import { chromium } from '@playwright/test';

const BASE_URL = 'http://localhost:3000';

const SUPER_ADMIN = {
  email: process.env.ADMIN_TEST_EMAIL || 'ashwinproject2024@gmail.com',
  password: process.env.ADMIN_TEST_PASSWORD || process.env.CANONICAL_TEST_PASSWORD || '',
};

const DUMMY_ALERTS = [
  {
    name: 'Senior Marine Engineer - Mumbai',
    keywords: 'Marine Engineer, Chief Engineer, Ship Operations',
    location: 'Mumbai',
    job_type: 'full-time',
    experience: 'senior',
    min_salary: '1500000',
    max_salary: '2500000',
    frequency: 'weekly',
  },
  {
    name: 'Naval Architect - Bangalore',
    keywords: 'Naval Architect, Ship Design, CAD',
    location: 'Bangalore',
    job_type: 'full-time',
    experience: 'mid',
    min_salary: '800000',
    max_salary: '1500000',
    frequency: 'biweekly',
  },
  {
    name: 'Port Operations Manager - Chennai',
    keywords: 'Port Operations, Logistics, Supply Chain',
    location: 'Chennai',
    job_type: 'full-time',
    experience: 'senior',
    min_salary: '1200000',
    max_salary: '2000000',
    frequency: 'daily',
  },
  {
    name: 'Offshore Drilling Intern - Anywhere',
    keywords: 'Offshore, Drilling, Petroleum, Internship',
    location: 'Remote',
    job_type: 'internship',
    experience: 'entry',
    min_salary: '',
    max_salary: '',
    frequency: 'weekly',
  },
];

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');

  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();

  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
}

async function createAlert(page: any, alert: typeof DUMMY_ALERTS[0]) {
  await page.goto(`${BASE_URL}/jobs/alerts`);
  await page.waitForLoadState('networkidle');

  // Click any create button (top-right or empty-state)
  const createBtn = page.locator('button:has-text("Create Alert")').first();
  const emptyStateBtn = page.locator('button:has-text("Create Your First Alert")').first();

  if (await createBtn.isVisible().catch(() => false)) {
    await createBtn.click();
  } else if (await emptyStateBtn.isVisible().catch(() => false)) {
    await emptyStateBtn.click();
  } else {
    throw new Error('No create alert button found');
  }

  // Wait for modal to appear — exclude the mobile nav sidebar (also has role=dialog)
  await page.waitForSelector('[role="dialog"]:not(#mobile-nav)', { state: 'visible', timeout: 10000 });
  await page.waitForTimeout(600);

  // Fill form fields inside the dialog
  const dialog = page.locator('[role="dialog"]').filter({ hasText: 'Create Job Alert' }).first();

  await dialog.locator('input[name="alert_name"]').waitFor({ state: 'visible', timeout: 5000 });
  await dialog.locator('input[name="alert_name"]').fill(alert.name);

  await dialog.locator('input[name="keywords"]').fill(alert.keywords);
  await dialog.locator('input[name="location"]').fill(alert.location);

  // Job type select
  const jobTypeSelect = dialog.locator('select[name="job_type"]').first();
  if (await jobTypeSelect.isVisible().catch(() => false)) {
    await jobTypeSelect.selectOption(alert.job_type);
  }

  // Experience select
  const expSelect = dialog.locator('select[name="experience_level"]').first();
  if (await expSelect.isVisible().catch(() => false)) {
    await expSelect.selectOption(alert.experience);
  }

  // Salary
  if (alert.min_salary) {
    const minSal = dialog.locator('input[name="min_salary"]').first();
    if (await minSal.isVisible().catch(() => false)) await minSal.fill(alert.min_salary);
  }
  if (alert.max_salary) {
    const maxSal = dialog.locator('input[name="max_salary"]').first();
    if (await maxSal.isVisible().catch(() => false)) await maxSal.fill(alert.max_salary);
  }

  // Frequency
  const freqSelect = dialog.locator('select[name="frequency"]').first();
  if (await freqSelect.isVisible().catch(() => false)) {
    await freqSelect.selectOption(alert.frequency);
  }

  // Submit the form inside the dialog
  const submitBtn = dialog.locator('button[type="submit"]').first();
  await submitBtn.click();

  // Wait for dialog to close (success state)
  await page.waitForSelector('[role="dialog"]', { state: 'hidden', timeout: 10000 }).catch(() => {});
  await page.waitForTimeout(1500);

  // Verify alert appears in list
  const newAlert = page.getByText(alert.name).first();
  const visible = await newAlert.isVisible().catch(() => false);
  if (!visible) {
    throw new Error(`Alert "${alert.name}" did not appear after creation`);
  }

  console.log(`✅ Created: ${alert.name}`);
}

async function seed() {
  if (!SUPER_ADMIN.password) {
    console.error('❌ No password found. Set one of:');
    console.error('   ADMIN_TEST_PASSWORD=yourpassword');
    console.error('   CANONICAL_TEST_PASSWORD=yourpassword');
    process.exit(1);
  }

  console.log('🚀 Launching headed browser...');
  const browser = await chromium.launch({ headless: false, slowMo: 150 });
  const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
  const page = await context.newPage();

  try {
    console.log(`🔐 Logging in as ${SUPER_ADMIN.email}...`);
    await login(page, SUPER_ADMIN.email, SUPER_ADMIN.password);
    console.log('✅ Logged in');

    for (const alert of DUMMY_ALERTS) {
      await createAlert(page, alert);
    }

    console.log('\n🎉 All 4 dummy job alerts created successfully!');
    console.log('   Close the browser when done reviewing.');

    // Keep browser open for review
    await new Promise(() => {});
  } catch (err: any) {
    console.error('\n❌ Error:', err.message || String(err));
    await browser.close();
    process.exit(1);
  }
}

seed();
