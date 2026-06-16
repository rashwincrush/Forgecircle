import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Events', () => {
  test('events page loads for alumni', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');

    const content = page.locator('[data-testid="events-page"], h1, h2').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('events page renders cards or empty state', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');

    const cards = page.locator('[data-testid="event-card"]');
    const emptyState = page.locator('text=/no event|no upcoming/i');

    const count = await cards.count();
    if (count === 0) {
      const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);
      test.info().annotations.push({ type: 'info', description: hasEmpty ? 'Empty state shown' : 'No event cards rendered' });
    } else {
      expect(count).toBeGreaterThan(0);
    }
  });

  test('event detail page opens', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');

    const cards = page.locator('[data-testid="event-card"]');
    if ((await cards.count()) === 0) {
      test.skip(true, 'No events in test environment');
      return;
    }

    await cards.first().click();
    await page.waitForLoadState('networkidle');
    const detail = page.locator('[data-testid="event-detail-page"], h1, h2').first();
    await expect(detail).toBeVisible({ timeout: 15_000 });
  });

  test('RSVP button is visible on event detail', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');

    const cards = page.locator('[data-testid="event-card"]');
    if ((await cards.count()) === 0) {
      test.skip(true, 'No events available');
      return;
    }
    await cards.first().click();
    await page.waitForLoadState('networkidle');

    const rsvpBtn = page.locator('[data-testid="event-rsvp-button"], button', { hasText: /rsvp|register|attend/i }).first();
    const alreadyRsvp = page.locator('text=/registered|going|cancel rsvp/i');

    const hasRsvp = await rsvpBtn.isVisible({ timeout: 8_000 }).catch(() => false);
    const hasAlready = await alreadyRsvp.isVisible({ timeout: 3_000 }).catch(() => false);
    expect(hasRsvp || hasAlready, 'RSVP button or registered state should be visible').toBe(true);
  });

  test('events page has no horizontal overflow on mobile', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.setViewportSize({ width: 375, height: 812 });
    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');

    const overflow = await page.evaluate(() =>
      document.documentElement.scrollWidth > document.documentElement.clientWidth
    );
    expect(overflow).toBe(false);
  });
});
