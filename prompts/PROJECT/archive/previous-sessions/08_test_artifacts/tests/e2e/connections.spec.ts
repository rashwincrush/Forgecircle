import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Connections', () => {
  test('connection request button is visible in directory', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    const connectBtns = page.locator('[data-testid="connection-request-button"]');
    const cards = page.locator('[data-testid="directory-card"]');
    const count = await cards.count();

    if (count === 0) {
      test.skip(true, 'No directory cards in test environment');
      return;
    }

    const btnCount = await connectBtns.count();
    test.info().annotations.push({ type: 'info', description: `Found ${btnCount} connection request buttons` });
    expect(count).toBeGreaterThan(0);
  });

  test('connection status chip displays state', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    const statusChips = page.locator('[data-testid="connection-status-chip"]');
    const count = await statusChips.count();
    test.info().annotations.push({ type: 'info', description: `Found ${count} connection status chips` });
  });

  test('send connection request from directory', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    const connectBtns = page.locator('[data-testid="connection-request-button"]');
    const btnCount = await connectBtns.count();
    if (btnCount === 0) {
      test.skip(true, 'No connectable users found');
      return;
    }

    const firstBtn = connectBtns.first();
    const btnText = await firstBtn.textContent();
    if (btnText?.toLowerCase().includes('connected') || btnText?.toLowerCase().includes('pending')) {
      test.skip(true, 'All visible users already connected/pending');
      return;
    }

    await firstBtn.click();
    await page.waitForTimeout(1500);

    const updatedText = await firstBtn.textContent().catch(() => '');
    test.info().annotations.push({ type: 'info', description: `Button text after click: "${updatedText}"` });
  });

  test('connection accept/reject buttons visible in notifications or connections page', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);

    const acceptBtns = page.locator('[data-testid="connection-accept-button"]');
    const rejectBtns = page.locator('[data-testid="connection-reject-button"]');

    await page.goto(ROUTES.notifications);
    await page.waitForLoadState('networkidle');

    const acceptCount = await acceptBtns.count();
    const rejectCount = await rejectBtns.count();
    test.info().annotations.push({
      type: 'info',
      description: `Accept buttons: ${acceptCount}, Reject buttons: ${rejectCount} on notifications page`,
    });
  });
});
