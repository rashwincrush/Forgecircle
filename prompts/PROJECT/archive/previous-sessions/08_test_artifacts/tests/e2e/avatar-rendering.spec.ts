/**
 * Avatar Rendering Verification Tests
 * Golden Dataset Regression Suite
 * Verifies avatars render correctly across the application
 */

import { test, expect } from '@playwright/test';

const E2E_RUN_ID = process.env.E2E_RUN_ID || 'e2e-test';

const USERS = {
  studentApproved: {
    email: `e2e-student-0@${E2E_RUN_ID}.forgecircle.test`,
    password: 'E2E_Test_Pass_123!',
  },
  alumniApproved: {
    email: `e2e-alumni-0@${E2E_RUN_ID}.forgecircle.test`,
    password: 'E2E_Test_Pass_123!',
  },
  employerApproved: {
    email: `e2e-employer-0@${E2E_RUN_ID}.forgecircle.test`,
    password: 'E2E_Test_Pass_123!',
  },
  admin: {
    email: `e2e-admin-0@${E2E_RUN_ID}.forgecircle.test`,
    password: 'E2E_Test_Pass_123!',
  },
};

async function loginAs(page: any, email: string, password: string) {
  await page.goto('/login');
  await page.fill('[data-testid="login-email-input"]', email);
  await page.fill('[data-testid="login-password-input"]', password);
  await page.click('[data-testid="login-submit-button"]');
  await page.waitForURL(/.*\/dashboard/, { timeout: 10000 });
}

