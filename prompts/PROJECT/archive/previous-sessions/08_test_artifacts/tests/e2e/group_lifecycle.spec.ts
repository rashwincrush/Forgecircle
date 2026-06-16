import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { SEL } from '../fixtures/selectors';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Group Lifecycle E2E', () => {
  let groupId: string;
  let privateGroupId: string;

  test.describe('Public Group Creation', () => {
    test('alumni can create a public group', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Navigate to groups
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      // Click create group button
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      // Fill form
      await page.locator('#name').fill('Backend Developers');
      await page.locator('#description').fill('For backend engineers');
      await page.locator('#tags').fill('backend,engineering,development');
      
      // Ensure public (isPrivate checkbox unchecked)
      const isPrivateCheckbox = page.locator('#isPrivate');
      const isChecked = await isPrivateCheckbox.isChecked();
      if (isChecked) {
        await isPrivateCheckbox.uncheck();
      }
      
      // Submit
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      // Wait for redirect to manage page
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        groupId = match[1];
      }
      
      // Verify success message
      await expect(page.locator('text=/group created successfully/i')).toBeVisible({ timeout: 10_000 });
    });

    test('creator is automatically added as admin', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${groupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Check members section
      const membersSection = page.locator('text=/members/i').first();
      await expect(membersSection).toBeVisible();
      
      // Verify admin badge on creator
      const adminBadge = page.locator('text=/admin/i').first();
      await expect(adminBadge).toBeVisible();
    });

    test('group appears in groups list', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      // Search for created group
      const groupCard = page.locator('text=/backend developers/i').first();
      await expect(groupCard).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Private Group Creation', () => {
    test('alumni can create a private group', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Private Engineering Club');
      await page.locator('#description').fill('Private group for senior engineers');
      await page.locator('#tags').fill('private,engineering,senior');
      
      // Set to private
      const isPrivateCheckbox = page.locator('#isPrivate');
      await isPrivateCheckbox.check();
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        privateGroupId = match[1];
      }
      
      await expect(page.locator('text=/group created successfully/i')).toBeVisible({ timeout: 10_000 });
    });

    test('private group shows private indicator', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${privateGroupId}`);
      await page.waitForLoadState('networkidle');
      
      // Check for private badge/indicator
      const privateIndicator = page.locator('text=/private/i').first();
      await expect(privateIndicator).toBeVisible();
    });
  });

  test.describe('Member Invitation Flow', () => {
    test('admin can invite members by email', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${groupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Find invite section
      const inviteInput = page.locator('input[type="email"]').first();
      await inviteInput.fill(student.email);
      
      const inviteBtn = page.locator('button', { hasText: /invite/i }).first();
      await inviteBtn.click();
      
      // Verify success message
      await expect(page.locator('text=/invitation sent/i')).toBeVisible({ timeout: 10_000 });
    });

    test('invitee receives notification', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      
      // Check notifications
      const notifBtn = page.locator(SEL.nav.notifications);
      await notifBtn.click();
      
      // Look for group invitation notification
      const inviteNotif = page.locator('text=/group invitation|invited to group/i').first();
      await expect(inviteNotif).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Member Acceptance Flow', () => {
    test('student can accept group invitation', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      
      // Navigate to notifications
      const notifBtn = page.locator(SEL.nav.notifications);
      await notifBtn.click();
      
      // Click on invitation
      const inviteNotif = page.locator('text=/group invitation|invited to group/i').first();
      await inviteNotif.click();
      
      // Accept invitation
      const acceptBtn = page.locator('button', { hasText: /accept|join/i }).first();
      await acceptBtn.click();
      
      // Verify success
      await expect(page.locator('text=/joined|successfully/i')).toBeVisible({ timeout: 10_000 });
    });

    test('accepted member appears in group members list', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${groupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Check members list
      const studentName = page.locator('text=/E2E Student/i').first();
      await expect(studentName).toBeVisible({ timeout: 10_000 });
    });

    test('member can view group content', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.groups}/${groupId}`);
      await page.waitForLoadState('networkidle');
      
      // Verify group content is visible
      const groupContent = page.locator('[data-testid="group-content"], .group-content').first();
      await expect(groupContent).toBeVisible();
    });
  });

  test.describe('Admin Management', () => {
    test('admin can remove member', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${groupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Find member row
      const memberRow = page.locator('text=/E2E Student/i').first();
      await memberRow.scrollIntoViewIfNeeded();
      
      // Click remove button
      const removeBtn = memberRow.locator('button', { hasText: /remove/i }).first();
      await removeBtn.click();
      
      // Confirm removal
      const confirmBtn = page.locator('button', { hasText: /confirm|yes/i }).first();
      await confirmBtn.click();
      
      // Verify success message
      await expect(page.locator('text=/removed/i')).toBeVisible({ timeout: 10_000 });
    });

    test('admin can change member role', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // First, re-add the student
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.groups}/${groupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const inviteInput = page.locator('input[type="email"]').first();
      await inviteInput.fill(student.email);
      const inviteBtn = page.locator('button', { hasText: /invite/i }).first();
      await inviteBtn.click();
      await page.waitForTimeout(2000);
      
      // Student accepts
      await loginAs(page, student);
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      const notifBtn = page.locator(SEL.nav.notifications);
      await notifBtn.click();
      const inviteNotif = page.locator('text=/group invitation/i').first();
      await inviteNotif.click();
      const acceptBtn = page.locator('button', { hasText: /accept|join/i }).first();
      await acceptBtn.click();
      
      // Now promote to admin
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.groups}/${groupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const memberRow = page.locator('text=/E2E Student/i').first();
      await memberRow.scrollIntoViewIfNeeded();
      
      const promoteBtn = memberRow.locator('button', { hasText: /promote|make admin/i }).first();
      await promoteBtn.click();
      
      await expect(page.locator('text=/promoted/i')).toBeVisible({ timeout: 10_000 });
      
      // Verify admin badge
      const adminBadge = memberRow.locator('text=/admin/i').first();
      await expect(adminBadge).toBeVisible();
    });

    test('last admin cannot leave group', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${groupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Try to leave as last admin
      const leaveBtn = page.locator('button', { hasText: /leave group/i }).first();
      if (await leaveBtn.isVisible()) {
        await leaveBtn.click();
        
        // Should see error about needing another admin
        await expect(page.locator('text=/at least one admin|needs at least one admin/i')).toBeVisible({ timeout: 10_000 });
      }
    });

    test('super_admin can delete group', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);
      
      await page.goto(`${ROUTES.groups}/${groupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Find delete button in danger zone
      const deleteBtn = page.locator('button', { hasText: /delete group/i }).first();
      await deleteBtn.click();
      
      // Confirm deletion
      const confirmBtn = page.locator('button', { hasText: /confirm|yes/i }).first();
      await confirmBtn.click();
      
      // Verify redirect to groups list
      await page.waitForURL(/\/groups/);
      await expect(page.locator('text=/group deleted/i')).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Private Group Privacy', () => {
    test('non-members cannot see private group content', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      // Try to access private group directly
      await page.goto(`${ROUTES.groups}/${privateGroupId}`);
      await page.waitForLoadState('networkidle');
      
      // Should see access denied
      await expect(page.locator('text=/private|invite only|access denied/i')).toBeVisible({ timeout: 10_000 });
    });

    test('private group does not appear in public list', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      // Private group should not be visible
      const privateGroupCard = page.locator('text=/private engineering club/i').first();
      await expect(privateGroupCard).not.toBeVisible();
    });

    test('members can see private group content', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Creator invites student to private group
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.groups}/${privateGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const inviteInput = page.locator('input[type="email"]').first();
      await inviteInput.fill(student.email);
      const inviteBtn = page.locator('button', { hasText: /invite/i }).first();
      await inviteBtn.click();
      await page.waitForTimeout(2000);
      
      // Student accepts
      await loginAs(page, student);
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      const notifBtn = page.locator(SEL.nav.notifications);
      await notifBtn.click();
      const inviteNotif = page.locator('text=/group invitation/i').first();
      await inviteNotif.click();
      const acceptBtn = page.locator('button', { hasText: /accept|join/i }).first();
      await acceptBtn.click();
      
      // Now student can view private group
      await page.goto(`${ROUTES.groups}/${privateGroupId}`);
      await page.waitForLoadState('networkidle');
      
      // Should see group content, not access denied
      await expect(page.locator('text=/private engineering club/i')).toBeVisible();
      await expect(page.locator('text=/access denied/i')).not.toBeVisible();
    });
  });

  test.describe('Group Posts and Content', () => {
    test('members can create posts in public group', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Create a new group for posts test
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Test Posts Group');
      await page.locator('#description').fill('Group for testing posts');
      await page.locator('#tags').fill('test,posts');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      const postsGroupId = match ? match[1] : '';
      
      // Navigate to group detail
      await page.goto(`${ROUTES.groups}/${postsGroupId}`);
      await page.waitForLoadState('networkidle');
      
      // Create a post
      const postInput = page.locator('textarea, input[type="text"]', { hasText: /write|post/i }).first();
      await postInput.fill('Test post content');
      
      const postSubmitBtn = page.locator('button', { hasText: /post|send/i }).first();
      await postSubmitBtn.click();
      
      // Verify post appears
      await expect(page.locator('text=/test post content/i')).toBeVisible({ timeout: 10_000 });
    });

    test('non-members cannot create posts', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      // Try to access a group they're not a member of
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      // Find a group card
      const groupCard = page.locator('[data-testid="group-card"]').first();
      if (await groupCard.isVisible()) {
        await groupCard.click();
        await page.waitForLoadState('networkidle');
        
        // Post input should not be visible or should be disabled
        const postInput = page.locator('textarea, input[type="text"]', { hasText: /write|post/i }).first();
        await expect(postInput).not.toBeVisible();
      }
    });
  });

  test.describe('Group Settings and Privacy Toggle', () => {
    test('admin can change group privacy', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Create a new group
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Privacy Test Group');
      await page.locator('#description').fill('Testing privacy toggle');
      await page.locator('#tags').fill('privacy,test');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      const privacyGroupId = match ? match[1] : '';
      
      // Change to private
      const privacyToggle = page.locator('input[type="checkbox"]', { hasText: /private/i }).first();
      await privacyToggle.check();
      
      // Save changes
      const saveBtn = page.locator('button', { hasText: /save|update/i }).first();
      await saveBtn.click();
      
      await expect(page.locator('text=/private/i')).toBeVisible({ timeout: 10_000 });
    });
  });
});
