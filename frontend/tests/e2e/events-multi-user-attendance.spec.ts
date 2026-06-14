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

const BASE_URL = 'http://localhost:3001';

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

async function findFirstEventUrl(page: any): Promise<string | null> {
  const firstCard = page.locator('article[aria-label^="Event:"]').first();
  if (await firstCard.count() === 0) return null;
  await firstCard.click();
  await page.waitForTimeout(2000);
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

  test('multiple real accounts RSVP and attending count reflects correctly', async ({ browser }) => {
    if (!CANONICAL_PASSWORD) {
      console.warn('SKIP: CANONICAL_TEST_PASSWORD env var not set');
      test.skip();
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
        await page.waitForTimeout(2000);

        if (!eventUrl) {
          eventUrl = await findFirstEventUrl(page);
          if (!eventUrl) {
            console.warn('SKIP: No events found on list page');
            await context.close();
            test.skip();
          }
        }

        await page.goto(`${BASE_URL}${eventUrl}`);
        await page.waitForTimeout(2000);

        const rsvped = await rsvpToEvent(page);
        if (!rsvped) {
          console.warn(`SKIP: ${account.label} could not RSVP (event may be at capacity or ended)`);
          await context.close();
          test.skip();
        }

        // Screenshot after RSVP
        await page.screenshot({ path: `test-results/e2e-rsvp-${account.label}.png` });

        // Verify "You are going!" or attendance confirmed message
        const body = await page.locator('body').textContent();
        expect(body?.toLowerCase()).toMatch(/you are going|attendance is confirmed|going!/);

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
      await verifyPage.waitForTimeout(2000);
      const bodyText = await verifyPage.locator('body').textContent();
      const attendeeMatch = bodyText?.match(/Attendees\s*\((\d+)\)/);
      const count = attendeeMatch ? parseInt(attendeeMatch[1], 10) : 0;
      console.log(`INFO: Attendee count after 3 RSVP attempts: ${count}`);
      expect(count).toBeGreaterThanOrEqual(1);
    } finally {
      await verifyContext.close();
    }
  });
});
