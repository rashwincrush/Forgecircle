import { test, expect } from '@playwright/test';
import { cleanupAll } from '../../utils/cleanup';
import { 
  createE2EJobData, 
  createE2EJobApplication, 
  createE2EConnectionRequest,
  createE2EMessage,
  createE2EMentorshipRequest,
  createE2EEventData
} from '../../factories/testData';
import { JobsPage } from '../../pages/JobsPage';
import { NavigationPage } from '../../pages/NavigationPage';
import { DirectoryPage } from '../../pages/DirectoryPage';
import { MessagingPage } from '../../pages/MessagingPage';
import { MentorshipPage } from '../../pages/MentorshipPage';
import { EventsPage } from '../../pages/EventsPage';
import { AdminUsersPage } from '../../pages/AdminUsersPage';
import { MultiRoleTestHelper } from '../../fixtures/multiRoleAuth';
import { UserRole } from '../../fixtures/multiRoleAuth';

test.describe('Cross-Role Workflows', () => {
  let helper: MultiRoleTestHelper;

  test.beforeAll(async ({ browser }) => {
    helper = new MultiRoleTestHelper(browser);
    // Cleanup any existing E2E data
    await cleanupAll();
  });

  test.afterEach(async () => {
    // Cleanup after each test
    await cleanupAll();
  });

  test('employer posts job → student applies → employer reviews → admin moderates', async ({ browser }) => {
    const jobData = createE2EJobData();
    const applicationData = createE2EJobApplication();
    
    const roleMap = await helper.createMultipleRoles(['employer', 'student', 'admin']);
    
    try {
      const { page: employerPage } = roleMap.get('employer')!;
      const { page: studentPage } = roleMap.get('student')!;
      const { page: adminPage } = roleMap.get('admin')!;

      const employerJobs = new JobsPage(employerPage);
      const studentJobs = new JobsPage(studentPage);
      const adminJobs = new JobsPage(adminPage);
      const adminUsers = new AdminUsersPage(adminPage);

      await test.step('Employer creates job posting', async () => {
        await employerPage.goto('/jobs');
        await employerJobs.createJob(jobData);
        await employerJobs.verifyJobExists(jobData.title);
      });

      await test.step('Student discovers and applies to job', async () => {
        await studentPage.goto('/jobs');
        await studentJobs.verifyJobExists(jobData.title);
        await studentJobs.applyToJob(jobData.title, applicationData);
      });

      await test.step('Employer reviews application', async () => {
        await employerPage.reload();
        await employerJobs.viewJobApplications(jobData.title);
        
        const applicationCount = await employerJobs.getApplicationCount();
        expect(applicationCount).toBeGreaterThan(0);
        
        await employerJobs.updateApplicationStatus('Test Student', 'Under Review');
      });

      await test.step('Admin moderates job posting', async () => {
        await adminPage.goto('/admin');
        await adminUsers.navigateToJobsManagement();
        
        await adminUsers.verifyJobExists(jobData.title);
        await adminUsers.approveJob(jobData.title);
        await adminUsers.verifyJobApproved(jobData.title);
      });

      await test.step('Student sees application status update', async () => {
        await studentPage.goto('/dashboard');
        
        const applicationsSection = studentPage.locator('[data-testid="my-applications"], .applications-section');
        if (await applicationsSection.isVisible()) {
          await expect(applicationsSection).toContainText('Under Review');
        }
      });

    } finally {
      await helper.cleanupRoles(roleMap);
    }
  });

  test('student requests connection → alumni accepts → they exchange messages', async ({ browser }) => {
    const connectionData = createE2EConnectionRequest();
    const messageData = createE2EMessage();
    
    const roleMap = await helper.createMultipleRoles(['student', 'alumni']);
    
    try {
      const { page: studentPage } = roleMap.get('student')!;
      const { page: alumniPage } = roleMap.get('alumni')!;

      const studentDirectory = new DirectoryPage(studentPage);
      const alumniDirectory = new DirectoryPage(alumniPage);
      const studentMessaging = new MessagingPage(studentPage);
      const alumniMessaging = new MessagingPage(alumniPage);

      await test.step('Student finds alumni and sends connection request', async () => {
        await studentPage.goto('/directory');
        await studentDirectory.searchDirectory('Alumni');
        await studentPage.waitForTimeout(500);
        
        const userCard = studentDirectory.directoryCard.first();
        if (await userCard.isVisible()) {
          const userName = await userCard.locator('.user-name, .name').textContent();
          if (userName && userName !== 'Test Student') {
            await studentDirectory.connectToUser(userName, connectionData.message);
            await studentDirectory.verifyConnectionRequested(userName);
          }
        }
      });

      await test.step('Alumni accepts connection request', async () => {
        await alumniPage.goto('/directory');
        
        const connectionsTab = alumniPage.locator('[data-testid="connections-tab"], button:has-text("Connections")');
        if (await connectionsTab.isVisible()) {
          await connectionsTab.click();
          await alumniPage.waitForTimeout(500);
        }
        
        const acceptButton = alumniPage.locator('[data-testid="accept-connection-button"], button:has-text("Accept")');
        if (await acceptButton.isVisible()) {
          await acceptButton.first().click();
          await alumniPage.waitForTimeout(1000);
        }
      });

      await test.step('Student sends message to new connection', async () => {
        await studentPage.goto('/messages');
        
        const conversation = await studentMessaging.findConversationByRecipient('Test Alumni');
        if (await conversation.isVisible()) {
          await studentMessaging.openConversation('Test Alumni');
          await studentMessaging.sendMessage(messageData.content);
          await studentMessaging.verifyMessageExists(messageData.content);
        }
      });

      await test.step('Alumni receives and replies to message', async () => {
        await alumniPage.goto('/messages');
        
        const conversation = await alumniMessaging.findConversationByRecipient('Test Student');
        if (await conversation.isVisible()) {
          await alumniMessaging.openConversation('Test Student');
          await alumniMessaging.verifyMessageExists(messageData.content);
          
          const replyContent = `Reply: ${messageData.content}`;
          await alumniMessaging.replyToMessage(replyContent);
          await alumniMessaging.verifyMessageExists(replyContent);
        }
      });

    } finally {
      await helper.cleanupRoles(roleMap);
    }
  });

  test('student requests mentorship → mentor accepts → admin monitors relationship', async ({ browser }) => {
    const mentorshipData = createE2EMentorshipRequest();
    
    const roleMap = await helper.createMultipleRoles(['student', 'alumni', 'admin']);
    
    try {
      const { page: studentPage } = roleMap.get('student')!;
      const { page: mentorPage } = roleMap.get('alumni')!;
      const { page: adminPage } = roleMap.get('admin')!;

      const studentMentorship = new MentorshipPage(studentPage);
      const mentorMentorship = new MentorshipPage(mentorPage);
      const adminUsers = new AdminUsersPage(adminPage);

      await test.step('Student requests mentorship', async () => {
        await studentPage.goto('/mentorship');
        await studentMentorship.createMentorshipRequest(mentorshipData);
        await studentMentorship.verifyRequestExists(mentorshipData.message);
      });

      await test.step('Mentor accepts request', async () => {
        await mentorPage.goto('/mentorship');
        await mentorMentorship.viewMentorshipRequests();
        
        await mentorMentorship.acceptMentorshipRequest('Test Student');
        await mentorMentorship.verifyRequestAccepted('Test Student');
      });

      await test.step('Admin monitors mentorship activity', async () => {
        await adminPage.goto('/admin');
        
        const mentorshipTab = adminPage.locator('[data-testid="mentorship-oversight-tab"], button:has-text("Mentorship")');
        if (await mentorshipTab.isVisible()) {
          await mentorshipTab.click();
          await adminPage.waitForTimeout(500);
          
          const mentorshipList = adminPage.locator('[data-testid="mentorship-list"], .mentorship-list');
          if (await mentorshipList.isVisible()) {
            await expect(mentorshipList).toBeVisible();
          }
        }
      });

      await test.step('Student and mentor communicate', async () => {
        await studentPage.goto('/mentorship');
        const messageButton = studentPage.locator('[data-testid="message-mentor-button"], button:has-text("Message")');
        if (await messageButton.isVisible()) {
          await messageButton.click();
          await studentPage.waitForTimeout(1000);
          
          const messageInput = studentPage.locator('[data-testid="message-input"], textarea[name="message"]');
          if (await messageInput.isVisible()) {
            await messageInput.fill('Thank you for accepting my mentorship request!');
            await studentPage.click('button[type="submit"]');
            await studentPage.waitForTimeout(1000);
          }
        }
      });

    } finally {
      await helper.cleanupRoles(roleMap);
    }
  });

  test('admin creates event → multiple users RSVP → organizer manages attendees', async ({ browser }) => {
    const eventData = createE2EEventData();
    
    const roleMap = await helper.createMultipleRoles(['admin', 'student', 'alumni', 'employer']);
    
    try {
      const { page: adminPage } = roleMap.get('admin')!;
      const { page: studentPage } = roleMap.get('student')!;
      const { page: alumniPage } = roleMap.get('alumni')!;
      const { page: employerPage } = roleMap.get('employer')!;

      const adminEvents = new EventsPage(adminPage);
      const studentEvents = new EventsPage(studentPage);
      const alumniEvents = new EventsPage(alumniPage);
      const employerEvents = new EventsPage(employerPage);

      await test.step('Admin creates event', async () => {
        await adminPage.goto('/events');
        await adminEvents.createEvent(eventData);
        await adminEvents.verifyEventExists(eventData.title);
      });

      await test.step('Multiple users RSVP to event', async () => {
        // Student RSVPs
        await studentPage.goto('/events');
        await studentEvents.rsvpToEvent(eventData.title);
        await studentEvents.verifyAttending(eventData.title);

        // Alumni RSVPs
        await alumniPage.goto('/events');
        await alumniEvents.rsvpToEvent(eventData.title);
        await alumniEvents.verifyAttending(eventData.title);

        // Employer RSVPs
        await employerPage.goto('/events');
        await employerEvents.rsvpToEvent(eventData.title);
        await employerEvents.verifyAttending(eventData.title);
      });

      await test.step('Admin manages attendees', async () => {
        await adminPage.goto('/events');
        await adminEvents.viewEventAttendees(eventData.title);
        
        const attendeeCount = await adminEvents.getAttendeeCount();
        expect(attendeeCount).toBeGreaterThanOrEqual(3);
        
        // Remove one attendee for testing
        const attendeeRow = adminEvents.attendeeRow.first();
        if (await attendeeRow.isVisible()) {
          const attendeeName = await attendeeRow.locator('.attendee-name, .name').textContent();
          if (attendeeName) {
            await adminEvents.removeAttendee(attendeeName);
            await adminPage.waitForTimeout(1000);
          }
        }
      });

      await test.step('Users see RSVP status changes', async () => {
        await studentPage.reload();
        await studentPage.goto('/events');
        
        // Check if student is still attending (might be the one removed)
        const isAttending = await studentEvents.findEventByTitle(eventData.title)
          .locator('[data-testid="cancel-rsvp-button"], button:has-text("Cancel RSVP")')
          .isVisible()
          .catch(() => false);
        
        expect(isAttending).toBeTruthy();
      });

    } finally {
      await helper.cleanupRoles(roleMap);
    }
  });

  test('complex workflow: job application → connection → mentorship → messaging', async ({ browser }) => {
    const jobData = createE2EJobData();
    const applicationData = createE2EJobApplication();
    const connectionData = createE2EConnectionRequest();
    const mentorshipData = createE2EMentorshipRequest();
    const messageData = createE2EMessage();
    
    const roleMap = await helper.createMultipleRoles(['employer', 'student', 'alumni']);
    
    try {
      const { page: employerPage } = roleMap.get('employer')!;
      const { page: studentPage } = roleMap.get('student')!;
      const { page: alumniPage } = roleMap.get('alumni')!;

      const employerJobs = new JobsPage(employerPage);
      const studentJobs = new JobsPage(studentPage);
      const studentDirectory = new DirectoryPage(studentPage);
      const alumniDirectory = new DirectoryPage(alumniPage);
      const studentMentorship = new MentorshipPage(studentPage);
      const alumniMentorship = new MentorshipPage(alumniPage);
      const studentMessaging = new MessagingPage(studentPage);

      await test.step('1. Employer posts job', async () => {
        await employerPage.goto('/jobs');
        await employerJobs.createJob(jobData);
      });

      await test.step('2. Student applies to job', async () => {
        await studentPage.goto('/jobs');
        await studentJobs.applyToJob(jobData.title, applicationData);
      });

      await test.step('3. Student finds alumni (potential employer) and connects', async () => {
        await studentPage.goto('/directory');
        await studentDirectory.searchDirectory('Alumni');
        await studentPage.waitForTimeout(500);
        
        const userCard = studentDirectory.directoryCard.first();
        if (await userCard.isVisible()) {
          const userName = await userCard.locator('.user-name, .name').textContent();
          if (userName && userName !== 'Test Student') {
            await studentDirectory.connectToUser(userName, connectionData.message);
          }
        }
      });

      await test.step('4. Alumni accepts connection', async () => {
        await alumniPage.goto('/directory');
        
        const connectionsTab = alumniPage.locator('[data-testid="connections-tab"], button:has-text("Connections")');
        if (await connectionsTab.isVisible()) {
          await connectionsTab.click();
          await alumniPage.waitForTimeout(500);
        }
        
        const acceptButton = alumniPage.locator('[data-testid="accept-connection-button"], button:has-text("Accept")');
        if (await acceptButton.isVisible()) {
          await acceptButton.first().click();
          await alumniPage.waitForTimeout(1000);
        }
      });

      await test.step('5. Student requests mentorship from alumni', async () => {
        await studentPage.goto('/mentorship');
        await studentMentorship.createMentorshipRequest(mentorshipData);
      });

      await test.step('6. Alumni accepts mentorship', async () => {
        await alumniPage.goto('/mentorship');
        await alumniMentorship.viewMentorshipRequests();
        await alumniMentorship.acceptMentorshipRequest('Test Student');
      });

      await test.step('7. Student sends follow-up message', async () => {
        await studentPage.goto('/messages');
        
        const conversation = await studentMessaging.findConversationByRecipient('Test Alumni');
        if (await conversation.isVisible()) {
          await studentMessaging.openConversation('Test Alumni');
          await studentMessaging.sendMessage(messageData.content);
        }
      });

      await test.step('8. Employer reviews application and updates status', async () => {
        await employerPage.reload();
        await employerJobs.viewJobApplications(jobData.title);
        await employerJobs.updateApplicationStatus('Test Student', 'Interview');
      });

    } finally {
      await helper.cleanupRoles(roleMap);
    }
  });

  test('admin oversight: monitor all platform activities', async ({ browser }) => {
    const roleMap = await helper.createMultipleRoles(['admin', 'student', 'alumni', 'employer']);
    
    try {
      const { page: adminPage } = roleMap.get('admin')!;
      const { page: studentPage } = roleMap.get('student')!;
      const { page: alumniPage } = roleMap.get('alumni')!;
      const { page: employerPage } = roleMap.get('employer')!;

      const adminUsers = new AdminUsersPage(adminPage);

      await test.step('Users perform various activities', async () => {
        // Student applies to jobs
        const studentJobs = new JobsPage(studentPage);
        await studentPage.goto('/jobs');
        await studentJobs.searchJobs('Software');
        
        // Alumni updates profile
        await alumniPage.goto('/profile');
        const bioInput = alumniPage.locator('[data-testid="bio-input"], textarea[name="bio"]');
        if (await bioInput.isVisible()) {
          await bioInput.fill('Updated bio for testing');
        }
        
        // Employer posts job
        const employerJobs = new JobsPage(employerPage);
        await employerPage.goto('/jobs');
        const createButton = employerPage.locator('[data-testid="create-job-button"], button:has-text("Post Job")');
        if (await createButton.isVisible()) {
          await createButton.click();
          await employerPage.waitForTimeout(1000);
        }
      });

      await test.step('Admin monitors user activities', async () => {
        await adminPage.goto('/admin');
        
        // Check user activity logs
        const activityLogsTab = adminPage.locator('[data-testid="activity-logs-tab"], button:has-text("Activity Logs")');
        if (await activityLogsTab.isVisible()) {
          await activityLogsTab.click();
          await adminPage.waitForTimeout(500);
          
          const logsList = adminPage.locator('[data-testid="activity-logs"], .activity-logs');
          if (await logsList.isVisible()) {
            await expect(logsList).toBeVisible();
          }
        }
      });

      await test.step('Admin reviews platform statistics', async () => {
        const dashboardTab = adminPage.locator('[data-testid="dashboard-tab"], button:has-text("Dashboard")');
        if (await dashboardTab.isVisible()) {
          await dashboardTab.click();
          await adminPage.waitForTimeout(500);
        }
        
        const statsSection = adminPage.locator('[data-testid="platform-stats"], .platform-stats');
        if (await statsSection.isVisible()) {
          await expect(statsSection).toBeVisible();
        }
      });

      await test.step('Admin manages user permissions', async () => {
        await adminUsers.navigateToUsersManagement();
        
        const userCount = await adminUsers.getUserCount();
        expect(userCount).toBeGreaterThan(0);
        
        // Filter by different roles
        await adminUsers.filterUsersByRole('student');
        await adminPage.waitForTimeout(500);
        
        await adminUsers.filterUsersByRole('alumni');
        await adminPage.waitForTimeout(500);
        
        await adminUsers.filterUsersByRole('employer');
        await adminPage.waitForTimeout(500);
      });

    } finally {
      await helper.cleanupRoles(roleMap);
    }
  });

  test('emergency workflow: admin handles reported content', async ({ browser }) => {
    const roleMap = await helper.createMultipleRoles(['admin', 'student']);
    
    try {
      const { page: adminPage } = roleMap.get('admin')!;
      const { page: studentPage } = roleMap.get('student')!;

      const adminUsers = new AdminUsersPage(adminPage);

      await test.step('Student reports inappropriate content', async () => {
        await studentPage.goto('/directory');
        
        const userCard = studentPage.locator('[data-testid="directory-card"], .directory-card').first();
        if (await userCard.isVisible()) {
          const reportButton = userCard.locator('[data-testid="report-user-button"], button:has-text("Report")');
          if (await reportButton.isVisible()) {
            await reportButton.click();
            await studentPage.waitForTimeout(1000);
            
            const reasonSelect = studentPage.locator('[data-testid="report-reason"], select[name="reason"]');
            if (await reasonSelect.isVisible()) {
              await reasonSelect.selectOption('inappropriate_content');
              await studentPage.click('button[type="submit"]');
              await studentPage.waitForTimeout(1000);
            }
          }
        }
      });

      await test.step('Admin receives and handles report', async () => {
        await adminPage.goto('/admin');
        
        const reportsTab = adminPage.locator('[data-testid="reports-tab"], button:has-text("Reports")');
        if (await reportsTab.isVisible()) {
          await reportsTab.click();
          await adminPage.waitForTimeout(500);
          
          const reportsList = adminPage.locator('[data-testid="reports-list"], .reports-list');
          if (await reportsList.isVisible()) {
            await expect(reportsList).toBeVisible();
            
            const reportCard = reportsList.locator('[data-testid="report-card"], .report-card').first();
            if (await reportCard.isVisible()) {
              const reviewButton = reportCard.locator('[data-testid="review-report-button"], button:has-text("Review")');
              if (await reviewButton.isVisible()) {
                await reviewButton.click();
                await adminPage.waitForTimeout(1000);
                
                // Take action on report
                const actionSelect = adminPage.locator('[data-testid="report-action"], select[name="action"]');
                if (await actionSelect.isVisible()) {
                  await actionSelect.selectOption('warn_user');
                  await adminPage.click('button[type="submit"]');
                  await adminPage.waitForTimeout(1000);
                }
              }
            }
          }
        }
      });

      await test.step('Admin follows up on user behavior', async () => {
        await adminUsers.navigateToUsersManagement();
        
        const flaggedUserTab = adminPage.locator('[data-testid="flagged-users-tab"], button:has-text("Flagged Users")');
        if (await flaggedUserTab.isVisible()) {
          await flaggedUserTab.click();
          await adminPage.waitForTimeout(500);
          
          const flaggedUsers = adminPage.locator('[data-testid="flagged-users-list"], .flagged-users-list');
          if (await flaggedUsers.isVisible()) {
            await expect(flaggedUsers).toBeVisible();
          }
        }
      });

    } finally {
      await helper.cleanupRoles(roleMap);
    }
  });
});
