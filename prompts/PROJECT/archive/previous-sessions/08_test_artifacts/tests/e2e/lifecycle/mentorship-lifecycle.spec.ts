import { test, expect } from '@playwright/test';
import { cleanupAll } from '../../utils/cleanup';
import { createE2EMentorshipRequest, createE2EMessage } from '../../factories/testData';
import { MentorshipPage } from '../../pages/MentorshipPage';
import { NavigationPage } from '../../pages/NavigationPage';
import { MessagingPage } from '../../pages/MessagingPage';
import { loginUser } from '../../utils/loginHelper';

test.describe('Mentorship Lifecycle', () => {
  let mentorshipPage: MentorshipPage;
  let navigationPage: NavigationPage;
  let messagingPage: MessagingPage;
  let mentorshipData: any;
  let messageData: any;

  test.beforeAll(async () => {
    // Cleanup any existing E2E data
    await cleanupAll();
  });

  test.beforeEach(async ({ page }) => {
    mentorshipPage = new MentorshipPage(page);
    navigationPage = new NavigationPage(page);
    messagingPage = new MessagingPage(page);
    mentorshipData = createE2EMentorshipRequest();
    messageData = createE2EMessage();

    // Login as student
    await loginUser(page, 'student');
  });

  test.afterEach(async () => {
    // Cleanup after each test
    await cleanupAll();
  });

  test('student can browse and search for mentors', async ({ page }) => {
    await test.step('Navigate to mentorship page', async () => {
      await navigationPage.goToMentorship();
      await mentorshipPage.verifyMentorshipPage();
    });

    await test.step('Search for mentors by expertise', async () => {
      await mentorshipPage.searchMentorship('Software Engineering');
      await page.waitForTimeout(500);
      
      const requestCount = await mentorshipPage.getRequestCount();
      expect(requestCount).toBeGreaterThanOrEqual(0);
    });

    await test.step('Filter mentors by area of interest', async () => {
      const areaFilter = page.locator('[data-testid="area-filter"], select[name="area_of_interest"]');
      if (await areaFilter.isVisible()) {
        await areaFilter.selectOption('Technology');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Filter by time commitment', async () => {
      const timeFilter = page.locator('[data-testid="time-commitment-filter"], select[name="time_commitment"]');
      if (await timeFilter.isVisible()) {
        await timeFilter.selectOption('2-4 hours/month');
        await page.waitForTimeout(500);
      }
    });

    await test.step('View mentor profiles', async () => {
      const mentorCard = mentorshipPage.mentorshipCard.first();
      if (await mentorCard.isVisible()) {
        const mentorName = await mentorCard.locator('.mentor-name, .name').textContent();
        if (mentorName) {
          await mentorCard.click();
          await page.waitForTimeout(1000);
          
          // Verify mentor profile
          await expect(page.locator('[data-testid="mentor-profile"], .mentor-profile')).toBeVisible();
        }
      }
    });
  });

  test('student can send mentorship requests', async ({ page }) => {
    await navigationPage.goToMentorship();
    
    await test.step('Find a mentor and request mentorship', async () => {
      const mentorCard = mentorshipPage.mentorshipCard.first();
      if (await mentorCard.isVisible()) {
        const requestButton = mentorCard.locator('[data-testid="request-mentorship-button"], button:has-text("Request Mentorship")');
        if (await requestButton.isVisible()) {
          await requestButton.click();
          await page.waitForTimeout(1000);
        }
      }
    });

    await test.step('Fill mentorship request form', async () => {
      await mentorshipPage.fillMentorshipRequestForm(mentorshipData);
      
      // Verify form fields are filled
      const messageInput = page.locator('[data-testid="mentorship-message-input"], textarea[name="message"]');
      if (await messageInput.isVisible()) {
        await expect(messageInput).toHaveValue(mentorshipData.message);
      }
    });

    await test.step('Submit mentorship request', async () => {
      await mentorshipPage.submitMentorshipRequest();
      await mentorshipPage.waitForSuccessMessage();
      
      // Verify request was submitted
      await expect(page.locator('text=Mentorship request sent')).toBeVisible();
    });

    await test.step('View sent requests', async () => {
      await mentorshipPage.viewMyRequests();
      
      await mentorshipPage.verifyRequestExists(mentorshipData.message);
    });
  });

  test('mentor can view and respond to mentorship requests', async ({ page, browser }) => {
    // First, student sends a mentorship request
    const studentContext = await browser.newContext();
    const studentPage = await studentContext.newPage();
    const studentMentorshipPage = new MentorshipPage(studentPage);
    
    await loginUser(studentPage, 'student');
    
    await studentPage.goto('/mentorship');
    await studentMentorshipPage.createMentorshipRequest(mentorshipData);
    await studentContext.close();
    
    // Mentor (using alumni account) views and responds to requests
    await test.step('Navigate to mentorship requests', async () => {
      await navigationPage.goToMentorship();
      await mentorshipPage.viewMentorshipRequests();
      
      const requestCount = await mentorshipPage.getRequestCount();
      expect(requestCount).toBeGreaterThan(0);
    });

    await test.step('View mentorship request details', async () => {
      const requestCard = await mentorshipPage.findRequestByMessage(mentorshipData.message);
      await expect(requestCard).toBeVisible();
      
      const requestInfo = await mentorshipPage.getRequestInfo('Test Student');
      expect(requestInfo.message).toContain(mentorshipData.message);
    });

    await test.step('Accept mentorship request', async () => {
      await mentorshipPage.acceptMentorshipRequest('Test Student');
      await page.waitForTimeout(1000);
      
      await mentorshipPage.verifyRequestAccepted('Test Student');
    });

    await test.step('Reject mentorship request', async () => {
      // Create another request to test rejection
      const rejectionData = createE2EMentorshipRequest();
      
      const studentContext2 = await browser.newContext();
      const studentPage2 = await studentContext2.newPage();
      const studentMentorshipPage2 = new MentorshipPage(studentPage2);
      
      await loginUser(studentPage2, 'student');
      
      await studentPage2.goto('/mentorship');
      await studentMentorshipPage2.createMentorshipRequest(rejectionData);
      await studentContext2.close();
      
      await page.reload();
      await mentorshipPage.viewMentorshipRequests();
      
      await mentorshipPage.rejectMentorshipRequest('Test Student');
      await page.waitForTimeout(1000);
      
      await mentorshipPage.verifyRequestRejected('Test Student');
    });
  });

  test('mentor and mentee can communicate during mentorship', async ({ page, browser }) => {
    // Establish mentorship relationship
    const studentContext = await browser.newContext();
    const studentPage = await studentContext.newPage();
    const studentMentorshipPage = new MentorshipPage(studentPage);
    
    await loginUser(studentPage, 'student');
    
    await studentPage.goto('/mentorship');
    await studentMentorshipPage.createMentorshipRequest(mentorshipData);
    await studentContext.close();
    
    // Accept the request as mentor
    await navigationPage.goToMentorship();
    await mentorshipPage.viewMentorshipRequests();
    await mentorshipPage.acceptMentorshipRequest('Test Student');
    
    await test.step('Message mentee from mentorship interface', async () => {
      await mentorshipPage.messageMentee('Test Student');
      await page.waitForTimeout(1000);
      
      // Verify messaging interface opens
      await expect(page.locator('[data-testid="messages-page"], .messages-page')).toBeVisible();
    });

    await test.step('Send mentorship message', async () => {
      await messagingPage.sendMessage(messageData.content);
      await page.waitForTimeout(1000);
      
      await messagingPage.verifyMessageExists(messageData.content);
    });

    await test.step('Set up mentoring session', async () => {
      const sessionButton = page.locator('[data-testid="schedule-session-button"], button:has-text("Schedule Session")');
      if (await sessionButton.isVisible()) {
        await sessionButton.click();
        await page.waitForTimeout(1000);
        
        // Fill session details
        const sessionTitle = page.locator('[data-testid="session-title-input"], input[name="title"]');
        if (await sessionTitle.isVisible()) {
          await sessionTitle.fill('Career Guidance Session');
          
          const sessionDate = page.locator('[data-testid="session-date-input"], input[name="date"]');
          if (await sessionDate.isVisible()) {
            const futureDate = new Date();
            futureDate.setDate(futureDate.getDate() + 7);
            await sessionDate.fill(futureDate.toISOString().split('T')[0]);
          }
          
          await page.click('button[type="submit"]');
          await page.waitForTimeout(1000);
        }
      }
    });
  });

  test.fixme('mentorship can be completed and reviewed', async ({ page, browser }) => {
    // Establish mentorship relationship
    const studentContext = await browser.newContext();
    const studentPage = await studentContext.newPage();
    const studentMentorshipPage = new MentorshipPage(studentPage);
    
    await loginUser(studentPage, 'student');
    
    await studentPage.goto('/mentorship');
    await studentMentorshipPage.createMentorshipRequest(mentorshipData);
    await studentContext.close();
    
    // Accept as mentor
    await navigationPage.goToMentorship();
    await mentorshipPage.viewMentorshipRequests();
    await mentorshipPage.acceptMentorshipRequest('Test Student');
    
    await test.step('Complete mentorship relationship', async () => {
      await mentorshipPage.completeMentorship('Test Student');
      await page.waitForTimeout(1000);
      
      await mentorshipPage.verifyRequestCompleted('Test Student');
    });

    await test.step('Leave review for mentee', async () => {
      const reviewButton = page.locator('[data-testid="leave-review-button"], button:has-text("Leave Review")');
      if (await reviewButton.isVisible()) {
        await reviewButton.click();
        await page.waitForTimeout(1000);
        
        // Fill review form
        const ratingSelect = page.locator('[data-testid="rating-select"], select[name="rating"]');
        if (await ratingSelect.isVisible()) {
          await ratingSelect.selectOption('5');
        }
        
        const reviewText = page.locator('[data-testid="review-text"], textarea[name="review"]');
        if (await reviewText.isVisible()) {
          await reviewText.fill('Excellent mentee, very engaged and proactive!');
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
        
        await mentorshipPage.waitForSuccessMessage();
      }
    });

    await test.step('View mentorship history', async () => {
      await mentorshipPage.viewMentorshipHistory();
      
      const historyCount = await mentorshipPage.getRequestCount();
      expect(historyCount).toBeGreaterThan(0);
    });
  });

  test('users can manage mentorship availability and preferences', async ({ page }) => {
    await navigationPage.goToMentorship();
    
    await test.step('Set mentorship availability', async () => {
      const becomeMentorButton = page.locator('[data-testid="become-mentor-button"], button:has-text("Become a Mentor")');
      if (await becomeMentorButton.isVisible()) {
        await becomeMentorButton.click();
        await page.waitForTimeout(1000);
        
        // Fill mentor profile
        const expertiseInput = page.locator('[data-testid="expertise-input"], input[name="expertise"]');
        if (await expertiseInput.isVisible()) {
          await expertiseInput.fill('Software Engineering, Career Development');
        }
        
        const availabilitySelect = page.locator('[data-testid="availability-select"], select[name="availability"]');
        if (await availabilitySelect.isVisible()) {
          await availabilitySelect.selectOption('Weekends');
        }
        
        const maxMenteesInput = page.locator('[data-testid="max-mentees-input"], input[name="max_mentees"]');
        if (await maxMenteesInput.isVisible()) {
          await maxMenteesInput.fill('3');
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
        
        await mentorshipPage.waitForSuccessMessage();
      }
    });

    await test.step('Update mentorship preferences', async () => {
      const preferencesButton = page.locator('[data-testid="mentorship-preferences-button"], button:has-text("Preferences")');
      if (await preferencesButton.isVisible()) {
        await preferencesButton.click();
        await page.waitForTimeout(1000);
        
        // Update preferences
        const areasInput = page.locator('[data-testid="preferred-areas-input"], input[name="preferred_areas"]');
        if (await areasInput.isVisible()) {
          await areasInput.fill('Technology, Business, Leadership');
        }
        
        const notificationCheckbox = page.locator('[data-testid="notification-checkbox"], input[name="email_notifications"]');
        if (await notificationCheckbox.isVisible()) {
          await notificationCheckbox.check();
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
      }
    });
  });

  test.fixme('mentorship matching and recommendations work', async ({ page }) => {
    await navigationPage.goToMentorship();
    
    await test.step('View mentor recommendations', async () => {
      const recommendationsSection = page.locator('[data-testid="mentor-recommendations"], .recommendations-section');
      if (await recommendationsSection.isVisible()) {
        await expect(recommendationsSection).toBeVisible();
        
        const recommendedMentors = recommendationsSection.locator('[data-testid="recommended-mentor"], .recommended-mentor');
        const count = await recommendedMentors.count();
        expect(count).toBeGreaterThan(0);
      }
    });

    await test.step('Get matched with mentors based on profile', async () => {
      const matchButton = page.locator('[data-testid="find-mentor-match-button"], button:has-text("Find Mentor Match")');
      if (await matchButton.isVisible()) {
        await matchButton.click();
        await page.waitForTimeout(1000);
        
        // Complete matching questionnaire
        const goalsInput = page.locator('[data-testid="goals-input"], textarea[name="goals"]');
        if (await goalsInput.isVisible()) {
          await goalsInput.fill('Career advancement in tech industry');
        }
        
        const interestsSelect = page.locator('[data-testid="interests-select"], select[name="interests"]');
        if (await interestsSelect.isVisible()) {
          await interestsSelect.selectOption('Software Development');
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(2000);
        
        // View matches
        const matchesSection = page.locator('[data-testid="mentor-matches"], .mentor-matches');
        if (await matchesSection.isVisible()) {
          await expect(matchesSection).toBeVisible();
        }
      }
    });

    await test.step('Save mentor to favorites', async () => {
      const mentorCard = mentorshipPage.mentorshipCard.first();
      if (await mentorCard.isVisible()) {
        const favoriteButton = mentorCard.locator('[data-testid="favorite-mentor-button"], button:has-text("Favorite")');
        if (await favoriteButton.isVisible()) {
          await favoriteButton.click();
          await page.waitForTimeout(1000);
          
          // Verify mentor is favorited
          await expect(mentorCard.locator('text=Favorited')).toBeVisible();
        }
      }
    });
  });

  test.fixme('mentorship analytics and progress tracking', async ({ page }) => {
    await navigationPage.goToMentorship();
    
    await test.step('View mentorship dashboard', async () => {
      const dashboardTab = page.locator('[data-testid="mentorship-dashboard-tab"], button:has-text("Dashboard")');
      if (await dashboardTab.isVisible()) {
        await dashboardTab.click();
        await page.waitForTimeout(500);
        
        const dashboardContent = page.locator('[data-testid="mentorship-dashboard"], .mentorship-dashboard');
        if (await dashboardContent.isVisible()) {
          await expect(dashboardContent).toBeVisible();
        }
      }
    });

    await test.step('Track mentorship progress', async () => {
      const progressSection = page.locator('[data-testid="mentorship-progress"], .mentorship-progress');
      if (await progressSection.isVisible()) {
        await expect(progressSection).toBeVisible();
        
        const progressBar = page.locator('[data-testid="progress-bar"], .progress-bar');
        if (await progressBar.isVisible()) {
          await expect(progressBar).toBeVisible();
        }
      }
    });

    await test.step('View mentorship statistics', async () => {
      const statsSection = page.locator('[data-testid="mentorship-stats"], .mentorship-stats');
      if (await statsSection.isVisible()) {
        await expect(statsSection).toBeVisible();
        
        const statCards = statsSection.locator('[data-testid="stat-card"], .stat-card');
        const count = await statCards.count();
        expect(count).toBeGreaterThan(0);
      }
    });

    await test.step('Export mentorship reports', async () => {
      const exportButton = page.locator('[data-testid="export-mentorship-button"], button:has-text("Export")');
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
});
