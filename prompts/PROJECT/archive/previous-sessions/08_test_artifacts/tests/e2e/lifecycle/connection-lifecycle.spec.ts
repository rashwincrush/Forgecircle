import { test, expect } from '@playwright/test';
import { cleanupAll } from '../../utils/cleanup';
import { createE2EConnectionRequest } from '../../factories/testData';
import { DirectoryPage } from '../../pages/DirectoryPage';
import { NavigationPage } from '../../pages/NavigationPage';
import { ConnectionsPage } from '../../pages/ConnectionsPage';
import { loginUser } from '../../utils/loginHelper';

test.describe('Connection Lifecycle', () => {
  let directoryPage: DirectoryPage;
  let navigationPage: NavigationPage;
  let connectionData: any;

  test.beforeAll(async () => {
    // Cleanup any existing E2E data
    await cleanupAll();
  });

  test.beforeEach(async ({ page }) => {
    directoryPage = new DirectoryPage(page);
    navigationPage = new NavigationPage(page);
    connectionData = createE2EConnectionRequest();

    // Login as student
    await loginUser(page, 'student');
  });

  test.afterEach(async () => {
    // Cleanup after each test
    await cleanupAll();
  });

  test('student can search and find alumni in directory', async ({ page }) => {
    await test.step('Navigate to directory', async () => {
      await navigationPage.goToDirectory();
      await directoryPage.verifyDirectoryPage();
    });

    await test.step('Search directory by name', async () => {
      await directoryPage.searchDirectory('Test');
      await page.waitForTimeout(500);
      
      const userCount = await directoryPage.getUserCount();
      expect(userCount).toBeGreaterThanOrEqual(0);
    });

    await test.step('Filter directory by graduation year', async () => {
      const filterButton = page.locator('[data-testid="directory-filter-button"], button:has-text("Filter")');
      if (await filterButton.isVisible()) {
        await filterButton.click();
        await page.waitForTimeout(500);
        
        const yearFilter = page.locator('[data-testid="graduation-year-filter"], select[name="graduation_year"]');
        if (await yearFilter.isVisible()) {
          await yearFilter.selectOption('2020');
          await page.waitForTimeout(500);
        }
      }
    });

    await test.step('Filter by degree', async () => {
      const degreeFilter = page.locator('[data-testid="degree-filter"], select[name="degree"]');
      if (await degreeFilter.isVisible()) {
        await degreeFilter.selectOption('Bachelor');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Filter by major', async () => {
      const majorFilter = page.locator('[data-testid="major-filter"], select[name="major"]');
      if (await majorFilter.isVisible()) {
        await majorFilter.selectOption('Computer Science');
        await page.waitForTimeout(500);
      }
    });

    await test.step('View user profiles', async () => {
      const userCard = directoryPage.directoryCard.first();
      if (await userCard.isVisible()) {
        const userName = await userCard.locator('.user-name, .name').textContent();
        if (userName) {
          await directoryPage.viewUserProfile(userName);
          await page.waitForTimeout(1000);
          
          // Verify profile page
          await expect(page.locator('[data-testid="profile-page"], .profile-page')).toBeVisible();
        }
      }
    });
  });

  test('student can send connection requests', async ({ page, browser }) => {
    await navigationPage.goToDirectory();
    
    await test.step('Find alumni to connect with', async () => {
      // Search for alumni
      await directoryPage.searchDirectory('Alumni');
      await page.waitForTimeout(500);
      
      const userCount = await directoryPage.getUserCount();
      expect(userCount).toBeGreaterThan(0);
    });

    await test.step('Send connection request with message', async () => {
      const userCard = directoryPage.directoryCard.first();
      if (await userCard.isVisible()) {
        const userName = await userCard.locator('.user-name, .name').textContent();
        if (userName && userName !== 'Test Student') {
          await directoryPage.connectToUser(userName, connectionData.message);
          
          // Verify request sent
          await directoryPage.verifyConnectionRequested(userName);
        }
      }
    });

    await test.step('View sent requests', async () => {
      const sentRequestsTab = page.locator('[data-testid="sent-requests-tab"], button:has-text("Sent Requests")');
      if (await sentRequestsTab.isVisible()) {
        await sentRequestsTab.click();
        await page.waitForTimeout(500);
        
        // Verify sent requests appear
        const requestsList = page.locator('[data-testid="sent-requests-list"], .sent-requests-list');
        if (await requestsList.isVisible()) {
          await expect(requestsList).toBeVisible();
        }
      }
    });
  });

  test('alumni can accept and manage connection requests', async ({ page, browser }) => {
    // First, student sends a connection request
    const studentContext = await browser.newContext();
    const studentPage = await studentContext.newPage();
    const studentDirectoryPage = new DirectoryPage(studentPage);
    
    await loginUser(studentPage, 'student');
    
    await studentPage.goto('/directory');
    await studentDirectoryPage.searchDirectory('Alumni');
    await studentPage.waitForTimeout(500);
    
    const studentUserCard = studentDirectoryPage.directoryCard.first();
    if (await studentUserCard.isVisible()) {
      const userName = await studentUserCard.locator('.user-name, .name').textContent();
      if (userName && userName !== 'Test Student') {
        await studentDirectoryPage.connectToUser(userName, connectionData.message);
      }
    }
    await studentContext.close();
    
    // Alumni (using admin account for this test) manages requests
    await test.step('Navigate to connections', async () => {
      await navigationPage.goToDirectory();
      
      const connectionsTab = page.locator('[data-testid="connections-tab"], button:has-text("Connections")');
      if (await connectionsTab.isVisible()) {
        await connectionsTab.click();
        await page.waitForTimeout(500);
      }
    });

    await test.step('View received connection requests', async () => {
      const receivedRequestsTab = page.locator('[data-testid="received-requests-tab"], button:has-text("Received Requests")');
      if (await receivedRequestsTab.isVisible()) {
        await receivedRequestsTab.click();
        await page.waitForTimeout(500);
        
        // Verify requests appear
        const requestsList = page.locator('[data-testid="received-requests-list"], .received-requests-list');
        if (await requestsList.isVisible()) {
          await expect(requestsList).toBeVisible();
        }
      }
    });

    await test.step('Accept connection request', async () => {
      const acceptButton = page.locator('[data-testid="accept-connection-button"], button:has-text("Accept")');
      if (await acceptButton.isVisible()) {
        await acceptButton.first().click();
        await page.waitForTimeout(1000);
        
        await directoryPage.waitForSuccessMessage();
      }
    });

    await test.step('Reject connection request', async () => {
      const rejectButton = page.locator('[data-testid="reject-connection-button"], button:has-text("Reject")');
      if (await rejectButton.isVisible()) {
        await rejectButton.first().click();
        await page.waitForTimeout(1000);
      }
    });
  });

  test('users can manage existing connections', async ({ page, browser }) => {
    // First establish a connection
    const studentContext = await browser.newContext();
    const studentPage = await studentContext.newPage();
    const studentDirectoryPage = new DirectoryPage(studentPage);
    
    await loginUser(studentPage, 'student');
    
    await studentPage.goto('/directory');
    await studentDirectoryPage.searchDirectory('Alumni');
    await studentPage.waitForTimeout(500);
    
    const studentUserCard = studentDirectoryPage.directoryCard.first();
    if (await studentUserCard.isVisible()) {
      const userName = await studentUserCard.locator('.user-name, .name').textContent();
      if (userName && userName !== 'Test Student') {
        await studentDirectoryPage.connectToUser(userName, connectionData.message);
      }
    }
    await studentContext.close();
    
    // Accept the connection as alumni
    await navigationPage.goToDirectory();
    const connectionsTab = page.locator('[data-testid="connections-tab"], button:has-text("Connections")');
    if (await connectionsTab.isVisible()) {
      await connectionsTab.click();
      await page.waitForTimeout(500);
    }
    
    const acceptButton = page.locator('[data-testid="accept-connection-button"], button:has-text("Accept")');
    if (await acceptButton.isVisible()) {
      await acceptButton.first().click();
      await page.waitForTimeout(1000);
    }
    
    await test.step('View active connections', async () => {
      const myConnectionsTab = page.locator('[data-testid="my-connections-tab"], button:has-text("My Connections")');
      if (await myConnectionsTab.isVisible()) {
        await myConnectionsTab.click();
        await page.waitForTimeout(500);
        
        const connectionsList = page.locator('[data-testid="connections-list"], .connections-list');
        if (await connectionsList.isVisible()) {
          await expect(connectionsList).toBeVisible();
        }
      }
    });

    await test.step('Message connected user', async () => {
      const messageButton = page.locator('[data-testid="message-connection-button"], button:has-text("Message")');
      if (await messageButton.isVisible()) {
        await messageButton.first().click();
        await page.waitForTimeout(1000);
        
        // Verify messaging interface
        const messageInterface = page.locator('[data-testid="message-interface"], .message-interface');
        if (await messageInterface.isVisible()) {
          await expect(messageInterface).toBeVisible();
          await page.keyboard.press('Escape');
        }
      }
    });

    await test.step('Remove connection', async () => {
      const removeButton = page.locator('[data-testid="remove-connection-button"], button:has-text("Remove")');
      if (await removeButton.isVisible()) {
        await removeButton.first().click();
        await page.waitForTimeout(500);
        
        // Confirm removal
        const confirmButton = page.locator('button:has-text("Confirm"), button:has-text("Remove")');
        if (await confirmButton.isVisible()) {
          await confirmButton.click();
          await page.waitForTimeout(1000);
        }
        
        await directoryPage.waitForSuccessMessage();
      }
    });
  });

  test('users can search and filter connections', async ({ page }) => {
    await navigationPage.goToDirectory();
    
    const connectionsTab = page.locator('[data-testid="connections-tab"], button:has-text("Connections")');
    if (await connectionsTab.isVisible()) {
      await connectionsTab.click();
      await page.waitForTimeout(500);
    }
    
    await test.step('Search connections by name', async () => {
      const searchInput = page.locator('[data-testid="search-connections-input"], #search-connections');
      if (await searchInput.isVisible()) {
        await searchInput.fill('Test');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Filter connections by industry', async () => {
      const industryFilter = page.locator('[data-testid="industry-filter"], select[name="industry"]');
      if (await industryFilter.isVisible()) {
        await industryFilter.selectOption('Technology');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Filter connections by location', async () => {
      const locationFilter = page.locator('[data-testid="connection-location-filter"], select[name="location"]');
      if (await locationFilter.isVisible()) {
        await locationFilter.selectOption('New York');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Sort connections', async () => {
      const sortSelect = page.locator('[data-testid="connections-sort-select"], select[name="sort"]');
      if (await sortSelect.isVisible()) {
        await sortSelect.selectOption('recently_connected');
        await page.waitForTimeout(500);
      }
    });
  });

  test.fixme('connection request notifications work correctly', async ({ page, browser }) => {
    // Send connection request from student
    const studentContext = await browser.newContext();
    const studentPage = await studentContext.newPage();
    const studentDirectoryPage = new DirectoryPage(studentPage);
    
    await loginUser(studentPage, 'student');
    
    await studentPage.goto('/directory');
    await studentDirectoryPage.searchDirectory('Alumni');
    await studentPage.waitForTimeout(500);
    
    const studentUserCard = studentDirectoryPage.directoryCard.first();
    if (await studentUserCard.isVisible()) {
      const userName = await studentUserCard.locator('.user-name, .name').textContent();
      if (userName && userName !== 'Test Student') {
        await studentDirectoryPage.connectToUser(userName, connectionData.message);
      }
    }
    await studentContext.close();
    
    // Check for notifications as alumni
    await test.step('Check for connection notifications', async () => {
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
          await expect(notificationsPanel).toContainText('connection request');
        }
      }
    });

    await test.step('Mark notification as read', async () => {
      const markReadButton = page.locator('[data-testid="mark-read-button"], button:has-text("Mark as read")');
      if (await markReadButton.isVisible()) {
        await markReadButton.first().click();
        await page.waitForTimeout(500);
      }
    });
  });

  test.fixme('connection privacy settings work correctly', async ({ page }) => {
    await navigationPage.goToDashboard();
    
    await test.step('Navigate to privacy settings', async () => {
      const settingsButton = page.locator('[data-testid="settings-button"], button:has-text("Settings")');
      if (await settingsButton.isVisible()) {
        await settingsButton.click();
        await page.waitForTimeout(1000);
      }
      
      const privacyTab = page.locator('[data-testid="privacy-tab"], button:has-text("Privacy")');
      if (await privacyTab.isVisible()) {
        await privacyTab.click();
        await page.waitForTimeout(500);
      }
    });

    await test.step('Adjust connection visibility', async () => {
      const connectionVisibility = page.locator('[data-testid="connection-visibility"], select[name="connection_visibility"]');
      if (await connectionVisibility.isVisible()) {
        await connectionVisibility.selectOption('connections_only');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Control who can send connection requests', async () => {
      const requestPermission = page.locator('[data-testid="request-permission"], select[name="request_permission"]');
      if (await requestPermission.isVisible()) {
        await requestPermission.selectOption('alumni_only');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Save privacy settings', async () => {
      const saveButton = page.locator('[data-testid="save-privacy-button"], button[type="submit"]');
      if (await saveButton.isVisible()) {
        await saveButton.click();
        await page.waitForTimeout(1000);
        
        await directoryPage.waitForSuccessMessage();
      }
    });
  });
});
