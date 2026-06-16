import { Page, Locator, expect } from '@playwright/test';

export async function expectNoHorizontalOverflow(page: Page) {
  const overflow = await page.evaluate(() => {
    return document.documentElement.scrollWidth > document.documentElement.clientWidth;
  });
  expect(overflow, 'Page should not have horizontal overflow').toBe(false);
}

const ALLOWED_CONSOLE_PATTERNS = [
  /Warning: ReactDOM.render is no longer supported/,
  /Warning: Each child in a list/,
  /Download the React DevTools/,
  /\[vite\]/,
  /ResizeObserver loop/,
  /Non-Error promise rejection/,
  // Axe accessibility warnings (color contrast, landmarks)
  /Element has insufficient color contrast/,
  /Some page content is not contained by landmarks/,
  /Fix any of the following:/,
  // Cloudflare / cookie warnings
  /Cloudflare/,
  /cookie.*rejected/i,
  // Supabase realtime / websocket warnings
  /websocket/i,
  /realtime/i,
  // Optional admin backend failures (non-fatal for smoke tests)
  /admin-narrative/,
  /Failed to fetch metrics/,
  /get_admin_dashboard_metrics/,
  /PGRST202.*optional/i,
  /Could not find the function.*admin.*metrics/i,
  // CORS/Network errors for optional services
  /CORS policy.*admin-narrative/,
  /Failed to fetch.*admin-narrative/,
  // General fetch failures for optional services
  /Failed to fetch.*metrics/,
];

export function attachConsoleErrorCapture(page: Page): () => string[] {
  const errors: string[] = [];
  page.on('console', (msg) => {
    if (msg.type() === 'error') {
      const text = msg.text();
      const allowed = ALLOWED_CONSOLE_PATTERNS.some((p) => p.test(text));
      if (!allowed) errors.push(text);
    }
  });
  return () => errors;
}

export async function expectNoSevereConsoleErrors(errors: string[]) {
  expect(errors, `Unexpected console errors: ${errors.join('\n')}`).toHaveLength(0);
}

export async function expectNoBrokenImages(page: Page) {
  const broken = await page.evaluate(() => {
    const imgs = Array.from(document.querySelectorAll('img'));
    return imgs
      .filter((img) => img.complete && img.naturalWidth === 0 && img.src && !img.src.startsWith('data:'))
      .map((img) => img.src);
  });
  expect(broken, `Broken images found: ${broken.join(', ')}`).toHaveLength(0);
}

export async function expectElementClickable(locator: Locator) {
  await expect(locator).toBeVisible();
  await expect(locator).toBeEnabled();
}

export async function expectToastVisible(page: Page) {
  const toast = page.locator('[role="status"], .react-hot-toast, [data-testid="toast"]').first();
  await expect(toast).toBeVisible({ timeout: 8_000 });
}

export async function expectEmptyStateOrRows(page: Page, rowSelector: string, emptySelector: string) {
  const rowCount = await page.locator(rowSelector).count();
  if (rowCount === 0) {
    await expect(page.locator(emptySelector)).toBeVisible({ timeout: 8_000 });
  } else {
    expect(rowCount).toBeGreaterThan(0);
  }
}
