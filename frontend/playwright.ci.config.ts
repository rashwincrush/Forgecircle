/**
 * Playwright config optimized for CI environments.
 * Use: npx playwright test --config playwright.ci.config.ts
 */
import { defineConfig, devices } from '@playwright/test';

export default defineConfig({
  testDir: './tests/e2e',
  
  // Shorter timeout for CI
  timeout: 60 * 1000,
  expect: { timeout: 15000 },
  
  // Fail fast in CI
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 1 : 0,
  
  // Limit parallelism in CI to avoid resource contention
  workers: process.env.CI ? 2 : undefined,
  
  reporter: [
    ['html', { open: 'never' }],
    ['junit', { outputFile: 'test-results/junit.xml' }],
    ['list'],
  ],

  use: {
    baseURL: process.env.PLAYWRIGHT_BASE_URL || 'http://localhost:3000',
    headless: true,
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
    trace: 'on-first-retry',
  },

  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
  ],
});