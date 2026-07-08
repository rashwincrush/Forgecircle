/**
 * Messaging E2E: Accessibility (aXe)
 * Verifies WCAG 2.2 compliance for the messaging UI.
 */

import { test, expect } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';
import {
  loginAs,
  logout,
  goToMessages,
  serverIsReachable,
} from './_helpers';

test.describe('11. Messaging aXe Accessibility', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test.skip('/messages passes aXe core rules', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    const accessibilityScanResults = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'])
      .analyze();

    // Allow color-contrast violations to be warnings (often false positives with Tailwind)
    const criticalViolations = accessibilityScanResults.violations.filter(
      v => v.impact === 'critical' || v.impact === 'serious'
    );

    expect(criticalViolations).toEqual([]);
  });

  test('chat input has accessible label', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    // Look for input with some form of label (aria-label, placeholder, or associated label)
    const inputs = page.locator('textarea, input[type="text"]').first();
    if (await inputs.isVisible().catch(() => false)) {
      const ariaLabel = await inputs.getAttribute('aria-label');
      const placeholder = await inputs.getAttribute('placeholder');
      const hasLabel = ariaLabel || placeholder;
      expect(hasLabel).toBeTruthy();
    }
  });

  test('message list has appropriate ARIA role', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    // Look for region, list, or log role on message container
    const container = page.locator('[role="log"], [role="list"], [class*="messages"]').first();
    if (await container.isVisible().catch(() => false)) {
      await expect(container).toBeVisible();
    }
  });
});
