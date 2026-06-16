import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';
import { E2EGroupData } from '../factories/testData';

export class GroupsPage extends BasePage {
  // Groups listing elements
  get groupsList() {
    return this.page.locator('[data-testid="groups-list"], .groups-list');
  }

  get groupCard() {
    return this.page.locator('[data-testid="group-card"], .group-card');
  }

  get searchInput() {
    return this.page.locator('[data-testid="groups-search-input"], #group-search');
  }

  get filterButton() {
    return this.page.locator('[data-testid="groups-filter-button"], button:has-text("Filter")');
  }

  get createGroupButton() {
    return this.page.locator('[data-testid="create-group-button"], button:has-text("Create Group")');
  }

  get joinGroupButton() {
    return this.page.locator('[data-testid="join-group-button"], button:has-text("Join")');
  }

  get leaveGroupButton() {
    return this.page.locator('[data-testid="leave-group-button"], button:has-text("Leave")');
  }

  // Group creation form elements
  get groupNameInput() {
    return this.page.locator('[data-testid="group-name-input"], #group-name');
  }

  get groupDescriptionInput() {
    return this.page.locator('[data-testid="group-description-input"], #group-description, textarea[name="description"]');
  }

  get groupCategorySelect() {
    return this.page.locator('[data-testid="group-category-select"], select[name="category"]');
  }

  get groupTypeSelect() {
    return this.page.locator('[data-testid="group-type-select"], select[name="group_type"]');
  }

  get privateGroupCheckbox() {
    return this.page.locator('[data-testid="private-group-checkbox"], input[name="is_private"]');
  }

  get submitGroupButton() {
    return this.page.locator('[data-testid="submit-group-button"], button[type="submit"]:has-text("Create Group")');
  }

  // Group management elements
  get editGroupButton() {
    return this.page.locator('[data-testid="edit-group-button"], button:has-text("Edit")');
  }

  get deleteGroupButton() {
    return this.page.locator('[data-testid="delete-group-button"], button:has-text("Delete")');
  }

  get membersTab() {
    return this.page.locator('[data-testid="members-tab"], button:has-text("Members")');
  }

  get memberList() {
    return this.page.locator('[data-testid="member-list"], .member-list');
  }

  get memberRow() {
    return this.page.locator('[data-testid="member-row"], .member-row');
  }

  get removeMemberButton() {
    return this.page.locator('[data-testid="remove-member-button"], button:has-text("Remove")');
  }

  get addMemberButton() {
    return this.page.locator('[data-testid="add-member-button"], button:has-text("Add Member")');
  }

  get promoteMemberButton() {
    return this.page.locator('[data-testid="promote-member-button"], button:has-text("Promote")');
  }

  get demoteMemberButton() {
    return this.page.locator('[data-testid="demote-member-button"], button:has-text("Demote")');
  }

  // Group content elements
  get groupPosts() {
    return this.page.locator('[data-testid="group-posts"], .group-posts');
  }

  get groupPost() {
    return this.page.locator('[data-testid="group-post"], .group-post');
  }

  get createPostButton() {
    return this.page.locator('[data-testid="create-post-button"], button:has-text("Create Post")');
  }

  get postContentInput() {
    return this.page.locator('[data-testid="post-content-input"], textarea[name="content"]');
  }

  get submitPostButton() {
    return this.page.locator('[data-testid="submit-post-button"], button[type="submit"]:has-text("Post")');
  }

  // Join request elements
  get joinRequestMessageInput() {
    return this.page.locator('[data-testid="join-request-message-input"], textarea[name="message"]');
  }

  get submitJoinRequestButton() {
    return this.page.locator('[data-testid="submit-join-request-button"], button[type="submit"]:has-text("Send Request")');
  }

  get approveJoinRequestButton() {
    return this.page.locator('[data-testid="approve-join-request-button"], button:has-text("Approve")');
  }

  get rejectJoinRequestButton() {
    return this.page.locator('[data-testid="reject-join-request-button"], button:has-text("Reject")');
  }

  // Filters
  get categoryFilter() {
    return this.page.locator('[data-testid="category-filter"], select[name="category"]');
  }

  get groupTypeFilter() {
    return this.page.locator('[data-testid="group-type-filter"], select[name="group_type"]');
  }

  get privacyFilter() {
    return this.page.locator('[data-testid="privacy-filter"], select[name="privacy"]');
  }

  // Tabs
  get myGroupsTab() {
    return this.page.locator('[data-testid="my-groups-tab"], button:has-text("My Groups")');
  }

