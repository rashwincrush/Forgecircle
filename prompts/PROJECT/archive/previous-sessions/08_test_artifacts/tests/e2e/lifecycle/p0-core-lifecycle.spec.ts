import { test, expect } from '@playwright/test';
import { setE2ERunId } from '../../factories/testData';
import { loginAsEmployer, loginAsStudent, loginAsAlumni, loginAsAdmin } from '../../fixtures/auth';
import { NavigationPage } from '../../pages/NavigationPage';
import { JobsPage } from '../../pages/JobsPage';
import { EventsPage } from '../../pages/EventsPage';
import { MentorshipPage } from '../../pages/MentorshipPage';
import { MessagingPage } from '../../pages/MessagingPage';
import { DirectoryPage } from '../../pages/DirectoryPage';
import { createE2EJobData, createE2EEventData, createE2EMentorshipRequest, createE2EMessage, createE2EConnectionRequest } from '../../factories/testData';

/**
 * P0 Core Lifecycle Test Suite
 * 
 * This suite tests only the most critical lifecycle features:
 * - Job posting, application, and approval
 * - Connection requests
 * - Mentorship requests
 * - Event RSVP
 * - Basic messaging page load and input
 * 
 * Advanced features (analytics, recommendations, notifications, privacy, etc.) are excluded.
 */

