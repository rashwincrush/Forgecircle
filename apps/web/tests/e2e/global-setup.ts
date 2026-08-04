/**
 * Shared Playwright Global Setup for role/module E2E closure.
 *
 * Runs the existing mentorship seed (for backwards compatibility) and then
 * the canonical accounts seed so placement officer and other canonical accounts
 * exist before role tests run.
 *
 * Dry-run safe: scripts are only executed with E2E_TEST_MODE=true and a RUN_ID.
 * No credentials are logged.
 */

import { execSync } from 'child_process';
import * as path from 'path';
import * as dotenv from 'dotenv';

export default async function globalSetup() {
  // Production mode: skip seeding if E2E_SKIP_SEED is set.
  // Canonical accounts already exist in production Supabase.
  if (process.env.E2E_SKIP_SEED === 'true') {
    console.log('[globalSetup] E2E_SKIP_SEED=true — skipping all seeding. Using existing production accounts.');
    console.log('[globalSetup] Seed complete (skipped).');
    return;
  }

  console.log('[globalSetup] Seeding shared E2E test data...');

  // Load frontend env (REACT_APP_SUPABASE_URL, E2E_SUPABASE_SERVICE_ROLE_KEY, CANONICAL_TEST_PASSWORD)
  const frontendEnvPath = path.resolve(__dirname, '../../.env.e2e.local');
  dotenv.config({ path: frontendEnvPath, override: false });

  // Load root env (SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY) if not already present
  if (!process.env.SUPABASE_URL) {
    const rootEnvPath = path.resolve(__dirname, '../../../../.env.e2e.local');
    dotenv.config({ path: rootEnvPath, override: false });
  }

  const runId = process.env.RUN_ID || 'local-fix-2026-06-25';

  // Ensure the canonical seed uses the same service-role key as the mentorship seed
  // when both envs are loaded, because the frontend env key may target a different project.
  const effectiveServiceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.E2E_SUPABASE_SERVICE_ROLE_KEY;

  const env = {
    ...process.env,
    E2E_TEST_MODE: 'true',
    RUN_ID: runId,
    ...(effectiveServiceRoleKey && {
      SUPABASE_SERVICE_ROLE_KEY: effectiveServiceRoleKey,
      E2E_SUPABASE_SERVICE_ROLE_KEY: effectiveServiceRoleKey,
    }),
  };

  const mentorshipSeed = path.resolve(__dirname, '../../../../scripts/seed-mentorship-e2e.js');
  const mentorshipDeepSeed = path.resolve(__dirname, '../../../../scripts/seed-mentorship-deep.js');
  const canonicalSeed = path.resolve(__dirname, '../../../../scripts/seed-local-canonical-accounts.js');

  try {
    console.log('[globalSetup] Running mentorship seed...');
    execSync(`node "${mentorshipSeed}"`, {
      stdio: 'inherit',
      env,
      timeout: 120000,
    });
  } catch (err) {
    console.error('[globalSetup] Mentorship seed failed:', err);
    // Continue so canonical seed can still run; tests will decide if data is missing.
  }

  try {
    console.log('[globalSetup] Running deep mentorship child-workflow seed...');
    execSync(`node "${mentorshipDeepSeed}"`, {
      stdio: 'inherit',
      env,
      timeout: 120000,
    });
  } catch (err) {
    console.error('[globalSetup] Deep mentorship seed failed:', err);
    // Tests can still pass with base mentorship data only.
  }

  try {
    console.log('[globalSetup] Running canonical accounts seed...');
    execSync(`node "${canonicalSeed}" --apply --run-id ${runId}`, {
      stdio: 'inherit',
      env,
      timeout: 120000,
    });
  } catch (err) {
    console.error('[globalSetup] Canonical seed failed:', err);
    // Don't throw — let tests decide if data is missing.
  }

  console.log('[globalSetup] Seed complete.');
}
