/**
 * Shared helpers for V2 pilot E2E matrix.
 */
import { Page } from '@playwright/test';
import { createClient, SupabaseClient } from '@supabase/supabase-js';

if (typeof global.WebSocket === 'undefined') {
  try { (global as any).WebSocket = require('ws'); } catch (_) {}
}

export const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
export const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || '';

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL || '';
const SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.E2E_SUPABASE_SERVICE_ROLE_KEY || '';

export const adminClient: SupabaseClient | null =
  SUPABASE_URL && SERVICE_ROLE_KEY
    ? createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
        auth: { autoRefreshToken: false, persistSession: false },
      })
    : null;

export const SEED_IDS = {
  tenantA: '00000000-0000-0000-0000-000000000001',
  tenantB: '00000000-0000-0000-0000-000000000002',
  groupA: '00000000-0000-0000-0000-00000000003a',
  groupB: '00000000-0000-0000-0000-00000000003b',
  eventA: '00000000-0000-0000-0000-000000000040',
  eventB: '00000000-0000-0000-0000-000000000041',
  jobA: '00000000-0000-0000-0000-000000000044',
  jobB: '00000000-0000-0000-0000-000000000045',
};

export const ACCOUNTS = {
  platformOwner: 'platform.owner@forgecircle.test',
  platformAdmin: 'platform.admin@forgecircle.test',
  acmeOwner: 'acme.owner@forgecircle.test',
  acmeAdmin: 'acme.admin@forgecircle.test',
  acmePlacement: 'acme.placement@forgecircle.test',
  acmeAlumni: 'acme.alumni@forgecircle.test',
  acmeStudent: 'acme.student@forgecircle.test',
  betaOwner: 'beta.owner@forgecircle.test',
  betaAdmin: 'beta.admin@forgecircle.test',
  betaAlumni: 'beta.alumni@forgecircle.test',
  betaStudent: 'beta.student@forgecircle.test',
};

export async function loginV2(page: Page, email: string) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill(PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL(/dashboard|admin|placement|alumni|student|super-admin/, { timeout: 20000 });
}

export async function screenshot(page: Page, name: string) {
  await page.screenshot({ path: `test-results/${name}.png`, fullPage: true });
}
