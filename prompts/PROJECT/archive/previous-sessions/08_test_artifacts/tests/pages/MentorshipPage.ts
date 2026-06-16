import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';
import { E2EMentorshipRequest } from '../factories/testData';

export class MentorshipPage extends BasePage {
  // Mentorship listing elements
  get mentorshipList() {
    return this.page.locator('[data-testid="mentorship-list"], .mentorship-list');
  }

  get mentorshipCard() {
    return this.page.locator('[data-testid="mentorship-card"], .mentorship-card, .request-card');
  }

  get searchInput() {
    return this.page.locator('[data-testid="mentorship-search-input"], #mentorship-search');
  }

  get filterButton() {
    return this.page.locator('[data-testid="mentorship-filter-button"], button:has-text("Filter")');
  }

  get createRequestButton() {
    return this.page.locator('[data-testid="create-mentorship-request-button"], button:has-text("Request Mentorship")');
  }

  get becomeMentorButton() {
    return this.page.locator('[data-testid="become-mentor-button"], button:has-text("Become a Mentor")');
  }

  // Mentorship request form elements
  get mentorSelect() {
    return this.page.locator('[data-testid="mentor-select"], select[name="mentor_id"]');
  }

  get messageInput() {
    return this.page.locator('[data-testid="mentorship-message-input"], textarea[name="message"]');
  }

  get goalsInput() {
    return this.page.locator('[data-testid="goals-input"], textarea[name="goals"]');
  }

  get areasOfInterestInput() {
    return this.page.locator('[data-testid="areas-of-interest-input"], input[name="areas_of_interest"]');
  }

  get timeCommitmentSelect() {
    return this.page.locator('[data-testid="time-commitment-select"], select[name="time_commitment"]');
  }

  get durationSelect() {
    return this.page.locator('[data-testid="duration-select"], select[name="duration"]');
  }

  get submitRequestButton() {
    return this.page.locator('[data-testid="submit-mentorship-request-button"], button[type="submit"]:has-text("Send Request")');
  }

  // Mentorship management elements
  get acceptRequestButton() {
    return this.page.locator('[data-testid="accept-mentorship-request-button"], button:has-text("Accept")');
  }

  get rejectRequestButton() {
    return this.page.locator('[data-testid="reject-mentorship-request-button"], button:has-text("Reject")');
  }

  get completeMentorshipButton() {
    return this.page.locator('[data-testid="complete-mentorship-button"], button:has-text("Complete")');
  }

  get messageMenteeButton() {
    return this.page.locator('[data-testid="message-mentee-button"], button:has-text("Message")');
  }

  get messageMentorButton() {
    return this.page.locator('[data-testid="message-mentor-button"], button:has-text("Message")');
  }

  // Tabs and filters
  get myRequestsTab() {
    return this.page.locator('[data-testid="my-requests-tab"], button:has-text("My Requests")');
  }

  get mentorshipRequestsTab() {
    return this.page.locator('[data-testid="mentorship-requests-tab"], button:has-text("Requests for Me")');
  }

  get mentorshipHistoryTab() {
    return this.page.locator('[data-testid="mentorship-history-tab"], button:has-text("History")');
  }

  get statusFilter() {
    return this.page.locator('[data-testid="status-filter"], select[name="status"]');
  }

  get areaFilter() {
    return this.page.locator('[data-testid="area-filter"], select[name="area_of_interest"]');
  }

  // Page methods
  async navigate() {
    await this.page.goto('/mentorship');
    await this.waitForPageLoad();
  }

  async verifyMentorshipPage() {
    await expect(this.mentorshipList).toBeVisible({ timeout: 10_000 });
  }

  async searchMentorship(query: string) {
    await this.searchInput.fill(query);
    await this.page.waitForTimeout(500); // Wait for search results
  }

  async clickCreateRequest() {
    await this.createRequestButton.click();
    await this.waitForPageLoad();
  }

  async clickBecomeMentor() {
    await this.becomeMentorButton.click();
    await this.waitForPageLoad();
  }

  async fillMentorshipRequestForm(requestData: E2EMentorshipRequest) {
    if (await this.mentorSelect.isVisible()) {
      // Select first available mentor if specific selection not needed
      await this.mentorSelect.selectOption({ index: 0 });
    }

    await this.messageInput.fill(requestData.message);
    
    if (await this.goalsInput.isVisible()) {
      await this.goalsInput.fill(requestData.goals.join(', '));
    }

    if (await this.areasOfInterestInput.isVisible()) {
      await this.areasOfInterestInput.fill(requestData.areas_of_interest.join(', '));
    }

    if (await this.timeCommitmentSelect.isVisible()) {
      await this.timeCommitmentSelect.selectOption(requestData.time_commitment);
    }

    if (await this.durationSelect.isVisible()) {
      await this.durationSelect.selectOption(requestData.duration);
    }
  }

