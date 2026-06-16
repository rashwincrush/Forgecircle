import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';
import { E2EMessage } from '../factories/testData';

export class MessagingPage extends BasePage {
  // Messages listing elements
  get messagesPage() {
    return this.page.locator('[data-testid="messages-page"], .messages-page');
  }

  get conversationList() {
    return this.page.locator('[data-testid="conversation-list"], .conversation-list, .thread-list');
  }

  get conversationRow() {
    return this.page.locator('[data-testid="thread-row"], .conversation-row, .thread-item');
  }

  get chatWindow() {
    return this.page.locator('[data-testid="chat-window"], .chat-window, .conversation-window');
  }

  get messageInput() {
    return this.page.locator('[data-testid="message-input"], textarea[name="message"], #message-input');
  }

  get messageSendButton() {
    return this.page.locator('[data-testid="message-send-button"], button[type="submit"]:has-text("Send")');
  }

  get newMessageButton() {
    return this.page.locator('[data-testid="new-message-button"], button:has-text("New Message"), button:has-text("Compose")');
  }

  get searchConversationsInput() {
    return this.page.locator('[data-testid="search-conversations-input"], #search-conversations');
  }

  get searchMessagesInput() {
    return this.page.locator('[data-testid="search-messages-input"], #search-messages');
  }

  // New message modal elements
  get recipientSelect() {
    return this.page.locator('[data-testid="recipient-select"], select[name="recipient_id"]');
  }

  get subjectInput() {
    return this.page.locator('[data-testid="subject-input"], input[name="subject"]');
  }

  get newMessageContentInput() {
    return this.page.locator('[data-testid="new-message-content-input"], textarea[name="content"]');
  }

  get sendNewMessageButton() {
    return this.page.locator('[data-testid="send-new-message-button"], button[type="submit"]:has-text("Send Message")');
  }

  // Message actions
  get deleteMessageButton() {
    return this.page.locator('[data-testid="delete-message-button"], button:has-text("Delete")');
  }

  get editMessageButton() {
    return this.page.locator('[data-testid="edit-message-button"], button:has-text("Edit")');
  }

  get replyButton() {
    return this.page.locator('[data-testid="reply-button"], button:has-text("Reply")');
  }

  get forwardButton() {
    return this.page.locator('[data-testid="forward-button"], button:has-text("Forward")');
  }

  get markAsReadButton() {
    return this.page.locator('[data-testid="mark-as-read-button"], button:has-text("Mark as Read")');
  }

  get markAsUnreadButton() {
    return this.page.locator('[data-testid="mark-as-unread-button"], button:has-text("Mark as Unread")');
  }

  // Message elements within chat
  get messageBubble() {
    return this.page.locator('[data-testid="message-bubble"], .message-bubble, .message');
  }

  get ownMessage() {
    return this.page.locator('[data-testid="own-message"], .own-message, .sent-message');
  }

  get otherMessage() {
    return this.page.locator('[data-testid="other-message"], .other-message, .received-message');
  }

  get messageTimestamp() {
    return this.page.locator('[data-testid="message-timestamp"], .message-timestamp, .timestamp');
  }

  get messageStatus() {
    return this.page.locator('[data-testid="message-status"], .message-status, .status');
  }

  // Tabs and filters
  get inboxTab() {
    return this.page.locator('[data-testid="inbox-tab"], button:has-text("Inbox")');
  }

  get sentTab() {
    return this.page.locator('[data-testid="sent-tab"], button:has-text("Sent")');
  }

  get draftsTab() {
    return this.page.locator('[data-testid="drafts-tab"], button:has-text("Drafts")');
  }

  get archivedTab() {
    return this.page.locator('[data-testid="archived-tab"], button:has-text("Archived")');
  }

  get unreadFilter() {
    return this.page.locator('[data-testid="unread-filter"], button:has-text("Unread")');
  }

  // Page methods
  async navigate() {
    await this.page.goto('/messages');
    await this.waitForPageLoad();
  }

  async verifyMessagesPage() {
    await expect(this.messagesPage).toBeVisible({ timeout: 10_000 });
  }

  async searchConversations(query: string) {
    await this.searchConversationsInput.fill(query);
    await this.page.waitForTimeout(500); // Wait for search results
  }

  async searchMessages(query: string) {
    await this.searchMessagesInput.fill(query);
    await this.page.waitForTimeout(500);
  }

  async clickNewMessage() {
    await this.newMessageButton.click();
    await this.page.waitForTimeout(1000);
  }

  async selectRecipient(recipientName: string) {
    await this.recipientSelect.selectOption({ label: recipientName });
  }

  async fillNewMessageForm(messageData: E2EMessage) {
    if (await this.recipientSelect.isVisible()) {
      // Select first available recipient if specific selection not needed
      await this.recipientSelect.selectOption({ index: 0 });
    }

    if (await this.subjectInput.isVisible()) {
      await this.subjectInput.fill(messageData.subject || 'Test Message');
    }

    await this.newMessageContentInput.fill(messageData.content);
  }