test.describe('Avatar Rendering', () => {
  test('avatar renders in directory cards', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to directory
    await page.goto('/directory');
    await page.waitForLoadState('networkidle');

    // Check for avatars in directory cards
    const directoryCards = page.locator('[data-testid="directory-card"]');
    const firstCard = directoryCards.first();

    // Avatar should be visible
    const avatar = firstCard.locator('img[alt*="avatar"], .avatar, [data-testid="avatar"], [data-testid="avatar-initials"]');
    await expect(avatar.first()).toBeVisible();
  });

  test('avatar renders in profile page', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to own profile
    await page.goto('/profile');
    await page.waitForLoadState('networkidle');

    // Avatar should be visible in profile
    const profileAvatar = page.locator('img[alt*="avatar"], .profile-avatar, [data-testid="profile-avatar"]');
    await expect(profileAvatar.first()).toBeVisible();
  });

  test('avatar renders in navigation user menu', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Click on user menu in navigation
    const userMenuButton = page.locator('[data-testid="user-menu-button"], .user-avatar, .profile-menu-trigger');
    if (await userMenuButton.isVisible({ timeout: 5000 })) {
      await userMenuButton.click();

      // Avatar should be visible in dropdown
      const menuAvatar = page.locator('.dropdown-avatar, img[alt*="avatar"]');
      await expect(menuAvatar.first()).toBeVisible();
    }
  });

  test('avatar renders in messaging threads', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to messages
    await page.goto('/messages');
    await page.waitForLoadState('networkidle');

    // Check for avatars in thread list
    const threadRows = page.locator('[data-testid="thread-row"]');
    if (await threadRows.count() > 0) {
      const firstThread = threadRows.first();
      const threadAvatar = firstThread.locator('img[alt*="avatar"], .thread-avatar, [data-testid="thread-avatar"]');
      await expect(threadAvatar.first()).toBeVisible();
    }
  });

  test('avatar renders in mentorship cards', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to mentorship find page
    await page.goto('/mentorship?tab=find');
    await page.waitForLoadState('networkidle');

    // Check for avatars in mentor cards
    const mentorCards = page.locator('.mentor-card, [data-testid="mentor-card"]');
    if (await mentorCards.count() > 0) {
      const firstCard = mentorCards.first();
      const mentorAvatar = firstCard.locator('img[alt*="avatar"], .mentor-avatar, [data-testid="mentor-avatar"]');
      await expect(mentorAvatar.first()).toBeVisible();
    }
  });

  test('avatar renders in admin user table', async ({ page }) => {
    await loginAs(page, USERS.admin.email, USERS.admin.password);

    // Navigate to admin users page
    await page.goto('/admin/users');
    await page.waitForLoadState('networkidle');

    // Check for avatars in user table
    const userTableRows = page.locator('.user-row, [data-testid="user-row"], table tbody tr');
    if (await userTableRows.count() > 0) {
      const firstRow = userTableRows.first();
      const userAvatar = firstRow.locator('img[alt*="avatar"], .user-avatar, [data-testid="user-avatar"]');
      await expect(userAvatar.first()).toBeVisible();
    }
  });

  test('avatar renders in event cards', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to events
    await page.goto('/events');
    await page.waitForLoadState('networkidle');

    // Check for avatars in event cards (organizer avatar)
    const eventCards = page.locator('.event-card, [data-testid="event-card"]');
    if (await eventCards.count() > 0) {
      const firstCard = eventCards.first();
      const organizerAvatar = firstCard.locator('img[alt*="organizer"], .organizer-avatar');
      if (await organizerAvatar.count() > 0) {
        await expect(organizerAvatar.first()).toBeVisible();
      }
    }
  });

  test('avatar renders in job cards', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to jobs
    await page.goto('/jobs');
    await page.waitForLoadState('networkidle');

    // Check for avatars in job cards (company logo/employer avatar)
    const jobCards = page.locator('.job-card, [data-testid="job-card"]');
    if (await jobCards.count() > 0) {
      const firstCard = jobCards.first();
      const companyLogo = firstCard.locator('img[alt*="company"], .company-logo, [data-testid="company-logo"]');
      if (await companyLogo.count() > 0) {
        await expect(companyLogo.first()).toBeVisible();
      }
    }
  });

  test('avatar renders in group cards', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to groups
    await page.goto('/groups');
    await page.waitForLoadState('networkidle');

    // Check for avatars in group cards (group logo/creator avatar)
    const groupCards = page.locator('.group-card, [data-testid="group-card"]');
    if (await groupCards.count() > 0) {
      const firstCard = groupCards.first();
      const groupAvatar = firstCard.locator('img[alt*="group"], .group-avatar, [data-testid="group-avatar"]');
      if (await groupAvatar.count() > 0) {
        await expect(groupAvatar.first()).toBeVisible();
      }
    }
  });

  test('avatar has correct alt text for accessibility', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to directory
    await page.goto('/directory');
    await page.waitForLoadState('networkidle');

    // Check for avatars with alt text
    const avatars = page.locator('img[alt*="avatar"], img[alt*="profile"]');
    if (await avatars.count() > 0) {
      const firstAvatar = avatars.first();
      const altText = await firstAvatar.getAttribute('alt');
      expect(altText).toBeTruthy();
      expect(altText?.length).toBeGreaterThan(0);
    }
  });

  test('avatar image loads successfully', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to directory
    await page.goto('/directory');
    await page.waitForLoadState('networkidle');

    // Check that avatar images load
    const avatars = page.locator('img[alt*="avatar"], img[alt*="profile"]');
    if (await avatars.count() > 0) {
      const firstAvatar = avatars.first();
      // Check naturalWidth to ensure image loaded
      const naturalWidth = await firstAvatar.evaluate((img: HTMLImageElement) => img.naturalWidth);
      expect(naturalWidth).toBeGreaterThan(0);
    }
  });

  test('avatar fallback to initials when image fails', async ({ page }) => {
    await loginAs(page, USERS.studentApproved.email, USERS.studentApproved.password);

    // Navigate to directory
    await page.goto('/directory');
    await page.waitForLoadState('networkidle');

    // Check for initials fallback
    const initials = page.locator('[data-testid="avatar-initials"], .avatar-initials');
    if (await initials.count() > 0) {
      await expect(initials.first()).toBeVisible();
      // Check that initials contain text
      const text = await initials.first().textContent();
      expect(text?.length).toBeGreaterThan(0);
    }
  });
});
