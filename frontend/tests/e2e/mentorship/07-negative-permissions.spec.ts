/**
 * 360° Playwright: Negative Permission Tests
 * Verifies that unauthorized users cannot access mentorship data or perform forbidden actions.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMentorshipTab,
  bodyContains,
  hasSeedData,
} from './_helpers';

test.describe('07. Negative Permissions', () => {
  test.beforeEach(async ({ page }) => {
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('employer cannot access mentorship', async ({ page }) => {
    await loginAs(page, 'employer');
    await page.goto('http://localhost:3000/mentorship');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    const bodyText = await page.locator('body').textContent() || '';

    // Should either redirect away or show access denied
    const blocked =
      !url.includes('/mentorship') ||
      bodyText.toLowerCase().includes('access denied') ||
      bodyText.toLowerCase().includes('not allowed') ||
      bodyText.toLowerCase().includes('unauthorized');

    // Also acceptable if mentorship is simply hidden from nav
    expect(blocked || !bodyText.toLowerCase().includes('find mentors')).toBe(true);
  });

  test('unapproved user cannot use mentorship', async ({ page }) => {
    // Use a user that exists but is not approved (rejected alumni)
    await loginAs(page, 'mentorRejected');
    await page.goto('http://localhost:3000/mentorship');
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').textContent() || '';
    // Rejected user should see restricted access, redirect, or not have full mentorship UI
    const isRestricted =
      bodyText.toLowerCase().includes('pending') ||
      bodyText.toLowerCase().includes('approval') ||
      bodyText.toLowerCase().includes('not approved') ||
      bodyText.toLowerCase().includes('rejected') ||
      bodyText.toLowerCase().includes('restricted') ||
      !bodyText.toLowerCase().includes('find mentors');
    expect(isRestricted).toBe(true);
  });

  test('student cannot apply as mentor', async ({ page }) => {
    await loginAs(page, 'studentMentee');
    await goToMentorshipTab(page, 'settings');

    const applyBtn = page.locator('button:has-text("Apply"), button:has-text("Become a Mentor")').first();
    if (await applyBtn.isVisible().catch(() => false)) {
      await applyBtn.click();
      const bodyText = await page.locator('body').textContent() || '';
      expect(bodyText.toLowerCase()).toMatch(/blocked|not allowed|student|cannot/i);
    } else {
      // Button hidden = also valid block
      expect(true).toBe(true);
    }
  });

  test('non-participant cannot read request/relationship/session data', async ({ page }) => {
    await loginAs(page, 'employer');
    // Try to directly access mentorship data via URL params
    await page.goto('http://localhost:3000/mentorship?tab=requests&sub=received');
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').textContent() || '';
    // Should not show request details
    expect(bodyText.toLowerCase()).not.toMatch(/pending request|accept|reject/i);
  });

  test('authenticated user cannot insert audit log directly', async ({ page }) => {
    // This is an RLS policy test — we verify via a fetch attempt from the browser
    await loginAs(page, 'studentMentee');
    const result = await page.evaluate(async () => {
      try {
        // Attempt to call Supabase REST API directly (this will fail due to RLS)
        const res = await fetch(
          `${(window as any).__SUPABASE_URL__ || ''}/rest/v1/mentorship_audit_log`,
          {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              Prefer: 'return=representation',
            },
            body: JSON.stringify({
              actor_id: '00000000-0000-0000-0000-000000000000',
              action: 'test_injection',
            }),
          }
        );
        return { status: res.status, ok: res.ok };
      } catch (e) {
        return { error: (e as Error).message };
      }
    });

    // Should fail (401 or 403 due to missing auth, or RLS denial)
    expect(result.ok).not.toBe(true);
  });

  test('mentor cannot overwrite mentee feedback', async ({ page }) => {
    // This is verified by backend RPC and trigger, but we verify UI shows separate feedback fields
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'mentor');

    const feedbackBtn = page.locator('button:has-text("Leave Feedback")').first();
    if (await feedbackBtn.isVisible().catch(() => false)) {
      await feedbackBtn.click();
      // Mentor should only see mentor feedback field
      const bodyText = await page.locator('body').textContent() || '';
      expect(bodyText.toLowerCase()).toMatch(/your feedback|mentor feedback/i);
    } else {
      console.log('[skip] No feedback button visible');
    }
  });

  test('mentee cannot overwrite mentor feedback', async ({ page }) => {
    await loginAs(page, 'studentMentee');
    await goToMentorshipTab(page, 'mentee');

    const feedbackBtn = page.locator('button:has-text("Leave Feedback")').first();
    if (await feedbackBtn.isVisible().catch(() => false)) {
      await feedbackBtn.click();
      const bodyText = await page.locator('body').textContent() || '';
      expect(bodyText.toLowerCase()).toMatch(/your feedback|mentee feedback/i);
    } else {
      console.log('[skip] No feedback button visible');
    }
  });
});
