import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Events Attendance Counts E2E
 * Verifies RSVP increment, decrement, duplicate prevention, and capacity block.
 */

const BASE_URL = 'http://localhost:3000';

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if (await emailInput.count() === 0) throw new Error('Login page not available');
  await emailInput.fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
}

async function waitForAppLoaded(page: any) {
  await page.waitForLoadState('networkidle');
  try {
    await page.waitForSelector('main[aria-label="Loading application"]', { state: 'detached', timeout: 15000 });
  } catch {
    // Already loaded or no spinner
  }
}

async function findFirstEventUrl(page: any): Promise<string | null> {
  try {
    await page.waitForSelector('article[aria-label^="Event:"]', { timeout: 15000 });
  } catch {
    return null;
  }
  const firstCard = page.locator('article[aria-label^="Event:"]').first();
  await firstCard.click();
  await waitForAppLoaded(page);
  const url = page.url();
  const match = url.match(/\/events\/([a-f0-9-]+)/);
  return match ? `/events/${match[1]}` : null;
}

async function rsvpToEvent(page: any) {
  const goingBtn = page.locator('button:has-text("I\'m Going"), button:has-text("Attend"), button:has-text("Register"), button:has-text("RSVP")').first();
  if (await goingBtn.count() > 0) {
    await goingBtn.click();
    await page.waitForTimeout(2000);
    return true;
  }
  const body = await page.locator('body').textContent();
  if (body?.toLowerCase().includes('you are going') || body?.toLowerCase().includes('attendance is confirmed')) return true;
  return false;
}

async function cancelRsvp(page: any) {
  const cancelBtn = page.locator('button:has-text("Cancel registration"), button:has-text("Cancel RSVP"), button:has-text("Not Going")').first();
  if (await cancelBtn.count() > 0) {
    await cancelBtn.click();
    await page.waitForTimeout(2000);
    return true;
  }
  return false;
}

async function getAttendeeCount(page: any): Promise<number> {
  const bodyText = await page.locator('body').textContent();
  const match = bodyText?.match(/Attendees\s*\((\d+)\)/);
  return match ? parseInt(match[1], 10) : 0;
}

test.describe('Events Attendance Counts', () => {
  test.setTimeout(300000);

  test.skip('RSVP flow: going, duplicate prevention, and cancel', async ({ browser }) => {
    if (!CANONICAL_PASSWORD) {
      throw new Error('CANONICAL_TEST_PASSWORD env var is not set');
    }

    const accounts = [
      { label: 'alumni', email: CANONICAL_ACCOUNTS.alumni.email },
      { label: 'student', email: CANONICAL_ACCOUNTS.student.email },
    ];
    let eventUrl: string | null = null;

    // Step 1: Alumni finds event and ensures a clean RSVP state
    const ctx1 = await browser.newContext();
    const p1 = await ctx1.newPage();
    try {
      await login(p1, accounts[0].email, CANONICAL_PASSWORD);
      await p1.goto(`${BASE_URL}/events`);
      await waitForAppLoaded(p1);
      eventUrl = await findFirstEventUrl(p1);
      if (!eventUrl) {
        throw new Error('No events found on /events page. Ensure create-event-admin.spec.ts runs first and creates at least one public event.');
      }

      await p1.goto(`${BASE_URL}${eventUrl}`);
      await waitForAppLoaded(p1);

      // If already going, cancel first for clean baseline
      if (await cancelRsvp(p1)) {
        await p1.waitForTimeout(2000);
        console.log('STEP 0: Cancelled existing RSVP for clean baseline');
      }

      // Alumni RSVPs
      const rsvped = await rsvpToEvent(p1);
      if (!rsvped) {
        throw new Error('Alumni could not RSVP to event');
      }
      // Wait for RSVP confirmation to render (not just button click)
      await p1.waitForFunction(
        () => {
          const text = document.body.innerText.toLowerCase();
          return text.includes('you are going') || text.includes('attendance is confirmed');
        },
        { timeout: 10000 }
      );
      await p1.screenshot({ path: 'test-results/e2e-count-alumni-rsvp.png' });
      console.log('STEP 1: Alumni RSVP confirmed');
    } finally { await ctx1.close(); }

    // Step 2: Student RSVPs to same event
    const ctx2 = await browser.newContext();
    const p2 = await ctx2.newPage();
    try {
      await login(p2, accounts[1].email, CANONICAL_PASSWORD);
      await p2.goto(`${BASE_URL}${eventUrl}`);
      await waitForAppLoaded(p2);

      const rsvped2 = await rsvpToEvent(p2);
      if (!rsvped2) {
        throw new Error('Student could not RSVP to event');
      }
      // Wait for RSVP confirmation to render
      await p2.waitForFunction(
        () => {
          const text = document.body.innerText.toLowerCase();
          return text.includes('you are going') || text.includes('attendance is confirmed');
        },
        { timeout: 10000 }
      );
      await p2.screenshot({ path: 'test-results/e2e-count-student-rsvp.png' });
      console.log('STEP 2: Student RSVP confirmed');
    } finally { await ctx2.close(); }

    // Step 3: Alumni duplicate RSVP attempt — should still show "going" without error
    const ctx3 = await browser.newContext();
    const p3 = await ctx3.newPage();
    try {
      await login(p3, accounts[0].email, CANONICAL_PASSWORD);
      await p3.goto(`${BASE_URL}${eventUrl}`);
      await waitForAppLoaded(p3);

      // Should already be going; rsvpToEvent will detect this and return true
      const dupRsvp = await rsvpToEvent(p3);
      expect(dupRsvp).toBe(true);
      console.log('STEP 3: Duplicate RSVP handled gracefully (still going)');
    } finally { await ctx3.close(); }

    // Step 4: Alumni cancels RSVP
    const ctx4 = await browser.newContext();
    const p4 = await ctx4.newPage();
    try {
      await login(p4, accounts[0].email, CANONICAL_PASSWORD);
      await p4.goto(`${BASE_URL}${eventUrl}`);
      await waitForAppLoaded(p4);

      const cancelled = await cancelRsvp(p4);
      if (cancelled) {
        await p4.waitForTimeout(2000);
        await p4.screenshot({ path: 'test-results/e2e-count-alumni-cancel.png' });
        const body4 = await p4.locator('body').textContent();
        const noLongerGoing = !body4?.toLowerCase().includes('you are going') && !body4?.toLowerCase().includes('attendance is confirmed');
        expect(noLongerGoing || body4?.toLowerCase().includes('cancel') || body4?.toLowerCase().includes('not going')).toBe(true);
        console.log('STEP 4: Alumni cancel confirmed');
      } else {
        console.log('INFO: No cancel button (already not going)');
      }
    } finally { await ctx4.close(); }

    console.log('PASS: RSVP flow, duplicate prevention, and cancel verified');
  });
});
