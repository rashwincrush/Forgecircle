import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';

export class DirectoryPage extends BasePage {
  // Directory listing elements
  get directoryList() {
    return this.page.locator('[data-testid="directory-list"], .directory-list');
  }

  get directoryCard() {
    return this.page.locator('[data-testid="directory-card"], .directory-card, .user-card');
  }

  get searchInput() {
    return this.page.locator('[data-testid="directory-search-input"], #directory-search');
  }

  get filterButton() {
    return this.page.locator('[data-testid="directory-filter-button"], button:has-text("Filter")');
  }

  get connectionRequestButton() {
    return this.page.locator('[data-testid="connection-request-button"], button:has-text("Connect")');
  }

  get connectionAcceptButton() {
    return this.page.locator('[data-testid="connection-accept-button"], button:has-text("Accept")');
  }

  get connectionRejectButton() {
    return this.page.locator('[data-testid="connection-reject-button"], button:has-text("Reject")');
  }

  get connectionRemoveButton() {
    return this.page.locator('[data-testid="connection-remove-button"], button:has-text("Remove")');
  }

  get messageButton() {
    return this.page.locator('[data-testid="message-button"], button:has-text("Message")');
  }

  get viewProfileButton() {
    return this.page.locator('[data-testid="view-profile-button"], button:has-text("View Profile")');
  }

  // Filter elements
  get graduationYearFilter() {
    return this.page.locator('[data-testid="graduation-year-filter"], select[name="graduation_year"]');
  }

  get degreeFilter() {
    return this.page.locator('[data-testid="degree-filter"], select[name="degree"]');
  }

  get majorFilter() {
    return this.page.locator('[data-testid="major-filter"], select[name="major"]');
  }

  get locationFilter() {
    return this.page.locator('[data-testid="location-filter"], select[name="location"]');
  }

  get companyFilter() {
    return this.page.locator('[data-testid="company-filter"], select[name="company"]');
  }

  // Connection modal elements
  get connectionMessageInput() {
    return this.page.locator('[data-testid="connection-message-input"], textarea[name="message"]');
  }

  get sendConnectionRequestButton() {
    return this.page.locator('[data-testid="send-connection-request-button"], button[type="submit"]:has-text("Send Request")');
  }

  // Page methods
  async navigate() {
    await this.page.goto('/directory');
    await this.waitForPageLoad();
  }

  async verifyDirectoryPage() {
    await expect(this.directoryList).toBeVisible({ timeout: 10_000 });
  }

  async searchDirectory(query: string) {
    await this.searchInput.fill(query);
    await this.page.waitForTimeout(500); // Wait for search results
  }

  async filterByGraduationYear(year: string) {
    await this.graduationYearFilter.selectOption(year);
    await this.page.waitForTimeout(500);
  }

  async filterByDegree(degree: string) {
    await this.degreeFilter.selectOption(degree);
    await this.page.waitForTimeout(500);
  }

  async filterByMajor(major: string) {
    await this.majorFilter.selectOption(major);
    await this.page.waitForTimeout(500);
  }

  async filterByLocation(location: string) {
    await this.locationFilter.selectOption(location);
    await this.page.waitForTimeout(500);
  }

  async filterByCompany(company: string) {
    await this.companyFilter.selectOption(company);
    await this.page.waitForTimeout(500);
  }

  async findUserByName(name: string) {
    return this.directoryCard.locator(`:has-text("${name}")`);
  }

  async findUserByEmail(email: string) {
    return this.directoryCard.locator(`:has-text("${email}")`);
  }

  async clickConnectToUser(userName: string) {
    const userCard = await this.findUserByName(userName);
    await userCard.locator(this.connectionRequestButton).click();
    await this.page.waitForTimeout(1000);
  }

  async sendConnectionRequest(message: string) {
    if (await this.connectionMessageInput.isVisible()) {
      await this.connectionMessageInput.fill(message);
    }
    await this.sendConnectionRequestButton.click();
    await this.page.waitForTimeout(2000);
  }

  async connectToUser(userName: string, message?: string) {
    await this.clickConnectToUser(userName);
    await this.sendConnectionRequest(message || 'I would like to connect with you!');
    await this.waitForSuccessMessage();
  }

  async acceptConnectionRequest(userName: string) {
    const userCard = await this.findUserByName(userName);
    await userCard.locator(this.connectionAcceptButton).click();
    await this.page.waitForTimeout(1000);
  }

  async rejectConnectionRequest(userName: string) {
    const userCard = await this.findUserByName(userName);
    await userCard.locator(this.connectionRejectButton).click();
    await this.page.waitForTimeout(1000);
  }

  async removeConnection(userName: string) {
    const userCard = await this.findUserByName(userName);
    await userCard.locator(this.connectionRemoveButton).click();
    await this.page.waitForTimeout(1000);
  }

  async messageUser(userName: string) {
    const userCard = await this.findUserByName(userName);
    await userCard.locator(this.messageButton).click();
    await this.waitForPageLoad();
  }

  async viewUserProfile(userName: string) {
    const userCard = await this.findUserByName(userName);
    await userCard.locator(this.viewProfileButton).click();
    await this.waitForPageLoad();
  }

  async verifyUserExists(name: string) {
    const userCard = await this.findUserByName(name);
    await expect(userCard).toBeVisible();
  }

  async verifyUserNotExists(name: string) {
    const userCard = await this.findUserByName(name);
    await expect(userCard).not.toBeVisible();
  }

  async verifyConnectionRequested(userName: string) {
    const userCard = await this.findUserByName(userName);
    await expect(userCard.locator('button:has-text("Request Sent")')).toBeVisible();
  }

  async verifyConnected(userName: string) {
    const userCard = await this.findUserByName(userName);
    await expect(userCard.locator(this.connectionRemoveButton)).toBeVisible();
  }

  async getUserCount() {
    return await this.directoryCard.count();
  }

  async getUserInfo(userName: string) {
    const userCard = await this.findUserByName(userName);
    return {
      name: await userCard.locator('.user-name, .name').textContent(),
      email: await userCard.locator('.user-email, .email').textContent(),
      graduationYear: await userCard.locator('.graduation-year, .year').textContent(),
      degree: await userCard.locator('.degree').textContent(),
      major: await userCard.locator('.major').textContent(),
      company: await userCard.locator('.company').textContent(),
      location: await userCard.locator('.location').textContent(),
    };
  }

  async openFilters() {
    if (await this.filterButton.isVisible()) {
      await this.filterButton.click();
      await this.page.waitForTimeout(500);
    }
  }

  async clearFilters() {
    // Look for clear filters button or reset filters
    const clearButton = this.page.locator('[data-testid="clear-filters"], button:has-text("Clear"), button:has-text("Reset")');
    if (await clearButton.isVisible()) {
      await clearButton.click();
      await this.page.waitForTimeout(500);
    }
  }

  async sortBy(option: string) {
    const sortSelect = this.page.locator('[data-testid="sort-select"], select[name="sort"]');
    if (await sortSelect.isVisible()) {
      await sortSelect.selectOption(option);
      await this.page.waitForTimeout(500);
    }
  }

  async loadMore() {
    const loadMoreButton = this.page.locator('[data-testid="load-more"], button:has-text("Load More")');
    if (await loadMoreButton.isVisible()) {
      await loadMoreButton.click();
      await this.page.waitForTimeout(1000);
    }
  }
}
