import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';

export class NavigationPage extends BasePage {
  // Navigation elements
  get dashboardLink() {
    return this.page.locator('[data-testid="nav-dashboard"]');
  }

  get directoryLink() {
    return this.page.locator('[data-testid="nav-directory"]');
  }

  get eventsLink() {
    return this.page.locator('[data-testid="nav-events"]');
  }

  get jobsLink() {
    return this.page.locator('[data-testid="nav-jobs"]');
  }

  get mentorshipLink() {
    return this.page.locator('[data-testid="nav-mentorship"]');
  }

  get groupsLink() {
    return this.page.locator('[data-testid="nav-groups"]');
  }

  get messagesLink() {
    return this.page.locator('[data-testid="nav-messages"]');
  }

  get profileLink() {
    return this.page.locator('[data-testid="nav-profile"], [data-testid="profile-menu"]');
  }

  get adminLink() {
    return this.page.locator('[data-testid="nav-admin"]');
  }

  get mobileMenuToggle() {
    return this.page.locator('[data-testid="mobile-menu-toggle"], button[aria-label="Menu"]');
  }

  // Navigation methods
  async goToDashboard() {
    await this.dashboardLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/dashboard');
  }

  async goToDirectory() {
    await this.directoryLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/directory');
  }

  async goToEvents() {
    await this.eventsLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/events');
  }

  async goToJobs() {
    await this.jobsLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/jobs');
  }

  async goToMentorship() {
    await this.mentorshipLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/mentorship');
  }

  async goToGroups() {
    await this.groupsLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/groups');
  }

  async goToMessages() {
    await this.messagesLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/messages');
  }

  async goToProfile() {
    await this.profileLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/profile');
  }

  async goToAdmin() {
    await this.adminLink.click();
    await this.waitForPageLoad();
    await this.verifyUrlContains('/admin');
  }

  // Mobile navigation
  async openMobileMenu() {
    if (await this.mobileMenuToggle.isVisible()) {
      await this.mobileMenuToggle.click();
      await this.page.waitForTimeout(500); // Wait for menu animation
    }
  }

  async closeMobileMenu() {
    if (await this.mobileMenuToggle.isVisible()) {
      await this.mobileMenuToggle.click();
      await this.page.waitForTimeout(500);
    }
  }

  // Verification methods
  async verifyNavigationVisible() {
    await expect(this.visibleNav).toBeVisible({ timeout: 15_000 });
  }

  async verifyNavigationNotVisible() {
    await expect(this.visibleNav).not.toBeVisible();
  }

  async verifyActiveNavLink(linkName: string) {
    const link = this.page.locator(`[data-testid="nav-${linkName.toLowerCase()}"]`);
    await expect(link).toHaveClass(/active|current/);
  }

  async verifyLinkExists(linkName: string) {
    const link = this.page.locator(`[data-testid="nav-${linkName.toLowerCase()}"]`);
    await expect(link).toBeVisible();
  }

  async verifyLinkNotExists(linkName: string) {
    const link = this.page.locator(`[data-testid="nav-${linkName.toLowerCase()}"]`);
    await expect(link).not.toBeVisible();
  }

  async getAllNavigationLinks() {
    return await this.visibleNav.locator('[data-testid^="nav-"]').all();
  }

  async getCurrentPageTitle() {
    return await this.page.title();
  }

  async getCurrentUrl() {
    return this.page.url();
  }

  // Role-based navigation verification
  async verifyStudentNavigation() {
    await this.verifyLinkExists('dashboard');
    await this.verifyLinkExists('directory');
    await this.verifyLinkExists('events');
    await this.verifyLinkExists('jobs');
    await this.verifyLinkExists('mentorship');
    await this.verifyLinkExists('groups');
    await this.verifyLinkExists('messages');
    await this.verifyLinkNotExists('admin');
  }

  async verifyAlumniNavigation() {
    await this.verifyStudentNavigation(); // Alumni have same navigation as students
  }

  async verifyEmployerNavigation() {
    await this.verifyLinkExists('dashboard');
    await this.verifyLinkExists('jobs');
    await this.verifyLinkExists('messages');
    await this.verifyLinkExists('profile');
    // Employers might not have access to all features
  }

  async verifyAdminNavigation() {
    await this.verifyLinkExists('dashboard');
    await this.verifyLinkExists('admin');
    await this.verifyLinkExists('directory');
    await this.verifyLinkExists('messages');
  }

  async verifySuperAdminNavigation() {
    await this.verifyAdminNavigation();
    // Super admins might have additional admin features
  }
}