  get discoverGroupsTab() {
    return this.page.locator('[data-testid="discover-groups-tab"], button:has-text("Discover")');
  }

  get invitedGroupsTab() {
    return this.page.locator('[data-testid="invited-groups-tab"], button:has-text("Invited")');
  }

  // Page methods
  async navigate() {
    await this.page.goto('/groups');
    await this.waitForPageLoad();
  }

  async verifyGroupsPage() {
    await expect(this.groupsList).toBeVisible({ timeout: 10_000 });
  }

  async searchGroups(query: string) {
    await this.searchInput.fill(query);
    await this.page.waitForTimeout(500); // Wait for search results
  }

  async clickCreateGroup() {
    await this.createGroupButton.click();
    await this.waitForPageLoad();
  }

  async fillGroupForm(groupData: E2EGroupData) {
    await this.groupNameInput.fill(groupData.name);
    await this.groupDescriptionInput.fill(groupData.description);
    
    if (await this.groupCategorySelect.isVisible()) {
      await this.groupCategorySelect.selectOption(groupData.category);
    }
    
    if (await this.groupTypeSelect.isVisible()) {
      await this.groupTypeSelect.selectOption(groupData.group_type);
    }
    
    if (groupData.is_private && await this.privateGroupCheckbox.isVisible()) {
      await this.privateGroupCheckbox.check();
    }
  }

  async submitGroup() {
    await this.submitGroupButton.click();
    await this.page.waitForTimeout(2000);
  }

  async createGroup(groupData: E2EGroupData) {
    await this.clickCreateGroup();
    await this.fillGroupForm(groupData);
    await this.submitGroup();
    await this.waitForSuccessMessage();
  }

  async findGroupByName(name: string) {
    return this.groupCard.locator(`:has-text("${name}")`);
  }

  async clickJoinGroup(groupName: string) {
    const groupCard = await this.findGroupByName(groupName);
    await groupCard.locator(this.joinGroupButton).click();
    await this.page.waitForTimeout(1000);
  }

  async fillJoinRequest(message?: string) {
    if (await this.joinRequestMessageInput.isVisible()) {
      await this.joinRequestMessageInput.fill(message || 'I would like to join this group.');
    }
  }

  async submitJoinRequest() {
    await this.submitJoinRequestButton.click();
    await this.page.waitForTimeout(2000);
  }

  async joinGroup(groupName: string, message?: string) {
    await this.clickJoinGroup(groupName);
    await this.fillJoinRequest(message);
    await this.submitJoinRequest();
    await this.waitForSuccessMessage();
  }

  async leaveGroup(groupName: string) {
    const groupCard = await this.findGroupByName(groupName);
    await groupCard.locator(this.leaveGroupButton).click();
    await this.page.waitForTimeout(1000);
  }

  async viewGroupMembers(groupName: string) {
    const groupCard = await this.findGroupByName(groupName);
    await groupCard.locator(this.editGroupButton).click();
    await this.membersTab.click();
    await this.waitForPageLoad();
  }

  async removeMember(memberName: string) {
    const memberRow = this.memberRow.locator(`:has-text("${memberName}")`);
    await memberRow.locator(this.removeMemberButton).click();
    await this.page.waitForTimeout(1000);
  }

  async promoteMember(memberName: string) {
    const memberRow = this.memberRow.locator(`:has-text("${memberName}")`);
    await memberRow.locator(this.promoteMemberButton).click();
    await this.page.waitForTimeout(1000);
  }

  async demoteMember(memberName: string) {
    const memberRow = this.memberRow.locator(`:has-text("${memberName}")`);
    await memberRow.locator(this.demoteMemberButton).click();
    await this.page.waitForTimeout(1000);
  }

  async approveJoinRequest(memberName: string) {
    const memberRow = this.memberRow.locator(`:has-text("${memberName}")`);
    await memberRow.locator(this.approveJoinRequestButton).click();
    await this.page.waitForTimeout(1000);
  }

  async rejectJoinRequest(memberName: string) {
    const memberRow = this.memberRow.locator(`:has-text("${memberName}")`);
    await memberRow.locator(this.rejectJoinRequestButton).click();
    await this.page.waitForTimeout(1000);
  }

  async createPost(content: string) {
    await this.createPostButton.click();
    await this.postContentInput.fill(content);
    await this.submitPostButton.click();
    await this.page.waitForTimeout(2000);
  }

