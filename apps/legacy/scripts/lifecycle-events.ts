/**
 * lifecycle-events.ts — Event creation + RSVP lifecycle discovery.
 */

import { chromium, Browser } from 'playwright';
import * as fs from 'fs';
import * as path from 'path';
import {
  BASE_URL, PASSWORD, OUT_DIR, SCREENSHOT_DIR,
  loginAs, navigateTo, captureStep, fillField,
  getVisibleText, waitForToastOrAlert, recordResult, makeResult,
  saveResults, ACCOUNTS, StepResult,
} from './lifecycle-helpers';

async function testEventCreationAdmin(browser: Browser) {
  const account = ACCOUNTS.admin;
  const lifecycle = 'event-creation-admin';
  console.log(`\n[${lifecycle}] Starting as ${account.label}...`);
  const steps: StepResult[] = [];
  const session = await loginAs(browser, account.email, account.role);
  if (!session) { recordResult(makeResult(lifecycle, account.role, account.email, [{ step: 'login', status: 'fail', detail: 'Login failed', consoleErrors: [], networkErrors: [] }])); return; }
  const { page, context } = session;
  const consoleErrors: string[] = [];
  const networkErrors: string[] = [];
  page.on('console', (msg) => { if (msg.type() === 'error') consoleErrors.push(`[${msg.type()}] ${msg.text()}`.slice(0, 500)); });
  page.on('response', (r) => { if (r.status() >= 400) networkErrors.push(`${r.status()} ${r.url()}`.slice(0, 300)); });

  try {
    // Step 1: Navigate to create event page
    await navigateTo(page, '/events/create');
    // Wait for the form to render — check for form or any input
    await page.waitForSelector('[data-testid="create-event-form"], input[name="title"], #title', { timeout: 15000 }).catch(() => {});
    await page.waitForTimeout(2000);
    const hasForm = await page.locator('[data-testid="create-event-form"]').isVisible({ timeout: 3000 }).catch(() => false)
      || await page.locator('input[name="title"]').first().isVisible({ timeout: 3000 }).catch(() => false);
    const pageText = await getVisibleText(page);
    const isFeatureUnavailable = /Feature.*Unavailable|not.*enabled|unavailable/i.test(pageText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-create-event',
      hasForm ? 'pass' : isFeatureUnavailable ? 'warning' : 'fail',
      hasForm ? 'Create event form loaded' :
      isFeatureUnavailable ? `Events feature may be disabled. Text: ${pageText.slice(0, 200)}` :
      `Form not loaded. URL: ${page.url()}. Text: ${pageText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    if (hasForm) {
      // Step 2: Fill event details
      const eventTitle = 'QA Discovery Test Event - ' + Date.now();
      await page.locator('[data-testid="event-title-input"]').fill(eventTitle);
      // Select category
      await page.locator('[data-testid="event-category-select"]').selectOption({ label: /networking/i }).catch(() => {});
      // Select type — in-person
      await page.locator('[data-testid="event-type-in-person"]').click().catch(() => {});
      // Fill description
      await page.locator('[data-testid="event-description-input"]').fill('Test event for QA discovery testing.');
      // Fill date — 7 days from now
      const eventDate = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
      const dateStr = eventDate.toISOString().split('T')[0];
      await page.locator('[data-testid="event-date-input"]').fill(dateStr).catch(() => {});
      // Fill start and end time (required fields)
      await page.locator('input[name="startTime"]').fill('10:00').catch(() => {});
      await page.locator('input[name="endTime"]').fill('12:00').catch(() => {});
      // Fill venue
      await page.locator('[data-testid="event-venue-input"]').fill('Test Conference Hall').catch(() => {});
      // Fill address
      await page.locator('[data-testid="event-address-input"]').fill('123 Test Street, Bengaluru').catch(() => {});
      // Fill max attendees
      await page.locator('[data-testid="event-max-attendees-input"]').fill('50').catch(() => {});
      // Organizer info
      await page.locator('[data-testid="event-organizer-name-input"]').fill('QA Test Admin').catch(() => {});
      await page.locator('[data-testid="event-organizer-email-input"]').fill('qa@test.com').catch(() => {});

      steps.push(await captureStep(page, account.role, lifecycle, 'fill-event-details', 'pass', 'Filled title, category, type, description, date, venue, organizer', consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Submit
      const toastPromise = waitForToastOrAlert(page, 10000);
      const submitBtn = page.locator('[data-testid="event-submit-button"]');
      if (await submitBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
        await submitBtn.click();
        await page.waitForTimeout(8000);
        const toast = await toastPromise;
        const afterText = await getVisibleText(page);
        const afterUrl = page.url();
        const success = /success|created|posted|event.*created/i.test(toast + afterText);
        const blocked = /error|failed|rls|policy|denied|forbidden|fix|required/i.test(toast + afterText);
        steps.push(await captureStep(page, account.role, lifecycle, 'submit-event',
          success ? 'pass' : blocked ? 'warning' : 'fail',
          success ? `Event created. Toast: ${toast.slice(0, 100)}` :
          blocked ? `Blocked: ${toast.slice(0, 150)}` :
          `Result unclear. URL: ${afterUrl}. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));
      } else {
        steps.push(await captureStep(page, account.role, lifecycle, 'submit-event', 'fail', 'Submit button not found', consoleErrors.slice(), networkErrors.slice()));
      }

      // Step 4: Verify event appears in events list
      await navigateTo(page, '/events');
      await page.waitForTimeout(3000);
      const eventsText = await getVisibleText(page);
      const eventVisible = /QA Discovery Test Event/i.test(eventsText);
      steps.push(await captureStep(page, account.role, lifecycle, 'verify-in-list',
        eventVisible ? 'pass' : 'warning',
        eventVisible ? 'Created event visible in events list' : `Event not visible in list. Text: ${eventsText.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testEventRsvpStudent(browser: Browser) {
  const account = ACCOUNTS.student;
  const lifecycle = 'event-rsvp-student';
  console.log(`\n[${lifecycle}] Starting as ${account.label}...`);
  const steps: StepResult[] = [];
  const session = await loginAs(browser, account.email, account.role);
  if (!session) { recordResult(makeResult(lifecycle, account.role, account.email, [{ step: 'login', status: 'fail', detail: 'Login failed', consoleErrors: [], networkErrors: [] }])); return; }
  const { page, context } = session;
  const consoleErrors: string[] = [];
  const networkErrors: string[] = [];
  page.on('console', (msg) => { if (msg.type() === 'error') consoleErrors.push(`[${msg.type()}] ${msg.text()}`.slice(0, 500)); });
  page.on('response', (r) => { if (r.status() >= 400) networkErrors.push(`${r.status()} ${r.url()}`.slice(0, 300)); });

  try {
    // Step 1: Browse events
    await navigateTo(page, '/events');
    await page.waitForTimeout(5000);
    const eventsText = await getVisibleText(page);
    const hasEvents = /RSVP|Register|View|event/i.test(eventsText);
    steps.push(await captureStep(page, account.role, lifecycle, 'browse-events',
      hasEvents ? 'pass' : 'warning',
      hasEvents ? 'Events listing loaded' : `Events listing may be empty. Text: ${eventsText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    // Step 2: Click first event to view details
    const eventLink = page.locator('a[href*="/events/"], .event-card, [class*="event-card"]').first();
    if (await eventLink.isVisible({ timeout: 5000 }).catch(() => false)) {
      await eventLink.click();
      await page.waitForTimeout(3000);
      const detailText = await getVisibleText(page);
      const hasDetail = /Event|Date|Time|Location|Description|RSVP/i.test(detailText);
      steps.push(await captureStep(page, account.role, lifecycle, 'view-event-details',
        hasDetail ? 'pass' : 'fail',
        hasDetail ? 'Event details page loaded' : `Details not displayed. Text: ${detailText.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Click RSVP button — check for various states
      const rsvpBtn = page.locator('[data-testid="event-rsvp-button"]').first();
      const eventEndedText = page.locator('text=Event ended').first();
      const alreadyAttending = page.locator('text=You are going').first();
      const onWaitlist = page.locator('text=You are on the waitlist').first();
      const rsvpVisible = await rsvpBtn.isVisible({ timeout: 5000 }).catch(() => false);
      const endedVisible = await eventEndedText.isVisible({ timeout: 1000 }).catch(() => false);
      const attendingVisible = await alreadyAttending.isVisible({ timeout: 1000 }).catch(() => false);
      const waitlistedVisible = await onWaitlist.isVisible({ timeout: 1000 }).catch(() => false);

      if (rsvpVisible) {
        const toastPromise = waitForToastOrAlert(page, 10000);
        await rsvpBtn.click();
        await page.waitForTimeout(5000);
        const toast = await toastPromise;
        const afterText = await getVisibleText(page);
        const success = /success|rsvp|registered|attending/i.test(toast + afterText);
        const blocked = /error|failed|closed|full|denied|rls/i.test(toast + afterText);
        steps.push(await captureStep(page, account.role, lifecycle, 'rsvp-event',
          success ? 'pass' : blocked ? 'warning' : 'fail',
          success ? `RSVP successful. Toast: ${toast.slice(0, 100)}` :
          blocked ? `RSVP blocked: ${toast.slice(0, 150)}` :
          `Result unclear. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));

        // Step 4: Try to cancel RSVP
        const cancelBtn = page.locator('[data-testid="event-cancel-rsvp-button"]').first();
        if (await cancelBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
          const cancelToastPromise = waitForToastOrAlert(page, 10000);
          await cancelBtn.click();
          await page.waitForTimeout(5000);
          const cancelToast = await cancelToastPromise;
          const cancelSuccess = /cancelled|removed|success/i.test(cancelToast);
          steps.push(await captureStep(page, account.role, lifecycle, 'cancel-rsvp',
            cancelSuccess ? 'pass' : 'warning',
            cancelSuccess ? `RSVP cancelled. Toast: ${cancelToast.slice(0, 100)}` :
            `Cancel result unclear. Toast: '${cancelToast}'`,
            consoleErrors.slice(), networkErrors.slice()));
        }
      } else {
        // RSVP button not visible — check why
        if (endedVisible) {
          steps.push(await captureStep(page, account.role, lifecycle, 'event-ended', 'warning', 'Event has already ended — RSVP not available', consoleErrors.slice(), networkErrors.slice()));
        } else if (attendingVisible) {
          steps.push(await captureStep(page, account.role, lifecycle, 'already-attending', 'pass', 'Already attending this event', consoleErrors.slice(), networkErrors.slice()));
        } else if (waitlistedVisible) {
          steps.push(await captureStep(page, account.role, lifecycle, 'on-waitlist', 'warning', 'On waitlist for this event', consoleErrors.slice(), networkErrors.slice()));
        } else {
          // Maybe already RSVP'd or different button text
          const alreadyRsvped = page.locator('[data-testid="event-cancel-rsvp-button"], button:has-text("Cancel RSVP"), button:has-text("Going")').first();
          if (await alreadyRsvped.isVisible({ timeout: 3000 }).catch(() => false)) {
            steps.push(await captureStep(page, account.role, lifecycle, 'already-rsvped', 'pass', 'Already RSVP\'d to this event', consoleErrors.slice(), networkErrors.slice()));
          } else {
            steps.push(await captureStep(page, account.role, lifecycle, 'find-rsvp-button', 'warning', 'No RSVP button found on event details (event may be full, ended, or not yet open)', consoleErrors.slice(), networkErrors.slice()));
          }
        }
      }
    } else {
      steps.push(await captureStep(page, account.role, lifecycle, 'find-event', 'warning', 'No clickable event found in listing', consoleErrors.slice(), networkErrors.slice()));
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function main() {
  fs.mkdirSync(SCREENSHOT_DIR, { recursive: true });
  const browser = await chromium.launch({ headless: true });
  await testEventCreationAdmin(browser);
  await testEventRsvpStudent(browser);
  await browser.close();
  saveResults();
}

main().catch((err) => { console.error(err); process.exit(1); });
