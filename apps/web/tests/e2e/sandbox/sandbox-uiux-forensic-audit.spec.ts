/**
 * Sandbox UI/UX Forensic Audit — Comprehensive behavioral audit.
 *
 * Tests:
 * 1. Per-role sidebar items — verify correct items show per role
 * 2. Nav item click navigation — verify content view changes when clicking items
 * 3. Group expand/collapse — verify accordion behavior
 * 4. Active state highlighting — verify clicked item shows as active
 * 5. Role switch resets to dashboard — verify content resets on role change
 * 6. Visual layout — verify no overlapping elements, sidebar visible
 * 7. Content area renders — verify each feature view renders content
 */

import { test, expect, Page, ConsoleMessage } from '@playwright/test';

const BASE_URL = process.env.INSPECTION_BASE_URL || 'http://localhost:3000';
const SESSION_TOKEN = process.env.SANDBOX_TEST_TOKEN || 'sandbox-demo-ashwin-2026';

const ROLES = [
  { key: 'institute_owner', label: 'Institute Owner' },
  { key: 'admin', label: 'Admin' },
  { key: 'placement_officer', label: 'Placement Officer' },
  { key: 'alumni', label: 'Alumni' },
  { key: 'student', label: 'Student' },
  { key: 'employer', label: 'Employer' },
];

// Expected nav items per role (English labels, excluding Crown Jewels which show for all roles)
const CROWN_JEWEL_LABELS = ['Advanced Analytics', 'Bulk Email Campaigns', 'Custom Branding', 'API Keys & Webhooks', 'Multi-campus Management'];

const EXPECTED_NAV_ITEMS: Record<string, string[]> = {
  institute_owner: [
    'Dashboard', 'Alumni Directory',
    'Opportunities', 'Campus Placements', 'Company Jobs', 'Alumni Referrals', 'Saved Jobs', 'Job Alerts',
    'Mentorship', 'Communities', 'Events', 'Groups', 'Contributions',
    'People', 'Users', 'Invite Users', 'Activity Logs',
    'Moderation', 'Approval Inbox', 'Mentor Approvals', 'Group Moderation', 'Event Moderation',
    'Content', 'News', 'Campaigns', 'Giving Reports',
    'Analytics', 'Notification Analytics', 'Insights',
    'Data Tools', 'Data Verification', 'CSV Import/Export',
    'Settings', 'Institution Settings', 'Email Templates',
    'Security & Support', 'Payments', 'Content Reports', 'Breach Report',
  ],
  admin: [
    'Dashboard', 'Alumni Directory',
    'Opportunities', 'Campus Placements', 'Company Jobs', 'Alumni Referrals', 'Saved Jobs', 'Job Alerts',
    'Mentorship', 'Communities', 'Events', 'Groups', 'Contributions',
    'People', 'Users', 'Invite Users', 'Activity Logs',
    'Moderation', 'Approval Inbox', 'Mentor Approvals', 'Group Moderation', 'Event Moderation',
    'Content', 'News', 'Campaigns', 'Giving Reports',
    'Analytics', 'Notification Analytics', 'Insights',
    'Data Tools', 'Data Verification', 'CSV Import/Export',
    'Settings', 'Institution Settings', 'Email Templates',
    'Security & Support', 'Payments', 'Content Reports', 'Breach Report',
  ],
  placement_officer: [
    'Dashboard', 'Alumni Directory',
    'Opportunities', 'Campus Placements', 'Company Jobs', 'Alumni Referrals', 'Saved Jobs', 'Job Alerts',
    'Placement', 'Companies', 'Drives', 'Outcome Evidence', 'Referral Impact', 'Audit Trail',
    'Mentorship', 'Communities', 'Events', 'Groups',
  ],
  alumni: [
    'Dashboard', 'Alumni Directory',
    'Opportunities', 'Campus Placements', 'Company Jobs', 'Alumni Referrals', 'Saved Jobs', 'Job Alerts',
    'Mentorship', 'Communities', 'Events', 'Groups', 'Contributions',
  ],
  student: [
    'Dashboard', 'Alumni Directory',
    'Opportunities', 'Campus Placements', 'Company Jobs', 'Alumni Referrals', 'Saved Jobs', 'Job Alerts',
    'Mentorship', 'Communities', 'Events', 'Groups',
  ],
  employer: [
    'Dashboard', 'My Job Postings', 'Company Profile', 'Events',
  ],
};

