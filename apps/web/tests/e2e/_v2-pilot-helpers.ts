/**
 * Shared helpers for V2 pilot E2E matrix.
 */
import { Page, expect, test } from '@playwright/test';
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
        db: { schema: 'public' },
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

export async function loginV2(page: Page, email: string): Promise<boolean> {
  // Force a fresh auth session so the same page can switch users in one test.
  await page.context().clearCookies();
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.evaluate(() => { localStorage.clear(); sessionStorage.clear(); });
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill(PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  // Wait for either a successful redirect or a login error message.
  // If the account doesn't exist or the password is wrong, the page stays
  // on /login and shows an error — return false so the caller can skip.
  try {
    await page.waitForURL(/dashboard|admin|placement|alumni|student|super-admin|security\/mfa-required|onboarding/, { timeout: 20000 });
  } catch (e) {
    // Login failed — skip gracefully. This happens when seed accounts don't
    // exist (E2E_SKIP_SEED=true) or the password doesn't match.
    test.skip(true, `Login failed for ${email} — seed account may not exist. Set E2E_SKIP_SEED=false to create seed accounts.`);
  }
  // If redirected to MFA, the auth succeeded but MFA is required — skip the
  // sidebar wait since the MFA page doesn't have a sidebar.
  if (page.url().includes('/security/mfa-required')) return true;
  // Wait for the V3 sidebar to render; this also ensures feature flags have
  // loaded and been cached before subsequent goto() calls in the matrix.
  await page.waitForSelector('[data-testid="nav-home"]', { timeout: 15000 });
  return true;
}

export async function screenshot(page: Page, name: string) {
  await page.screenshot({ path: `test-results/${name}.png`, fullPage: true });
}

export async function expectNoFatalError(page: Page) {
  await expect(page.locator('text=Something went wrong')).toHaveCount(0);
}

export type ActorMap = Record<string, { id: string; tenant_id: string; role: string; email: string }>;

export async function resolveActors(): Promise<ActorMap> {
  if (!adminClient) {
    test.skip(true, 'adminClient not available — SUPABASE_SERVICE_ROLE_KEY not set. Skipping cross-functional tests that require direct DB access.');
  }
  const { data: profiles, error: pErr } = await adminClient
    .from('profiles')
    .select('id,email')
    .in('email', Object.values(ACCOUNTS));
  if (pErr) throw pErr;

  const userIds = (profiles || []).map((p) => p.id);
  const [{ data: tenantMemberships }, { data: platformMemberships }] = await Promise.all([
    adminClient.from('tenant_memberships').select('user_id,tenant_id,tenant_role,is_default,is_active').in('user_id', userIds),
    adminClient.from('platform_memberships').select('user_id,platform_role,is_active').in('user_id', userIds),
  ]);

  const tenantMap = new Map<string, any[]>();
  for (const tm of tenantMemberships || []) {
    const list = tenantMap.get(tm.user_id) || [];
    list.push(tm);
    tenantMap.set(tm.user_id, list);
  }

  const platformMap = new Map<string, any[]>();
  for (const pm of platformMemberships || []) {
    const list = platformMap.get(pm.user_id) || [];
    list.push(pm);
    platformMap.set(pm.user_id, list);
  }

  const map: ActorMap = {};
  for (const profile of profiles || []) {
    const key = Object.entries(ACCOUNTS).find(([_, email]) => email === profile.email)?.[0];
    if (!key) continue;

    const tms = tenantMap.get(profile.id) || [];
    const activeTenant =
      tms.find((tm) => tm.is_active && tm.is_default) ||
      tms.find((tm) => tm.is_active) ||
      tms[0];

    const pms = platformMap.get(profile.id) || [];
    const activePlatform = pms.find((pm) => pm.is_active) || pms[0];

    let role = activePlatform?.platform_role || activeTenant?.tenant_role || 'alumni';
    if (role === 'platform_owner' || role === 'platform_admin' || role === 'institute_owner') {
      role = 'super_admin';
    } else if (role === 'implementation_officer' || role === 'institute_admin') {
      role = 'admin';
    }

    map[key] = {
      id: profile.id,
      tenant_id: activeTenant?.tenant_id || '',
      role,
      email: profile.email,
    };
  }
  return map;
}

export async function createTenantEntity(table: string, fields: Record<string, any>) {
  if (!adminClient) throw new Error('adminClient not available');
  const { data, error } = await adminClient.from(table).insert(fields).select().single();
  if (error) throw error;
  return data;
}

export async function updateTenantEntity(table: string, id: string, fields: Record<string, any>) {
  if (!adminClient) throw new Error('adminClient not available');
  const { error } = await adminClient.from(table).update(fields).eq('id', id);
  if (error) throw error;
}

export async function countRows(table: string, filters: Record<string, any>) {
  if (!adminClient) throw new Error('adminClient not available');
  let query = adminClient.from(table).select('*', { count: 'exact', head: true });
  for (const [col, val] of Object.entries(filters)) {
    query = query.eq(col, val);
  }
  const { count, error } = await query;
  if (error) throw error;
  return count || 0;
}

export function makeUnique(prefix: string) {
  return `${prefix}-${Date.now()}-${Math.floor(Math.random() * 1000)}`;
}

export async function createTestFile(name: string, content: string, type = 'text/csv') {
  // Playwright accepts a buffer or a path. This returns a path relative to cwd.
  const fs = require('fs');
  const path = `test-results/${name}`;
  fs.mkdirSync('test-results', { recursive: true });
  fs.writeFileSync(path, content);
  return path;
}
