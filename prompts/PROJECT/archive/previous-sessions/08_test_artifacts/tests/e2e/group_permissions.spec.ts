import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Group Permissions', () => {
  let publicGroupId: string;
  let privateGroupId: string;

  test.describe('Create Group Permissions', () => {
    test('alumni can create groups', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await expect(createBtn).toBeVisible();
      
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      // Form should be accessible
      await expect(page.locator('#name')).toBeVisible();
      await expect(page.locator('#description')).toBeVisible();
    });

    test('students cannot create groups', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      // Create button should not be visible or should be disabled
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      const isVisible = await createBtn.isVisible().catch(() => false);
      
      if (isVisible) {
        // If visible, clicking should redirect or show error
        await createBtn.click();
        await page.waitForTimeout(2000);
        
        // Should be redirected away or see error
        const currentUrl = page.url();
        expect(currentUrl).not.toContain('/groups/new');
      }
    });

    test('employers cannot create groups', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      // Employers should be redirected away from groups entirely
      const currentUrl = page.url();
      expect(currentUrl).not.toContain('/groups');
    });

    test('admin can create groups', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await expect(createBtn).toBeVisible();
      
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await expect(page.locator('#name')).toBeVisible();
    });

    test('super_admin can create groups', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await expect(createBtn).toBeVisible();
      
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await expect(page.locator('#name')).toBeVisible();
    });
  });

  test.describe('Group Management Permissions', () => {
    test.beforeEach(async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Create a test group
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Permissions Test Group');
      await page.locator('#description').fill('Testing group management permissions');
      await page.locator('#tags').fill('permissions,test');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        publicGroupId = match[1];
      }
    });

    test('group creator can access manage page', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should see management interface
      await expect(page.locator('text=/group management|manage group/i')).toBeVisible();
      await expect(page.locator('text=/members/i')).toBeVisible();
    });

    test('non-members cannot access manage page', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should see authorization error
      await expect(page.locator('text=/not authorized|permission denied/i')).toBeVisible({ timeout: 10_000 });
    });

    test('regular members cannot access manage page', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Add student as member
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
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
      const notifBtn = page.locator('[data-testid="nav-notifications"], button', { hasText: /notification/i }).first();
      await notifBtn.click();
      const inviteNotif = page.locator('text=/group invitation/i').first();
      await inviteNotif.click();
      const acceptBtn = page.locator('button', { hasText: /accept|join/i }).first();
      await acceptBtn.click();
      
      // Student tries to access manage page
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should be blocked
      await expect(page.locator('text=/not authorized|permission denied/i')).toBeVisible({ timeout: 10_000 });
    });

    test('site admin can access any group manage page', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should see management interface
      await expect(page.locator('text=/group management|manage group/i')).toBeVisible();
    });

    test('super_admin can access any group manage page', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should see management interface
      await expect(page.locator('text=/group management|manage group/i')).toBeVisible();
    });
  });

  test.describe('Member Management Permissions', () => {
    test.beforeEach(async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Create group and add student as member
      await loginAs(page, alumni);
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Member Permissions Test');
      await page.locator('#description').fill('Testing member management permissions');
      await page.locator('#tags').fill('member,permissions');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        publicGroupId = match[1];
      }
      
      // Invite student
      const inviteInput = page.locator('input[type="email"]').first();
      await inviteInput.fill(student.email);
      const inviteBtn = page.locator('button', { hasText: /invite/i }).first();
      await inviteBtn.click();
      await page.waitForTimeout(2000);
      
      // Student accepts
      await loginAs(page, student);
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      const notifBtn = page.locator('[data-testid="nav-notifications"], button', { hasText: /notification/i }).first();
      await notifBtn.click();
      const inviteNotif = page.locator('text=/group invitation/i').first();
      await inviteNotif.click();
      const acceptBtn = page.locator('button', { hasText: /accept|join/i }).first();
      await acceptBtn.click();
    });

    test('group admin can remove members', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const memberRow = page.locator('text=/E2E Student/i').first();
      await memberRow.scrollIntoViewIfNeeded();
      
      const removeBtn = memberRow.locator('button', { hasText: /remove/i }).first();
      await expect(removeBtn).toBeVisible();
    });

    test('group admin can promote members to admin', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const memberRow = page.locator('text=/E2E Student/i').first();
      await memberRow.scrollIntoViewIfNeeded();
      
      const promoteBtn = memberRow.locator('button', { hasText: /promote|make admin/i }).first();
      await expect(promoteBtn).toBeVisible();
    });

    test('group admin can demote admins to member', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // First promote student
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const memberRow = page.locator('text=/E2E Student/i').first();
      await memberRow.scrollIntoViewIfNeeded();
      
      const promoteBtn = memberRow.locator('button', { hasText: /promote|make admin/i }).first();
      await promoteBtn.click();
      await page.waitForTimeout(2000);
      
      // Now demote
      const demoteBtn = memberRow.locator('button', { hasText: /demote|make member/i }).first();
      await expect(demoteBtn).toBeVisible();
    });

    test('regular members cannot remove other members', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Add another student
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const inviteInput = page.locator('input[type="email"]').first();
      await inviteInput.fill('e2e.student2@forgecircle.test');
      const inviteBtn = page.locator('button', { hasText: /invite/i }).first();
      await inviteBtn.click();
      await page.waitForTimeout(2000);
      
      // First student tries to access manage page
      await loginAs(page, student);
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should be blocked
      await expect(page.locator('text=/not authorized|permission denied/i')).toBeVisible({ timeout: 10_000 });
    });

    test('site admin can manage any group members', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const memberRow = page.locator('text=/E2E Student/i').first();
      await memberRow.scrollIntoViewIfNeeded();
      
      const removeBtn = memberRow.locator('button', { hasText: /remove/i }).first();
      await expect(removeBtn).toBeVisible();
    });
  });

  test.describe('Group Deletion Permissions', () => {
    test.beforeEach(async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Create a test group for deletion
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Deletion Test Group');
      await page.locator('#description').fill('Testing group deletion permissions');
      await page.locator('#tags').fill('deletion,test');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        publicGroupId = match[1];
      }
    });

    test('group admin cannot delete group (only archive)', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Look for delete button - should not be visible for regular admins
      const deleteBtn = page.locator('button', { hasText: /delete group/i }).first();
      const isVisible = await deleteBtn.isVisible().catch(() => false);
      
      if (isVisible) {
        // If visible, clicking should show error
        await deleteBtn.click();
        await page.waitForTimeout(1000);
        
        // Should see error about super_admin only
        await expect(page.locator('text=/super admin|only super admin/i')).toBeVisible({ timeout: 10_000 });
      }
    });

    test('site admin cannot delete group (only archive)', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const deleteBtn = page.locator('button', { hasText: /delete group/i }).first();
      const isVisible = await deleteBtn.isVisible().catch(() => false);
      
      if (isVisible) {
        await deleteBtn.click();
        await page.waitForTimeout(1000);
        
        await expect(page.locator('text=/super admin|only super admin/i')).toBeVisible({ timeout: 10_000 });
      }
    });

    test('super_admin can delete group', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const deleteBtn = page.locator('button', { hasText: /delete group/i }).first();
      await expect(deleteBtn).toBeVisible();
      
      await deleteBtn.click();
      
      const confirmBtn = page.locator('button', { hasText: /confirm|yes/i }).first();
      await confirmBtn.click();
      
      // Should redirect to groups list
      await page.waitForURL(/\/groups/);
      await expect(page.locator('text=/group deleted/i')).toBeVisible({ timeout: 10_000 });
    });

    test('group admin can archive group', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Create another group for archiving
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Archive Test Group');
      await page.locator('#description').fill('Testing group archive');
      await page.locator('#tags').fill('archive,test');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        publicGroupId = match[1];
      }
      
      // Archive the group
      const archiveBtn = page.locator('button', { hasText: /archive/i }).first();
      await expect(archiveBtn).toBeVisible();
      
      await archiveBtn.click();
      
      const confirmBtn = page.locator('button', { hasText: /confirm|yes/i }).first();
      await confirmBtn.click();
      
      await expect(page.locator('text=/archived/i')).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Group Approval Permissions', () => {
    test.beforeEach(async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Create a pending group
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Approval Test Group');
      await page.locator('#description').fill('Testing group approval permissions');
      await page.locator('#tags').fill('approval,test');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        publicGroupId = match[1];
      }
    });

    test('group creator cannot approve own group', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Approve button should not be visible for creator
      const approveBtn = page.locator('button', { hasText: /approve/i }).first();
      const isVisible = await approveBtn.isVisible().catch(() => false);
      
      expect(isVisible).toBe(false);
    });

    test('site admin can approve groups', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const approveBtn = page.locator('button', { hasText: /approve/i }).first();
      await expect(approveBtn).toBeVisible();
      
      await approveBtn.click();
      await expect(page.locator('text=/approved/i')).toBeVisible({ timeout: 10_000 });
    });

    test('site admin can reject groups', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Create another group for rejection
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Reject Test Group');
      await page.locator('#description').fill('Testing group rejection');
      await page.locator('#tags').fill('reject,test');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        publicGroupId = match[1];
      }
      
      // Admin rejects
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      const rejectBtn = page.locator('button', { hasText: /reject/i }).first();
      await expect(rejectBtn).toBeVisible();
      
      await rejectBtn.click();
      await expect(page.locator('text=/rejected/i')).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Post Creation Permissions', () => {
    test.beforeEach(async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Create a test group
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('Post Permissions Test');
      await page.locator('#description').fill('Testing post creation permissions');
      await page.locator('#tags').fill('post,permissions');
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        publicGroupId = match[1];
      }
    });

    test('members can create posts', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}`);
      await page.waitForLoadState('networkidle');
      
      const postInput = page.locator('textarea, input[type="text"]', { hasText: /write|post/i }).first();
      await expect(postInput).toBeVisible();
    });

    test('non-members cannot create posts', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}`);
      await page.waitForLoadState('networkidle');
      
      const postInput = page.locator('textarea, input[type="text"]', { hasText: /write|post/i }).first();
      await expect(postInput).not.toBeVisible();
    });

    test('employers cannot create posts even if group is public', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      
      // Employers should be redirected away from groups
      await page.goto(`${ROUTES.groups}/${publicGroupId}`);
      await page.waitForLoadState('networkidle');
      
      const currentUrl = page.url();
      expect(currentUrl).not.toContain('/groups');
    });
  });
});
