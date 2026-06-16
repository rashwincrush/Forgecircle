import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';

export class LoginPage extends BasePage {
  // Login form elements
  get emailInput() {
    return this.page.locator('#email, [data-testid="login-email-input"]');
  }

  get passwordInput() {
    return this.page.locator('#password, [data-testid="login-password-input"]');
  }

  get submitButton() {
    return this.page.locator('[data-testid="login-submit-button"], button[type="submit"]');
  }

  get errorMessage() {
    return this.page.locator('[data-testid="login-error-message"], .error, .alert-error');
  }

  get loginForm() {
    return this.page.locator('form');
  }

  // Page methods
  async navigate() {
    await this.page.goto('/login');
    await this.waitForPageLoad();
  }

  async verifyLoginPage() {
    await expect(this.emailInput).toBeVisible({ timeout: 10_000 });
    await expect(this.passwordInput).toBeVisible();
    await expect(this.submitButton).toBeVisible();
  }

  async login(email: string, password: string) {
    await this.emailInput.fill(email);
    await this.passwordInput.fill(password);
    await this.submitButton.click();
    
    // Wait for navigation or error
    await this.page.waitForTimeout(3000);
    
    // Check for login error
    if (await this.errorMessage.isVisible({ timeout: 2000 }).catch(() => false)) {
      const errorText = await this.errorMessage.textContent();
      throw new Error(`Login failed: ${errorText}`);
    }
    
    // Verify successful login (not on login page anymore)
    await expect(this.page).not.toHaveURL(/\/login/, { timeout: 30_000 });
  }

  async loginExpectingError(email: string, password: string) {
    await this.emailInput.fill(email);
    await this.passwordInput.fill(password);
    await this.submitButton.click();
    
    // Wait for error message
    await this.waitForErrorMessage();
    return await this.errorMessage.textContent();
  }

  async verifyLoginError(expectedError?: string) {
    await expect(this.errorMessage).toBeVisible();
    if (expectedError) {
      await expect(this.errorMessage).toContainText(expectedError);
    }
  }

  async clearForm() {
    await this.emailInput.clear();
    await this.passwordInput.clear();
  }

  async verifyFormValidation() {
    // Try to submit with empty form
    await this.submitButton.click();
    
    // Check for HTML5 validation or custom error messages
    const emailInput = this.emailInput.first();
    const isValid = await emailInput.evaluate((el: HTMLInputElement) => el.checkValidity());
    
    if (!isValid) {
      // HTML5 validation is working
      return true;
    }
    
    // Check for custom validation messages
    return await this.errorMessage.isVisible().catch(() => false);
  }
}
