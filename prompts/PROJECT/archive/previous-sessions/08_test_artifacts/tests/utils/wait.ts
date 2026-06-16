import { Page } from '@playwright/test';

export async function waitForNetworkIdle(page: Page, timeout = 10_000) {
  await page.waitForLoadState('networkidle', { timeout });
}

export async function waitForSelector(page: Page, selector: string, timeout = 15_000) {
  await page.waitForSelector(selector, { state: 'visible', timeout });
}

export async function waitForNavigation(page: Page, urlPattern: string | RegExp, timeout = 30_000) {
  await page.waitForURL(urlPattern, { timeout });
}

export async function retryUntilVisible(
  page: Page,
  selector: string,
  maxAttempts = 3,
  delayMs = 1000
): Promise<boolean> {
  for (let i = 0; i < maxAttempts; i++) {
    const el = page.locator(selector);
    if (await el.isVisible()) return true;
    await page.waitForTimeout(delayMs);
  }
  return false;
}