  async deleteGroup(groupName: string) {
    const groupCard = await this.findGroupByName(groupName);
    await groupCard.locator(this.deleteGroupButton).click();
    
    // Handle confirmation dialog
    const confirmButton = this.page.locator('button:has-text("Confirm"), button:has-text("Delete")');
    if (await confirmButton.isVisible()) {
      await confirmButton.click();
    }
    
    await this.page.waitForTimeout(2000);
  }

  async viewMyGroups() {
    await this.myGroupsTab.click();
    await this.waitForPageLoad();
  }

  async viewDiscoverGroups() {
    await this.discoverGroupsTab.click();
    await this.waitForPageLoad();
  }

  async viewInvitedGroups() {
    await this.invitedGroupsTab.click();
    await this.waitForPageLoad();
  }

  async filterByCategory(category: string) {
    await this.categoryFilter.selectOption(category);
    await this.page.waitForTimeout(500);
  }

  async filterByGroupType(groupType: string) {
    await this.groupTypeFilter.selectOption(groupType);
    await this.page.waitForTimeout(500);
  }

  async filterByPrivacy(privacy: string) {
    await this.privacyFilter.selectOption(privacy);
    await this.page.waitForTimeout(500);
  }

  // Verification methods
  async verifyGroupExists(name: string) {
    const groupCard = await this.findGroupByName(name);
    await expect(groupCard).toBeVisible();
  }

  async verifyGroupNotExists(name: string) {
    const groupCard = await this.findGroupByName(name);
    await expect(groupCard).not.toBeVisible();
  }

  async verifyGroupJoined(name: string) {
    const groupCard = await this.findGroupByName(name);
    await expect(groupCard.locator(this.leaveGroupButton)).toBeVisible();
  }

  async verifyGroupNotJoined(name: string) {
    const groupCard = await this.findGroupByName(name);
    await expect(groupCard.locator(this.joinGroupButton)).toBeVisible();
  }

  async verifyMemberExists(memberName: string) {
    const memberRow = this.memberRow.locator(`:has-text("${memberName}")`);
    await expect(memberRow).toBeVisible();
  }

  async verifyMemberNotExists(memberName: string) {
    const memberRow = this.memberRow.locator(`:has-text("${memberName}")`);
    await expect(memberRow).not.toBeVisible();
  }

  async verifyPostExists(content: string) {
    const post = this.groupPost.locator(`:has-text("${content}")`);
    await expect(post).toBeVisible();
  }

  // Utility methods
  async getGroupCount() {
    return await this.groupCard.count();
  }

  async getMemberCount() {
    return await this.memberRow.count();
  }

  async getPostCount() {
    return await this.groupPost.count();
  }

  async getGroupInfo(name: string) {
    const groupCard = await this.findGroupByName(name);
    return {
      name: await groupCard.locator('.group-name, .name').textContent(),
      description: await groupCard.locator('.group-description, .description').textContent(),
      category: await groupCard.locator('.group-category, .category').textContent(),
      memberCount: await groupCard.locator('.member-count, .members').textContent(),
      privacy: await groupCard.locator('.group-privacy, .privacy').textContent(),
      groupType: await groupCard.locator('.group-type, .type').textContent(),
    };
  }

  async getMemberInfo(memberName: string) {
    const memberRow = this.memberRow.locator(`:has-text("${memberName}")`);
    return {
      name: await memberRow.locator('.member-name, .name').textContent(),
      email: await memberRow.locator('.member-email, .email').textContent(),
      role: await memberRow.locator('.member-role, .role').textContent(),
      joinDate: await memberRow.locator('.join-date, .date').textContent(),
      status: await memberRow.locator('.member-status, .status').textContent(),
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

  async inviteToGroup(groupName: string, memberEmail: string) {
    const groupCard = await this.findGroupByName(groupName);
    await groupCard.locator(this.addMemberButton).click();
    
    const emailInput = this.page.locator('input[name="email"], input[type="email"]');
    if (await emailInput.isVisible()) {
      await emailInput.fill(memberEmail);
      await this.page.locator('button:has-text("Invite"), button[type="submit"]').click();
      await this.page.waitForTimeout(2000);
    }
  }

  async searchInGroup(groupName: string, query: string) {
    const groupCard = await this.findGroupByName(groupName);
    await groupCard.click();
    await this.waitForPageLoad();
    
    const searchInput = this.page.locator('[data-testid="group-search-input"], input[placeholder*="Search"]');
    if (await searchInput.isVisible()) {
      await searchInput.fill(query);
      await this.page.waitForTimeout(500);
    }
  }
}
