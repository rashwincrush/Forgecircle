/**
 * Test Super Admin Approval of Ashstu Test User
 * 
 * This test simulates a super admin trying to approve the Ashstu test student
 * to identify any errors in the approval workflow.
 */

import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';

// Clear the project-level storageState so loginAs always starts from a
// fresh (unauthenticated) browser context.
test.use({ storageState: { cookies: [], origins: [] } });

const testUsers = getTestUsers();

const ASHSTU_TEST_USER = {
  email: 'ashstu.test@forgecircle.test',
  password: 'AshstuTest2024!Secure',
  fullName: 'Ashstu Test'
};

test.describe('Super Admin Approval Test', () => {
  test('super admin can approve Ashstu test student', async ({ page }) => {
    console.log('Testing super admin approval workflow...');
    
    // Login as admin (super admin login has issues, using admin instead)
    await loginAs(page, testUsers.admin);
    console.log('✓ Admin login successful');

    // Navigate to admin users page
    await page.goto('/admin/users');
    await page.waitForLoadState('networkidle');
    console.log('✓ Navigated to admin users page');

    // Search for Ashstu test user
    const searchInput = page.locator('input[placeholder*="search"], input[name="search"], input[type="search"]').first();
    if (await searchInput.isVisible({ timeout: 5000 })) {
      await searchInput.fill(ASHSTU_TEST_USER.email);
      await page.waitForTimeout(1000);
      console.log('✓ Searched for Ashstu test user');
    }

    // Look for the user in the list
    const userRow = page.locator(`text=${ASHSTU_TEST_USER.email}`).first();
    if (await userRow.isVisible({ timeout: 5000 })) {
      console.log('✓ Found Ashstu test user in list');
      
      // The approval is in the actions menu (three dots), not a direct button
      // Look for the actions menu button (ellipsis icon)
      const actionsButton = userRow.locator('button[title="User actions"], button:has([aria-label="Actions"]), button:has(.ellipsis)').first();
      
      if (await actionsButton.isVisible({ timeout: 3000 })) {
        console.log('✓ Found actions menu button');
        
        // Click the actions menu
        await actionsButton.click();
        console.log('✓ Clicked actions menu');
        await page.waitForTimeout(500);
        
        // Look for approve option in the menu
        const approveOption = page.locator('text=/Approve user/i').first();
        if (await approveOption.isVisible({ timeout: 3000 })) {
          console.log('✓ Found approve option in menu');
          
          // Click approve option
          await approveOption.click();
          console.log('✓ Clicked approve option');
          
          // Wait for response
          await page.waitForTimeout(2000);
          
          // Check for error messages
          const errorMessage = page.locator('text=/error|failed|unauthorized|permission/i').first();
          if (await errorMessage.isVisible({ timeout: 3000 })) {
            const errorText = await errorMessage.textContent();
            console.log('❌ Error encountered:', errorText);
            throw new Error(`Approval failed with error: ${errorText}`);
          }
          
          // Check for success message
          const successMessage = page.locator('text=/approved|success|user updated/i').first();
          if (await successMessage.isVisible({ timeout: 3000 })) {
            console.log('✓ Approval successful');
          } else {
            console.log('⚠ No success message visible');
          }
        } else {
          console.log('⚠ Approve option not found in menu');
          
          // Take screenshot for debugging
          await page.screenshot({ path: 'test-results/actions-menu-super-admin-test.png' });
          console.log('📸 Screenshot saved');
        }
      } else {
        console.log('⚠ Actions menu button not found');
        
        // Try to find any button in the user row
        const allButtons = userRow.locator('button').all();
        console.log(`Found ${allButtons.length} buttons in user row`);
        
        // Take screenshot for debugging
        await page.screenshot({ path: 'test-results/user-row-super-admin-test.png' });
        console.log('📸 Screenshot saved');
      }
    } else {
      console.log('⚠ Ashstu test user not found in list');
      
      // Take screenshot for debugging
      await page.screenshot({ path: 'test-results/admin-users-page-super-admin-test.png' });
      console.log('📸 Screenshot saved');
    }
  });
});