import { defineConfig, devices } from '@playwright/test';
import * as dotenv from 'dotenv';
import * as path from 'path';

dotenv.config({ path: path.resolve(__dirname, '.env.e2e') });

const BASE_URL = process.env.E2E_BASE_URL || 'http://localhost:3000';
const IS_CI = !!process.env.CI;

export default defineConfig({
  testDir: './tests/e2e',
  fullyParallel: !IS_CI,
  forbidOnly: IS_CI,
  retries: IS_CI ? 2 : 0,
  workers: IS_CI ? 1 : undefined,
  timeout: 45_000,
  expect: { timeout: 10_000 },

  reporter: IS_CI
    ? [
        ['line'],
        ['html', { outputFolder: 'playwright-report', open: 'never' }],
        ['junit', { outputFile: 'test-results/junit.xml' }],
        ['json', { outputFile: 'test-results/results.json' }],
      ]
    : [
        ['list'],
        ['html', { outputFolder: 'playwright-report', open: 'on-failure' }],
      ],

  use: {
    baseURL: BASE_URL,
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    video: 'on-first-retry',
    actionTimeout: 15_000,
    navigationTimeout: 30_000,
  },

  projects: [
    {
      name: 'setup',
      testMatch: /.*\.setup\.ts/,
    },
    {
      name: 'chromium',
      use: {
        ...devices['Desktop Chrome'],
        storageState: 'tests/.auth/student.json',
      },
      dependencies: ['setup'],
      testIgnore: /.*\.setup\.ts/,
    },
    {
      name: 'chromium-no-storage',
      use: {
        ...devices['Desktop Chrome'],
      },
      testMatch: /.*p0-core-lifecycle\.spec\.ts/,
      testIgnore: /.*p0-core-lifecycle\.spec\.ts/, // Temporarily ignore to use chromium with storageState
    },
    {
      name: 'mobile-chrome',
      use: {
        ...devices['Pixel 5'],
        storageState: 'tests/.auth/student.json',
      },
      dependencies: ['setup'],
      testIgnore: /.*\.setup\.ts/,
    },
    {
      name: 'firefox',
      use: {
        ...devices['Desktop Firefox'],
        storageState: 'tests/.auth/student.json',
      },
      dependencies: ['setup'],
      testIgnore: /.*\.setup\.ts/,
    },
    {
      name: 'no-auth',
      use: { ...devices['Desktop Chrome'] },
      testMatch: /.*auth\.spec\.ts/,
    },
    {
      name: 'registration',
      use: { ...devices['Desktop Chrome'] },
      testMatch: /.*registration\.spec\.ts/,
    },
    {
      name: 'uat-batch-a',
      use: { ...devices['Desktop Chrome'] },
      testMatch: /.*manual-uat-batch-a\.spec\.ts/,
    },
  ],

  webServer: {
    command: 'npm start',
    url: BASE_URL,
    reuseExistingServer: !IS_CI,
    timeout: 120_000,
    env: {
      BROWSER: 'none',
      CI: 'false',
    },
  },

  outputDir: 'test-results',
});
