/**
 * @fileoverview E2E test for admin CSV import flow.
 * Logs in as an admin, navigates to /admin/csv, uploads a small CSV,
 * maps a column, runs a dry-run, asserts validation results, runs the import,
 * and verifies the target table row was inserted.
 *
 * Personas: @QAEngineer + @DatabaseRLS
 */

import { test, expect } from '@playwright/test';
import * as fs from 'fs';
import * as path from 'path';
import * as dotenv from 'dotenv';
import { createClient } from '@supabase/supabase-js';
import { CANONICAL_ACCOUNTS, CANONICAL_PASSWORD } from './_canonical-accounts';
import { loginAs } from './_lifecycle-helpers';

// Polyfill WebSocket for Node 20 (Supabase realtime-js requires native WebSocket, only in Node 22+)
if (typeof global.WebSocket === 'undefined') {
  try { (global as any).WebSocket = require('ws'); } catch (_) {}
}

// Load root .env.e2e.local for the service-role key used to verify DB inserts
const rootEnvPath = '/Users/ashwin/Desktop/AI Projects/ForgeCircle/.env.e2e.local';
if (fs.existsSync(rootEnvPath)) {
  dotenv.config({ path: rootEnvPath, override: false });
}

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.E2E_SUPABASE_SERVICE_ROLE_KEY || '';

const adminClient = SUPABASE_URL && SERVICE_ROLE_KEY
  ? createClient(SUPABASE_URL, SERVICE_ROLE_KEY, { auth: { autoRefreshToken: false, persistSession: false } })
  : null;

const HAS_ADMIN = Boolean(CANONICAL_PASSWORD) && Boolean(CANONICAL_ACCOUNTS.alumniAdmin?.email);

test.describe('Admin CSV Import Flow', () => {
  test.setTimeout(60000);

  test('admin can upload, dry-run, and import a CSV into profiles', async ({ page }, testInfo) => {
    test.skip(!HAS_ADMIN, 'Missing admin credentials');
    test.skip(!adminClient, 'Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY for verification');

    const timestamp = Date.now();
    const uniqueEmail = `e2e.csv.import.${timestamp}@forgecircle.in`;
    const csvContent = `email,first_name\n${uniqueEmail},CSV\n`;
    const csvPath = testInfo.outputPath('admin-import-test.csv');
    fs.mkdirSync(path.dirname(csvPath), { recursive: true });
    fs.writeFileSync(csvPath, csvContent, 'utf-8');

    // 1. Log in as admin
    await loginAs(page, 'alumniAdmin');

    // 2. Navigate to CSV import page
    await page.goto('/admin/csv');
    await page.waitForLoadState('networkidle');
    await expect(page.getByText('CSV Import & Export')).toBeVisible({ timeout: 15000 });

    // 3. Upload CSV file
    await page.setInputFiles('#csv-file-input', csvPath);
    await expect(page.getByText(/Selected file:/)).toBeVisible({ timeout: 10000 });

    // 4. Select target table profiles
    await page.locator('[aria-labelledby="target-table-label"]').first().click();
    await page.getByRole('option', { name: 'User Profiles' }).click();

    // 5. Proceed to mapping
    await page.getByRole('button', { name: 'Next' }).click();
    await expect(page.getByText('Step 2: Map CSV columns to database fields')).toBeVisible({ timeout: 10000 });

    // 6. Map the email column
    await page.locator('table tbody .MuiSelect-select').first().click();
    await page.getByRole('option', { name: /email \(text\)/ }).first().click();

    // 7. Run dry-run
    await page.getByRole('button', { name: 'Dry Run & Review' }).click();
    await expect(page.getByText('Step 3: Review and Import')).toBeVisible({ timeout: 20000 });
    await expect(page.getByText('Dry Run Summary')).toBeVisible({ timeout: 10000 });

    // 8. Execute import
    await page.getByRole('button', { name: 'Import Data' }).click();
    await expect(page.getByText(/Import completed/)).toBeVisible({ timeout: 20000 });

    // 9. Verify target table row inserted
    const { data, error } = await adminClient!.from('profiles').select('id').eq('email', uniqueEmail).single();
    expect(error).toBeNull();
    expect(data).not.toBeNull();
    expect(data?.id).toBeTruthy();
  });
});
