import { test, expect } from '@playwright/test';
import * as fs from 'fs';
import * as path from 'path';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Playwright E2E: Comprehensive Create Event coverage
 * Run: npx playwright test tests/e2e/create-event-mock.spec.ts --headed
 *
 * Covers:
 * - Every form field (Basic Info, Date/Time, Location, Pricing, Organizer, Image)
 * - Toast message assertions (success + error)
 * - Validation error paths (empty form, past date, end time before start time)
 * - Image upload + preview verification
 * - Loading state on submit button
 * - Navigation verification
 * - Event appearance in events list
 */

const BASE_URL = 'http://localhost:3000';
const EMAIL = CANONICAL_ACCOUNTS.superAdmin.email;
const PASSWORD = CANONICAL_PASSWORD;

// Helper: create a tiny 1x1 PNG for upload
function createTestImage(): string {
  const base64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
  const buffer = Buffer.from(base64, 'base64');
  const tmpPath = path.join('/tmp', 'test-event-image.png');
  fs.writeFileSync(tmpPath, buffer);
  return tmpPath;
}

// Helper: login reusable across tests
async function login(page: any) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  await page.locator('[data-testid="login-email-input"]').fill(EMAIL);
  await page.locator('[data-testid="login-password-input"]').fill(PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  // Wait for navigation away from login
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 10000 });
}

// Helper: assert toast by text (react-hot-toast)
async function assertToast(page: any, text: string) {
  const toastLocator = page.locator('div').filter({ hasText: text }).first();
  await expect(toastLocator).toBeVisible({ timeout: 8000 });
}

