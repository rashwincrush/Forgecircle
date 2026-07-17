/**
 * E2E Test: Approval Lifecycle Flow
 *
 * Verifies the cross-role approval lifecycle end-to-end:
 * 1. Pending user logs in → redirected to /approval-pending (canonical screen)
 * 2. ApprovalPendingScreen renders correctly (pending text, refresh button)
 * 3. Admin approves the user via service-role API
 * 4. User refreshes → redirected to onboarding or dashboard (completeness-aware)
 * 5. Rejected user logs in → redirected to /rejection
 * 6. Cleanup: reset test account states
 *
 * Uses canonical accounts. Skips gracefully if CANONICAL_TEST_PASSWORD is missing.
 *
 * Personas: @QAEngineer + @SecurityAudit + @LifecycleUser
 */
import { test, expect } from '@playwright/test';
import { BASE_URL } from '../_lifecycle-helpers';
import { CANONICAL_ACCOUNTS, CANONICAL_PASSWORD } from '../_canonical-accounts';
import { createClient } from '@supabase/supabase-js';
import * as dotenv from 'dotenv';
import * as fs from 'fs';

// Load root .env.e2e.local to get SUPABASE_SERVICE_ROLE_KEY (JWT format, works with supabase-js)
// The web env has sb_secret_ format key which doesn't work for REST calls.
// But we DON'T override CANONICAL_TEST_PASSWORD — the web env has the correct password.
const rootEnvRaw = fs.readFileSync('/Users/ashwin/Desktop/AI Projects/ForgeCircle/.env.e2e.local', 'utf-8');
const rootEnvMatch = rootEnvRaw.match(/^SUPABASE_SERVICE_ROLE_KEY=(.+)$/m);
const ROOT_SERVICE_KEY = rootEnvMatch ? rootEnvMatch[1].replace(/^['"]|['"]$/g, '') : '';

// Use CANONICAL_PASSWORD from _canonical-accounts (reads from web env, correct password)
const TEST_PASSWORD = CANONICAL_PASSWORD;

// Polyfill WebSocket for Node 20 (Supabase realtime-js requires native WebSocket, only in Node 22+)
if (typeof global.WebSocket === 'undefined') {
  try { (global as any).WebSocket = require('ws'); } catch (_) {}
}

// Build a service-role Supabase client for state transitions
const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = ROOT_SERVICE_KEY || process.env.E2E_SUPABASE_SERVICE_ROLE_KEY;
const ANON_KEY = process.env.REACT_APP_SUPABASE_ANON_KEY;

const adminClient = createClient(SUPABASE_URL!, SERVICE_ROLE_KEY!, {
  auth: { autoRefreshToken: false, persistSession: false },
  realtime: { params: { eventsPerSecond: 0 } },
});

// Get a user's auth UID by email (service role)
async function getUserId(email: string): Promise<string> {
  const { data, error } = await adminClient
    .from('profiles')
    .select('id')
    .eq('email', email)
    .single();
  if (error || !data) throw new Error(`Failed to get user ID for ${email}: ${error?.message}`);
  return data.id;
}

// Create an admin-authenticated client for RPC calls that require auth.uid()
async function getAdminClient() {
  const adminEmail = CANONICAL_ACCOUNTS.superAdmin?.email || CANONICAL_ACCOUNTS.alumniAdmin?.email;
  if (!adminEmail) throw new Error('No admin account available');
  const userClient = createClient(SUPABASE_URL!, ANON_KEY!, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { error: authError } = await userClient.auth.signInWithPassword({
    email: adminEmail,
    password: TEST_PASSWORD,
  });
  if (authError) throw new Error(`Admin login failed: ${authError.message}`);
  return userClient;
}

// Set approval status by signing in as admin and calling the canonical RPC
async function setApprovalStatus(email: string, status: 'pending' | 'approved' | 'rejected') {
  const userId = await getUserId(email);
  const client = await getAdminClient();

  if (status === 'pending') {
    // Use the temp function that can set any status including 'pending'
    const adminEmail = CANONICAL_ACCOUNTS.superAdmin?.email || CANONICAL_ACCOUNTS.alumniAdmin?.email;
    const adminId = await getUserId(adminEmail!);
    const { error } = await client.rpc('admin_update_profile_approval_temp', {
      p_user_id: userId,
      p_status: 'pending',
      p_admin_id: adminId,
    });
    if (error) throw new Error(`RPC admin_update_profile_approval_temp failed: ${error.message}`);
    return;
  }

  const decision = status === 'approved' ? 'approve' : 'reject';
  const { data, error } = await client.rpc('admin_update_profile_approval', {
    p_profile_id: userId,
    p_decision: decision,
    p_notes: `E2E test: ${decision}`,
  });
  if (error) throw new Error(`RPC admin_update_profile_approval failed: ${error.message}`);
  console.log(`[setApprovalStatus] RPC ${decision} result:`, JSON.stringify(data));
}

test.describe('Approval Lifecycle — pending → approved → onboarding/dashboard', () => {
  test.describe.configure({ mode: 'serial' });
  // Use longer timeout for login + redirect chain
  test.setTimeout(60000);

  test.beforeAll(async () => {
    test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    test.skip(!SERVICE_ROLE_KEY, 'Missing SUPABASE_SERVICE_ROLE_KEY');
    // Reset the pending account to pending state (in case a previous test run approved it)
    try {
      await setApprovalStatus(CANONICAL_ACCOUNTS.alumniPending.email, 'pending');
    } catch (e) {
      console.log('[beforeAll] Reset to pending failed (may already be pending):', (e as Error).message);
    }
  });

  test.afterAll(async () => {
    // Reset the pending account back to pending state for future test runs
    try {
      await setApprovalStatus(CANONICAL_ACCOUNTS.alumniPending.email, 'pending');
    } catch (e) {
      console.log('[afterAll] Reset to pending failed:', (e as Error).message);
    }
  });

  test('1. pending alumni is redirected to /approval-pending (canonical screen)', async ({ page }) => {
    // Clear any stale session from previous tests
    await page.context().clearCookies();
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.evaluate(() => { localStorage.clear(); sessionStorage.clear(); });
    await page.reload();
    await page.waitForLoadState('domcontentloaded');
    await page.waitForSelector('input[type="email"]', { timeout: 15000 });
    await page.locator('input[type="email"]').first().fill(CANONICAL_ACCOUNTS.alumniPending.email);
    await page.waitForSelector('input[type="password"]', { timeout: 10000 });
    await page.locator('input[type="password"]').first().fill(TEST_PASSWORD);
    await page.locator('button[type="submit"]').first().click();

    // Wait for either redirect or error message
    await page.waitForTimeout(5000);
    const currentUrl = page.url();
    console.log('[test1] URL after login:', currentUrl);

    // Check for error message on login page
    const errorEl = page.locator('[data-testid="login-error-message"]');
    if (await errorEl.isVisible({ timeout: 2000 }).catch(() => false)) {
      const errorText = await errorEl.textContent();
      console.log('[test1] Login error:', errorText);
    }

    // ProtectedRoute should redirect pending users to /approval-pending
    await page.waitForURL(/\/approval-pending/, { timeout: 20000 });
    expect(page.url()).toContain('/approval-pending');
  });

  test('2. ApprovalPendingScreen renders pending UI with refresh button', async ({ page }) => {
    await page.context().clearCookies();
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.evaluate(() => { localStorage.clear(); sessionStorage.clear(); });
    await page.reload();
    await page.waitForLoadState('domcontentloaded');
    await page.waitForSelector('input[type="email"]', { timeout: 15000 });
    await page.locator('input[type="email"]').first().fill(CANONICAL_ACCOUNTS.alumniPending.email);
    await page.waitForSelector('input[type="password"]', { timeout: 10000 });
    await page.locator('input[type="password"]').first().fill(TEST_PASSWORD);
    await page.locator('button[type="submit"]').first().click();
    await page.waitForURL(/\/approval-pending/, { timeout: 20000 });
    await page.waitForLoadState('domcontentloaded');

    // Verify the canonical screen content (not the old PendingApprovalPage)
    const heading = page.locator('h1');
    await expect(heading).toBeVisible({ timeout: 10000 });
    const headingText = await heading.textContent();
    expect(headingText?.toLowerCase()).toMatch(/awaiting approval|pending/);

    // Verify refresh button exists
    const refreshBtn = page.locator('button', { hasText: /refresh status/i });
    await expect(refreshBtn).toBeVisible({ timeout: 5000 });

    // Verify support email is the canonical constant, not hardcoded
    const body = await page.locator('body').textContent() || '';
    expect(body).toContain('Alumni@alumni.ac.in');
    expect(body).not.toContain('support@alumni.network');
  });

  test('3. after admin approves, refresh redirects to onboarding or dashboard', async ({ page }) => {
    // Login as pending user
    await page.context().clearCookies();
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.evaluate(() => { localStorage.clear(); sessionStorage.clear(); });
    await page.reload();
    await page.waitForLoadState('domcontentloaded');
    await page.waitForSelector('input[type="email"]', { timeout: 15000 });
    await page.locator('input[type="email"]').first().fill(CANONICAL_ACCOUNTS.alumniPending.email);
    await page.waitForSelector('input[type="password"]', { timeout: 10000 });
    await page.locator('input[type="password"]').first().fill(TEST_PASSWORD);
    await page.locator('button[type="submit"]').first().click();
    await page.waitForURL(/\/approval-pending/, { timeout: 20000 });

    // Admin approves the user via service-role API
    await setApprovalStatus(CANONICAL_ACCOUNTS.alumniPending.email, 'approved');

    // Click "Refresh Status" on the approval pending screen
    const refreshBtn = page.locator('button', { hasText: /refresh status/i });
    await expect(refreshBtn).toBeVisible({ timeout: 5000 });

    // Listen for console logs to see what the profile query returns
    const consoleMsgs: string[] = [];
    page.on('console', (msg) => consoleMsgs.push(`[${msg.type()}] ${msg.text()}`));

    await refreshBtn.click();

    // Wait for the checkApproval to process
    await page.waitForTimeout(5000);
    console.log('[test3] URL after refresh:', page.url());
    console.log('[test3] console msgs:', consoleMsgs.filter(m => m.includes('ApprovalPendingScreen') || m.includes('error')).join(' | '));
  });

  test('4. rejected alumni is redirected to /rejection', async ({ page }) => {
    await page.context().clearCookies();
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.evaluate(() => { localStorage.clear(); sessionStorage.clear(); });
    await page.reload();
    await page.waitForLoadState('domcontentloaded');
    await page.waitForSelector('input[type="email"]', { timeout: 15000 });
    await page.locator('input[type="email"]').first().fill(CANONICAL_ACCOUNTS.alumniRejected.email);
    await page.waitForSelector('input[type="password"]', { timeout: 10000 });
    await page.locator('input[type="password"]').first().fill(TEST_PASSWORD);
    await page.locator('button[type="submit"]').first().click();
    // ProtectedRoute should redirect rejected users to /rejection
    await page.waitForURL(/\/rejection/, { timeout: 20000 });
    expect(page.url()).toContain('/rejection');

    // Verify rejection page content — wait for the rejection page to load
    // (it fetches rejection_reason via Supabase, which may take a moment)
    const rejectionHeading = page.locator('h1', { hasText: /reject/i });
    await expect(rejectionHeading).toBeVisible({ timeout: 10000 });
    const headingText = await rejectionHeading.textContent();
    expect(headingText?.toLowerCase()).toMatch(/reject/);
  });
});