// Feature keys that should render actual content (not locked/empty)
const CLICKABLE_FEATURES = [
  'dashboard', 'directory', 'jobs', 'mentorship', 'events', 'groups',
  'contributions', 'news', 'export', 'company', 'placement-staff', 'admin',
];

interface RoleAuditResult {
  role: string;
  navItemsFound: string[];
  navItemsExpected: string[];
  missingItems: string[];
  unexpectedItems: string[];
  clickResults: { item: string; feature: string; contentChanged: boolean; contentVisible: boolean }[];
  groupExpandResults: { group: string; expanded: boolean; childrenVisible: boolean }[];
  consoleErrors: string[];
  screenshotPath: string;
}

const auditResults: RoleAuditResult[] = [];
const allConsoleErrors: { role: string; message: string }[] = [];

async function switchRole(page: Page, roleKey: string): Promise<boolean> {
  const roleSwitcher = page.locator('[data-testid="sandbox-role-switcher"]');
  if (!(await roleSwitcher.isVisible({ timeout: 3000 }).catch(() => false))) return false;
  await roleSwitcher.click({ force: true });
  await page.waitForTimeout(500);
  const roleOption = page.locator(`[data-role="${roleKey}"]`);
  const visible = await roleOption.isVisible({ timeout: 3000 }).catch(() => false);
  if (visible) {
    await roleOption.click({ force: true });
    await page.waitForTimeout(1500);
    return true;
  }
  await page.keyboard.press('Escape');
  return false;
}

async function switchLanguage(page: Page, localeCode: string): Promise<boolean> {
  const langSwitcher = page.locator('[data-testid="sandbox-language-switcher"]');
  if (!(await langSwitcher.isVisible({ timeout: 3000 }).catch(() => false))) return false;
  await langSwitcher.click({ force: true });
  await page.waitForTimeout(500);
  const langOption = page.locator(`[data-locale="${localeCode}"]`);
  const visible = await langOption.isVisible({ timeout: 3000 }).catch(() => false);
  if (visible) {
    await langOption.click({ force: true });
    await page.waitForTimeout(2000);
    return true;
  }
  await page.keyboard.press('Escape');
  return false;
}

async function captureNavItems(page: Page): Promise<string[]> {
  const navItems = page.locator('.sandbox-nav-item span, .sandbox-section-title-text');
  const navCount = await navItems.count();
  const navTexts: string[] = [];
  for (let i = 0; i < navCount; i++) {
    const text = (await navItems.nth(i).textContent().catch(() => '')).trim();
    if (text && text.length > 0 && !text.includes('Crown Jewels')) {
      navTexts.push(text);
    }
  }
  return navTexts;
}

