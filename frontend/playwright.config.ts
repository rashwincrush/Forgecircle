import { defineConfig, devices } from '@playwright/test';
import * as dotenv from 'dotenv';
import * as path from 'path';

/**
 * Playwright E2E config
 * Set PRODUCTION_E2E_BASE_URL to run against production (e.g. https://circle.forgeash.in)
 * Default is local dev server for safety.
 */

// Load E2E-specific env vars (gitignored) so canonical test accounts work
const e2eEnvPath = path.resolve(__dirname, '.env.e2e.local');
dotenv.config({ path: e2eEnvPath, override: false });

const baseURL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

export default defineConfig({
  testDir: './tests/e2e',
  fullyParallel: false,
  workers: 1,
  reporter: 'line',
  globalSetup: require.resolve('./tests/e2e/mentorship/global-setup.ts'),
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