  async submitMentorshipRequest() {
    await this.submitRequestButton.click();
    await this.page.waitForTimeout(2000);
  }

  async createMentorshipRequest(requestData: E2EMentorshipRequest) {
    await this.clickCreateRequest();
    await this.fillMentorshipRequestForm(requestData);
    await this.submitMentorshipRequest();
    await this.waitForSuccessMessage();
  }

  async findRequestByMentor(mentorName: string) {
    return this.mentorshipCard.locator(`:has-text("${mentorName}")`);
  }

  async findRequestByMentee(menteeName: string) {
    return this.mentorshipCard.locator(`:has-text("${menteeName}")`);
  }

  async findRequestByMessage(message: string) {
    return this.mentorshipCard.locator(`:has-text("${message}")`);
  }

  async acceptMentorshipRequest(menteeName: string) {
    const requestCard = await this.findRequestByMentee(menteeName);
    await requestCard.locator(this.acceptRequestButton).click();
    await this.page.waitForTimeout(1000);
  }

  async rejectMentorshipRequest(menteeName: string) {
    const requestCard = await this.findRequestByMentee(menteeName);
    await requestCard.locator(this.rejectRequestButton).click();
    await this.page.waitForTimeout(1000);
  }

  async completeMentorship(menteeName: string) {
    const requestCard = await this.findRequestByMentee(menteeName);
    await requestCard.locator(this.completeMentorshipButton).click();
    await this.page.waitForTimeout(1000);
  }

  async messageMentee(menteeName: string) {
    const requestCard = await this.findRequestByMentee(menteeName);
    await requestCard.locator(this.messageMenteeButton).click();
    await this.waitForPageLoad();
  }

  async messageMentor(mentorName: string) {
    const requestCard = await this.findRequestByMentor(mentorName);
    await requestCard.locator(this.messageMentorButton).click();
    await this.waitForPageLoad();
  }

  async viewMyRequests() {
    await this.myRequestsTab.click();
    await this.waitForPageLoad();
  }

  async viewMentorshipRequests() {
    await this.mentorshipRequestsTab.click();
    await this.waitForPageLoad();
  }

  async viewMentorshipHistory() {
    await this.mentorshipHistoryTab.click();
    await this.waitForPageLoad();
  }

  async filterByStatus(status: string) {
    await this.statusFilter.selectOption(status);
    await this.page.waitForTimeout(500);
  }

  async filterByArea(area: string) {
    await this.areaFilter.selectOption(area);
    await this.page.waitForTimeout(500);
  }

  async verifyRequestExists(message: string) {
    const requestCard = await this.findRequestByMessage(message);
    await expect(requestCard).toBeVisible();
  }

  async verifyRequestNotExists(message: string) {
    const requestCard = await this.findRequestByMessage(message);
    await expect(requestCard).not.toBeVisible();
  }

  async verifyRequestAccepted(menteeName: string) {
    const requestCard = await this.findRequestByMentee(menteeName);
    await expect(requestCard.locator('text=Accepted')).toBeVisible();
  }

  async verifyRequestRejected(menteeName: string) {
    const requestCard = await this.findRequestByMentee(menteeName);
    await expect(requestCard.locator('text=Rejected')).toBeVisible();
  }

  async verifyRequestCompleted(menteeName: string) {
    const requestCard = await this.findRequestByMentee(menteeName);
    await expect(requestCard.locator('text=Completed')).toBeVisible();
  }

  async getRequestCount() {
    return await this.mentorshipCard.count();
  }

  async getRequestInfo(menteeName: string) {
    const requestCard = await this.findRequestByMentee(menteeName);
    return {
      mentee: await requestCard.locator('.mentee-name, .name').textContent(),
      mentor: await requestCard.locator('.mentor-name, .mentor').textContent(),
      status: await requestCard.locator('.status, .request-status').textContent(),
      message: await requestCard.locator('.message, .request-message').textContent(),
      goals: await requestCard.locator('.goals').textContent(),
      timeCommitment: await requestCard.locator('.time-commitment').textContent(),
      duration: await requestCard.locator('.duration').textContent(),
    };
  }

  async openFilters() {
    if (await this.filterButton.isVisible()) {
      await this.filterButton.click();
      await this.page.waitForTimeout(500);
    }
  }

  async clearFilters() {
    const clearButton = this.page.locator('[data-testid="clear-filters"], button:has-text("Clear"), button:has-text("Reset")');
    if (await clearButton.isVisible()) {
      await clearButton.click();
      await this.page.waitForTimeout(500);
    }
  }
}
