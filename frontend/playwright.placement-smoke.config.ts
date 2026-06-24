import { defineConfig, devices } from '@playwright/test';
import * as dotenv from 'dotenv';
import * as path from 'path';

/**
 * Minimal Playwright config for the placement UI smoke test.
 * No global setup, no data seeding, no destructive operations.
 */

const e2eEnvPath = path.resolve(__dirname, '.env.e2e.local');
dotenv.config({ path: e2eEnvPath, override: false });

const baseURL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

export default defineConfig({
  testDir: './tests/e2e',
  testMatch: 'placement-feature-flag.spec.ts',
  fullyParallel: false,
  workers: 1,
  reporter: 'line',
  webServer: !process.env.PRODUCTION_E2E_BASE_URL
    ? {
        command: 'npm run start',
        url: 'http://localhost:3000',
        reuseExistingServer: true,
        timeout: 120000,
      }
    : undefined,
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
