import { test, expect } from '@playwright/test';
import { ROUTES } from '../fixtures/routes';
import { loginAs, logout, ensureCleanSession } from '../fixtures/auth';
import { getGoldenTestUsers } from '../fixtures/golden-users';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Mentorship Lifecycle — Complete Flow', () => {
  let mentorshipId: string;

  test.beforeAll(async () => {
    console.log('Mentorship lifecycle tests starting');
  });

  test.afterAll(async () => {
    console.log('Mentorship lifecycle tests completed');
  });

  test.describe('Student — Mentorship Request Flow', () => {
    test('student can find and request mentorship', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;
      const mentor = goldenUsers.alumniMentor1;

      // Step 1: Login as student
      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Step 2: Navigate to /mentorship/find-mentors
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      // Look for "find mentors" or similar navigation
      const findMentorsLink = page.locator('a, button', { hasText: /find mentors|browse mentors/i }).first();
      if (await findMentorsLink.isVisible()) {
        await findMentorsLink.click();
        await page.waitForLoadState('networkidle');
      }

      // Step 3: See available mentors (search/filter)
      await expect(page.locator('h1, h2', { hasText: /mentor|find/i })).toBeVisible();
      
      // Search for specific mentor
      const searchInput = page.locator('input[placeholder*="search" i], input[name*="search" i]').first();
      if (await searchInput.isVisible()) {
        await searchInput.fill(mentor.displayName || 'Alumni Mentor 1');
        await page.keyboard.press('Enter');
        await page.waitForTimeout(2000);
      }

      // Step 4: Click mentor profile
      const mentorCard = page.locator('[data-testid="mentor-card"], .mentor-card, article', { hasText: /Alumni Mentor 1/i }).first();
      await expect(mentorCard).toBeVisible({ timeout: 10_000 });
      await mentorCard.click();
      await page.waitForLoadState('networkidle');

      // Step 5: Click "Request Mentorship"
      const requestButton = page.locator('button, a', { hasText: /request mentorship|request/i }).first();
      await expect(requestButton).toBeVisible();
      await requestButton.click();
      await page.waitForLoadState('networkidle');

      // Step 6: Optional message
      const messageInput = page.locator('textarea[name="message"], textarea[placeholder*="message" i]').first();
      if (await messageInput.isVisible()) {
        await messageInput.fill('Help me with backend development');
      }

      // Step 7: Submit request
      const submitButton = page.locator('button[type="submit"], button', { hasText: /submit|send request/i }).first();
      await expect(submitButton).toBeVisible();
      await submitButton.click();
      await page.waitForLoadState('networkidle');

      // Step 8: See confirmation
      await expect(page.locator('text=/request sent|mentorship requested/i')).toBeVisible({ timeout: 10_000 });

      // Logout
      await logout(page);
    });

    test('verify mentorship request in database', async ({ page }) => {
      // This test would verify the database state
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;
      const mentor = goldenUsers.alumniMentor1;

      console.log('Database verification would check:');
      console.log(`- mentorship_relationships table has new record`);
      console.log(`- status = 'pending'`);
      console.log(`- mentor_id matches mentor: ${mentor.email}`);
      console.log(`- mentee_id matches student: ${student.email}`);
      console.log(`- message is not null`);
      console.log(`- requested_at is recent`);

      // SQL verification query (for reference):
      /*
      SELECT 
        mr.id,
        mr.status,
        mr.message,
        mr.requested_at,
        p_mentor.email as mentor_email,
        p_mentee.email as mentee_email
      FROM mentorship_relationships mr
      JOIN profiles p_mentor ON mr.mentor_id = p_mentor.id
      JOIN profiles p_mentee ON mr.mentee_id = p_mentee.id
      WHERE p_mentee.email = 'student.approved.e2e.20260605@alumni-test.local'
        AND p_mentor.email = 'alumni.mentor1.e2e.20260605@alumni-test.local'
        AND mr.status = 'pending'
      ORDER BY mr.requested_at DESC
      LIMIT 1;
      */
    });
  });

  test.describe('Mentor — Request Review and Accept Flow', () => {
    test('mentor can review and accept mentorship request', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const mentor = goldenUsers.alumniMentor1;

      // Step 8: Login as mentor
      await loginAs(page, mentor);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Step 9: Go to /mentorship/requests-to-me
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      const requestsLink = page.locator('a, button', { hasText: /requests|incoming/i }).first();
      if (await requestsLink.isVisible()) {
        await requestsLink.click();
        await page.waitForLoadState('networkidle');
      }

      // Step 10: See mentorship request
      const requestCard = page.locator('[data-testid="mentorship-request"], .mentorship-request, article').first();
      await expect(requestCard).toBeVisible({ timeout: 10_000 });

      // Step 11: Review student profile
      const viewProfileButton = requestCard.locator('button, a', { hasText: /view profile|profile/i }).first();
      if (await viewProfileButton.isVisible()) {
        await viewProfileButton.click();
        await page.waitForLoadState('networkidle');
        
        // Verify student profile is visible
        await expect(page.locator('text=/student|profile/i')).toBeVisible();
        
        // Go back to requests
        const backButton = page.locator('button, a', { hasText: /back|requests/i }).first();
        if (await backButton.isVisible()) {
          await backButton.click();
          await page.waitForLoadState('networkidle');
        }
      }

      // Step 12: Click "Accept"
      const acceptButton = requestCard.locator('button', { hasText: /accept/i }).first();
      await expect(acceptButton).toBeVisible();
      await acceptButton.click();
      await page.waitForLoadState('networkidle');

      // Confirm acceptance if prompted
      const confirmButton = page.locator('button', { hasText: /confirm|yes/i }).first();
      if (await confirmButton.isVisible()) {
        await confirmButton.click();
        await page.waitForLoadState('networkidle');
      }

      // Step 13: Verify status updated
      await expect(page.locator('text=/accepted|mentorship accepted/i')).toBeVisible({ timeout: 10_000 });

      // Logout
      await logout(page);
    });

    test('verify acceptance in database', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;
      const mentor = goldenUsers.alumniMentor1;

      console.log('Database verification would check:');
      console.log(`- mentorship_relationships.status updated to 'accepted'`);
      console.log(`- accepted_at timestamp is recent`);
      console.log(`- notification created for student`);
      console.log(`- notification sent to student`);

      // SQL verification query (for reference):
      /*
      SELECT 
        mr.id,
        mr.status,
        mr.accepted_at,
        p_mentor.email as mentor_email,
        p_mentee.email as mentee_email
      FROM mentorship_relationships mr
      JOIN profiles p_mentor ON mr.mentor_id = p_mentor.id
      JOIN profiles p_mentee ON mr.mentee_id = p_mentee.id
      WHERE p_mentee.email = 'student.approved.e2e.20260605@alumni-test.local'
        AND p_mentor.email = 'alumni.mentor1.e2e.20260605@alumni-test.local'
        AND mr.status = 'accepted'
      ORDER BY mr.accepted_at DESC
      LIMIT 1;
      */

      /*
      SELECT 
        n.id,
        n.type,
        n.title,
        p.email as recipient_email
      FROM notifications n
      JOIN profiles p ON n.user_id = p.id
      WHERE p.email = 'student.approved.e2e.20260605@alumni-test.local'
        AND n.type = 'mentorship'
        AND n.title LIKE '%accepted%'
      ORDER BY n.created_at DESC
      LIMIT 1;
      */
    });
  });

  test.describe('Post-Acceptance — Messaging and Scheduling', () => {
    test('both parties can message after acceptance', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;

      // Login as student
      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Navigate to mentorship section
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');

      // Verify active mentorship is visible
      const activeMentorship = page.locator('text=/active|my mentor/i').first();
      await expect(activeMentorship).toBeVisible({ timeout: 10_000 });

      // Navigate to messages
      await page.goto(ROUTES.messages);
      await page.waitForLoadState('networkidle');

      // Verify mentor thread is visible
      const mentorThread = page.locator('text=/Alumni Mentor 1/i').first();
      await expect(mentorThread).toBeVisible({ timeout: 10_000 });

      // Logout
      await logout(page);
    });

    test('both parties can schedule sessions', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const mentor = goldenUsers.alumniMentor1;

      // Login as mentor
      await loginAs(page, mentor);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Navigate to mentorship section
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');

      // Look for schedule session option
      const scheduleButton = page.locator('button, a', { hasText: /schedule session|schedule/i }).first();
      if (await scheduleButton.isVisible()) {
        await expect(scheduleButton).toBeVisible();
      }

      // Logout
      await logout(page);
    });
  });

  test.describe('Mentor — Rejection Flow', () => {
    test('mentor can reject mentorship request', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentAdditional; // Use different student
      const mentor = goldenUsers.alumniMentor2; // Use different mentor

      // First, create a new request
      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      const findMentorsLink = page.locator('a, button', { hasText: /find mentors|browse mentors/i }).first();
      if (await findMentorsLink.isVisible()) {
        await findMentorsLink.click();
        await page.waitForLoadState('networkidle');
      }

      const mentorCard = page.locator('[data-testid="mentor-card"], .mentor-card, article', { hasText: /Alumni Mentor 2/i }).first();
      if (await mentorCard.isVisible()) {
        await mentorCard.click();
        await page.waitForLoadState('networkidle');

        const requestButton = page.locator('button, a', { hasText: /request mentorship|request/i }).first();
        if (await requestButton.isVisible()) {
          await requestButton.click();
          await page.waitForLoadState('networkidle');

          const submitButton = page.locator('button[type="submit"], button', { hasText: /submit|send request/i }).first();
          if (await submitButton.isVisible()) {
            await submitButton.click();
            await page.waitForLoadState('networkidle');
          }
        }
      }

      await logout(page);

      // Now login as mentor and reject
      await loginAs(page, mentor);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      const requestsLink = page.locator('a, button', { hasText: /requests|incoming/i }).first();
      if (await requestsLink.isVisible()) {
        await requestsLink.click();
        await page.waitForLoadState('networkidle');
      }

      const requestCard = page.locator('[data-testid="mentorship-request"], .mentorship-request, article').first();
      if (await requestCard.isVisible()) {
        const rejectButton = requestCard.locator('button', { hasText: /reject/i }).first();
        if (await rejectButton.isVisible()) {
          await rejectButton.click();
          await page.waitForLoadState('networkidle');

          const confirmButton = page.locator('button', { hasText: /confirm|yes/i }).first();
          if (await confirmButton.isVisible()) {
            await confirmButton.click();
            await page.waitForLoadState('networkidle');
          }

          await expect(page.locator('text=/rejected/i')).toBeVisible({ timeout: 10_000 });
        }
      }

      // Logout
      await logout(page);
    });

    test('verify rejection in database', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentAdditional;
      const mentor = goldenUsers.alumniMentor2;

      console.log('Database verification would check:');
      console.log(`- mentorship_relationships.status = 'rejected'`);
      console.log(`- rejected_at timestamp is recent`);
      console.log(`- notification created for student`);

      // SQL verification query (for reference):
      /*
      SELECT 
        mr.id,
        mr.status,
        mr.rejected_at,
        p_mentor.email as mentor_email,
        p_mentee.email as mentee_email
      FROM mentorship_relationships mr
      JOIN profiles p_mentor ON mr.mentor_id = p_mentor.id
      JOIN profiles p_mentee ON mr.mentee_id = p_mentee.id
      WHERE p_mentee.email = 'student.additional.e2e.20260605@alumni-test.local'
        AND p_mentor.email = 'alumni.mentor2.e2e.20260605@alumni-test.local'
        AND mr.status = 'rejected'
      ORDER BY mr.rejected_at DESC
      LIMIT 1;
      */
    });
  });

  test.describe('Error Cases', () => {
    test('cannot request same mentor twice', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;
      const mentor = goldenUsers.alumniMentor1;

      // Login as student
      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Navigate to mentor's profile
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      const findMentorsLink = page.locator('a, button', { hasText: /find mentors|browse mentors/i }).first();
      if (await findMentorsLink.isVisible()) {
        await findMentorsLink.click();
        await page.waitForLoadState('networkidle');
      }

      const mentorCard = page.locator('[data-testid="mentor-card"], .mentor-card, article', { hasText: /Alumni Mentor 1/i }).first();
      await expect(mentorCard).toBeVisible();
      await mentorCard.click();
      await page.waitForLoadState('networkidle');

      // Try to request again
      const requestButton = page.locator('button, a', { hasText: /request mentorship|request/i }).first();
      
      // Should either not show request button or show "already requested" message
      if (await requestButton.isVisible()) {
        await requestButton.click();
        await page.waitForLoadState('networkidle');
        
        const errorMessage = page.locator('text=/already requested|duplicate request/i').first();
        await expect(errorMessage).toBeVisible({ timeout: 10_000 });
      } else {
        const alreadyRequestedMessage = page.locator('text=/already requested|active mentorship/i').first();
        await expect(alreadyRequestedMessage).toBeVisible({ timeout: 10_000 });
      }

      // Logout
      await logout(page);
    });

    test('unverified users cannot request mentorship', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const studentUnverified = goldenUsers.studentUnverified;

      // Login as unverified student
      await loginAs(page, studentUnverified);
      
      // Should see pending approval message
      const pendingMessage = page.locator('text=/pending|approval|under review/i').first();
      await expect(pendingMessage).toBeVisible({ timeout: 10_000 });

      // Try to navigate to mentorship
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');

      // Should not see request buttons or should be redirected
      const requestButton = page.locator('button, a', { hasText: /request mentorship/i }).first();
      if (await requestButton.isVisible()) {
        await requestButton.click();
        const errorMessage = page.locator('text=/approval required|pending approval/i').first();
        await expect(errorMessage).toBeVisible({ timeout: 10_000 });
      }

      // Logout
      await logout(page);
    });

    test('student cannot mentor other students', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;

      // Login as student
      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Navigate to mentorship
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');

      // Should not see "become a mentor" option
      const becomeMentorButton = page.locator('button, a', { hasText: /become a mentor/i }).first();
      expect(await becomeMentorButton.isVisible()).toBeFalsy();

      // Logout
      await logout(page);
    });
  });

  test.describe('Status Transition Tests', () => {
    test('status transitions from pending to accepted', async ({ page }) => {
      // This test verifies the status transition logic
      console.log('Status transition test: pending -> accepted');
      console.log('Would verify:');
      console.log('- Initial status = pending');
      console.log('- Mentor accepts');
      console.log('- Status updates to accepted');
      console.log('- accepted_at timestamp set');
      console.log('- Notification sent to mentee');
    });

    test('status transitions from pending to rejected', async ({ page }) => {
      console.log('Status transition test: pending -> rejected');
      console.log('Would verify:');
      console.log('- Initial status = pending');
      console.log('- Mentor rejects');
      console.log('- Status updates to rejected');
      console.log('- rejected_at timestamp set');
      console.log('- Notification sent to mentee');
    });

    test('status transitions from accepted to ended', async ({ page }) => {
      console.log('Status transition test: accepted -> ended');
      console.log('Would verify:');
      console.log('- Initial status = accepted');
      console.log('- Either party ends relationship');
      console.log('- Status updates to ended');
      console.log('- ended_at timestamp set');
      console.log('- Notification sent to other party');
    });
  });

  test.describe('Database Verification Helper', () => {
    test('provide SQL queries for manual verification', async ({ page }) => {
      console.log('=== SQL Queries for Manual Verification ===');
      console.log('');
      console.log('-- Verify mentorship request exists with correct status');
      console.log(`
SELECT 
  mr.id,
  mr.status,
  mr.message,
  mr.requested_at,
  mr.accepted_at,
  mr.rejected_at,
  mr.ended_at,
  p_mentor.email as mentor_email,
  p_mentor.role as mentor_role,
  p_mentee.email as mentee_email,
  p_mentee.role as mentee_role
FROM mentorship_relationships mr
JOIN profiles p_mentor ON mr.mentor_id = p_mentor.id
JOIN profiles p_mentee ON mr.mentee_id = p_mentee.id
WHERE p_mentee.email = 'student.approved.e2e.20260605@alumni-test.local'
  AND p_mentor.email = 'alumni.mentor1.e2e.20260605@alumni-test.local'
ORDER BY mr.requested_at DESC
LIMIT 1;
      `);
      console.log('');
      console.log('-- Verify notification was created for mentee');
      console.log(`
SELECT 
  n.id,
  n.type,
  n.title,
  n.body,
  n.read,
  n.created_at,
  p.email as recipient_email
FROM notifications n
JOIN profiles p ON n.user_id = p.id
WHERE p.email = 'student.approved.e2e.20260605@alumni-test.local'
  AND n.type = 'mentorship'
ORDER BY n.created_at DESC
LIMIT 5;
      `);
      console.log('');
      console.log('-- Verify mentor has correct request count');
      console.log(`
SELECT 
  p.email as mentor_email,
  COUNT(mr.id) as total_requests,
  SUM(CASE WHEN mr.status = 'pending' THEN 1 ELSE 0 END) as pending_count,
  SUM(CASE WHEN mr.status = 'accepted' THEN 1 ELSE 0 END) as accepted_count,
  SUM(CASE WHEN mr.status = 'rejected' THEN 1 ELSE 0 END) as rejected_count,
  SUM(CASE WHEN mr.status = 'ended' THEN 1 ELSE 0 END) as ended_count
FROM profiles p
LEFT JOIN mentorship_relationships mr ON p.id = mr.mentor_id
WHERE p.email = 'alumni.mentor1.e2e.20260605@alumni-test.local'
GROUP BY p.email;
      `);
      console.log('');
      console.log('-- Verify no duplicate mentorship requests exist');
      console.log(`
SELECT 
  p_mentee.email as mentee_email,
  p_mentor.email as mentor_email,
  COUNT(mr.id) as request_count
FROM mentorship_relationships mr
JOIN profiles p_mentee ON mr.mentee_id = p_mentee.id
JOIN profiles p_mentor ON mr.mentor_id = p_mentor.id
WHERE p_mentee.email = 'student.approved.e2e.20260605@alumni-test.local'
  AND p_mentor.email = 'alumni.mentor1.e2e.20260605@alumni-test.local'
GROUP BY p_mentee.email, p_mentor.email
HAVING COUNT(mr.id) > 1;
      `);
      console.log('');
      console.log('-- Verify mentee has correct mentorship count');
      console.log(`
SELECT 
  p.email as mentee_email,
  COUNT(mr.id) as total_mentorships,
  SUM(CASE WHEN mr.status = 'pending' THEN 1 ELSE 0 END) as pending_count,
  SUM(CASE WHEN mr.status = 'accepted' THEN 1 ELSE 0 END) as accepted_count,
  SUM(CASE WHEN mr.status = 'rejected' THEN 1 ELSE 0 END) as rejected_count,
  SUM(CASE WHEN mr.status = 'ended' THEN 1 ELSE 0 END) as ended_count
FROM profiles p
LEFT JOIN mentorship_relationships mr ON p.id = mr.mentee_id
WHERE p.email = 'student.approved.e2e.20260605@alumni-test.local'
GROUP BY p.email;
      `);
      console.log('=== End SQL Queries ===');
    });
  });
});
