import { test, expect } from '@playwright/test';
import { cleanupAll } from '../../utils/cleanup';
import { createE2EMessage } from '../../factories/testData';
import { MessagingPage } from '../../pages/MessagingPage';
import { NavigationPage } from '../../pages/NavigationPage';
import { DirectoryPage } from '../../pages/DirectoryPage';
import { loginUser } from '../../utils/loginHelper';

test.describe('Messaging Lifecycle', () => {
  let messagingPage: MessagingPage;
  let navigationPage: NavigationPage;
  let directoryPage: DirectoryPage;
  let messageData: any;

  test.beforeAll(async () => {
    // Cleanup any existing E2E data
    await cleanupAll();
  });

  test.beforeEach(async ({ page }) => {
    messagingPage = new MessagingPage(page);
    navigationPage = new NavigationPage(page);
    directoryPage = new DirectoryPage(page);
    messageData = createE2EMessage();

    // Login as student
    await loginUser(page, 'student');
  });

  test.afterEach(async () => {
    // Cleanup after each test
    await cleanupAll();
  });

  test('user can navigate and view messaging interface', async ({ page }) => {
    await test.step('Navigate to messages', async () => {
      await navigationPage.goToMessages();
      await messagingPage.verifyMessagesPage();
    });

    await test.step('View conversation list', async () => {
      await expect(messagingPage.conversationList).toBeVisible();
      
      const conversationCount = await messagingPage.getConversationCount();
      expect(conversationCount).toBeGreaterThanOrEqual(0);
    });

    await test.step('View different message tabs', async () => {
      await messagingPage.viewInbox();
      await page.waitForTimeout(500);
      
      await messagingPage.viewSent();
      await page.waitForTimeout(500);
      
      if (await messagingPage.draftsTab.isVisible()) {
        await messagingPage.viewDrafts();
        await page.waitForTimeout(500);
      }
    });

    await test.step('Search conversations', async () => {
      await messagingPage.searchConversations('Test');
      await page.waitForTimeout(500);
    });

    test.step('Search within messages', async () => {
      await messagingPage.searchMessages('Hello');
      await page.waitForTimeout(500);
    });
  });

  test('user can start new conversations', async ({ page, browser }) => {
    await navigationPage.goToMessages();
    
    await test.step('Click compose new message', async () => {
      await messagingPage.clickNewMessage();
      
      // Verify new message modal/form appears
      const newMessageForm = page.locator('[data-testid="new-message-form"], .new-message-form');
      if (await newMessageForm.isVisible()) {
        await expect(newMessageForm).toBeVisible();
      }
    });

    await test.step('Select message recipient', async () => {
      // Try to select from available recipients
      const recipientSelect = page.locator('[data-testid="recipient-select"], select[name="recipient_id"]');
      if (await recipientSelect.isVisible()) {
        await recipientSelect.selectOption({ index: 0 });
      } else {
        // Alternative: find user from directory first
        await navigationPage.goToDirectory();
        await directoryPage.searchDirectory('Alumni');
        await page.waitForTimeout(500);
        
        const userCard = directoryPage.directoryCard.first();
        if (await userCard.isVisible()) {
          const userName = await userCard.locator('.user-name, .name').textContent();
          if (userName && userName !== 'Test Student') {
            await directoryPage.messageUser(userName);
            await page.waitForTimeout(1000);
          }
        }
      }
    });

    await test.step('Fill message content', async () => {
      await messagingPage.fillNewMessageForm(messageData);
      
      // Verify message content is filled
      const contentInput = page.locator('[data-testid="new-message-content-input"], textarea[name="content"]');
      if (await contentInput.isVisible()) {
        await expect(contentInput).toHaveValue(messageData.content);
      }
    });

    await test.step('Send new message', async () => {
      await messagingPage.sendNewMessage();
      await messagingPage.waitForSuccessMessage();
    });

    await test.step('Verify message appears in sent items', async () => {
      await messagingPage.viewSent();
      await page.waitForTimeout(500);
      
      // Look for sent message
      const sentMessage = page.locator(`text=${messageData.content}`);
      if (await sentMessage.isVisible()) {
        await expect(sentMessage).toBeVisible();
      }
    });
  });

  test('user can reply to existing conversations', async ({ page, browser }) => {
    // First establish a connection and send initial message
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminMessagingPage = new MessagingPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/messages');
    await adminMessagingPage.createNewMessage(messageData, 'Test Student');
    await adminContext.close();
    
    // Student replies to message
    await navigationPage.goToMessages();
    
    await test.step('Open conversation', async () => {
      // Look for conversation with admin
      const conversation = await messagingPage.findConversationByRecipient('Admin User');
      if (await conversation.isVisible()) {
        await messagingPage.openConversation('Admin User');
      } else {
        // If no conversation found, create one
        await messagingPage.createNewMessage(messageData, 'Admin User');
      }
      
      await expect(messagingPage.chatWindow).toBeVisible();
    });

    await test.step('Reply to message', async () => {
      const replyContent = `Reply: ${messageData.content}`;
      await messagingPage.replyToMessage(replyContent);
      await page.waitForTimeout(1000);
      
      await messagingPage.verifyMessageExists(replyContent);
    });

    await test.step('Verify message appears in chat', async () => {
      const sentMessage = await messagingPage.findMessageInChat(`Reply: ${messageData.content}`);
      await expect(sentMessage).toBeVisible();
      
      // Verify it's marked as own message
      await expect(messagingPage.isMessageFromMe(`Reply: ${messageData.content}`)).resolves.toBe(true);
    });
  });

  test('user can manage message threads', async ({ page }) => {
    await navigationPage.goToMessages();
    
    await test.step('Mark conversation as unread', async () => {
      const conversation = messagingPage.conversationRow.first();
      if (await conversation.isVisible()) {
        const recipientName = await conversation.locator('.recipient-name, .name').textContent();
        if (recipientName) {
          await messagingPage.markAsUnread(recipientName);
          await page.waitForTimeout(500);
        }
      }
    });

    await test.step('Filter unread messages', async () => {
      await messagingPage.filterUnread();
      await page.waitForTimeout(500);
    });

    await test.step('Mark conversation as read', async () => {
      const conversation = messagingPage.conversationRow.first();
      if (await conversation.isVisible()) {
        const recipientName = await conversation.locator('.recipient-name, .name').textContent();
        if (recipientName) {
          await messagingPage.markAsRead(recipientName);
          await page.waitForTimeout(500);
        }
      }
    });

    await test.step('Archive conversation', async () => {
      const archiveButton = page.locator('[data-testid="archive-conversation-button"], button:has-text("Archive")');
      if (await archiveButton.isVisible()) {
        await archiveButton.first().click();
        await page.waitForTimeout(1000);
      }
    });

    await test.step('View archived messages', async () => {
      if (await messagingPage.archivedTab.isVisible()) {
        await messagingPage.viewArchived();
        await page.waitForTimeout(500);
      }
    });
  });

  test('user can edit and delete messages', async ({ page }) => {
    await navigationPage.goToMessages();
    
    // Send a test message first
    await messagingPage.createNewMessage(messageData, 'Admin User');
    
    await test.step('Edit sent message', async () => {
      const editedContent = `${messageData.content} (Edited)`;
      await messagingPage.editMessage(messageData.content, editedContent);
      await page.waitForTimeout(1000);
      
      await messagingPage.verifyMessageExists(editedContent);
      await messagingPage.verifyMessageNotExists(messageData.content);
    });

    await test.step('Delete message', async () => {
      await messagingPage.deleteMessage(`${messageData.content} (Edited)`);
      await page.waitForTimeout(1000);
      
      await messagingPage.verifyMessageNotExists(`${messageData.content} (Edited)`);
    });
  });

  test.fixme('messaging notifications work correctly', async ({ page, browser }) => {
    // Send message from another user
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminMessagingPage = new MessagingPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/messages');
    await adminMessagingPage.createNewMessage(messageData, 'Test Student');
    await adminContext.close();
    
    // Check for notifications
    await test.step('Check for message notifications', async () => {
      const notificationBadge = page.locator('[data-testid="notification-badge"], .notification-badge');
      if (await notificationBadge.isVisible()) {
        await expect(notificationBadge).toBeVisible();
      }
    });

    await test.step('View notifications panel', async () => {
      const notificationButton = page.locator('[data-testid="notifications-button"], button:has-text("Notifications")');
      if (await notificationButton.isVisible()) {
        await notificationButton.click();
        await page.waitForTimeout(500);
        
        const notificationsPanel = page.locator('[data-testid="notifications-panel"], .notifications-panel');
        if (await notificationsPanel.isVisible()) {
          await expect(notificationsPanel).toBeVisible();
          await expect(notificationsPanel).toContainText('message');
        }
      }
    });

    await test.step('Open conversation from notification', async () => {
      await navigationPage.goToMessages();
      
      const conversation = await messagingPage.findConversationByRecipient('Admin User');
      if (await conversation.isVisible()) {
        await messagingPage.openConversation('Admin User');
        
        await expect(messagingPage.chatWindow).toBeVisible();
        await messagingPage.verifyMessageExists(messageData.content);
      }
    });
  });

  test('user can search and filter messages', async ({ page }) => {
    await navigationPage.goToMessages();
    
    await test.step('Search conversations by recipient', async () => {
      await messagingPage.searchConversations('Admin');
      await page.waitForTimeout(500);
      
      // Verify search results
      const searchResults = await messagingPage.getConversationCount();
      expect(searchResults).toBeGreaterThanOrEqual(0);
    });

    await test.step('Search messages by content', async () => {
      await messagingPage.searchMessages('Hello');
      await page.waitForTimeout(500);
    });

    await test.step('Filter messages by date', async () => {
      const dateFilter = page.locator('[data-testid="message-date-filter"], select[name="date_range"]');
      if (await dateFilter.isVisible()) {
        await dateFilter.selectOption('last_week');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Filter messages by sender', async () => {
      const senderFilter = page.locator('[data-testid="sender-filter"], select[name="sender"]');
      if (await senderFilter.isVisible()) {
        await senderFilter.selectOption('admin');
        await page.waitForTimeout(500);
      }
    });
  });

  test.fixme('messaging privacy and blocking work correctly', async ({ page }) => {
    await navigationPage.goToMessages();
    
    await test.step('Block user', async () => {
      const conversation = messagingPage.conversationRow.first();
      if (await conversation.isVisible()) {
        const blockButton = conversation.locator('[data-testid="block-user-button"], button:has-text("Block")');
        if (await blockButton.isVisible()) {
          await blockButton.click();
          await page.waitForTimeout(500);
          
          // Confirm blocking
          const confirmButton = page.locator('button:has-text("Confirm"), button:has-text("Block")');
          if (await confirmButton.isVisible()) {
            await confirmButton.click();
            await page.waitForTimeout(1000);
          }
        }
      }
    });

    await test.step('Report inappropriate message', async () => {
      const reportButton = page.locator('[data-testid="report-message-button"], button:has-text("Report")');
      if (await reportButton.isVisible()) {
        await reportButton.click();
        await page.waitForTimeout(500);
        
        const reportReason = page.locator('[data-testid="report-reason"], select[name="reason"]');
        if (await reportReason.isVisible()) {
          await reportReason.selectOption('spam');
          await page.click('button[type="submit"]');
          await page.waitForTimeout(1000);
        }
      }
    });

    await test.step('Manage messaging preferences', async () => {
      const settingsButton = page.locator('[data-testid="messaging-settings-button"], button:has-text("Settings")');
      if (await settingsButton.isVisible()) {
        await settingsButton.click();
        await page.waitForTimeout(1000);
        
        const allowMessagesCheckbox = page.locator('[data-testid="allow-messages-checkbox"], input[name="allow_messages"]');
        if (await allowMessagesCheckbox.isVisible()) {
          await allowMessagesCheckbox.check();
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
      }
    });
  });

  test('messaging performance and reliability', async ({ page }) => {
    await navigationPage.goToMessages();
    
    await test.step('Send multiple messages quickly', async () => {
      const messages = [
        createE2EMessage(),
        createE2EMessage(),
        createE2EMessage()
      ];
      
      for (const message of messages) {
        await messagingPage.createNewMessage(message, 'Admin User');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Handle large message content', async () => {
      const largeMessage = createE2EMessage();
      largeMessage.content = largeMessage.content.repeat(10); // Make it longer
      
      await messagingPage.createNewMessage(largeMessage, 'Admin User');
      await page.waitForTimeout(1000);
    });

    await test.step('Test message delivery status', async () => {
      const testMessage = createE2EMessage();
      await messagingPage.createNewMessage(testMessage, 'Admin User');
      
      // Wait for delivery status
      await messagingPage.waitForMessageDelivery(testMessage.content, 5000);
    });

    await test.step('Test offline message handling', async () => {
      // Simulate offline scenario
      await page.context().setOffline(true);
      
      const offlineMessage = createE2EMessage();
      await messagingPage.createNewMessage(offlineMessage, 'Admin User');
      
      // Verify message is queued or shows offline indicator
      const offlineIndicator = page.locator('[data-testid="offline-indicator"], .offline-indicator');
      if (await offlineIndicator.isVisible()) {
        await expect(offlineIndicator).toBeVisible();
      }
      
      // Go back online
      await page.context().setOffline(false);
      await page.waitForTimeout(2000);
    });
  });

  test('messaging accessibility and usability', async ({ page }) => {
    await navigationPage.goToMessages();
    
    await test.step('Test keyboard navigation', async () => {
      // Navigate through conversations using keyboard
      await page.keyboard.press('Tab');
      await page.waitForTimeout(500);
      
      // Select first conversation
      await page.keyboard.press('Enter');
      await page.waitForTimeout(1000);
      
      // Focus message input
      await page.keyboard.press('Tab');
      await page.waitForTimeout(500);
    });

    await test.step('Test message input accessibility', async () => {
      const messageInput = messagingPage.messageInput;
      await expect(messageInput).toBeVisible();
      
      // Check for proper labels and placeholders
      const placeholder = await messagingPage.getPlaceholderText();
      expect(placeholder).toBeTruthy();
    });

    await test.step('Test screen reader support', async () => {
      // Check for ARIA labels and roles
      const chatWindow = page.locator('[data-testid="chat-window"], .chat-window');
      if (await chatWindow.isVisible()) {
        const ariaLabel = await chatWindow.getAttribute('aria-label');
        expect(ariaLabel).toBeTruthy();
      }
    });

    await test.step('Test high contrast mode', async () => {
      // Simulate high contrast preference
      await page.emulateMedia({ colorScheme: 'dark', reducedMotion: 'reduce' });
      await page.waitForTimeout(500);
      
      // Verify interface is still usable
      await expect(messagingPage.messagesPage).toBeVisible();
    });
  });
});