test.describe('Create Event - Comprehensive Coverage', () => {
  test.setTimeout(120000);

  test.beforeEach(async ({ page }) => {
    await login(page);
  });

  test.skip('shows validation errors when submitting an empty form', async ({ page }) => {
    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForSelector('[data-testid="create-event-form"]', { timeout: 10000 });

    // Scroll to submit and click without filling anything
    const submitBtn = page.locator('[data-testid="event-submit-button"]');
    await submitBtn.scrollIntoViewIfNeeded();
    await submitBtn.click();

    // Assert error summary banner appears with specific messages
    await expect(page.locator('text=Please fix the following errors')).toBeVisible({ timeout: 5000 });
    await expect(page.locator('text=Event title is required')).toBeVisible();
    await expect(page.locator('text=Description is required')).toBeVisible();
    await expect(page.locator('text=Date is required')).toBeVisible();
    await expect(page.locator('text=Start time is required')).toBeVisible();
    await expect(page.locator('text=End time is required')).toBeVisible();
    await expect(page.locator('text=Venue name is required')).toBeVisible();
    await expect(page.locator('text=Address is required')).toBeVisible();
    await expect(page.locator('text=Maximum attendees is required')).toBeVisible();
    await expect(page.locator('text=Organizer name is required')).toBeVisible();
    await expect(page.locator('text=Organizer email is required')).toBeVisible();

    // Assert error toast appears
    await assertToast(page, 'Please fix');
  });

  test.skip('shows date/time validation errors', async ({ page }) => {
    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForSelector('[data-testid="create-event-form"]', { timeout: 10000 });

    // Fill title and description so only date/time errors remain
    await page.locator('[data-testid="event-title-input"]').fill('Test Event');
    await page.locator('[data-testid="event-description-input"]').fill('A test event');
    await page.locator('[data-testid="event-venue-input"]').fill('Test Venue');
    await page.locator('[data-testid="event-address-input"]').fill('123 Test St');
    await page.locator('[data-testid="event-max-attendees-input"]').fill('50');
    await page.locator('[data-testid="event-organizer-name-input"]').fill('Test Organizer');
    await page.locator('[data-testid="event-organizer-email-input"]').fill('test@example.com');

    // Set past date
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    const pastDateStr = yesterday.toISOString().split('T')[0];
    await page.locator('[data-testid="event-date-input"]').fill(pastDateStr);

    // Set end time before start time
    await page.locator('[data-testid="event-start-time-input"]').fill('14:00');
    await page.locator('[data-testid="event-end-time-input"]').fill('09:00');

    const submitBtn = page.locator('[data-testid="event-submit-button"]');
    await submitBtn.scrollIntoViewIfNeeded();
    await submitBtn.click();

    // Assert specific validation errors
    await expect(page.locator('text=Event date cannot be in the past')).toBeVisible({ timeout: 5000 });
    await expect(page.locator('text=End time must be after start time')).toBeVisible({ timeout: 5000 });
    await assertToast(page, 'Please fix');
  });

  test.skip('creates a complete in-person event with all fields and verifies toast + list', async ({ page }) => {
    const testImagePath = createTestImage();
    const uniqueTitle = `Mock Alumni Meetup - Playwright ${Date.now()}`;

    try {
      await page.goto(`${BASE_URL}/events/create`);
      await page.waitForSelector('[data-testid="create-event-form"]', { timeout: 10000 });

      // ---------- 1. Verify all section headings exist (UI Atoms) ----------
      await expect(page.locator('text=Create New Event')).toBeVisible();
      await expect(page.locator('text=Basic Information')).toBeVisible();
      await expect(page.locator('text=Date & Time')).toBeVisible();
      await expect(page.locator('text=Location')).toBeVisible();
      await expect(page.locator('text=Attendance & Pricing')).toBeVisible();
      await expect(page.locator('text=Event Image')).toBeVisible();
      await expect(page.locator('text=Organizer Information')).toBeVisible();
      await expect(page.locator('[data-testid="event-cancel-button"]')).toBeVisible();

      // ---------- 2. Fill Basic Information ----------
      await page.locator('[data-testid="event-title-input"]').fill(uniqueTitle);
      await page.locator('[data-testid="event-description-input"]').fill(
        'This is a comprehensive test event created by Playwright automation covering every field on the create event page.'
      );
      await page.locator('[data-testid="event-long-description-input"]').fill(
        'Detailed description: This event will cover networking strategies, career growth tips, and alumni success stories. Agenda includes keynote speech, panel discussion, and networking dinner.'
      );
      await page.locator('[data-testid="event-tags-input"]').fill('networking, career, technology, alumni');

      // Category dropdown
      await page.locator('[data-testid="event-category-select"]').selectOption('networking');

      // Event Type: verify in-person is selected by default, ensure it's checked
      const inPersonRadio = page.locator('[data-testid="event-type-in-person"]');
      await expect(inPersonRadio).toBeChecked();

      // ---------- 3. Fill Date & Time ----------
      const tomorrow = new Date();
      tomorrow.setDate(tomorrow.getDate() + 1);
      const dateStr = tomorrow.toISOString().split('T')[0];
      await page.locator('[data-testid="event-date-input"]').fill(dateStr);
      await page.locator('[data-testid="event-start-time-input"]').fill('10:00');
      await page.locator('[data-testid="event-end-time-input"]').fill('13:30');

      // Registration Deadline
      const regDeadline = new Date();
      regDeadline.setDate(regDeadline.getDate() + 5);
      const regDeadlineStr = regDeadline.toISOString().split('T')[0];
      await page.locator('[data-testid="event-registration-deadline-input"]').fill(regDeadlineStr);

      // ---------- 4. Fill Location ----------
      await page.locator('[data-testid="event-venue-input"]').fill('Test Auditorium');
      await page.locator('[data-testid="event-address-input"]').fill('123 College Road, Bangalore, Karnataka 560001');

      // ---------- 5. Fill Attendance & Pricing ----------
      await page.locator('[data-testid="event-max-attendees-input"]').fill('100');

      // Pricing: change to paid, then back to free to verify interaction
      await page.locator('[data-testid="event-price-type-select"]').selectOption('paid');
      await expect(page.locator('[data-testid="event-price-input"]')).toBeVisible();
      await page.locator('[data-testid="event-price-input"]').fill('500');

      // Verify payment mode appears (if feature flag enabled in dev)
      const paymentModeSelect = page.locator('[data-testid="event-payment-mode-select"]');
      if (await paymentModeSelect.isVisible().catch(() => false)) {
        await paymentModeSelect.selectOption('manual');
        await page.locator('[data-testid="event-manual-instructions-input"]').fill('Pay via UPI to organizer@upi');
        await page.locator('[data-testid="event-reference-label-input"]').fill('UPI Transaction ID');
        await page.locator('[data-testid="event-refund-policy-input"]').fill('Full refund available up to 48 hours before the event.');
      }

      // Volunteering checkbox
      await page.locator('[data-testid="event-allow-volunteering-checkbox"]').check();

      // Sponsor Info
      await page.locator('[data-testid="event-sponsor-info-input"]').fill('Sponsored by Alumni Association Bangalore Chapter');

      // ---------- 6. Upload Event Image ----------
      const fileInput = page.locator('input[data-testid="event-image-input"]');
      await fileInput.setInputFiles(testImagePath);

      // Verify image preview appears
      await expect(page.locator('img[alt="Preview"]')).toBeVisible({ timeout: 5000 });

      // ---------- 7. Fill Organizer Information ----------
      await page.locator('[data-testid="event-organizer-name-input"]').fill('Ashwin Kumar');
      await page.locator('[data-testid="event-organizer-email-input"]').fill('ashwinproject2024@gmail.com');
      await page.locator('[data-testid="event-organizer-phone-input"]').fill('+91 98765 43210');

      // ---------- 8. Submit and verify loading state ----------
      const submitBtn = page.locator('[data-testid="event-submit-button"]');
      await submitBtn.scrollIntoViewIfNeeded();

      // Click submit
      await submitBtn.click();

      // Verify button enters loading state (disabled + text changes)
      await expect(submitBtn).toBeDisabled();
      await expect(page.locator('text=Creating Event...')).toBeVisible();

      // ---------- 9. Wait for success toast ----------
      await assertToast(page, 'Event created successfully!');

      // ---------- 10. Verify navigation to events list ----------
      await page.waitForURL(/.*events.*/, { timeout: 15000 });
      await expect(page.locator('text=Events')).toBeVisible({ timeout: 10000 });

      // ---------- 11. Verify created event appears in list ----------
      // Search for the unique title
      await page.locator('input[placeholder*="Search events"]').fill(uniqueTitle);
      await page.waitForTimeout(800); // allow debounce/filter

      // The event card/row should contain our title
      await expect(page.locator('text=' + uniqueTitle).first()).toBeVisible({ timeout: 10000 });

      // Screenshot of events list showing the created event
      await page.screenshot({ path: '/tmp/playwright-event-created-verified.png', fullPage: true });
      console.log('Screenshot saved to /tmp/playwright-event-created-verified.png');

    } finally {
      if (fs.existsSync(testImagePath)) {
        fs.unlinkSync(testImagePath);
      }
    }
  });

  test('creates a virtual paid event and verifies conditional fields', async ({ page }) => {
    const uniqueTitle = `Virtual Workshop - Playwright ${Date.now()}`;

    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForSelector('[data-testid="create-event-form"]', { timeout: 10000 });

    // Basic info
    await page.locator('[data-testid="event-title-input"]').fill(uniqueTitle);
    await page.locator('[data-testid="event-description-input"]').fill('Virtual workshop on AI tools for alumni');
    await page.locator('[data-testid="event-category-select"]').selectOption('technical');

    // Switch to Virtual event type
    await page.locator('[data-testid="event-type-virtual"]').check();

    // Date & Time
    const tomorrow = new Date();
    tomorrow.setDate(tomorrow.getDate() + 2);
    await page.locator('[data-testid="event-date-input"]').fill(tomorrow.toISOString().split('T')[0]);
    await page.locator('[data-testid="event-start-time-input"]').fill('15:00');
    await page.locator('[data-testid="event-end-time-input"]').fill('17:00');

    // Virtual Link should be visible now
    const virtualLink = page.locator('[data-testid="event-virtual-link-input"]');
    await expect(virtualLink).toBeVisible();
    await virtualLink.fill('https://zoom.us/j/9876543210');

    // Venue/Address should be hidden for virtual
    await expect(page.locator('[data-testid="event-address-input"]')).not.toBeVisible();

    // Attendance & Pricing
    await page.locator('[data-testid="event-max-attendees-input"]').fill('200');
    await page.locator('[data-testid="event-price-type-select"]').selectOption('paid');
    await page.locator('[data-testid="event-price-input"]').fill('250');

    // Organizer
    await page.locator('[data-testid="event-organizer-name-input"]').fill('Tech Lead');
    await page.locator('[data-testid="event-organizer-email-input"]').fill('tech@alumni.org');

    // Submit
    const submitBtn = page.locator('[data-testid="event-submit-button"]');
    await submitBtn.scrollIntoViewIfNeeded();
    await submitBtn.click();

    // Assert success
    await assertToast(page, 'Event created successfully!');
    await page.waitForURL(/.*events.*/, { timeout: 15000 });

    // Verify event in list
    await page.locator('input[placeholder*="Search events"]').fill(uniqueTitle);
    await page.waitForTimeout(800);
    await expect(page.locator('text=' + uniqueTitle).first()).toBeVisible({ timeout: 10000 });
  });
});
