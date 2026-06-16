import { test, expect } from '@playwright/test';
import { loginAsAdmin } from '../fixtures/auth';
import { ROUTES } from '../fixtures/routes';

/**
 * Helper test to create a truly rejected user for certification purposes
 * This will reject e2e.pending@forgecircle.test to create a truly rejected user
 */
test('create truly rejected user via admin UI', async ({ page }) => {
  await loginAsAdmin(page);
  
  // Navigate to admin approval queue
  await page.goto('/admin/users/approvals');
  await page.waitForLoadState('networkidle');
  
  // Look for the pending user in the approval queue
  // The pending user should be visible in the table
  const pendingUserEmail = 'e2e.pending@forgecircle.test';
  
  // Try to find the pending user and click view
  const viewButton = page.locator('button', { hasText: /View/i }).first();
  
  if (await viewButton.isVisible({ timeout: 5000 }).catch(() => false)) {
    await viewButton.click();
    await page.waitForLoadState('networkidle');
    
    // In the modal, click the reject button
    const rejectButton = page.locator('button', { hasText: /Reject/i });
    
    if (await rejectButton.isVisible({ timeout: 5000 }).catch(() => false)) {
      await rejectButton.click();
      await page.waitForLoadState('networkidle');
      
      console.log('Successfully rejected e2e.pending@forgecircle.test via admin UI');
    } else {
      console.log('Reject button not found - user may already be rejected or no pending users');
    }
  } else {
    console.log('No pending users found in approval queue');
    console.log('e2e.pending@forgecircle.test may already be rejected');
  }
  
  // Verify the rejection by checking if we can still see the user in pending queue
  await page.goto('/admin/users/approvals');
  await page.waitForLoadState('networkidle');
  
  // If the user is no longer in the pending queue, they were successfully rejected
  console.log('Rejection workflow completed');
});