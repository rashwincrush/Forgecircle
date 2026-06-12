import { defineConfig, devices } from '@playwright/test';

/**
 * Playwright E2E config
 * Set PRODUCTION_E2E_BASE_URL to run against production (e.g. https://circle.forgeash.in)
 * Default is local dev server for safety.
 */
const baseURL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3001';

export default defineConfig({
  testDir: './tests/e2e',
  fullyParallel: false,
  workers: 1,
  reporter: 'line',
  use: {
    baseURL,
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    video: 'on-first-retry',
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
  ],
});
