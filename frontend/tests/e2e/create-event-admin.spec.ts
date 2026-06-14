import { test, expect } from '@playwright/test';
import * as fs from 'fs';
import * as path from 'path';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Playwright E2E: Super Admin creates events with full field coverage
 * Run: npx playwright test tests/e2e/create-event-admin.spec.ts --headed
 *
 * Covers:
 * - Complete form field coverage (all atoms)
 * - Toast assertions (success / error)
 * - Validation error paths
 * - Paid event flow with payment settings
 * - Image upload + preview
 * - Loading state + Cancel button
 * - Event verification in list
 */

const BASE_URL = 'http://localhost:3001';
const EMAIL = CANONICAL_ACCOUNTS.superAdmin.email;
const PASSWORD = CANONICAL_PASSWORD;

function createTestImage(): string {
  const base64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
  const buffer = Buffer.from(base64, 'base64');
  const tmpPath = path.join('/tmp', 'test-event-image-admin.png');
  fs.writeFileSync(tmpPath, buffer);
  return tmpPath;
}

async function login(page: any) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  await page.locator('[data-testid="login-email-input"]').fill(EMAIL);
  await page.locator('[data-testid="login-password-input"]').fill(PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 10000 });
}

async function assertToast(page: any, text: string) {
  const toastLocator = page.locator('div').filter({ hasText: text }).first();
  await expect(toastLocator).toBeVisible({ timeout: 8000 });
}