  async sendNewMessage() {
    await this.sendNewMessageButton.click();
    await this.page.waitForTimeout(2000);
  }

  async createNewMessage(messageData: E2EMessage, recipientName?: string) {
    await this.clickNewMessage();
    if (recipientName) {
      await this.selectRecipient(recipientName);
    }
    await this.fillNewMessageForm(messageData);
    await this.sendNewMessage();
    await this.waitForSuccessMessage();
  }

  async findConversationByRecipient(recipientName: string) {
    return this.conversationRow.locator(`:has-text("${recipientName}")`);
  }

  async openConversation(recipientName: string) {
    const conversation = await this.findConversationByRecipient(recipientName);
    await conversation.click();
    await this.waitForPageLoad();
    await expect(this.chatWindow).toBeVisible();
  }

  async sendMessage(content: string) {
    await this.messageInput.fill(content);
    await this.messageSendButton.click();
    await this.page.waitForTimeout(1000);
  }

  async replyToMessage(content: string) {
    await this.messageInput.fill(content);
    await this.messageSendButton.click();
    await this.page.waitForTimeout(1000);
  }

  async findMessageInChat(content: string) {
    return this.messageBubble.locator(`:has-text("${content}")`);
  }

  async verifyMessageExists(content: string) {
    const message = await this.findMessageInChat(content);
    await expect(message).toBeVisible();
  }

  async verifyMessageNotExists(content: string) {
    const message = await this.findMessageInChat(content);
    await expect(message).not.toBeVisible();
  }

  async deleteMessage(content: string) {
    const message = await this.findMessageInChat(content);
    await message.hover(); // Hover to reveal action buttons
    await this.page.locator('[data-testid="delete-message-button"], button:has-text("Delete")').first().click();
    await this.page.waitForTimeout(1000);
  }

  async editMessage(oldContent: string, newContent: string) {
    const message = await this.findMessageInChat(oldContent);
    await message.hover(); // Hover to reveal action buttons
    await this.page.locator('[data-testid="edit-message-button"], button:has-text("Edit")').first().click();
    await this.page.waitForTimeout(500);
    
    // Edit the message content
    const editInput = this.page.locator('textarea, input[type="text"]').first();
    await editInput.clear();
    await editInput.fill(newContent);
    await this.page.locator('button:has-text("Save"), button:has-text("Update")').click();
    await this.page.waitForTimeout(1000);
  }

  async markAsRead(recipientName: string) {
    const conversation = await this.findConversationByRecipient(recipientName);
    await conversation.hover();
    await conversation.locator(this.markAsReadButton).click();
    await this.page.waitForTimeout(500);
  }

  async markAsUnread(recipientName: string) {
    const conversation = await this.findConversationByRecipient(recipientName);
    await conversation.hover();
    await conversation.locator(this.markAsUnreadButton).click();
    await this.page.waitForTimeout(500);
  }

  async viewInbox() {
    await this.inboxTab.click();
    await this.waitForPageLoad();
  }

  async viewSent() {
    await this.sentTab.click();
    await this.waitForPageLoad();
  }

  async viewDrafts() {
    await this.draftsTab.click();
    await this.waitForPageLoad();
  }

  async viewArchived() {
    await this.archivedTab.click();
    await this.waitForPageLoad();
  }

  async filterUnread() {
    await this.unreadFilter.click();
    await this.page.waitForTimeout(500);
  }

  async getConversationCount() {
    return await this.conversationRow.count();
  }

  async getMessageCount() {
    return await this.messageBubble.count();
  }

  async getConversationInfo(recipientName: string) {
    const conversation = await this.findConversationByRecipient(recipientName);
    return {
      recipient: await conversation.locator('.recipient-name, .name').textContent(),
      lastMessage: await conversation.locator('.last-message, .preview').textContent(),
      timestamp: await conversation.locator('.timestamp, .time').textContent(),
      unreadCount: await conversation.locator('.unread-count, .badge').textContent(),
    };
  }

  async getMessageInfo(content: string) {
    const message = await this.findMessageInChat(content);
    return {
      content: await message.locator('.message-content, .content').textContent(),
      sender: await message.locator('.sender-name, .sender').textContent(),
      timestamp: await message.locator('.timestamp, .time').textContent(),
      status: await message.locator('.status, .message-status').textContent(),
    };
  }

  async isMessageFromMe(content: string) {
    const message = await this.findMessageInChat(content);
    return await message.locator(this.ownMessage).isVisible();
  }

  async isMessageFromOther(content: string) {
    const message = await this.findMessageInChat(content);
    return await message.locator(this.otherMessage).isVisible();
  }

  async waitForMessageDelivery(content: string, timeout: number = 10000) {
    const message = await this.findMessageInChat(content);
    await message.locator('[data-testid="message-status"], .status').waitFor({ 
      state: 'visible', 
      timeout 
    });
  }

  async clearMessageInput() {
    await this.messageInput.clear();
  }

  async isMessageInputEnabled() {
    return await this.messageInput.isEnabled();
  }

  async getPlaceholderText() {
    return await this.messageInput.getAttribute('placeholder');
  }
}
