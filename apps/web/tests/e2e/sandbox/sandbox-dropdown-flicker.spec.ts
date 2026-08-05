/**
 * Sandbox Dropdown Flicker RCA — Reproduces the "back and forth" flickering
 * when the role/language dropdown is open and the cursor moves near its edges.
 *
 * What this test does:
 *  1. Opens the sandbox with a fresh session
 *  2. Opens the Role dropdown
 *  3. Captures the dropdown's visibility state at each mouse position
 *  4. Moves the mouse along a path from the dropdown button → into the dropdown
 *     → out to the dashboard widgets → back to the dropdown
 *  5. Records every state transition (open ↔ closed) to detect flickering
 *  6. Takes screenshots at each step
 *  7. Repeats for the Language switcher
 *
 * Run: npx playwright test tests/e2e/sandbox/sandbox-dropdown-flicker.spec.ts --headed
 */

/// <reference types="node" />
import { test, expect, Page } from '@playwright/test';

const BASE_URL = process.env.INSPECTION_BASE_URL || 'http://localhost:3000';
const SESSION_TOKEN = process.env.SANDBOX_TEST_TOKEN || '';

// State transition tracker
interface StateTransition {
  step: string;
  timestamp: number;
  dropdownOpen: boolean;
  dropdownVisible: boolean;
  pointerInDropdown: boolean;
  note: string;
}

const transitions: StateTransition[] = [];

async function captureState(
  page: Page,
  step: string,
  note: string,
): Promise<StateTransition> {
  const state = await page.evaluate(() => {
    // Check if any sandbox-dropdown is currently rendered/visible
    const dropdown = document.querySelector('.sandbox-dropdown');
    const dropdownVisible =
      dropdown !== null &&
      window.getComputedStyle(dropdown).display !== 'none' &&
      window.getComputedStyle(dropdown).visibility !== 'hidden' &&
      dropdown.getBoundingClientRect().height > 0;

    // Check the overlay (the click-away div)
    const overlay = document.querySelector(
      'div[style*="position: fixed"][style*="inset: 0"]',
    );

    // Check what element is under the cursor (topmost at center of dropdown)
    const dropdownRect = dropdown?.getBoundingClientRect();
    let elementUnderCursor: string = 'N/A';
    if (dropdownRect) {
      const el = document.elementFromPoint(
        dropdownRect.left + dropdownRect.width / 2,
        dropdownRect.top + 10,
      );
      elementUnderCursor = el
        ? `${el.tagName}.${el.className?.toString().substring(0, 50)}`
        : 'null';
    }

    return {
      dropdownVisible,
      overlayPresent: overlay !== null,
      elementUnderCursor,
      dropdownRect: dropdownRect
        ? {
            top: dropdownRect.top,
            bottom: dropdownRect.bottom,
            left: dropdownRect.left,
            right: dropdownRect.right,
            height: dropdownRect.height,
          }
        : null,
    };
  });

  const transition: StateTransition = {
    step,
    timestamp: Date.now(),
    dropdownOpen: state.dropdownVisible,
    dropdownVisible: state.dropdownVisible,
    pointerInDropdown: false,
    note: `${note} | elUnder=${state.elementUnderCursor} overlay=${state.overlayPresent}`,
  };
  transitions.push(transition);
  return transition;
}