test.describe('Admin Create Event - Full Atom Coverage', () => {
  test.setTimeout(120000);

  test.beforeEach(async ({ page }) => {
    if (!PASSWORD) {
      console.warn('SKIP: CANONICAL_TEST_PASSWORD env var not set');
      test.skip();
    }
    await login(page);
  });

  test('validates required fields and shows specific error toasts', async ({ page }) => {
    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForSelector('[data-testid="create-event-form"]', { timeout: 10000 });

    // Verify all major form sections are present before submitting
    await expect(page.locator('[data-testid="event-title-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-category-select"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-type-in-person"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-type-virtual"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-description-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-long-description-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-tags-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-date-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-start-time-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-end-time-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-registration-deadline-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-venue-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-address-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-max-attendees-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-price-type-select"]')).toBeVisible();
    // File input is visually hidden (styled via label); setInputFiles works on hidden inputs
    await expect(page.locator('input[data-testid="event-image-input"]')).toHaveCount(1);
    await expect(page.locator('[data-testid="event-organizer-name-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-organizer-email-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-organizer-phone-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-sponsor-info-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-allow-volunteering-checkbox"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-cancel-button"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-submit-button"]')).toBeVisible();

    // Submit empty form
    const submitBtn = page.locator('[data-testid="event-submit-button"]');
    await submitBtn.scrollIntoViewIfNeeded();
    await submitBtn.click();

    // All required field errors (organizer name/email are pre-filled from profile)
    const requiredErrors = [
      'Event title is required',
      'Description is required',
      'Date is required',
      'Start time is required',
      'End time is required',
      'Venue name is required',
      'Address is required',
      'Maximum attendees is required',
    ];
    for (const err of requiredErrors) {
      await expect(page.locator(`text=${err}`).first()).toBeVisible({ timeout: 8000 });
    }

    // Toast with aggregated error message
    await assertToast(page, 'Please fix');
  });

  test('creates a paid in-person event with all atoms filled and verifies end-to-end', async ({ page }) => {
    const testImagePath = createTestImage();
    const uniqueTitle = `Admin Super Event - Playwright ${Date.now()}`;

    try {
      await page.goto(`${BASE_URL}/events/create`);
      await page.waitForSelector('[data-testid="create-event-form"]', { timeout: 10000 });

      // ---------- Basic Information ----------
      await page.locator('[data-testid="event-title-input"]').fill(uniqueTitle);
      await page.locator('[data-testid="event-description-input"]').fill(
        'Admin-level comprehensive test event covering every input atom on the create event form.'
      );
      await page.locator('[data-testid="event-long-description-input"]').fill(
        'Full agenda: 09:00 Registration, 10:00 Keynote, 11:30 Panel, 13:00 Lunch, 14:30 Workshops, 16:30 Networking, 18:00 Close. Bring business cards and your elevator pitch.'
      );
      await page.locator('[data-testid="event-tags-input"]').fill('admin-test, e2e, full-coverage, alumni-2025');
      await page.locator('[data-testid="event-category-select"]').selectOption('career');
      await expect(page.locator('[data-testid="event-type-in-person"]')).toBeChecked();

      // ---------- Date & Time ----------
      const eventDate = new Date();
      eventDate.setDate(eventDate.getDate() + 3);
      const dateStr = eventDate.toISOString().split('T')[0];
      await page.locator('[data-testid="event-date-input"]').fill(dateStr);
      await page.locator('[data-testid="event-start-time-input"]').fill('09:30');
      await page.locator('[data-testid="event-end-time-input"]').fill('18:00');

      const regDeadline = new Date();
      regDeadline.setDate(regDeadline.getDate() + 2);
      await page.locator('[data-testid="event-registration-deadline-input"]').fill(regDeadline.toISOString().split('T')[0]);

      // ---------- Location ----------
      await page.locator('[data-testid="event-venue-input"]').fill('Grand Convention Center');
      await page.locator('[data-testid="event-address-input"]').fill('42 Admin Road, Koramangala, Bangalore 560034');

      // ---------- Attendance & Pricing (Paid flow) ----------
      await page.locator('[data-testid="event-max-attendees-input"]').fill('250');
      await page.locator('[data-testid="event-price-type-select"]').selectOption('paid');
      await expect(page.locator('[data-testid="event-price-input"]')).toBeVisible();
      await page.locator('[data-testid="event-price-input"]').fill('750');

      // Payment settings (conditional on feature flag)
      const paymentMode = page.locator('[data-testid="event-payment-mode-select"]');
      if (await paymentMode.isVisible().catch(() => false)) {
        await paymentMode.selectOption('manual');
        await page.locator('[data-testid="event-manual-instructions-input"]').fill(
          'Transfer INR 750 to alumni-foundation@upi. Mention your email in the note.'
        );
        await page.locator('[data-testid="event-reference-label-input"]').fill('UPI Reference Number');
        await page.locator('[data-testid="event-requires-proof-checkbox"]').uncheck();
        await page.locator('[data-testid="event-refund-policy-input"]').fill(
          '50% refund up to 72 hours before event. No refund within 72 hours.'
        );
      }

      // Volunteering + Sponsor
      await page.locator('[data-testid="event-allow-volunteering-checkbox"]').check();
      await page.locator('[data-testid="event-sponsor-info-input"]').fill(
        'Platinum Sponsor: TechCorp India. Gold Sponsor: StartupHub Bangalore.'
      );

      // ---------- Image Upload + Preview ----------
      const fileInput = page.locator('input[data-testid="event-image-input"]');
      await fileInput.setInputFiles(testImagePath);
      await expect(page.locator('img[alt="Preview"]')).toBeVisible({ timeout: 5000 });

      // ---------- Organizer ----------
      await page.locator('[data-testid="event-organizer-name-input"]').fill('Super Admin');
      await page.locator('[data-testid="event-organizer-email-input"]').fill(EMAIL);
      await page.locator('[data-testid="event-organizer-phone-input"]').fill('+91 99887 76655');

      // ---------- Submit ----------
      const submitBtn = page.locator('[data-testid="event-submit-button"]');
      await submitBtn.scrollIntoViewIfNeeded();
      await submitBtn.click();

      // Loading state
      await expect(submitBtn).toBeDisabled();
      await expect(page.locator('text=Creating Event...')).toBeVisible();

      // Success toast + navigation
      await assertToast(page, 'Event created successfully!');
      await page.waitForURL(/.*events.*/, { timeout: 15000 });
      await expect(page.locator('h1:has-text("Events")')).toBeVisible({ timeout: 10000 });

      // Verify in events list
      await page.locator('input[placeholder*="Search events"]').fill(uniqueTitle);
      await page.waitForTimeout(800);
      await expect(page.locator('text=' + uniqueTitle).first()).toBeVisible({ timeout: 10000 });

      await page.screenshot({ path: '/tmp/playwright-admin-event-verified.png', fullPage: true });
      console.log('Screenshot saved to /tmp/playwright-admin-event-verified.png');

    } finally {
      if (fs.existsSync(testImagePath)) {
        fs.unlinkSync(testImagePath);
      }
    }
  });

  test('tests cancel button navigation and virtual event conditional fields', async ({ page }) => {
    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForSelector('[data-testid="create-event-form"]', { timeout: 10000 });

    // Fill a field so we know the form has state
    await page.locator('[data-testid="event-title-input"]').fill('Will be cancelled');

    // Click Cancel
    await page.locator('[data-testid="event-cancel-button"]').click();

    // Should navigate to /events
    await page.waitForURL(/.*events.*/, { timeout: 10000 });
    await expect(page.locator('h1:has-text("Events")')).toBeVisible({ timeout: 10000 });

    // Go back to create event and test virtual type
    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForSelector('[data-testid="create-event-form"]', { timeout: 10000 });

    // Select virtual
    await page.locator('[data-testid="event-type-virtual"]').check();

    // Virtual link should appear, address should disappear
    await expect(page.locator('[data-testid="event-virtual-link-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-address-input"]')).not.toBeVisible();

    // Fill virtual link and switch back to in-person
    await page.locator('[data-testid="event-virtual-link-input"]').fill('https://meet.google.com/test');
    await page.locator('[data-testid="event-type-in-person"]').check();

    // Now address should be visible again and virtual link hidden
    await expect(page.locator('[data-testid="event-address-input"]')).toBeVisible();
    await expect(page.locator('[data-testid="event-virtual-link-input"]')).not.toBeVisible();
  });
});
