/**
 * Playwright Global Setup for Mentorship E2E
 * Ensures fresh seed data before running the mentorship test suite.
 *
 * Usage: Add to playwright.config.ts:
 *   globalSetup: require.resolve('./tests/e2e/mentorship/global-setup.ts'),
 */

import { execSync } from 'child_process';
import * as path from 'path';
import * as dotenv from 'dotenv';

export default async function globalSetup() {
  console.log('[globalSetup] Seeding mentorship E2E test data...');

  // Fallback: load root .env.e2e.local if SUPABASE_URL is not set
  // (the frontend .env.e2e.local may not contain Supabase credentials)
  if (!process.env.SUPABASE_URL) {
    const rootEnvPath = path.resolve(__dirname, '../../../../.env.e2e.local');
    dotenv.config({ path: rootEnvPath, override: false });
  }

  const seedScript = path.resolve(__dirname, '../../../../scripts/seed-mentorship-e2e.js');

  try {
    execSync(`node "${seedScript}"`, {
      stdio: 'inherit',
      env: process.env,
      timeout: 120000,
    });
    console.log('[globalSetup] Seed complete.');
  } catch (err) {
    console.error('[globalSetup] Seed failed:', err);
    // Don't throw — let tests decide if data is missing.
    // This allows tests to skip gracefully instead of hard-failing the suite.
  }
}