test.describe('Sandbox Dropdown Flicker RCA', () => {
  test.setTimeout(120000);

  test('Role dropdown: detect flickering on mouse movement', async ({ page }) => {
    test.skip(!SESSION_TOKEN, 'No SANDBOX_TEST_TOKEN provided');

    // Navigate to sandbox
    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000); // Let seed data load

    // Screenshot: initial state
    await page.screenshot({
      path: 'tests/e2e/sandbox/screenshots/flicker-01-initial.png',
      fullPage: false,
    });

    // Find the Role switcher button (first .sandbox-control in header-right)
    const roleButton = page
      .locator('.sandbox-header-right .sandbox-control')
      .first();
    await expect(roleButton).toBeVisible();
    await roleButton.click();
    await page.waitForTimeout(500);

    // Screenshot: dropdown open
    await page.screenshot({
      path: 'tests/e2e/sandbox/screenshots/flicker-02-dropdown-open.png',
      fullPage: false,
    });

    const dropdown = page.locator('.sandbox-dropdown').first();
    const dropdownBox = await dropdown.boundingBox();
    expect(dropdownBox).not.toBeNull();

    const roleButtonBox = await roleButton.boundingBox();
    expect(roleButtonBox).not.toBeNull();

    // Step 1: Mouse is on the dropdown button (should stay open)
    await page.mouse.move(
      roleButtonBox!.x + roleButtonBox!.width / 2,
      roleButtonBox!.y + roleButtonBox!.height / 2,
    );
    await page.waitForTimeout(300);
    await captureState(page, 'step1-on-button', 'Cursor on the trigger button');

    // Step 2: Move straight down into the dropdown (should stay open)
    await page.mouse.move(
      dropdownBox!.x + dropdownBox!.width / 2,
      dropdownBox!.y + 20,
    );
    await page.waitForTimeout(300);
    await captureState(page, 'step2-into-dropdown', 'Cursor moved into dropdown');

    // Step 3: Move to the gap between button and dropdown (the danger zone)
    // The dropdown has margin-top: 8px — this gap is where flickering happens
    const gapY = roleButtonBox!.y + roleButtonBox!.height + 4;
    await page.mouse.move(
      roleButtonBox!.x + roleButtonBox!.width / 2,
      gapY,
    );
    await page.waitForTimeout(300);
    await captureState(page, 'step3-in-gap', 'Cursor in the 8px gap between button and dropdown');

    // Step 4: Move out to the dashboard widget area (below the dropdown)
    await page.mouse.move(
      dropdownBox!.x + dropdownBox!.width / 2,
      dropdownBox!.y + dropdownBox!.height + 50,
    );
    await page.waitForTimeout(300);
    const state4 = await captureState(
      page,
      'step4-on-widget',
      'Cursor moved to dashboard widget area below dropdown',
    );

    // Screenshot: after moving to widget area
    await page.screenshot({
      path: 'tests/e2e/sandbox/screenshots/flicker-03-after-widget-move.png',
      fullPage: false,
    });

    // Step 5: Move back up toward the dropdown
    await page.mouse.move(
      dropdownBox!.x + dropdownBox!.width / 2,
      dropdownBox!.y + 10,
    );
    await page.waitForTimeout(300);
    const state5 = await captureState(
      page,
      'step5-back-to-dropdown',
      'Cursor moved back up toward dropdown',
    );

    // Step 6: Move to the right edge of the dropdown (outside dropdown, over widget)
    await page.mouse.move(
      dropdownBox!.x + dropdownBox!.width + 20,
      dropdownBox!.y + 20,
    );
    await page.waitForTimeout(300);
    await captureState(
      page,
      'step6-right-edge',
      'Cursor at right edge of dropdown (outside)',
    );

    // Step 7: Move back into dropdown center
    await page.mouse.move(
      dropdownBox!.x + dropdownBox!.width / 2,
      dropdownBox!.y + 30,
    );
    await page.waitForTimeout(300);
    await captureState(
      page,
      'step7-back-center',
      'Cursor back to dropdown center',
    );

    // Step 8: Rapid back-and-forth movement (simulates user's reported issue)
    for (let i = 0; i < 5; i++) {
      // Move to widget area
      await page.mouse.move(
        dropdownBox!.x + 50,
        dropdownBox!.y + dropdownBox!.height + 30,
      );
      await page.waitForTimeout(100);
      await captureState(page, `step8-${i}-widget`, 'Rapid move to widget');

      // Move back to dropdown
      await page.mouse.move(
        dropdownBox!.x + 50,
        dropdownBox!.y + 30,
      );
      await page.waitForTimeout(100);
      await captureState(page, `step8-${i}-dropdown`, 'Rapid move back to dropdown');
    }

    // Final screenshot
    await page.screenshot({
      path: 'tests/e2e/sandbox/screenshots/flicker-04-final.png',
      fullPage: false,
    });

    // Analysis: count state changes
    let stateChanges = 0;
    let prevOpen: boolean | null = null;
    for (const t of transitions) {
      if (prevOpen !== null && t.dropdownOpen !== prevOpen) {
        stateChanges++;
      }
      prevOpen = t.dropdownOpen;
    }

    console.log('\n=== FLICKER RCA: Role Dropdown ===');
    console.log(`Total state captures: ${transitions.length}`);
    console.log(`State changes (open↔closed): ${stateChanges}`);
    console.log('\n--- Transition Log ---');
    for (const t of transitions) {
      const status = t.dropdownOpen ? 'OPEN' : 'CLOSED';
      console.log(`[${t.step}] ${status} — ${t.note}`);
    }
    console.log('=== END RCA ===\n');

    // The overlay should catch clicks, not mousemove. If the dropdown closes
    // when moving to the widget area, that's the bug.
    // With the current implementation (click-to-open, overlay click-to-close),
    // the dropdown should NOT close on mousemove — only on click outside.
    // If state4 (cursor on widget) shows CLOSED, that's the bug.
    console.log(`\nDiagnostic: State at step4 (cursor on widget): ${state4.dropdownOpen ? 'OPEN (correct)' : 'CLOSED (BUG — dropdown closed on mousemove!)'}`);
    console.log(`Diagnostic: State at step5 (cursor back to dropdown): ${state5.dropdownOpen ? 'OPEN (correct)' : 'CLOSED (BUG — dropdown did not reopen)'}`);

    // Also check: does the dropdown overlap the dashboard widgets?
    const overlapCheck = await page.evaluate(() => {
      const dropdown = document.querySelector('.sandbox-dropdown');
      const mainContent = document.querySelector('.sandbox-main');
      if (!dropdown || !mainContent) return { overlap: false };

      const dRect = dropdown.getBoundingClientRect();
      const mRect = mainContent.getBoundingClientRect();

      const overlap = !(
        dRect.bottom < mRect.top ||
        dRect.top > mRect.bottom ||
        dRect.right < mRect.left ||
        dRect.left > mRect.right
      );

      return {
        overlap,
        dropdownZ: window.getComputedStyle(dropdown).zIndex,
        mainZ: window.getComputedStyle(mainContent).zIndex,
        dropdownRect: { top: dRect.top, bottom: dRect.bottom, left: dRect.left, right: dRect.right },
        mainRect: { top: mRect.top, bottom: mRect.bottom, left: mRect.left, right: mRect.right },
      };
    });
    console.log(`\nOverlap check: ${JSON.stringify(overlapCheck, null, 2)}`);

    // Check stacking context: is the header creating a stacking context?
    const stackingCheck = await page.evaluate(() => {
      const header = document.querySelector('.sandbox-header');
      const headerRight = document.querySelector('.sandbox-header-right');
      const switcherWrapper = headerRight?.querySelector('div[style*="position: relative"]');

      const results: any = {};
      if (header) {
        const hs = window.getComputedStyle(header);
        results.header = {
          position: hs.position,
          zIndex: hs.zIndex,
          overflow: hs.overflow,
          transform: hs.transform,
          backdropFilter: hs.backdropFilter,
        };
      }
      if (headerRight) {
        const hrs = window.getComputedStyle(headerRight);
        results.headerRight = {
          position: hrs.position,
          zIndex: hrs.zIndex,
          overflow: hrs.overflow,
        };
      }
      if (switcherWrapper) {
        const sws = window.getComputedStyle(switcherWrapper);
        results.switcherWrapper = {
          position: sws.position,
          zIndex: sws.zIndex,
          overflow: sws.overflow,
        };
      }
      return results;
    });
    console.log(`\nStacking context check: ${JSON.stringify(stackingCheck, null, 2)}`);
  });

  test('Language dropdown: detect flickering on mouse movement', async ({ page }) => {
    test.skip(!SESSION_TOKEN, 'No SANDBOX_TEST_TOKEN provided');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    // Find the language switcher button by looking for the one with the flag emoji
    // It's a .sandbox-control that contains a span with the globe/flag icon
    const allControls = page.locator('.sandbox-header-right .sandbox-control');
    const controlCount = await allControls.count();
    
    // Language switcher should be one of the first few controls
    // Try to find it by checking for the globe icon or English text
    let langButton = null;
    for (let i = 0; i < controlCount; i++) {
      const control = allControls.nth(i);
      const text = await control.textContent();
      if (text && (text.includes('English') || text.includes('🌐') || text.includes('en'))) {
        langButton = control;
        break;
      }
    }
    
    if (!langButton) {
      // Fallback: assume it's the second control (after role switcher)
      langButton = allControls.nth(1);
    }
    
    await expect(langButton).toBeVisible();
    await langButton.click();
    await page.waitForTimeout(500);

    await page.screenshot({
      path: 'tests/e2e/sandbox/screenshots/flicker-05-lang-open.png',
      fullPage: false,
    });

    const dropdown = page.locator('.sandbox-dropdown').first();
    const dropdownBox = await dropdown.boundingBox();
    expect(dropdownBox).not.toBeNull();

    const langButtonBox = await langButton.boundingBox();
    expect(langButtonBox).not.toBeNull();

    // Move into dropdown
    await page.mouse.move(
      dropdownBox!.x + dropdownBox!.width / 2,
      dropdownBox!.y + 20,
    );
    await page.waitForTimeout(300);
    await captureState(page, 'lang-step1', 'Cursor in language dropdown');

    // Move to gap
    const gapY = langButtonBox!.y + langButtonBox!.height + 4;
    await page.mouse.move(langButtonBox!.x + langButtonBox!.width / 2, gapY);
    await page.waitForTimeout(300);
    await captureState(page, 'lang-step2', 'Cursor in gap');

    // Move to widget area
    await page.mouse.move(
      dropdownBox!.x + 50,
      dropdownBox!.y + dropdownBox!.height + 30,
    );
    await page.waitForTimeout(300);
    const langState3 = await captureState(
      page,
      'lang-step3',
      'Cursor on widget below language dropdown',
    );

    // Move back
    await page.mouse.move(dropdownBox!.x + 50, dropdownBox!.y + 30);
    await page.waitForTimeout(300);
    await captureState(page, 'lang-step4', 'Cursor back to language dropdown');

    await page.screenshot({
      path: 'tests/e2e/sandbox/screenshots/flicker-06-lang-final.png',
      fullPage: false,
    });

    console.log('\n=== FLICKER RCA: Language Dropdown ===');
    console.log(`State at step3 (cursor on widget): ${langState3.dropdownOpen ? 'OPEN (correct)' : 'CLOSED (BUG)'}`);
  });
});
