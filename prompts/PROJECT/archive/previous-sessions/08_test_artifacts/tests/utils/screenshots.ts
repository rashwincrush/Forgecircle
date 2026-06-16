import { Page } from '@playwright/test';

export async function screenshotMilestone(page: Page, label: string) {
  await page.screenshot({ path: `test-results/milestones/${label}.png`, fullPage: false });
}

export async function maskDynamicContent(page: Page) {
  await page.addStyleTag({
    content: `
      [data-testid="unread-count-badge"],
      time, .timestamp, .relative-time,
      [class*="avatar"], img[alt*="avatar"],
      [class*="notification-count"] {
        visibility: hidden !important;
      }
      *, *::before, *::after {
        animation-duration: 0s !important;
        animation-delay: 0s !important;
        transition-duration: 0s !important;
        transition-delay: 0s !important;
      }
    `,
  });
}
