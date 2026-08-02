import { defineConfig, devices } from '@playwright/test';
import * as dotenv from 'dotenv';
import * as path from 'path';

/**
 * Fast headless config for console-error capture runs.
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
  timeout: 180_000,
  reporter: [['list']],
  use: {
    baseURL,
    trace: 'off',
    screenshot: 'off',
    video: 'off',
    headless: true,
    ...devices['Desktop Chrome'],
  },
  projects: [{ name: 'chromium', use: {} }],
});
