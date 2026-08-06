/**
 * Sandbox Sidebar Forensic Audit v2 — Visual + Translation audit across all roles.
 *
 * Uses data-testid selectors that work regardless of active language.
 *
 * For each of the 6 sandbox roles × 4 languages:
 *   1. Switch to that role (via data-role)
 *   2. For each language, switch language (via data-locale)
 *   3. Capture all visible sidebar nav items
 *   4. Check for untranslated strings (English text in non-English locale)
 *   5. Screenshot
 *   6. Report console errors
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

const LANGUAGES = [
  { code: 'en', nativeName: 'English', label: 'English' },
  { code: 'hi', nativeName: 'हिन्दी', label: 'Hindi' },
  { code: 'ta', nativeName: 'தமிழ்', label: 'Tamil' },
  { code: 'ml', nativeName: 'മലയാളം', label: 'Malayalam' },
];

interface AuditResult {
  role: string;
  language: string;
  langCode: string;
  navItems: string[];
  untranslatedItems: string[];
  screenshotPath: string;
  sidebarVisible: boolean;
  roleLabel: string;
  langSwitchSucceeded: boolean;
}

const auditResults: AuditResult[] = [];
const allConsoleErrors: { role: string; language: string; message: string }[] = [];

// English nav item labels that indicate a missing translation
const ENGLISH_NAV_LABELS = [
  'Dashboard', 'Home', 'Directory', 'Alumni Directory',
  'Opportunities', 'Campus Placements', 'Company Jobs', 'Alumni Referrals',
  'Saved Jobs', 'Job Alerts', 'My Job Postings',
  'Company', 'Company Profile',
  'Placement', 'Companies', 'Drives', 'Outcome Evidence', 'Referral Impact', 'Audit Trail',
  'Mentorship', 'Communities', 'Events', 'Groups', 'Contributions',
  'People', 'Users', 'Invite Users', 'Activity Logs',
  'Moderation', 'Approval Inbox', 'Mentor Approvals', 'Group Moderation', 'Event Moderation',
  'Content', 'News', 'Campaigns', 'Giving Reports',
  'Analytics', 'CSV Import/Export', 'Data Verification', 'Data Tools',
  'Settings', 'Institution Settings', 'Email Templates',
  'Notification Analytics', 'Insights', 'Breach Report',
  'Security & Support', 'Support Console', 'Support Tickets',
  'Access Control', 'Crown Jewels',
  'Advanced Analytics', 'Bulk Email Campaigns', 'Custom Branding',
  'API Keys & Webhooks', 'Multi-campus Management',
  'Institute Owner', 'Admin', 'Placement Officer', 'Alumni', 'Student', 'Employer',
];

function isEnglishText(text: string): boolean {
  return /^[\x00-\x7F\s.,&/()-]+$/.test(text);
}

function isIndicText(text: string): boolean {
  // Check for Devanagari (Hindi), Tamil, or Malayalam Unicode ranges
  return /[\u0900-\u097F\u0B80-\u0BFF\u0D00-\u0D7F]/.test(text);
}

function setupConsoleCapture(page: Page, role: string, language: string) {
  page.on('console', (msg: ConsoleMessage) => {
    if (msg.type() === 'error') {
      const text = msg.text();
      if (text.includes('landmarks') || text.includes('axe')) return;
      allConsoleErrors.push({ role, language, message: text });
    }
  });

  page.on('pageerror', (err: Error) => {
    allConsoleErrors.push({ role, language, message: `PAGE ERROR: ${err.message}` });
  });
}

async function switchRole(page: Page, roleKey: string): Promise<boolean> {
  // Use data-testid selector — works regardless of language
  const roleSwitcher = page.locator('[data-testid="sandbox-role-switcher"]');
  if (!(await roleSwitcher.isVisible({ timeout: 3000 }).catch(() => false))) {
    console.log(`[Forensic]   Role switcher button not visible`);
    return false;
  }

  await roleSwitcher.click({ force: true });
  await page.waitForTimeout(500);

  // Find the role option by data-role attribute
  const roleOption = page.locator(`[data-role="${roleKey}"]`);
  const visible = await roleOption.isVisible({ timeout: 3000 }).catch(() => false);

  if (visible) {
    await roleOption.click({ force: true });
    await page.waitForTimeout(1500);
    return true;
  }

  // Close dropdown
  await page.keyboard.press('Escape');
  await page.waitForTimeout(500);
  return false;
}

async function switchLanguage(page: Page, localeCode: string): Promise<boolean> {
  // Use data-testid selector — works regardless of current language
  const langSwitcher = page.locator('[data-testid="sandbox-language-switcher"]');
  if (!(await langSwitcher.isVisible({ timeout: 3000 }).catch(() => false))) {
    console.log(`[Forensic]   Language switcher button not visible`);
    return false;
  }

  await langSwitcher.click({ force: true });
  await page.waitForTimeout(500);

  // Find the language option by data-locale attribute
  const langOption = page.locator(`[data-locale="${localeCode}"]`);
  const visible = await langOption.isVisible({ timeout: 3000 }).catch(() => false);

  if (visible) {
    await langOption.click({ force: true });
    await page.waitForTimeout(2000);
    return true;
  }

  // Close dropdown
  await page.keyboard.press('Escape');
  await page.waitForTimeout(500);
  return false;
}

async function captureNavItems(page: Page): Promise<string[]> {
  const navItems = page.locator('.sandbox-nav-item span, .sandbox-section-title-text, .sandbox-nav-section-title');
  const navCount = await navItems.count();
  const navTexts: string[] = [];
  for (let i = 0; i < navCount; i++) {
    const text = (await navItems.nth(i).textContent().catch(() => '')).trim();
    if (text && text.length > 0) {
      navTexts.push(text);
    }
  }
  return navTexts;
}

test.describe('Sandbox Sidebar Forensic Audit v2', () => {
  test.setTimeout(600000); // 10 minutes

  test('Forensic audit: all 6 roles × 4 languages', async ({ page }) => {
    // Load the sandbox
    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`, { waitUntil: 'commit' });
    await page.waitForTimeout(5000);

    // Verify sandbox loaded
    const sandboxShell = page.locator('[data-testid="sandbox-shell"]');
    await expect(sandboxShell).toBeVisible({ timeout: 15000 });
    console.log('[Forensic] Sandbox shell loaded successfully');

    for (const role of ROLES) {
      console.log(`\n[Forensic] === Testing role: ${role.label} (${role.key}) ===`);

      // Always switch to English first for consistency
      await switchLanguage(page, 'en');
      await page.waitForTimeout(500);

      // Now switch role
      const switched = await switchRole(page, role.key);
      if (!switched) {
        console.log(`[Forensic] FAILED to switch to role: ${role.label}`);
        continue;
      }
      console.log(`[Forensic] Switched to role: ${role.label}`);

      for (const lang of LANGUAGES) {
        console.log(`[Forensic]   Language: ${lang.label} (${lang.code})`);

        // Set up console capture
        setupConsoleCapture(page, role.label, lang.label);

        // Switch language
        const langSwitched = await switchLanguage(page, lang.code);
        if (!langSwitched) {
          console.log(`[Forensic]     FAILED to switch to language: ${lang.label}`);
        } else {
          console.log(`[Forensic]     Language switched successfully`);
        }

        // Capture nav items
        const navTexts = await captureNavItems(page);

        // Capture brand subtitle (role label)
        const brandSubtitle = page.locator('.sandbox-brand-subtitle');
        const subtitleText = (await brandSubtitle.textContent().catch(() => 'N/A')) || 'N/A';

        // Check for untranslated items
        const untranslatedItems: string[] = [];
        if (lang.code !== 'en' && langSwitched) {
          for (const navText of navTexts) {
            // Check if this is a known English nav label (exact match)
            if (ENGLISH_NAV_LABELS.some(en => navText === en)) {
              if (!untranslatedItems.includes(navText)) {
                untranslatedItems.push(navText);
              }
            }
            // Check if text is purely ASCII for non-English locales
            // Skip short strings, proper nouns, and acronyms
            if (isEnglishText(navText) && navText.length > 4 && !navText.match(/^(CSV|API|NRR|QBR|FC|Sandbox)/i)) {
              if (!ENGLISH_NAV_LABELS.includes(navText) && !untranslatedItems.includes(navText)) {
                untranslatedItems.push(navText);
              }
            }
          }
        }

        // Screenshot
        const screenshotPath = `tests/e2e/sandbox/screenshots/forensic-${role.key}-${lang.code}.png`;
        await page.screenshot({ path: screenshotPath, fullPage: false });

        const result: AuditResult = {
          role: role.label,
          language: lang.label,
          langCode: lang.code,
          navItems: navTexts,
          untranslatedItems,
          screenshotPath,
          sidebarVisible: navTexts.length > 0,
          roleLabel: subtitleText,
          langSwitchSucceeded: langSwitched,
        };
        auditResults.push(result);

        console.log(`[Forensic]     Nav items: ${navTexts.length}`);
        console.log(`[Forensic]     Role label: ${subtitleText}`);
        console.log(`[Forensic]     Untranslated: ${untranslatedItems.length}`);
        if (untranslatedItems.length > 0) {
          console.log(`[Forensic]     Untranslated: ${untranslatedItems.join(', ')}`);
        }
        console.log(`[Forensic]     Screenshot: ${screenshotPath}`);
      }
    }

    // ─── FORENSIC REPORT ───
    console.log('\n\n========== SANDBOX SIDEBAR FORENSIC AUDIT REPORT v2 ==========\n');
    console.log(`Total role×language combinations audited: ${auditResults.length}`);
    console.log(`Total console errors captured: ${allConsoleErrors.length}\n`);

    // Language switch success report
    console.log('─── LANGUAGE SWITCH SUCCESS REPORT ───');
    for (const lang of LANGUAGES) {
      const results = auditResults.filter(r => r.langCode === lang.code);
      const succeeded = results.filter(r => r.langSwitchSucceeded).length;
      const failed = results.filter(r => !r.langSwitchSucceeded).length;
      console.log(`  ${lang.label} (${lang.code}): ${succeeded} succeeded, ${failed} failed`);
    }

    // Per-role summary (English)
    console.log('\n─── PER-ROLE SIDEBAR ITEMS (English) ───');
    for (const role of ROLES) {
      const enResult = auditResults.find(r => r.role === role.label && r.langCode === 'en');
      if (enResult) {
        console.log(`\n${role.label} (${role.key}):`);
        console.log(`  Role label: ${enResult.roleLabel}`);
        console.log(`  Nav items (${enResult.navItems.length}):`);
        for (const item of enResult.navItems) {
          console.log(`    - ${item}`);
        }
      }
    }

    // Translation coverage report (only for successful language switches)
    console.log('\n\n─── TRANSLATION COVERAGE REPORT ───');
    for (const role of ROLES) {
      console.log(`\n${role.label}:`);
      for (const lang of LANGUAGES) {
        if (lang.code === 'en') continue;
        const result = auditResults.find(r => r.role === role.label && r.langCode === lang.code);
        if (result) {
          if (!result.langSwitchSucceeded) {
            console.log(`  ${lang.label} (${lang.code}): SWITCH FAILED — cannot assess`);
            continue;
          }
          const total = result.navItems.length;
          const untranslated = result.untranslatedItems.length;
          const translated = total - untranslated;
          const coverage = total > 0 ? Math.round((translated / total) * 100) : 0;
          const status = coverage === 100 ? 'FULL' : coverage >= 80 ? 'PARTIAL' : 'POOR';
          console.log(`  ${lang.label} (${lang.code}): ${translated}/${total} translated (${coverage}%) ${status}`);
          if (untranslated > 0) {
            console.log(`    Missing: ${result.untranslatedItems.join(', ')}`);
          }
        }
      }
    }

    // Role label translation report
    console.log('\n\n─── ROLE LABEL TRANSLATION ───');
    for (const role of ROLES) {
      console.log(`\n${role.label}:`);
      for (const lang of LANGUAGES) {
        const result = auditResults.find(r => r.role === role.label && r.langCode === lang.code);
        if (result) {
          if (!result.langSwitchSucceeded && lang.code !== 'en') {
            console.log(`  ${lang.label}: SWITCH FAILED — "${result.roleLabel}"`);
            continue;
          }
          const isTranslated = lang.code === 'en' || !isEnglishText(result.roleLabel);
          const status = isTranslated ? 'OK' : 'UNTRANSLATED';
          console.log(`  ${lang.label}: "${result.roleLabel}" ${status}`);
        }
      }
    }

    // Per-language nav items sample (for visual cross-check)
    console.log('\n\n─── HINDI NAV ITEMS SAMPLE (Institute Owner) ───');
    const hiSample = auditResults.find(r => r.role === 'Institute Owner' && r.langCode === 'hi');
    if (hiSample) {
      console.log(`  Switch succeeded: ${hiSample.langSwitchSucceeded}`);
      for (const item of hiSample.navItems) {
        const isHindi = isIndicText(item);
        console.log(`    ${isHindi ? 'HI' : 'EN'}: ${item}`);
      }
    }

    console.log('\n\n─── TAMIL NAV ITEMS SAMPLE (Institute Owner) ───');
    const taSample = auditResults.find(r => r.role === 'Institute Owner' && r.langCode === 'ta');
    if (taSample) {
      console.log(`  Switch succeeded: ${taSample.langSwitchSucceeded}`);
      for (const item of taSample.navItems) {
        const isTamil = /[\u0B80-\u0BFF]/.test(item);
        const isHindi = /[\u0900-\u097F]/.test(item);
        const tag = isTamil ? 'TA' : isHindi ? 'HI(!)' : 'EN';
        console.log(`    ${tag}: ${item}`);
      }
    }

    console.log('\n\n─── MALAYALAM NAV ITEMS SAMPLE (Institute Owner) ───');
    const mlSample = auditResults.find(r => r.role === 'Institute Owner' && r.langCode === 'ml');
    if (mlSample) {
      console.log(`  Switch succeeded: ${mlSample.langSwitchSucceeded}`);
      for (const item of mlSample.navItems) {
        const isMalayalam = /[\u0D00-\u0D7F]/.test(item);
        const isHindi = /[\u0900-\u097F]/.test(item);
        const tag = isMalayalam ? 'ML' : isHindi ? 'HI(!)' : 'EN';
        console.log(`    ${tag}: ${item}`);
      }
    }

    // Console errors report
    console.log('\n\n─── CONSOLE ERRORS ───');
    if (allConsoleErrors.length > 0) {
      for (const err of allConsoleErrors) {
        console.log(`  [${err.role}/${err.language}] ${err.message.substring(0, 200)}`);
      }
    } else {
      console.log('  None (excluding pre-existing accessibility warnings)');
    }

    console.log('\n========== END FORENSIC AUDIT REPORT v2 ==========\n');

    expect(auditResults.length).toBeGreaterThan(0);
  });
});
