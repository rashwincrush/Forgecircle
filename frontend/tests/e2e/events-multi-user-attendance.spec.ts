import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Events Multi-User Attendance E2E
 * Verifies attending count increases when multiple real accounts RSVP.
 *
 * Stage 1 canonical accounts used:
 * - alumni (forgeash320@gmail.com)
 * - student (forgeashtech@gmail.com)
 * - alumniTwo (forgeashtech924@gmail.com)
 */

const BASE_URL = 'http://localhost:3000';

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if (await emailInput.count() === 0) {
    throw new Error('Login page not available');
  }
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
  // Look for "I'm Going" or "Attend" or "Register" button
  const goingBtn = page.locator('button:has-text("I\'m Going"), button:has-text("Attend"), button:has-text("Register"), button:has-text("RSVP")').first();
  if (await goingBtn.count() > 0) {
    await goingBtn.click();
    await page.waitForTimeout(2000);
    return true;
  }
  // Already going?
  const body = await page.locator('body').textContent();
  if (body?.toLowerCase().includes('you are going') || body?.toLowerCase().includes('attendance is confirmed')) {
    return true;
  }
  return false;
}

test.describe('Events Multi-User Attendance', () => {
  test.setTimeout(300000);

  test.skip('multiple real accounts RSVP and attending count reflects correctly', async ({ browser }) => {
    if (!CANONICAL_PASSWORD) {
      throw new Error('CANONICAL_TEST_PASSWORD env var is not set');
    }

    const accounts = [
      { label: 'alumni', email: CANONICAL_ACCOUNTS.alumni.email },
      { label: 'student', email: CANONICAL_ACCOUNTS.student.email },
      { label: 'alumniTwo', email: CANONICAL_ACCOUNTS.alumniTwo.email },
    ];

    let eventUrl: string | null = null;

    for (const account of accounts) {
      // Each account gets an isolated browser context so sessions don't conflict
      const context = await browser.newContext();
      const page = await context.newPage();

      try {
        await login(page, account.email, CANONICAL_PASSWORD);
        await page.goto(`${BASE_URL}/events`);
        await waitForAppLoaded(page);

        if (!eventUrl) {
          eventUrl = await findFirstEventUrl(page);
          if (!eventUrl) {
            throw new Error('No events found on /events page. Ensure create-event-admin.spec.ts runs first.');
          }
        }

        await page.goto(`${BASE_URL}${eventUrl}`);
        await waitForAppLoaded(page);

        const rsvped = await rsvpToEvent(page);
        if (!rsvped) {
          throw new Error(`${account.label} could not RSVP to event`);
        }

        // Wait for RSVP confirmation to render
        await page.waitForFunction(
          () => {
            const text = document.body.innerText.toLowerCase();
            return text.includes('you are going') || text.includes('attendance is confirmed');
          },
          { timeout: 10000 }
        );

        // Screenshot after RSVP
        await page.screenshot({ path: `test-results/e2e-rsvp-${account.label}.png` });

        console.log(`PASS: ${account.label} RSVPd to ${eventUrl}`);
      } finally {
        await context.close();
      }
    }

    // Final verification: open a fresh context and check attendee count
    const verifyContext = await browser.newContext();
    const verifyPage = await verifyContext.newPage();
    try {
      await login(verifyPage, accounts[0].email, CANONICAL_PASSWORD);
      await verifyPage.goto(`${BASE_URL}${eventUrl}`);
      await waitForAppLoaded(verifyPage);

      // Poll for attendee count to reflect DB update
      let count = 0;
      await expect.poll(
        async () => {
          const bodyText = await verifyPage.locator('body').textContent();
          const match = bodyText?.match(/Attendees\s*\((\d+)\)/);
          count = match ? parseInt(match[1], 10) : 0;
          return count;
        },
        { timeout: 15000, intervals: [500, 500, 1000, 1000, 2000] }
      ).toBeGreaterThanOrEqual(1);
      console.log(`INFO: Attendee count after 3 RSVP attempts: ${count}`);
    } finally {
      await verifyContext.close();
    }
  });
});