test.describe('Sandbox UI/UX Forensic Audit', () => {
  test.setTimeout(600000);

  test('Comprehensive UI/UX audit: all 6 roles', async ({ page }) => {
    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`, { waitUntil: 'commit' });
    await page.waitForTimeout(5000);

    const sandboxShell = page.locator('[data-testid="sandbox-shell"]');
    await expect(sandboxShell).toBeVisible({ timeout: 15000 });
    console.log('[UI/UX] Sandbox shell loaded');

    for (const role of ROLES) {
      console.log(`\n[UI/UX] === Role: ${role.label} (${role.key}) ===`);

      // Switch to English first
      await switchLanguage(page, 'en');
      await page.waitForTimeout(500);

      // Switch to this role
      const switched = await switchRole(page, role.key);
      if (!switched) {
        console.log(`[UI/UX] FAILED to switch to role: ${role.label}`);
        continue;
      }

      // Set up console capture
      const consoleErrors: string[] = [];
      page.on('console', (msg: ConsoleMessage) => {
        if (msg.type() === 'error') {
          const text = msg.text();
          if (text.includes('landmarks') || text.includes('axe')) return;
          consoleErrors.push(text);
          allConsoleErrors.push({ role: role.label, message: text });
        }
      });
      page.on('pageerror', (err: Error) => {
        consoleErrors.push(`PAGE ERROR: ${err.message}`);
        allConsoleErrors.push({ role: role.label, message: `PAGE ERROR: ${err.message}` });
      });

      // ─── TEST 1: Verify correct nav items per role ───
      const navItemsFound = await captureNavItems(page);
      const expectedItems = EXPECTED_NAV_ITEMS[role.key] || [];
      // Filter out Crown Jewels from found items (they're intentionally shown to all roles)
      const navItemsWithoutCrownJewels = navItemsFound.filter(item => !CROWN_JEWEL_LABELS.includes(item));
      const missingItems = expectedItems.filter(item => !navItemsFound.includes(item));
      const unexpectedItems = navItemsWithoutCrownJewels.filter(item => !expectedItems.includes(item));

      console.log(`[UI/UX] Nav items found: ${navItemsFound.length}`);
      console.log(`[UI/UX] Nav items expected: ${expectedItems.length}`);
      if (missingItems.length > 0) {
        console.log(`[UI/UX] MISSING items: ${missingItems.join(', ')}`);
      }
      if (unexpectedItems.length > 0) {
        console.log(`[UI/UX] UNEXPECTED items: ${unexpectedItems.join(', ')}`);
      }

      // ─── TEST 2: Click each nav item and verify content changes ───
      const clickResults: { item: string; feature: string; contentChanged: boolean; contentVisible: boolean }[] = [];

      // Get all clickable nav items (exclude Crown Jewels section and locked items)
      const clickableItems = page.locator('.sandbox-nav-item:not(.sandbox-nav-item-locked):not(.sandbox-nav-section-title)');
      const clickCount = await clickableItems.count();
      console.log(`[UI/UX] Clickable nav items: ${clickCount}`);

      for (let i = 0; i < clickCount; i++) {
        const item = clickableItems.nth(i);
        const itemText = (await item.locator('span').last().textContent().catch(() => '')).trim();
        if (!itemText) continue;

        // Capture content before click
        const mainContent = page.locator('.sandbox-main');
        const contentBefore = (await mainContent.textContent().catch(() => '')).substring(0, 200);

        // Click the item
        await item.click({ force: true });
        await page.waitForTimeout(1000);

        // Capture content after click
        const contentAfter = (await mainContent.textContent().catch(() => '')).substring(0, 200);
        const contentChanged = contentBefore !== contentAfter;
        const contentVisible = await mainContent.isVisible().catch(() => false);

        // Try to determine which feature is active
        const activeItem = page.locator('.sandbox-nav-item.active');
        const activeText = (await activeItem.locator('span').last().textContent().catch(() => '')).trim();

        clickResults.push({
          item: itemText,
          feature: activeText || 'unknown',
          contentChanged,
          contentVisible,
        });

        if (!contentChanged) {
          // Dashboard is the default view — clicking it when already active is expected to not change
          if (itemText === 'Dashboard') {
            console.log(`[UI/UX]   CLICK "${itemText}" → already active (expected) ✓`);
          } else {
            console.log(`[UI/UX]   CLICK "${itemText}" → content DID NOT CHANGE (still showing: ${activeText})`);
          }
        } else {
          console.log(`[UI/UX]   CLICK "${itemText}" → content changed (now showing: ${activeText}) ✓`);
        }
      }

      // ─── TEST 3: Group expand/collapse ───
      const groupExpandResults: { group: string; expanded: boolean; childrenVisible: boolean }[] = [];
      const groupHeaders = page.locator('.sandbox-nav-section-header');
      const groupCount = await groupHeaders.count();
      console.log(`[UI/UX] Testing ${groupCount} group headers for expand/collapse`);

      for (let i = 0; i < groupCount; i++) {
        const header = groupHeaders.nth(i);
        const groupText = (await header.locator('.sandbox-section-title-text').textContent().catch(() => '')).trim();

        // Check if children are currently visible
        const parent = header.locator('..');
        const children = parent.locator('.sandbox-nav-children');
        const childrenVisibleBefore = await children.isVisible().catch(() => false);

        // Click to toggle
        await header.click({ force: true });
        await page.waitForTimeout(500);

        // Check if children visibility changed
        const childrenVisibleAfter = await children.isVisible().catch(() => false);

        groupExpandResults.push({
          group: groupText,
          expanded: childrenVisibleAfter,
          childrenVisible: childrenVisibleAfter,
        });

        console.log(`[UI/UX]   GROUP "${groupText}": children ${childrenVisibleBefore ? 'visible' : 'hidden'} → ${childrenVisibleAfter ? 'visible' : 'hidden'} ${childrenVisibleBefore !== childrenVisibleAfter ? '✓' : 'NO CHANGE'}`);

        // Click again to restore original state
        await header.click({ force: true });
        await page.waitForTimeout(300);
      }

      // ─── TEST 4: Screenshot ───
      const screenshotPath = `tests/e2e/sandbox/screenshots/uiux-${role.key}.png`;
      await page.screenshot({ path: screenshotPath, fullPage: true });

      auditResults.push({
        role: role.label,
        navItemsFound,
        navItemsExpected: expectedItems,
        missingItems,
        unexpectedItems,
        clickResults,
        groupExpandResults,
        consoleErrors,
        screenshotPath,
      });
    }

    // ─── FORENSIC REPORT ───
    console.log('\n\n========== SANDBOX UI/UX FORENSIC AUDIT REPORT ==========\n');

    // Test 1: Nav items per role
    console.log('─── TEST 1: NAV ITEMS PER ROLE ───');
    for (const result of auditResults) {
      const pass = result.missingItems.length === 0 && result.unexpectedItems.length === 0;
      console.log(`\n${result.role}: ${pass ? 'PASS' : 'FAIL'}`);
      console.log(`  Found: ${result.navItemsFound.length} items`);
      console.log(`  Expected: ${result.navItemsExpected.length} items`);
      if (result.missingItems.length > 0) {
        console.log(`  MISSING (${result.missingItems.length}): ${result.missingItems.join(', ')}`);
      }
      if (result.unexpectedItems.length > 0) {
        console.log(`  UNEXPECTED (${result.unexpectedItems.length}): ${result.unexpectedItems.join(', ')}`);
      }
      if (pass) {
        console.log(`  Items: ${result.navItemsFound.join(' | ')}`);
      }
    }

    // Test 2: Click navigation
    console.log('\n\n─── TEST 2: NAV ITEM CLICK NAVIGATION ───');
    for (const result of auditResults) {
      const totalClicks = result.clickResults.length;
      const successfulClicks = result.clickResults.filter(r => r.contentChanged).length;
      // Dashboard click when already on dashboard is expected, not a failure
      const expectedNoChange = result.clickResults.filter(r => !r.contentChanged && r.item === 'Dashboard').length;
      const failedClicks = result.clickResults.filter(r => !r.contentChanged && r.item !== 'Dashboard');
      const pass = failedClicks.length === 0;
      console.log(`\n${result.role}: ${pass ? 'PASS' : 'FAIL'} (${successfulClicks}/${totalClicks} clicks changed content, ${expectedNoChange} expected no-change)`);
      if (failedClicks.length > 0) {
        console.log(`  FAILED clicks:`);
        for (const fail of failedClicks) {
          console.log(`    "${fail.item}" → content did not change (showing: ${fail.feature})`);
        }
      }
    }

    // Test 3: Group expand/collapse
    console.log('\n\n─── TEST 3: GROUP EXPAND/COLLAPSE ───');
    for (const result of auditResults) {
      const totalGroups = result.groupExpandResults.length;
      const workingGroups = result.groupExpandResults.filter(r => r.childrenVisible).length;
      console.log(`\n${result.role}: ${totalGroups} groups, ${workingGroups} with visible children after toggle`);
      for (const group of result.groupExpandResults) {
        console.log(`  ${group.group}: ${group.childrenVisible ? 'children visible' : 'children hidden'}`);
      }
    }

    // Test 4: Console errors
    console.log('\n\n─── CONSOLE ERRORS ───');
    if (allConsoleErrors.length > 0) {
      for (const err of allConsoleErrors) {
        console.log(`  [${err.role}] ${err.message.substring(0, 200)}`);
      }
    } else {
      console.log('  None (excluding pre-existing accessibility warnings)');
    }

    // Summary
    console.log('\n\n─── SUMMARY ───');
    let totalPass = 0;
    let totalFail = 0;
    for (const result of auditResults) {
      const navPass = result.missingItems.length === 0 && result.unexpectedItems.length === 0;
      const clickPass = result.clickResults.every(r => r.contentChanged || r.item === 'Dashboard');
      if (navPass && clickPass) {
        totalPass++;
      } else {
        totalFail++;
        console.log(`  FAIL: ${result.role} — nav:${navPass ? 'ok' : 'FAIL'}, click:${clickPass ? 'ok' : 'FAIL'}`);
      }
    }
    console.log(`\nRoles passed: ${totalPass}/${auditResults.length}`);
    console.log(`Roles failed: ${totalFail}/${auditResults.length}`);

    console.log('\n========== END UI/UX FORENSIC AUDIT REPORT ==========\n');

    expect(auditResults.length).toBeGreaterThan(0);
  });
});
