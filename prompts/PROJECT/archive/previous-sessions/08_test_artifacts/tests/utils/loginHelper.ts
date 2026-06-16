import { Page } from '@playwright/test';
import { getTestUsers } from '../fixtures/users';

/**
 * Robust login helper with fallback selectors and error handling
 */
export async function loginUser(page: Page, role: 'student' | 'employer' | 'admin' | 'alumni' | 'super_admin'): Promise<void> {
  const users = getTestUsers();
  const user = users[role];
  
  await page.goto('/login');
  await page.waitForLoadState('networkidle');
  
  // Wait for page to be fully loaded
  await page.waitForTimeout(1000);
  
  // Try multiple selector strategies for email input
  const emailSelectors = [
    '[data-testid="login-email-input"]',
    '#email',
    'input[type="email"]',
    'input[name="email"]'
  ];
  
  let emailInput = null;
  for (const selector of emailSelectors) {
    try {
      emailInput = page.locator(selector).first();
      await emailInput.waitFor({ state: 'visible', timeout: 3000 });
      break;
    } catch (e) {
      continue;
    }
  }
  
  if (!emailInput) {
    throw new Error('Could not find email input field with any selector');
  }
  
  await emailInput.fill(user.email);
  
  // Try multiple selector strategies for password input
  const passwordSelectors = [
    '[data-testid="login-password-input"]',
    '#password',
    'input[type="password"]',
    'input[name="password"]'
  ];
  
  let passwordInput = null;
  for (const selector of passwordSelectors) {
    try {
      passwordInput = page.locator(selector).first();
      await passwordInput.waitFor({ state: 'visible', timeout: 3000 });
      break;
    } catch (e) {
      continue;
    }
  }
  
  if (!passwordInput) {
    throw new Error('Could not find password input field with any selector');
  }
  
  await passwordInput.fill(user.password);
  
  // Try multiple selector strategies for submit button
  const submitSelectors = [
    '[data-testid="login-submit-button"]',
    'button[type="submit"]',
    'button:has-text("Sign In")',
    'button:has-text("Login")'
  ];
  
  let submitButton = null;
  for (const selector of submitSelectors) {
    try {
      submitButton = page.locator(selector).first();
      await submitButton.waitFor({ state: 'visible', timeout: 3000 });
      break;
    } catch (e) {
      continue;
    }
  }
  
  if (!submitButton) {
    throw new Error('Could not find submit button with any selector');
  }
  
  await submitButton.click();
  
  // Wait for navigation
  await page.waitForTimeout(3000);
  
  // Verify we're no longer on login page
  const currentUrl = page.url();
  if (currentUrl.includes('/login')) {
    throw new Error('Login failed - still on login page after submission');
  }
}

/**
 * Login helper for multi-context scenarios
 */
export async function loginUserWithContext(page: Page, role: 'student' | 'employer' | 'admin' | 'alumni' | 'super_admin'): Promise<void> {
  await loginUser(page, role);
}
