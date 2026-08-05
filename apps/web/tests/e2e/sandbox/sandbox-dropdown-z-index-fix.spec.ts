/**
 * Sandbox Dropdown Z-Index Fix Verification
 * 
 * Tests that the dropdown is rendered ABOVE dashboard widgets (not behind them).
 * This verifies the fix for the stacking context bug where overflow-y: auto on
 * .sandbox-main was creating a stacking context that put dashboard cards above the dropdown.
 */

/// <reference types="node" />
import { test, expect } from '@playwright/test';

const BASE_URL = process.env.INSPECTION_BASE_URL || 'http://localhost:3000';
const SESSION_TOKEN = process.env.SANDBOX_TEST_TOKEN || '';

test.describe('Sandbox Dropdown Z-Index Fix', () => {
  test.setTimeout(120000);

  test('Dropdown renders above dashboard cards (not behind)', async ({ page }) => {
    test.skip(!SESSION_TOKEN, 'No SANDBOX_TEST_TOKEN provided');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(3000);

    // Check that the sandbox page loaded
    const header = page.locator('.sandbox-header');
    await expect(header).toBeVisible({ timeout: 10000 });

    // Find any .sandbox-control button in the header
    const controls = page.locator('.sandbox-control');
    const controlCount = await controls.count();
    console.log(`Found ${controlCount} .sandbox-control elements`);

    if (controlCount === 0) {
      console.log('No controls found. Checking page structure...');
      const pageContent = await page.content();
      console.log('Page HTML snippet:', pageContent.substring(0, 500));
      throw new Error('No .sandbox-control elements found on page');
    }

    // Click the first control (role switcher)
    const firstControl = controls.first();
    await firstControl.click();
    await page.waitForTimeout(500);

    // Verify dropdown is visible
    const dropdown = page.locator('.sandbox-dropdown');
    await expect(dropdown).toBeVisible({ timeout: 5000 });

    // Get the dropdown and main content bounding boxes
    const dropdownBox = await dropdown.boundingBox();
    const mainContent = page.locator('.sandbox-main');
    const mainBox = await mainContent.boundingBox();

    console.log('Dropdown box:', dropdownBox);
    console.log('Main content box:', mainBox);

    // Check z-index values
    const zIndexCheck = await page.evaluate(() => {
      const dropdown = document.querySelector('.sandbox-dropdown');
      const main = document.querySelector('.sandbox-main');
      const header = document.querySelector('.sandbox-header');

      return {
        dropdownZ: dropdown ? window.getComputedStyle(dropdown).zIndex : 'N/A',
        mainZ: main ? window.getComputedStyle(main).zIndex : 'N/A',
        headerZ: header ? window.getComputedStyle(header).zIndex : 'N/A',
        dropdownPosition: dropdown ? window.getComputedStyle(dropdown).position : 'N/A',
        mainOverflow: main ? window.getComputedStyle(main).overflow : 'N/A',
      };
    });

    console.log('Z-Index check:', zIndexCheck);

    // The key test: check that the dropdown is NOT hidden behind the main content
    // by verifying that elementFromPoint at the dropdown's center returns the dropdown or its children
    const dropdownVisible = await page.evaluate(() => {
      const dropdown = document.querySelector('.sandbox-dropdown');
      if (!dropdown) return false;

      const rect = dropdown.getBoundingClientRect();
      const centerX = rect.left + rect.width / 2;
      const centerY = rect.top + rect.height / 2;

      // Get the topmost element at the dropdown's center
      const topElement = document.elementFromPoint(centerX, centerY);

      // Check if the topmost element is the dropdown or a child of it
      const isDropdownOrChild = topElement === dropdown || dropdown.contains(topElement);

      console.log('Element at dropdown center:', topElement?.tagName, topElement?.className);
      console.log('Is dropdown or child:', isDropdownOrChild);

      return isDropdownOrChild;
    });

    console.log('Dropdown visible (not behind cards):', dropdownVisible);

    // Take a screenshot to visually verify
    await page.screenshot({
      path: 'tests/e2e/sandbox/screenshots/z-index-fix-dropdown-open.png',
      fullPage: false,
    });

    // Assert: the dropdown should be the topmost element at its center
    expect(dropdownVisible).toBe(true);
  });
});
