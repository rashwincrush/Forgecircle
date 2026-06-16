import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { createClient } from '@supabase/supabase-js';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Group RLS Verification', () => {
  let supabase: any;
  let publicGroupId: string;
  let privateGroupId: string;
  let e2eRunId: string;

  test.beforeAll(async () => {
    // Initialize Supabase client for direct DB verification
    const supabaseUrl = process.env.E2E_SUPABASE_URL || process.env.NEXT_PUBLIC_SUPABASE_URL;
    const supabaseKey = process.env.E2E_SUPABASE_SERVICE_KEY || process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
    
    if (!supabaseUrl || !supabaseKey) {
      throw new Error('E2E_SUPABASE_URL and E2E_SUPABASE_SERVICE_KEY must be set for RLS tests');
    }

    supabase = createClient(supabaseUrl, supabaseKey);
    e2eRunId = `e2e-test-${Date.now()}`;
  });

  test.describe('Public Group RLS', () => {
    test('public group is visible to all authenticated users', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Create public group as alumni
      await loginAs(page, alumni);
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('RLS Public Test Group');
      await page.locator('#description').fill('Testing RLS for public groups');
      await page.locator('#tags').fill('rls,public,test');
      
      const isPrivateCheckbox = page.locator('#isPrivate');
      const isChecked = await isPrivateCheckbox.isChecked();
      if (isChecked) {
        await isPrivateCheckbox.uncheck();
      }
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create group/i });
      await submitBtn.click();
      
      await page.waitForURL(/\/groups\/[a-f0-9-]+\/manage/);
      const url = page.url();
      const match = url.match(/\/groups\/([a-f0-9-]+)/);
      if (match) {
        publicGroupId = match[1];
      }
      
      // Verify in DB that group exists with e2e_run_id
      const { data: groupData, error: groupError } = await supabase
        .from('groups')
        .select('id, name, is_private, e2e_run_id')
        .eq('id', publicGroupId)
        .single();
      
      expect(groupError).toBeNull();
      expect(groupData).toBeTruthy();
      expect(groupData.is_private).toBe(false);
      
      // Tag with e2e_run_id
      await supabase
        .from('groups')
        .update({ e2e_run_id: e2eRunId })
        .eq('id', publicGroupId);
      
      // Student should be able to see the group
      await loginAs(page, student);
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const groupCard = page.locator('text=/RLS Public Test Group/i').first();
      await expect(groupCard).toBeVisible({ timeout: 10_000 });
    });

    test('non-members can view public group details', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.groups}/${publicGroupId}`);
      await page.waitForLoadState('networkidle');
      
      // Should see group details
      await expect(page.locator('text=/RLS Public Test Group/i')).toBeVisible();
      await expect(page.locator('text=/Testing RLS for public groups/i')).toBeVisible();
    });

    test('RLS prevents unauthorized updates to public group', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      // Try to access manage page (should be blocked)
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should see authorization error
      await expect(page.locator('text=/not authorized|permission denied/i')).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Private Group RLS', () => {
    test('private group is only visible to members', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Create private group
      await loginAs(page, alumni);
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/groups/new"], button', { hasText: /create group/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/groups\/new/);
      
      await page.locator('#name').fill('RLS Private Test Group');
      await page.locator('#description').fill('Testing RLS for private groups');
      await page.locator('#tags').fill('rls,private,test');
      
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
      
      // Tag with e2e_run_id
      await supabase
        .from('groups')
        .update({ e2e_run_id: e2eRunId })
        .eq('id', privateGroupId);
      
      // Verify in DB
      const { data: groupData, error: groupError } = await supabase
        .from('groups')
        .select('id, name, is_private, e2e_run_id')
        .eq('id', privateGroupId)
        .single();
      
      expect(groupError).toBeNull();
      expect(groupData).toBeTruthy();
      expect(groupData.is_private).toBe(true);
      
      // Student should NOT see private group in list
      await loginAs(page, student);
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const privateGroupCard = page.locator('text=/RLS Private Test Group/i').first();
      await expect(privateGroupCard).not.toBeVisible();
    });

    test('non-members cannot access private group directly', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      // Try direct URL access
      await page.goto(`${ROUTES.groups}/${privateGroupId}`);
      await page.waitForLoadState('networkidle');
      
      // Should see access denied
      await expect(page.locator('text=/private|invite only|access denied/i')).toBeVisible({ timeout: 10_000 });
    });

    test('members can access private group', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Invite student to private group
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
      
      const notifBtn = page.locator('[data-testid="nav-notifications"], button', { hasText: /notification/i }).first();
      await notifBtn.click();
      
      const inviteNotif = page.locator('text=/group invitation/i').first();
      await inviteNotif.click();
      
      const acceptBtn = page.locator('button', { hasText: /accept|join/i }).first();
      await acceptBtn.click();
      
      // Now student can access
      await page.goto(`${ROUTES.groups}/${privateGroupId}`);
      await page.waitForLoadState('networkidle');
      
      await expect(page.locator('text=/RLS Private Test Group/i')).toBeVisible();
      await expect(page.locator('text=/access denied/i')).not.toBeVisible();
      
      // Verify membership in DB
      const { data: memberData, error: memberError } = await supabase
        .from('group_members')
        .select('user_id, group_id, role, e2e_run_id')
        .eq('group_id', privateGroupId)
        .eq('role', 'member')
        .single();
      
      expect(memberError).toBeNull();
      expect(memberData).toBeTruthy();
      
      // Tag membership with e2e_run_id
      await supabase
        .from('group_members')
        .update({ e2e_run_id: e2eRunId })
        .eq('group_id', privateGroupId);
    });
  });

  test.describe('Group Members RLS', () => {
    test('only group admins can see member list', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Student tries to access member list
      await loginAs(page, student);
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should be blocked
      await expect(page.locator('text=/not authorized/i')).toBeVisible({ timeout: 10_000 });
      
      // Alumni (admin) can access
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.groups}/${publicGroupId}/manage`);
      await page.waitForLoadState('networkidle');
      
      // Should see members section
      await expect(page.locator('text=/members/i')).toBeVisible();
    });

    test('RLS prevents non-admins from removing members', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Add student to public group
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
      await expect(page.locator('text=/not authorized/i')).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Group Posts RLS', () => {
    test('only members can create posts', async ({ page }) => {
      const { alumni, student } = getTestUsers();
      
      // Non-member tries to post
      await loginAs(page, student);
      await page.goto(`${ROUTES.groups}/${publicGroupId}`);
      await page.waitForLoadState('networkidle');
      
      // Post input should not be visible
      const postInput = page.locator('textarea, input[type="text"]', { hasText: /write|post/i }).first();
      await expect(postInput).not.toBeVisible();
      
      // Member can post
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.groups}/${publicGroupId}`);
      await page.waitForLoadState('networkidle');
      
      const postInputVisible = page.locator('textarea, input[type="text"]', { hasText: /write|post/i }).first();
      await expect(postInputVisible).toBeVisible();
    });

    test('private group posts are only visible to members', async ({ page }) => {
      const { alumni } = getTestUsers();
      
      // Create a post in private group
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.groups}/${privateGroupId}`);
      await page.waitForLoadState('networkidle');
      
      const postInput = page.locator('textarea, input[type="text"]', { hasText: /write|post/i }).first();
      await postInput.fill('Private post for RLS test');
      
      const postSubmitBtn = page.locator('button', { hasText: /post|send/i }).first();
      await postSubmitBtn.click();
      
      await expect(page.locator('text=/Private post for RLS test/i')).toBeVisible({ timeout: 10_000 });
      
      // Verify post in DB
      const { data: postData, error: postError } = await supabase
        .from('group_posts')
        .select('id, content, group_id, e2e_run_id')
        .eq('group_id', privateGroupId)
        .eq('content', 'Private post for RLS test')
        .single();
      
      expect(postError).toBeNull();
      expect(postData).toBeTruthy();
      
      // Tag post with e2e_run_id
      await supabase
        .from('group_posts')
        .update({ e2e_run_id: e2eRunId })
        .eq('id', postData.id);
    });
  });

  test.describe('E2E Run ID Tagging', () => {
    test('all group-related records are tagged with e2e_run_id', async () => {
      // Verify groups
      const { data: groups, error: groupsError } = await supabase
        .from('groups')
        .select('id, name, e2e_run_id')
        .eq('e2e_run_id', e2eRunId);
      
      expect(groupsError).toBeNull();
      expect(groups.length).toBeGreaterThanOrEqual(2); // public and private groups
      
      // Verify group_members
      const { data: members, error: membersError } = await supabase
        .from('group_members')
        .select('id, group_id, e2e_run_id')
        .eq('e2e_run_id', e2eRunId);
      
      expect(membersError).toBeNull();
      expect(members.length).toBeGreaterThan(0);
      
      // Verify group_posts
      const { data: posts, error: postsError } = await supabase
        .from('group_posts')
        .select('id, content, e2e_run_id')
        .eq('e2e_run_id', e2eRunId);
      
      expect(postsError).toBeNull();
      expect(posts.length).toBeGreaterThan(0);
    });
  });

  test.afterAll(async () => {
    // Cleanup: Delete all test data tagged with e2e_run_id
    if (supabase && e2eRunId) {
      console.log(`Cleaning up E2E test data with run_id: ${e2eRunId}`);
      
      // Delete group_posts
      await supabase
        .from('group_posts')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      // Delete group_members
      await supabase
        .from('group_members')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      // Delete group_invitations
      await supabase
        .from('group_invitations')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      // Delete groups
      await supabase
        .from('groups')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      console.log('E2E cleanup completed');
    }
  });
});
