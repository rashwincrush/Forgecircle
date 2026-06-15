import { test, expect, Page } from '@playwright/test';
import { ACCOUNTS, BASE_URL, loginAs } from './_helpers';

async function runAxe(page: Page, label: string) {
  // Inject axe-core from node_modules
  await page.addScriptTag({
    path: require.resolve('axe-core/axe.min.js'),
  });

  const results = await page.evaluate(() => {
    // @ts-ignore
    return window.axe.run(document, {
      runOnly: {
        type: 'tag',
        values: ['wcag2a', 'wcag2aa', 'wcag21aa'],
      },
      resultTypes: ['violations'],
    });
  });

  const critical = results.violations.filter((v: any) => v.impact === 'critical');
  const serious = results.violations.filter((v: any) => v.impact === 'serious');
  const moderate = results.violations.filter((v: any) => v.impact === 'moderate');
  const minor = results.violations.filter((v: any) => v.impact === 'minor');

  console.log(`[aXe] ${label}: ${results.violations.length} violations (${critical.length} critical, ${serious.length} serious, ${moderate.length} moderate, ${minor.length} minor)`);

  for (const v of results.violations) {
    console.log(`  [${v.impact}] ${v.id}: ${v.description} (${v.nodes.length} nodes)`);
    for (const n of v.nodes.slice(0, 3)) {
      console.log(`    → ${n.target.join(' ')}`);
    }
  }

  // Write results to disk for inspection
  const fs = require('fs');
  const outPath = `/tmp/axe-${label.replace(/[^a-z0-9]/gi, '_').toLowerCase()}.json`;
  fs.writeFileSync(outPath, JSON.stringify({ label, critical, serious, moderate, minor, all: results.violations }, null, 2));

  return { critical, serious, moderate, minor, all: results.violations };
}

test.describe('Mentorship aXe Accessibility Audit', () => {
  test('alumni mentee pages — no critical or serious violations', async ({ page }) => {
    test.setTimeout(60000);
    await loginAs(page, 'alumniMentee');

    // Browse mentors
    await page.goto(`${BASE_URL}/mentorship`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    const browse = await runAxe(page, 'Browse Mentors');
    expect(browse.critical.length, 'Browse mentors: no critical a11y violations').toBe(0);
    expect(browse.serious.length, 'Browse mentors: no serious a11y violations').toBe(0);

    // My requests
    await page.goto(`${BASE_URL}/mentorship/my-requests`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    const requests = await runAxe(page, 'My Requests');
    expect(requests.critical.length, 'My requests: no critical a11y violations').toBe(0);
    expect(requests.serious.length, 'My requests: no serious a11y violations').toBe(0);

    // My mentorships
    await page.goto(`${BASE_URL}/mentorship/my-mentorships`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    const rels = await runAxe(page, 'My Mentorships');
    expect(rels.critical.length, 'My mentorships: no critical a11y violations').toBe(0);
    expect(rels.serious.length, 'My mentorships: no serious a11y violations').toBe(0);
  });

  test('approved mentor pages — no critical or serious violations', async ({ page }) => {
    test.setTimeout(60000);
    await loginAs(page, 'mentorApproved');

    // Mentor dashboard
    await page.goto(`${BASE_URL}/mentorship`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    const dash = await runAxe(page, 'Mentor Dashboard');
    expect(dash.critical.length, 'Mentor dashboard: no critical a11y violations').toBe(0);
    expect(dash.serious.length, 'Mentor dashboard: no serious a11y violations').toBe(0);

    // Requests to me
    await page.goto(`${BASE_URL}/mentorship/requests-to-me`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    const inbox = await runAxe(page, 'Requests To Me');
    expect(inbox.critical.length, 'Requests to me: no critical a11y violations').toBe(0);
    expect(inbox.serious.length, 'Requests to me: no serious a11y violations').toBe(0);
  });

  test('admin mentor approval page — no critical or serious violations', async ({ page }) => {
    test.setTimeout(60000);
    await loginAs(page, 'admin');

    await page.goto(`${BASE_URL}/admin/mentor-approvals`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(3000);
    const admin = await runAxe(page, 'Admin Mentor Approvals');
    expect(admin.critical.length, 'Admin approvals: no critical a11y violations').toBe(0);
    expect(admin.serious.length, 'Admin approvals: no serious a11y violations').toBe(0);
  });
});
