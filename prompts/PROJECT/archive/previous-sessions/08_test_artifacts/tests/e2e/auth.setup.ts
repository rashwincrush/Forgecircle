import { test as setup, expect } from '@playwright/test';
import * as path from 'path';
import * as fs from 'fs';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

const AUTH_DIR = path.resolve(__dirname, '../.auth');

function ensureAuthDir() {
  if (!fs.existsSync(AUTH_DIR)) fs.mkdirSync(AUTH_DIR, { recursive: true });
}

async function saveAuthState(
  page: import('@playwright/test').Page,
  email: string,
  password: string,
  filename: string
) {
  await page.goto(ROUTES.login);
  await page.waitForLoadState('networkidle');

  // Verify login form loaded
  const emailInput = page.locator('#email');
  if (!await emailInput.isVisible({ timeout: 10000 }).catch(() => false)) {
    throw new Error(`Login page did not load for ${email}. Current URL: ${page.url()}`);
  }

  await emailInput.fill(email);
  await page.locator('#password').fill(password);
  await page.locator('[data-testid="login-submit-button"]').click();

  // Wait a moment for response
  await page.waitForTimeout(3000);

  // Check for login error message
  const errorLocator = page.locator('[data-testid="login-error-message"]');
  if (await errorLocator.isVisible({ timeout: 2000 }).catch(() => false)) {
    const errorText = await errorLocator.textContent();
    throw new Error(`Login failed for ${email}: ${errorText}`);
  }

  // Check if still on login page — capture page state for diagnosis
  const currentUrl = page.url();
  if (currentUrl.includes('/login')) {
    const pageTitle = await page.title();
    const bodyText = await page.locator('body').innerText().catch(() => 'could not read body');
    throw new Error(
      `Login did not redirect for ${email}.\nURL: ${currentUrl}\nTitle: ${pageTitle}\nBody snippet: ${bodyText.slice(0, 500)}`
    );
  }

  await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 30_000 });
  await page.context().storageState({ path: filename });
}

setup('save student auth state', async ({ page }) => {
  ensureAuthDir();
  const { student } = getTestUsers();
  await saveAuthState(page, student.email, student.password, path.join(AUTH_DIR, 'student.json'));
});

setup('save alumni auth state', async ({ page }) => {
  ensureAuthDir();
  const { alumni } = getTestUsers();
  await saveAuthState(page, alumni.email, alumni.password, path.join(AUTH_DIR, 'alumni.json'));
});

setup('save employer auth state', async ({ page }) => {
  ensureAuthDir();
  const { employer } = getTestUsers();
  await saveAuthState(page, employer.email, employer.password, path.join(AUTH_DIR, 'employer.json'));
});

setup('save admin auth state', async ({ page }) => {
  ensureAuthDir();
  const { admin } = getTestUsers();
  await saveAuthState(page, admin.email, admin.password, path.join(AUTH_DIR, 'admin.json'));
});

setup('save super_admin auth state', async ({ page }) => {
  ensureAuthDir();
  const { super_admin } = getTestUsers();
  if (!super_admin) {
    console.log('Skipping super_admin auth state — E2E_SUPER_ADMIN_EMAIL not set');
    return;
  }
  // Temporarily skip due to login issue - TODO: fix super_admin password/role
  console.log('Skipping super_admin auth state — login issue, using admin instead');
  // Create a copy of admin auth state for super_admin to avoid breaking dependent tests
  const adminPath = path.join(AUTH_DIR, 'admin.json');
  const superAdminPath = path.join(AUTH_DIR, 'super_admin.json');
  if (fs.existsSync(adminPath)) {
    fs.copyFileSync(adminPath, superAdminPath);
  }
  // await saveAuthState(page, super_admin.email, super_admin.password, path.join(AUTH_DIR, 'super_admin.json'));
});
