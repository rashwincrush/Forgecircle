import { Page, expect, Locator } from '@playwright/test';

export class BasePage {
  constructor(protected page: Page) {}

  // Common navigation elements
  get desktopNav(): Locator {
    return this.page.locator('[data-testid="desktop-main-nav"]');
  }

  get mobileNav(): Locator {
    return this.page.locator('[data-testid="mobile-main-nav"]');
  }

  get visibleNav(): Locator {
    return this.page.locator('[data-testid="desktop-main-nav"]:visible, [data-testid="mobile-main-nav"]:visible').first();
  }

  get logoutButton(): Locator {
    return this.page.locator('[data-testid="logout-button"], button', { hasText: 'Logout' });
  }

  // Common navigation methods
  async navigateToDashboard() {
    await this.page.locator('[data-testid="nav-dashboard"]').click();
    await this.page.waitForLoadState('networkidle');
  }

  async navigateToDirectory() {
    await this.page.locator('[data-testid="nav-directory"]').click();
    await this.page.waitForLoadState('networkidle');
  }

  async navigateToEvents() {
    await this.page.locator('[data-testid="nav-events"]').click();
    await this.page.waitForLoadState('networkidle');
  }

  async navigateToJobs() {
    await this.page.locator('[data-testid="nav-jobs"]').click();
    await this.page.waitForLoadState('networkidle');
  }

  async navigateToMentorship() {
    await this.page.locator('[data-testid="nav-mentorship"]').click();
    await this.page.waitForLoadState('networkidle');
  }

  async navigateToGroups() {
    await this.page.locator('[data-testid="nav-groups"]').click();
    await this.page.waitForLoadState('networkidle');
  }

  async navigateToMessages() {
    await this.page.locator('[data-testid="nav-messages"]').click();
    await this.page.waitForLoadState('networkidle');
  }

  async logout() {
    if (await this.logoutButton.isVisible()) {
      await this.logoutButton.click();
    }
    await this.page.waitForURL((url) => url.pathname === '/' || url.pathname.includes('/login'), {
      timeout: 15_000,
    });
  }

  // Common utility methods
  async waitForPageLoad() {
    await this.page.waitForLoadState('networkidle');
  }

  async waitForElement(selector: string, timeout: number = 10_000) {
    await this.page.locator(selector).waitFor({ state: 'visible', timeout });
  }

  async verifyPageTitle(title: string) {
    await expect(this.page).toHaveTitle(new RegExp(title, 'i'));
  }

  async verifyUrlContains(path: string) {
    await expect(this.page).toHaveURL(new RegExp(path, 'i'));
  }

  async takeScreenshot(name: string) {
    await this.page.screenshot({ path: `test-results/${name}-${Date.now()}.png` });
  }

  async clickButton(text: string) {
    await this.page.locator('button', { hasText: text }).click();
  }

  async fillInput(selector: string, value: string) {
    await this.page.locator(selector).fill(value);
  }

  async selectOption(selector: string, value: string) {
    await this.page.locator(selector).selectOption(value);
  }

  async verifyTextVisible(text: string) {
    await expect(this.page.locator(`text=${text}`)).toBeVisible();
  }

  async verifyTextNotVisible(text: string) {
    await expect(this.page.locator(`text=${text}`)).not.toBeVisible();
  }

  async waitForSuccessMessage() {
    await this.page.locator('[data-testid="success-message"], .success, .alert-success').waitFor({ state: 'visible' });
  }

  async waitForErrorMessage() {
    await this.page.locator('[data-testid="error-message"], .error, .alert-error').waitFor({ state: 'visible' });
  }
}
