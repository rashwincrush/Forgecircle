import { defineConfig, devices } from '@playwright/test';
import * as dotenv from 'dotenv';
import * as path from 'path';

/**
 * Playwright config for LIVE, watchable demos.
 *
 * Differences vs the base playwright.config.ts:
 *  - headless: false  → a real Chromium window opens so an audience can watch
 *  - video: 'on'      → always record (base only records on-first-retry)
 *  - slowMo: 120      → human-paced actions
 *  - no globalSetup   → demos run against the already-seeded local stack
 *  - no webServer     → reuse the dev server already running on :3000
 *
 * Usage:
 *   cd apps/web
 *   npx playwright test --config=playwright.demo.config.ts tests/e2e/demo/<spec>.ts
 */
const e2eEnvPath = path.resolve(__dirname, '.env.e2e.local');
dotenv.config({ path: e2eEnvPath, override: false });
const localEnvPath = path.resolve(__dirname, '.env.local');
dotenv.config({ path: localEnvPath, override: false });

const baseURL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

export default defineConfig({
  testDir: './tests/e2e/demo',
  fullyParallel: false,
  workers: 1,
  timeout: 600_000,
  expect: { timeout: 20_000 },
  reporter: [['list']],
  use: {
    baseURL,
    trace: 'on',
    screenshot: 'on',
    video: 'on',
    headless: false,
    launchOptions: { slowMo: 400 },
    ...devices['Desktop Chrome'],
  },
  projects: [
    { name: 'chromium', use: {} },
  ],
});
