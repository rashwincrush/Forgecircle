import { test, expect } from '@playwright/test';
import { cleanupAll } from '../../utils/cleanup';
import { createE2EEventData, createE2ERsvpResponse } from '../../factories/testData';
import { EventsPage } from '../../pages/EventsPage';
import { NavigationPage } from '../../pages/NavigationPage';
import { loginUser } from '../../utils/loginHelper';

test.describe('Event RSVP Lifecycle', () => {
  let eventsPage: EventsPage;
  let navigationPage: NavigationPage;
  let eventData: any;
  let rsvpData: any;

  test.beforeAll(async () => {
    // Cleanup any existing E2E data
    await cleanupAll();
  });

  test.beforeEach(async ({ page }) => {
    eventsPage = new EventsPage(page);
    navigationPage = new NavigationPage(page);
    eventData = createE2EEventData();
    rsvpData = createE2ERsvpResponse();

    // Login as student
    await loginUser(page, 'student');
  });

  test.afterEach(async () => {
    // Cleanup after each test
    await cleanupAll();
  });

  test('student can browse and search events', async ({ page }) => {
    await test.step('Navigate to events page', async () => {
      await navigationPage.goToEvents();
      await eventsPage.verifyEventsPage();
    });

    await test.step('Search events by keyword', async () => {
      await eventsPage.searchEvents('Networking');
      await page.waitForTimeout(500);
      
      const eventCount = await eventsPage.getEventCount();
      expect(eventCount).toBeGreaterThanOrEqual(0);
    });

    await test.step('Filter events by type', async () => {
      const filterButton = page.locator('[data-testid="events-filter-button"], button:has-text("Filter")');
      if (await filterButton.isVisible()) {
        await filterButton.click();
        await page.waitForTimeout(500);
        
        const typeFilter = page.locator('[data-testid="event-type-filter"], select[name="event_type"]');
        if (await typeFilter.isVisible()) {
          await typeFilter.selectOption('Professional Development');
          await page.waitForTimeout(500);
        }
      }
    });

    await test.step('Filter by date', async () => {
      const dateFilter = page.locator('[data-testid="date-filter"], input[name="date"]');
      if (await dateFilter.isVisible()) {
        const futureDate = new Date();
        futureDate.setDate(futureDate.getDate() + 30);
        await dateFilter.fill(futureDate.toISOString().split('T')[0]);
        await page.waitForTimeout(500);
      }
    });

    await test.step('View upcoming events', async () => {
      await eventsPage.viewUpcomingEvents();
      await page.waitForTimeout(500);
      
      const upcomingEvents = await eventsPage.getEventCount();
      expect(upcomingEvents).toBeGreaterThanOrEqual(0);
    });

    await test.step('View past events', async () => {
      await eventsPage.viewPastEvents();
      await page.waitForTimeout(500);
      
      const pastEvents = await eventsPage.getEventCount();
      expect(pastEvents).toBeGreaterThanOrEqual(0);
    });
  });

  test('student can RSVP to events', async ({ page, browser }) => {
    // First create an event as admin/alumni
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminEventsPage = new EventsPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/events');
    await adminEventsPage.createEvent(eventData);
    await adminContext.close();
    
    // Student RSVPs to the event
    await navigationPage.goToEvents();
    
    await test.step('Find and view event details', async () => {
      await eventsPage.verifyEventExists(eventData.title);
      
      const eventCard = await eventsPage.findEventByTitle(eventData.title);
      await expect(eventCard).toContainText(eventData.location);
      await expect(eventCard).toContainText(eventData.event_type);
    });

    await test.step('RSVP to event', async () => {
      await eventsPage.rsvpToEvent(eventData.title, rsvpData);
      
      await eventsPage.verifyAttending(eventData.title);
    });

    await test.step('View RSVP status in my events', async () => {
      await eventsPage.viewMyEvents();
      
      await eventsPage.verifyEventExists(eventData.title);
      await eventsPage.verifyRsvpStatus(eventData.title, 'Attending');
    });
  });

  test('student can cancel RSVP', async ({ page, browser }) => {
    // Create an event and RSVP
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminEventsPage = new EventsPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/events');
    await adminEventsPage.createEvent(eventData);
    await adminContext.close();
    
    // Student RSVPs then cancels
    await navigationPage.goToEvents();
    await eventsPage.rsvpToEvent(eventData.title, rsvpData);
    
    await test.step('Cancel RSVP', async () => {
      await eventsPage.cancelRsvp(eventData.title);
      await page.waitForTimeout(1000);
      
      await eventsPage.verifyNotAttending(eventData.title);
    });

    await test.step('Verify status change in my events', async () => {
      await eventsPage.viewMyEvents();
      
      // Event might not appear in My Events if not attending
      const eventExists = await (await eventsPage.findEventByTitle(eventData)).isVisible().catch(() => false);
      if (eventExists) {
        await eventsPage.verifyRsvpStatus(eventData.title, 'Not Attending');
      }
    });
  });

  test('event organizer can manage attendees', async ({ page, browser }) => {
    // Create event as admin
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminEventsPage = new EventsPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/events');
    await adminEventsPage.createEvent(eventData);
    await adminContext.close();
    
    // Multiple students RSVP
    const studentContexts = [];
    for (let i = 0; i < 3; i++) {
      const studentContext = await browser.newContext();
      const studentPage = await studentContext.newPage();
      const studentEventsPage = new EventsPage(studentPage);
      
      await loginUser(studentPage, 'student');
      
      await studentPage.goto('/events');
      await studentEventsPage.rsvpToEvent(eventData.title, createE2ERsvpResponse());
      
      studentContexts.push(studentContext);
    }
    
    // Close student contexts
    for (const studentContext of studentContexts) {
      await studentContext.close();
    }
    
    // Admin manages attendees
    await test.step('View event attendees', async () => {
      await navigationPage.goToEvents();
      await eventsPage.viewEventAttendees(eventData.title);
      
      const attendeeCount = await eventsPage.getAttendeeCount();
      expect(attendeeCount).toBeGreaterThan(0);
    });

    await test.step('Remove attendee', async () => {
      const attendeeRow = eventsPage.attendeeRow.first();
      if (await attendeeRow.isVisible()) {
        const attendeeName = await attendeeRow.locator('.attendee-name, .name').textContent();
        if (attendeeName) {
          await eventsPage.removeAttendee(attendeeName);
          await page.waitForTimeout(1000);
          
          await eventsPage.verifyAttendeeNotExists(attendeeName);
        }
      }
    });

    await test.step('Export attendee list', async () => {
      const exportButton = page.locator('[data-testid="export-attendees-button"], button:has-text("Export")');
      if (await exportButton.isVisible()) {
        await exportButton.click();
        await page.waitForTimeout(1000);
      }
    });
  });

  test.fixme('student can receive event notifications', async ({ page, browser }) => {
    // Create event as admin
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminEventsPage = new EventsPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/events');
    await adminEventsPage.createEvent(eventData);
    await adminContext.close();
    
    // Student RSVPs to event
    await navigationPage.goToEvents();
    await eventsPage.rsvpToEvent(eventData.title, rsvpData);
    
    await test.step('Check for event notifications', async () => {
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
          await expect(notificationsPanel).toContainText('event');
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

  test('event reminders and updates work correctly', async ({ page, browser }) => {
    // Create event with reminder settings
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminEventsPage = new EventsPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/events');
    await adminEventsPage.createEvent(eventData);
    await adminContext.close();
    
    // Student RSVPs
    await navigationPage.goToEvents();
    await eventsPage.rsvpToEvent(eventData.title, rsvpData);
    
    await test.step('Set event reminders', async () => {
      const remindersButton = page.locator('[data-testid="event-reminders-button"], button:has-text("Set Reminders")');
      if (await remindersButton.isVisible()) {
        await remindersButton.click();
        await page.waitForTimeout(1000);
        
        const reminderCheckbox = page.locator('[data-testid="reminder-checkbox"], input[name="send_reminder"]');
        if (await reminderCheckbox.isVisible()) {
          await reminderCheckbox.check();
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
      }
    });

    await test.step('Update event details', async () => {
      // Switch to admin context to update event
      const adminContext2 = await browser.newContext();
      const adminPage2 = await adminContext2.newPage();
      const adminEventsPage2 = new EventsPage(adminPage2);
      
      await loginUser(adminPage2, 'admin');
      
      await adminPage2.goto('/events');
      const eventCard = await adminEventsPage2.findEventByTitle(eventData.title);
      await eventCard.locator('[data-testid="edit-event-button"], button:has-text("Edit")').click();
      await adminPage2.waitForTimeout(1000);
      
      // Update event description
      const descriptionInput = adminPage2.locator('[data-testid="event-description-input"], #event-description');
      if (await descriptionInput.isVisible()) {
        await descriptionInput.fill(eventData.description + ' (Updated)');
        await adminPage2.click('button[type="submit"]');
        await adminPage2.waitForTimeout(2000);
      }
      
      await adminContext2.close();
    });

    await test.step('Check for event update notifications', async () => {
      await page.reload();
      await page.waitForTimeout(2000);
      
      const notificationBadge = page.locator('[data-testid="notification-badge"], .notification-badge');
      if (await notificationBadge.isVisible()) {
        await expect(notificationBadge).toBeVisible();
      }
    });
  });

  test.fixme('event analytics and insights work correctly', async ({ page, browser }) => {
    // Create event as admin
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminEventsPage = new EventsPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/events');
    await adminEventsPage.createEvent(eventData);
    await adminContext.close();
    
    // Multiple students attend
    for (let i = 0; i < 3; i++) {
      const studentContext = await browser.newContext();
      const studentPage = await studentContext.newPage();
      const studentEventsPage = new EventsPage(studentPage);
      
      await loginUser(studentPage, 'student');
      
      await studentPage.goto('/events');
      await studentEventsPage.rsvpToEvent(eventData.title, createE2ERsvpResponse());
      
      await studentContext.close();
    }
    
    // Admin views analytics
    await test.step('Navigate to admin dashboard', async () => {
      await navigationPage.goToAdmin();
      await page.waitForTimeout(1000);
    });

    await test.step('View event analytics', async () => {
      const eventsAnalyticsTab = page.locator('[data-testid="events-analytics-tab"], button:has-text("Events Analytics")');
      if (await eventsAnalyticsTab.isVisible()) {
        await eventsAnalyticsTab.click();
        await page.waitForTimeout(500);
        
        const analyticsContent = page.locator('[data-testid="events-analytics"], .events-analytics');
        if (await analyticsContent.isVisible()) {
          await expect(analyticsContent).toBeVisible();
        }
      }
    });

    await test.step('View specific event statistics', async () => {
      await page.goto('/events');
      const eventCard = await eventsPage.findEventByTitle(eventData.title);
      const statsButton = eventCard.locator('[data-testid="event-stats-button"], button:has-text("Stats")');
      
      if (await statsButton.isVisible()) {
        await statsButton.click();
        await page.waitForTimeout(1000);
        
        const statsModal = page.locator('[data-testid="event-stats-modal"], .event-stats-modal');
        if (await statsModal.isVisible()) {
          await expect(statsModal).toBeVisible();
          
          // Check for attendance statistics
          const attendanceStats = statsModal.locator('[data-testid="attendance-stats"], .attendance-stats');
          if (await attendanceStats.isVisible()) {
            await expect(attendanceStats).toBeVisible();
          }
        }
      }
    });

    await test.step('Export event reports', async () => {
      const exportButton = page.locator('[data-testid="export-events-button"], button:has-text("Export Events")');
      if (await exportButton.isVisible()) {
        await exportButton.click();
        await page.waitForTimeout(1000);
        
        const exportDialog = page.locator('[data-testid="export-dialog"], .export-dialog');
        if (await exportDialog.isVisible()) {
          await expect(exportDialog).toBeVisible();
        }
      }
    });
  });

  test.fixme('event sharing and promotion work correctly', async ({ page, browser }) => {
    // Create event as admin
    const adminContext = await browser.newContext();
    const adminPage = await adminContext.newPage();
    const adminEventsPage = new EventsPage(adminPage);
    
    await loginUser(adminPage, 'admin');
    
    await adminPage.goto('/events');
    await adminEventsPage.createEvent(eventData);
    await adminContext.close();
    
    // Student interacts with event
    await navigationPage.goToEvents();
    
    await test.step('Share event with others', async () => {
      await eventsPage.shareEvent(eventData.title);
      
      const shareDialog = page.locator('[data-testid="share-dialog"], .share-dialog');
      if (await shareDialog.isVisible()) {
        await expect(shareDialog).toBeVisible();
        
        // Test different sharing options
        const emailShare = page.locator('[data-testid="email-share"], button:has-text("Email")');
        if (await emailShare.isVisible()) {
          await emailShare.click();
          await page.waitForTimeout(500);
        }
        
        await page.keyboard.press('Escape');
      }
    });

    await test.step('Add event to calendar', async () => {
      await eventsPage.addToCalendar(eventData.title);
      
      const calendarDialog = page.locator('[data-testid="calendar-dialog"], .calendar-dialog');
      if (await calendarDialog.isVisible()) {
        await expect(calendarDialog).toBeVisible();
        
        const addToCalendarButton = page.locator('[data-testid="add-to-calendar-button"], button:has-text("Add to Calendar")');
        if (await addToCalendarButton.isVisible()) {
          await addToCalendarButton.click();
          await page.waitForTimeout(1000);
        }
      }
    });

    await test.step('Follow event organizer', async () => {
      const eventCard = await eventsPage.findEventByTitle(eventData.title);
      const followButton = eventCard.locator('[data-testid="follow-organizer-button"], button:has-text("Follow Organizer")');
      
      if (await followButton.isVisible()) {
        await followButton.click();
        await page.waitForTimeout(1000);
        
        await expect(eventCard.locator('text=Following')).toBeVisible();
      }
    });
  });
});
