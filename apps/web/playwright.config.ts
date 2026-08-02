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

// Load local env for the anon key used by the Supabase client in API tests
const localEnvPath = path.resolve(__dirname, '.env.local');
dotenv.config({ path: localEnvPath, override: false });

const baseURL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

export default defineConfig({
  testDir: './tests/e2e',
  fullyParallel: false,
  workers: 1,
  timeout: 120000,
  reporter: [
    ['line'],
    ['./tests/e2e/_skip-threshold-reporter.ts', { threshold: 0.8 }],
  ],
  globalSetup: require.resolve('./tests/e2e/global-setup.ts'),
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
