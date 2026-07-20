import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD, expectNoFatalError } from './_v2-pilot-helpers';
import * as fs from 'fs';
import * as path from 'path';

test.describe('CIRCLE-20 Mentorship — deep child-workflow visual smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  const studentMentee = 'forgeashtech@gmail.com';
  const alumniMentee = 'forgeash320@gmail.com';
  const approvedMentor = 'mentor.approved@forgecircle.in';
  const dualRole = 'alumni.dual@forgecircle.in';
  const admin = 'rashwin.kumar0120@gmail.com';

  const shotsDir = 'test-results/mentorship';

  test.beforeAll(() => {
    fs.mkdirSync(path.resolve(process.cwd(), shotsDir), { recursive: true });
  });

  async function screenshot(page, name: string) {
    const file = path.resolve(process.cwd(), shotsDir, `${name}.png`);
    await page.screenshot({ path: file, fullPage: true });
  }

  test('student mentee can load every mentorship tab with data', async ({ page }) => {
    await loginV2(page, studentMentee);

    const tabs = [
      { q: '?tab=home', name: 'student-home' },
      { q: '?tab=discover', name: 'student-discover' },
      { q: '?tab=my-mentorship&mySub=mentors', name: 'student-my-mentors' },
      { q: '?tab=requests&sub=sent', name: 'student-requests-sent' },
      { q: '?tab=sessions&sessionsSub=appointments', name: 'student-sessions-appointments' },
      { q: '?tab=sessions&sessionsSub=plans', name: 'student-sessions-plans' },
      { q: '?tab=sessions&sessionsSub=programs', name: 'student-sessions-programs' },
      { q: '?tab=profile', name: 'student-profile' },
    ];

    for (const { q, name } of tabs) {
      await page.goto(`/mentorship${q}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
      await screenshot(page, name);
    }
  });

  test('approved mentor can load mentor-only tabs', async ({ page }) => {
    await loginV2(page, approvedMentor);

    const tabs = [
      { q: '?tab=home', name: 'mentor-home' },
      { q: '?tab=my-mentorship&mySub=mentees', name: 'mentor-my-mentees' },
      { q: '?tab=requests&sub=received', name: 'mentor-requests-received' },
      { q: '?tab=sessions&sessionsSub=appointments', name: 'mentor-sessions-appointments' },
      { q: '?tab=sessions&sessionsSub=plans', name: 'mentor-sessions-plans' },
      { q: '?tab=profile', name: 'mentor-profile' },
    ];

    for (const { q, name } of tabs) {
      await page.goto(`/mentorship${q}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
      await screenshot(page, name);
    }
  });

  test('dual-role user can load all mentorship tabs', async ({ page }) => {
    await loginV2(page, dualRole);

    const tabs = [
      { q: '?tab=home', name: 'dual-home' },
      { q: '?tab=discover', name: 'dual-discover' },
      { q: '?tab=my-mentorship&mySub=mentors', name: 'dual-my-mentors' },
      { q: '?tab=my-mentorship&mySub=mentees', name: 'dual-my-mentees' },
      { q: '?tab=requests&sub=sent', name: 'dual-requests-sent' },
      { q: '?tab=requests&sub=received', name: 'dual-requests-received' },
      { q: '?tab=sessions&sessionsSub=appointments', name: 'dual-sessions-appointments' },
      { q: '?tab=sessions&sessionsSub=plans', name: 'dual-sessions-plans' },
      { q: '?tab=sessions&sessionsSub=programs', name: 'dual-sessions-programs' },
      { q: '?tab=profile', name: 'dual-profile' },
    ];

    for (const { q, name } of tabs) {
      await page.goto(`/mentorship${q}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
      await screenshot(page, name);
    }
  });

  test('admin can load mentor approvals tab', async ({ page }) => {
    await loginV2(page, admin);

    await page.goto('/mentorship?tab=admin');
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
    await screenshot(page, 'admin-approvals');
  });

  test('mentorship info and registration routes load without errors', async ({ page }) => {
    await loginV2(page, studentMentee);

    await page.goto('/mentorship/info');
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await screenshot(page, 'info');

    await page.goto('/mentorship/become-mentee');
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await screenshot(page, 'become-mentee');
  });
});