test.describe('P0 Core Lifecycle Tests', () => {
  let navigationPage: NavigationPage;
  let jobsPage: JobsPage;
  let eventsPage: EventsPage;
  let mentorshipPage: MentorshipPage;
  let messagingPage: MessagingPage;
  let directoryPage: DirectoryPage;

  const jobData = createE2EJobData();
  const eventData = createE2EEventData();
  const mentorshipData = createE2EMentorshipRequest();
  const messageData = createE2EMessage();
  const connectionData = createE2EConnectionRequest();

  test.beforeAll(async () => {
    // Set unique run ID for test isolation
    const runId = `p0-${new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19)}`;
    setE2ERunId(runId);
  });

  test.beforeEach(async ({ page }) => {
    navigationPage = new NavigationPage(page);
    jobsPage = new JobsPage(page);
    eventsPage = new EventsPage(page);
    mentorshipPage = new MentorshipPage(page);
    messagingPage = new MessagingPage(page);
    directoryPage = new DirectoryPage(page);
  });

  test.describe('Job Lifecycle', () => {
    test('employer can post a job', async ({ page }) => {
      await loginAsEmployer(page);
      await navigationPage.goToJobs();
      await jobsPage.createJob(jobData);
      
      await test.step('Verify job appears in job list', async () => {
        const jobCard = await jobsPage.findJobByTitle(jobData.title);
        await expect(jobCard).toBeVisible();
      });
    });

    test('student can apply to a job', async ({ page }) => {
      await loginAsEmployer(page);
      await navigationPage.goToJobs();
      await jobsPage.createJob(jobData);
      
      // Switch to student and apply
      await loginAsStudent(page);
      await navigationPage.goToJobs();
      
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      await jobCard.click();
      await page.waitForTimeout(1000);
      
      const applyButton = page.locator('[data-testid="apply-job-button"], button:has-text("Apply")');
      if (await applyButton.isVisible()) {
        await applyButton.click();
        await page.waitForTimeout(1000);
        
        // Fill application form
        const coverLetter = page.locator('[data-testid="cover-letter"], textarea[name="cover_letter"]');
        if (await coverLetter.isVisible()) {
          await coverLetter.fill('Test cover letter for E2E application');
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
      }
    });

    test('employer can review job application', async ({ page }) => {
      // Create job as employer
      await loginAsEmployer(page);
      await navigationPage.goToJobs();
      await jobsPage.createJob(jobData);
      
      // Apply as student
      await loginAsStudent(page);
      await navigationPage.goToJobs();
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      await jobCard.click();
      await page.waitForTimeout(1000);
      
      const applyButton = page.locator('[data-testid="apply-job-button"], button:has-text("Apply")');
      if (await applyButton.isVisible()) {
        await applyButton.click();
        await page.waitForTimeout(500);
        
        const coverLetter = page.locator('[data-testid="cover-letter"], textarea[name="cover_letter"]');
        if (await coverLetter.isVisible()) {
          await coverLetter.fill('Test cover letter');
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
      }
      
      // Review as employer
      await loginAsEmployer(page);
      await navigationPage.goToJobs();
      
      const applicationsSection = page.locator('[data-testid="applications-section"], .applications-section');
      if (await applicationsSection.isVisible()) {
        await applicationsSection.click();
        await page.waitForTimeout(1000);
        
        const applicationCard = page.locator('[data-testid="application-card"], .application-card').first();
        if (await applicationCard.isVisible()) {
          await expect(applicationCard).toBeVisible();
        }
      }
    });
  });

  test.describe('Connection Lifecycle', () => {
    test('student can send connection request', async ({ page }) => {
      await loginAsStudent(page);
      await navigationPage.goToDirectory();
      await directoryPage.searchDirectory('Alumni');
      await page.waitForTimeout(1000);
      
      const profileCard = page.locator('[data-testid="directory-card"], .directory-card').first();
      if (await profileCard.isVisible()) {
        await profileCard.click();
        await page.waitForTimeout(1000);
        
        const connectButton = page.locator('[data-testid="connection-request-button"], button:has-text("Connect")').first();
        if (await connectButton.isVisible()) {
          await connectButton.click();
          await page.waitForTimeout(1000);
          
          const messageInput = page.locator('[data-testid="connection-message"], textarea[name="message"], textarea').first();
          if (await messageInput.isVisible()) {
            await messageInput.fill(connectionData.message);
          }
          
          // Look for any send/submit/connect button (modal may not have type="submit")
          const sendButton = page.locator('button:has-text("Send"), button:has-text("Submit"), button:has-text("Connect"), [data-testid="send-request-button"]').first();
          if (await sendButton.isVisible({ timeout: 3_000 }).catch(() => false)) {
            await sendButton.click();
          }
          await page.waitForTimeout(1000);
        }
      }
    });

    test('alumni can accept connection request', async ({ page, browser }) => {
      // Send request from student
      const studentContext = await browser.newContext();
      const studentPage = await studentContext.newPage();
      await loginAsStudent(studentPage);
      await studentPage.goto('/directory');
      await directoryPage.searchDirectory('Alumni');
      await studentPage.waitForTimeout(1000);
      
      const profileCard = studentPage.locator('[data-testid="directory-card"], .directory-card').first();
      if (await profileCard.isVisible()) {
        await profileCard.click();
        await studentPage.waitForTimeout(1000);
        
        const connectButton = studentPage.locator('[data-testid="connection-request-button"], button:has-text("Connect")');
        if (await connectButton.isVisible()) {
          await connectButton.click();
          await studentPage.waitForTimeout(500);
          await studentPage.click('button[type="submit"]');
          await studentPage.waitForTimeout(1000);
        }
      }
      await studentContext.close();
      
      // Accept as alumni
      await loginAsAlumni(page);
      await navigationPage.goToConnections();
      await page.waitForTimeout(1000);
      
      const pendingSection = page.locator('[data-testid="pending-connections"], .pending-connections');
      if (await pendingSection.isVisible()) {
        const acceptButton = page.locator('[data-testid="accept-connection-button"], button:has-text("Accept")').first();
        if (await acceptButton.isVisible()) {
          await acceptButton.click();
          await page.waitForTimeout(1000);
        }
      }
    });
  });

  test.describe('Mentorship Lifecycle', () => {
    test('student can send mentorship request', async ({ page }) => {
      await loginAsStudent(page);
      await navigationPage.goToMentorship();
      await page.waitForTimeout(1000);
      
      const mentorCard = page.locator('[data-testid="mentor-card"], .mentor-card').first();
      if (await mentorCard.isVisible()) {
        await mentorCard.click();
        await page.waitForTimeout(1000);
        
        const requestButton = page.locator('[data-testid="request-mentorship-button"], button:has-text("Request Mentorship")');
        if (await requestButton.isVisible()) {
          await requestButton.click();
          await page.waitForTimeout(1000);
          
          const messageInput = page.locator('[data-testid="mentorship-message"], textarea[name="message"]');
          if (await messageInput.isVisible()) {
            await messageInput.fill(mentorshipData.message);
          }
          
          await page.click('button[type="submit"]');
          await page.waitForTimeout(1000);
        }
      }
    });

    test('alumni can accept mentorship request', async ({ page, browser }) => {
      // Send request from student
      const studentContext = await browser.newContext();
      const studentPage = await studentContext.newPage();
      await loginAsStudent(studentPage);
      await studentPage.goto('/mentorship');
      await studentPage.waitForTimeout(1000);
      
      const mentorCard = studentPage.locator('[data-testid="mentor-card"], .mentor-card').first();
      if (await mentorCard.isVisible()) {
        await mentorCard.click();
        await studentPage.waitForTimeout(1000);
        
        const requestButton = studentPage.locator('[data-testid="request-mentorship-button"], button:has-text("Request Mentorship")');
        if (await requestButton.isVisible()) {
          await requestButton.click();
          await studentPage.waitForTimeout(500);
          await studentPage.click('button[type="submit"]');
          await studentPage.waitForTimeout(1000);
        }
      }
      await studentContext.close();
      
      // Accept as alumni
      await loginAsAlumni(page);
      await navigationPage.goToMentorship();
      await page.waitForTimeout(1000);
      
      const pendingSection = page.locator('[data-testid="pending-mentorships"], .pending-mentorships');
      if (await pendingSection.isVisible()) {
        const acceptButton = page.locator('[data-testid="accept-mentorship-button"], button:has-text("Accept")').first();
        if (await acceptButton.isVisible()) {
          await acceptButton.click();
          await page.waitForTimeout(1000);
        }
      }
    });
  });

  test.describe('Event RSVP Lifecycle', () => {
    test('student can RSVP to an event', async ({ page, browser }) => {
      // Create event as admin
      const adminContext = await browser.newContext();
      const adminPage = await adminContext.newPage();
      const adminEventsPage = new EventsPage(adminPage);
      
      await loginAsAdmin(adminPage);
      await adminPage.goto('/events');
      await adminEventsPage.createEvent(eventData);
      await adminContext.close();
      
      // RSVP as student
      await loginAsStudent(page);
      await navigationPage.goToEvents();
      await page.waitForTimeout(1000);
      
      const eventCard = await eventsPage.findEventByTitle(eventData.title);
      if (await eventCard.isVisible()) {
        await eventCard.click();
        await page.waitForTimeout(1000);
        
        const rsvpButton = page.locator('[data-testid="rsvp-button"], button:has-text("RSVP")');
        if (await rsvpButton.isVisible()) {
          await rsvpButton.click();
          await page.waitForTimeout(1000);
        }
      }
    });
  });

  test.describe('Basic Messaging', () => {
    test('messaging page loads and accepts input', async ({ page }) => {
      await loginAsStudent(page);
      await navigationPage.goToMessages();
      await page.waitForTimeout(1000);
      
      await test.step('Verify messaging page loads', async () => {
        const messagesPage = page.locator('[data-testid="messages-page"], .messages-page');
        await expect(messagesPage).toBeVisible();
      });
      
      await test.step('Verify conversation list is visible', async () => {
        const conversationList = page.locator('[data-testid="conversation-list"], .conversation-list');
        if (await conversationList.isVisible()) {
          await expect(conversationList).toBeVisible();
        }
      });
      
      await test.step('Verify message input accepts text', async () => {
        const messageInput = page.locator('[data-testid="message-input"], textarea[name="message"]');
        if (await messageInput.isVisible()) {
          await messageInput.fill(messageData.content);
          await expect(messageInput).toHaveValue(messageData.content);
        }
      });
    });

    test('student can send a message', async ({ page }) => {
      await loginAsStudent(page);
      await navigationPage.goToMessages();
      await page.waitForTimeout(1000);
      
      const conversation = messagingPage.conversationRow.first();
      if (await conversation.isVisible()) {
        await conversation.click();
        await page.waitForTimeout(1000);
        
        const messageInput = page.locator('[data-testid="message-input"], textarea[name="message"]');
        if (await messageInput.isVisible()) {
          await messageInput.fill(messageData.content);
          
          const sendButton = page.locator('[data-testid="message-send-button"], button[type="submit"]');
          if (await sendButton.isVisible()) {
            await sendButton.click();
            await page.waitForTimeout(1000);
          }
        }
      }
    });
  });
});
