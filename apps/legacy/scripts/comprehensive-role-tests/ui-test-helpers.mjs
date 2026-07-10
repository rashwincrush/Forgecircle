/**
 * ForgeCircle UI Test Helpers
 * 
 * Simulates manual testers navigating the application screen by screen.
 * Each test function logs in, navigates to pages, interacts with UI elements,
 * and verifies behavior — exactly like a human tester would.
 */

import { chromium } from 'playwright';

const BASE_URL = 'http://localhost:3010';
const SUPABASE_URL = 'https://sjksibkuxvduuuvakwqx.supabase.co';
const TEST_PASSWORD = 'ForgeCircleTest2026!';

export const TEST_ACCOUNTS = {
  super_admin_1: { email: 'sa1.test@forgecircle.in', label: 'Super Admin Forward (Tester 1)', persona: 'Priya - Senior QA Lead' },
  super_admin_2: { email: 'sa2.test@forgecircle.in', label: 'Super Admin Reverse (Tester 2)', persona: 'Rahul - Security-Focused Tester' },
  admin_1: { email: 'ad1.test@forgecircle.in', label: 'Admin Forward (Tester 3)', persona: 'Sneha - Business Logic Tester' },
  admin_2: { email: 'ad2.test@forgecircle.in', label: 'Admin Reverse (Tester 4)', persona: 'Vikram - Edge Case Tester' },
  alumni_1: { email: 'al1.test@forgecircle.in', label: 'Alumni Forward (Tester 5)', persona: 'Anita - UX-Focused Tester' },
  alumni_2: { email: 'al2.test@forgecircle.in', label: 'Alumni Reverse (Tester 6)', persona: 'Karthik - Permission Boundary Tester' },
  student_1: { email: 'st1.test@forgecircle.in', label: 'Student Forward (Tester 7)', persona: 'Deepa - Student Journey Tester' },
  student_2: { email: 'st2.test@forgecircle.in', label: 'Student Reverse (Tester 8)', persona: 'Arjun - Adversarial Tester' },
  employer_1: { email: 'em1.test@forgecircle.in', label: 'Employer Forward (Tester 9)', persona: 'Meera - Employer Workflow Tester' },
  employer_2: { email: 'em2.test@forgecircle.in', label: 'Employer Reverse (Tester 10)', persona: 'Sanjay - Cross-Role Access Tester' },
  placement_1: { email: 'po1.test@forgecircle.in', label: 'Placement Forward (Tester 11)', persona: 'Lakshmi - Placement Process Tester' },
  placement_2: { email: 'po2.test@forgecircle.in', label: 'Placement Reverse (Tester 12)', persona: 'Vivek - Isolation Boundary Tester' },
  tenant_admin: { email: 'connect@forgeash.in', label: 'Tenant Admin (Tester 13)', persona: 'Ashwin - Tenant Management Tester' },
};

// Global results store
const allResults = [];
const uiUxIssues = []; // Separate list for UI/UX issues to fix later
let currentPhase = '';
let currentTester = '';

export function setPhase(phase) {
  currentPhase = phase;
}

export function setTester(tester) {
  currentTester = tester;
}

export function getResults() {
  return allResults;
}

export function getUiUxIssues() {
  return uiUxIssues;
}

export function log(testName, status, details = '', screenshots = []) {
  const entry = {
    phase: currentPhase,
    tester: currentTester,
    test: testName,
    status, // PASS, FAIL, BLOCKED, WARN, INFO
    details,
    screenshots,
    timestamp: new Date().toISOString(),
  };
  allResults.push(entry);
  const icon = {
    PASS: '[PASS]', FAIL: '[FAIL]', BLOCKED: '[BLOCK]', WARN: '[WARN]', INFO: '[INFO]'
  }[status] || '[????]';
  console.log(`${icon} ${testName}${details ? ' — ' + details : ''}`);
}

/**
 * Log a UI/UX issue for later fixing.
 * These are collected during testing and fixed in a dedicated phase.
 * 
 * @param {string} page - Page/route where issue was found
 * @param {string} severity - P0 (broken), P1 (usability blocker), P2 (polish), P3 (nice-to-have)
 * @param {string} category - layout, styling, accessibility, labeling, interaction, error-handling, responsive, consistency
 * @param {string} description - What the issue is
 * @param {string} expected - What should happen
 * @param {string} actual - What actually happens
 * @param {string} screenshotPath - Optional screenshot path
 */
export function logUiUxIssue(page, severity, category, description, expected, actual, screenshotPath = null) {
  const issue = {
    id: `UIUX-${uiUxIssues.length + 1}`,
    phase: currentPhase,
    tester: currentTester,
    page,
    severity,
    category,
    description,
    expected,
    actual,
    screenshot: screenshotPath,
    timestamp: new Date().toISOString(),
    status: 'open', // open, fixed, wontfix
  };
  uiUxIssues.push(issue);
  console.log(`[UIUX-${issue.id}] ${severity} | ${category} | ${page} | ${description}`);
}

/**
 * Human-lens UI/UX checker — inspects a page for common UI/UX issues.
 * Called after each page loads during testing.
 */
export async function inspectPageUiUx(page, pageName, path) {
  const issues = [];
  
  try {
    // 1. Check for empty states with no message
    const emptyContainers = await page.locator('main:empty, [role="main"]:empty, .empty-state:not(:has(*))').count();
    if (emptyContainers > 0) {
      logUiUxIssue(path, 'P2', 'error-handling', 
        `${pageName}: Empty container with no empty-state message`,
        'Should show a friendly empty state message (e.g., "No items found")',
        'Blank area with no content or guidance');
    }
    
    // 2. Check for loading states that are stuck
    const spinners = await page.locator('.spinner, .loading, [role="progressbar"], .animate-spin').count();
    const pageContent = await page.locator('main, [role="main"], .main-content').first().textContent().catch(() => '');
    if (spinners > 0 && pageContent.trim().length < 10) {
      // Wait a bit and recheck
      await page.waitForTimeout(2000);
      const stillSpinning = await page.locator('.spinner, .loading, [role="progressbar"], .animate-spin').count();
      if (stillSpinning > 0) {
        logUiUxIssue(path, 'P1', 'interaction',
          `${pageName}: Loading spinner stuck for 2+ seconds`,
          'Content should load within 2 seconds or show a skeleton',
          'Spinner still showing after 2 seconds');
      }
    }
    
    // 3. Check for buttons/links with no accessible label
    const unlabeledButtons = await page.locator('button:not(:has-text("")):empty, a:not(:has-text("")):empty, button[aria-label=""], a[aria-label=""]').count();
    if (unlabeledButtons > 0) {
      logUiUxIssue(path, 'P1', 'accessibility',
        `${pageName}: ${unlabeledButtons} buttons/links without accessible labels`,
        'All interactive elements should have text or aria-label',
        `${unlabeledButtons} elements have no accessible name`);
    }
    
    // 4. Check for images without alt text
    const imagesWithoutAlt = await page.locator('img:not([alt])').count();
    if (imagesWithoutAlt > 0) {
      logUiUxIssue(path, 'P2', 'accessibility',
        `${pageName}: ${imagesWithoutAlt} images without alt text`,
        'All images should have alt attributes',
        `${imagesWithoutAlt} images missing alt`);
    }
    
    // 5. Check for form inputs without labels
    const inputsWithoutLabel = await page.locator('input:not([aria-label]):not([placeholder])').count();
    if (inputsWithoutLabel > 0) {
      logUiUxIssue(path, 'P2', 'accessibility',
        `${pageName}: ${inputsWithoutLabel} inputs without label or placeholder`,
        'All inputs should have associated labels',
        `${inputsWithoutLabel} inputs lack labels`);
    }
    
    // 6. Check for horizontal scroll (responsive issue)
    const hasHorizontalScroll = await page.evaluate(() => {
      return document.documentElement.scrollWidth > document.documentElement.clientWidth;
    });
    if (hasHorizontalScroll) {
      logUiUxIssue(path, 'P2', 'responsive',
        `${pageName}: Page has horizontal scrollbar`,
        'Page should fit within viewport width',
        'Content overflows horizontally');
    }
    
    // 7. Check for color contrast issues (basic check — text on white background)
    const lowContrastText = await page.evaluate(() => {
      const elements = document.querySelectorAll('p, span, div, label, button, a');
      let issues = 0;
      for (const el of elements) {
        const style = window.getComputedStyle(el);
        const color = style.color;
        const bg = style.backgroundColor;
        // Very basic check for light gray text
        if (color === 'rgb(200, 200, 200)' || color === 'rgb(190, 190, 190)') {
          issues++;
          if (issues > 3) break;
        }
      }
      return issues;
    });
    if (lowContrastText > 3) {
      logUiUxIssue(path, 'P2', 'styling',
        `${pageName}: Potential low contrast text detected`,
        'Text should meet WCAG AA contrast ratio (4.5:1)',
        `${lowContrastText} elements with potentially low contrast`);
    }
    
    // 8. Check for broken images
    const brokenImages = await page.evaluate(() => {
      const imgs = document.querySelectorAll('img');
      let broken = 0;
      for (const img of imgs) {
        if (img.complete && img.naturalWidth === 0) broken++;
      }
      return broken;
    });
    if (brokenImages > 0) {
      logUiUxIssue(path, 'P2', 'styling',
        `${pageName}: ${brokenImages} broken images`,
        'All images should load correctly',
        `${brokenImages} images failed to load`);
    }
    
    // 9. Check for overlapping elements (basic z-index check)
    const overlappingElements = await page.evaluate(() => {
      const fixedElements = document.querySelectorAll('[style*="position: fixed"], [style*="position:fixed"]');
      return fixedElements.length;
    });
    // This is just informational — not necessarily an issue
    
    // 10. Check for missing page title
    const title = await page.title();
    if (!title || title === '' || title === 'Untitled') {
      logUiUxIssue(path, 'P2', 'labeling',
        `${pageName}: Missing or empty page title`,
        'Page should have a descriptive title',
        `Title is "${title}"`);
    }
    
    // 11. Check for error messages that are technical/unfriendly
    const errorTexts = await page.evaluate(() => {
      const errors = document.querySelectorAll('.error, [role="alert"], .text-red-500, .text-danger');
      const technicalErrors = [];
      for (const el of errors) {
        const text = el.textContent || '';
        if (text.includes('undefined') || text.includes('null') || text.includes('[object') || text.includes('TypeError')) {
          technicalErrors.push(text.substring(0, 100));
        }
      }
      return technicalErrors;
    });
    for (const errText of errorTexts) {
      logUiUxIssue(path, 'P1', 'error-handling',
        `${pageName}: Technical error shown to user: "${errText}"`,
        'Should show user-friendly error message',
        `Raw technical error: ${errText}`);
    }
    
    // 12. Check for buttons that are too small (touch target)
    const smallButtons = await page.evaluate(() => {
      const buttons = document.querySelectorAll('button, a[role="button"], [role="button"]');
      let small = 0;
      for (const btn of buttons) {
        const rect = btn.getBoundingClientRect();
        if (rect.height > 0 && rect.height < 32) small++;
      }
      return small;
    });
    if (smallButtons > 5) {
      logUiUxIssue(path, 'P3', 'accessibility',
        `${pageName}: ${smallButtons} buttons smaller than 32px (touch target)`,
        'Buttons should be at least 44x44px for touch targets',
        `${smallButtons} buttons below 32px height`);
    }
    
  } catch (e) {
    // UI inspection errors are non-fatal
    console.log(`  [UIUX] Inspection error for ${pageName}: ${e.message}`);
  }
}

export async function launchBrowser(headless = true) {
  const browser = await chromium.launch({ headless });
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    locale: 'en-US',
    timezoneId: 'Asia/Kolkata',
  });
  return { browser, context };
}

export async function newPage(context) {
  const page = await context.newPage();
  
  // Capture console errors
  const consoleErrors = [];
  page.on('console', msg => {
    if (msg.type() === 'error') {
      consoleErrors.push(msg.text());
    }
  });
  
  // Capture page errors (uncaught exceptions)
  const pageErrors = [];
  page.on('pageerror', error => {
    pageErrors.push(error.message);
  });
  
  page._consoleErrors = consoleErrors;
  page._pageErrors = pageErrors;
  
  return page;
}

export async function getConsoleErrors(page) {
  return page._consoleErrors || [];
}

export async function getPageErrors(page) {
  return page._pageErrors || [];
}

export async function clearErrors(page) {
  if (page._consoleErrors) page._consoleErrors.length = 0;
  if (page._pageErrors) page._pageErrors.length = 0;
}

export async function screenshot(page, name) {
  const filename = `screenshots/${name.replace(/[^a-zA-Z0-9]/g, '_')}_${Date.now()}.png`;
  await page.screenshot({ path: filename, fullPage: false });
  return filename;
}

export async function login(page, accountKey) {
  const account = TEST_ACCOUNTS[accountKey];
  if (!account) throw new Error(`Unknown account: ${accountKey}`);
  
  console.log(`\n--- ${account.persona} logging in as ${account.email} ---`);
  
  // Navigate to login page
  await page.goto(`${BASE_URL}/login`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(1500);
  
  // Check if already logged in (redirect away from login)
  const url = page.url();
  if (!url.includes('/login')) {
    // Already logged in from a previous session — sign out first
    console.log('  Already logged in, signing out first...');
    await page.goto(`${BASE_URL}/`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(1000);
    
    // Try to find and click logout
    const logoutBtn = await page.locator('[data-testid="logout"], button:has-text("Sign Out"), button:has-text("Logout"), button:has-text("Log Out")').first();
    if (await logoutBtn.isVisible().catch(() => false)) {
      await logoutBtn.click();
      await page.waitForTimeout(1500);
    }
    
    // Clear localStorage
    await page.evaluate(() => {
      localStorage.clear();
      sessionStorage.clear();
    });
    
    await page.goto(`${BASE_URL}/login`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(1500);
  }
  
  // Fill login form
  const emailInput = page.locator('input[type="email"], input[name="email"], input[placeholder*="mail" i]').first();
  const passwordInput = page.locator('input[type="password"], input[name="password"]').first();
  
  await emailInput.waitFor({ state: 'visible', timeout: 10000 });
  await emailInput.fill(account.email);
  await passwordInput.fill(TEST_PASSWORD);
  
  // Click sign in button
  const signInBtn = page.locator('button[type="submit"], button:has-text("Sign In"), button:has-text("Log In"), button:has-text("Login")').first();
  await signInBtn.click();
  
  // Wait for navigation — login + post-login checks can take up to 8s
  await page.waitForTimeout(6000);
  
  // Check if we navigated away from login
  const postLoginUrl = page.url();
  const loginSuccess = !postLoginUrl.includes('/login');
  
  if (loginSuccess) {
    // Dismiss cookie consent banner if present (it blocks clicks on other elements)
    const cookieBtn = page.locator('button:has-text("Accept"), button:has-text("Got it"), button:has-text("OK"), button:has-text("I agree"), #cookie-accept').first();
    if (await cookieBtn.isVisible({ timeout: 2000 }).catch(() => false)) {
      await cookieBtn.click().catch(() => {});
      await page.waitForTimeout(500);
    }
    
    // If redirected to onboarding, navigate to dashboard
    if (postLoginUrl.includes('/onboarding')) {
      log(`Login as ${account.label}`, 'PASS', `Navigated to onboarding — redirecting to dashboard`);
      await page.goto(`${BASE_URL}/dashboard`, { waitUntil: 'networkidle' });
      await page.waitForTimeout(2000);
    } else {
      log(`Login as ${account.label}`, 'PASS', `Navigated to ${postLoginUrl}`);
    }
  } else {
    // Check for error messages
    const errorText = await page.locator('.error, [role="alert"], .text-red-500, .text-danger').first().textContent().catch(() => 'No error message found');
    log(`Login as ${account.label}`, 'FAIL', `Still on login page. Error: ${errorText}`);
  }
  
  return loginSuccess;
}

export async function logout(page) {
  // Navigate to home
  await page.goto(`${BASE_URL}/`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(1000);
  
  // Dismiss cookie consent banner if present
  const cookieAccept = page.locator('button:has-text("Accept"), button:has-text("Got it"), button:has-text("OK"), button:has-text("I agree")').first();
  if (await cookieAccept.isVisible({ timeout: 2000 }).catch(() => false)) {
    await cookieAccept.click().catch(() => {});
    await page.waitForTimeout(500);
  }
  
  // Try various logout methods — use data-testid first
  const logoutSelectors = [
    '[data-testid="desktop-logout-button"]',
    '[data-testid="logout"]',
    'button:has-text("Sign Out")',
    'button:has-text("Logout")',
    'button:has-text("Log Out")',
    'a:has-text("Sign Out")',
    'a:has-text("Logout")',
  ];
  
  for (const sel of logoutSelectors) {
    const btn = page.locator(sel).first();
    if (await btn.isVisible({ timeout: 2000 }).catch(() => false)) {
      // Force click to bypass any overlay
      await btn.click({ force: true }).catch(() => {});
      await page.waitForTimeout(2000);
      break;
    }
  }
  
  // Clear storage regardless
  await page.evaluate(() => {
    localStorage.clear();
    sessionStorage.clear();
  });
  
  await page.waitForTimeout(500);
}

export async function navigateTo(page, path) {
  await page.goto(`${BASE_URL}${path}`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(2000);
  return page.url();
}

export async function checkPageLoads(page, path, pageName) {
  const url = await navigateTo(page, path);
  const currentUrl = page.url();
  
  // Check for redirect (e.g., redirected to login or dashboard)
  const redirected = currentUrl !== `${BASE_URL}${path}` && !currentUrl.includes(path);
  
  // Check for error states
  const errorElements = await page.locator('.error-page, [data-testid="error"], .text-danger:visible').count();
  const has404 = await page.locator('text=404, text=Not Found, text=Page not found').count() > 0;
  const has403 = await page.locator('text=403, text=Forbidden, text=Access Denied, text=Unauthorized').count() > 0;
  
  // Check for console errors
  const consoleErrs = await getConsoleErrors(page);
  const pageErrs = await getPageErrors(page);
  
  if (has403) {
    log(`Page: ${pageName} (${path})`, 'BLOCKED', `Access denied — redirected to ${currentUrl}`);
    return { loaded: false, redirected: true, url: currentUrl, reason: '403' };
  } else if (has404) {
    log(`Page: ${pageName} (${path})`, 'FAIL', `Page not found`);
    return { loaded: false, redirected: false, url: currentUrl, reason: '404' };
  } else if (redirected && currentUrl.includes('/login')) {
    log(`Page: ${pageName} (${path})`, 'BLOCKED', `Redirected to login — not authenticated`);
    return { loaded: false, redirected: true, url: currentUrl, reason: 'login_redirect' };
  } else if (redirected) {
    log(`Page: ${pageName} (${path})`, 'WARN', `Redirected to ${currentUrl}`);
    return { loaded: false, redirected: true, url: currentUrl, reason: 'redirect' };
  } else if (pageErrs.length > 0) {
    log(`Page: ${pageName} (${path})`, 'FAIL', `Page errors: ${pageErrs.join('; ')}`);
    return { loaded: false, redirected: false, url: currentUrl, reason: 'page_error' };
  } else {
    log(`Page: ${pageName} (${path})`, 'PASS', `Loaded successfully`);
    // Run UI/UX inspection on successfully loaded pages
    await inspectPageUiUx(page, pageName, path);
    return { loaded: true, redirected: false, url: currentUrl, reason: null };
  }
}

export async function checkElementVisible(page, selector, elementName) {
  try {
    const el = page.locator(selector).first();
    const visible = await el.isVisible({ timeout: 5000 });
    if (visible) {
      log(`Element: ${elementName}`, 'PASS', `Visible at ${selector}`);
      return true;
    } else {
      log(`Element: ${elementName}`, 'FAIL', `Not visible at ${selector}`);
      return false;
    }
  } catch (e) {
    log(`Element: ${elementName}`, 'FAIL', `Not found at ${selector}: ${e.message}`);
    return false;
  }
}

export async function checkTextPresent(page, text, context = '') {
  try {
    const found = await page.locator(`text=${text}`).first().isVisible({ timeout: 3000 });
    if (found) {
      log(`Text: "${text}" ${context ? 'in ' + context : ''}`, 'PASS', 'Found');
      return true;
    } else {
      log(`Text: "${text}" ${context ? 'in ' + context : ''}`, 'FAIL', 'Not found');
      return false;
    }
  } catch (e) {
    log(`Text: "${text}" ${context ? 'in ' + context : ''}`, 'FAIL', 'Not found');
    return false;
  }
}

export async function checkSidebarItems(page, expectedItems) {
  const sidebar = page.locator('nav, [data-testid="desktop-main-nav"], .app-v2-sidebar-nav').first();
  if (!(await sidebar.isVisible().catch(() => false))) {
    log('Sidebar', 'FAIL', 'Sidebar not visible');
    return;
  }
  
  // Expand all collapsed groups first
  const groupHeaders = sidebar.locator('.app-v2-nav-group-header, [role="button"][aria-expanded="false"]');
  const groupCount = await groupHeaders.count();
  for (let i = 0; i < groupCount; i++) {
    await groupHeaders.nth(i).click().catch(() => {});
    await page.waitForTimeout(200);
  }
  await page.waitForTimeout(500);
  
  for (const item of expectedItems) {
    // Check by text content and data-testid
    const link = sidebar.locator(`a:has-text("${item}"), a[data-testid*="${item.toLowerCase().replace(/\s+/g, '-')}"], button:has-text("${item}")`).first();
    const visible = await link.isVisible().catch(() => false);
    if (visible) {
      log(`Sidebar: ${item}`, 'PASS', 'Visible');
    } else {
      log(`Sidebar: ${item}`, 'FAIL', 'Not found in sidebar');
    }
  }
}

export async function fillForm(page, fields) {
  for (const [selector, value] of Object.entries(fields)) {
    const input = page.locator(selector).first();
    if (await input.isVisible().catch(() => false)) {
      await input.fill(value);
      log(`Form fill: ${selector}`, 'PASS', `Filled with "${value}"`);
    } else {
      log(`Form fill: ${selector}`, 'FAIL', 'Input not found');
    }
  }
}

export async function clickButton(page, text, options = {}) {
  const btn = page.locator(`button:has-text("${text}"), a:has-text("${text}"), [role="button"]:has-text("${text}")`).first();
  if (await btn.isVisible({ timeout: options.timeout || 5000 }).catch(() => false)) {
    await btn.click();
    await page.waitForTimeout(options.waitAfter || 1500);
    log(`Click: ${text}`, 'PASS', 'Clicked successfully');
    return true;
  } else {
    log(`Click: ${text}`, 'FAIL', 'Button not found');
    return false;
  }
}

export async function checkNoConsoleErrors(page, context = '') {
  const errors = await getConsoleErrors(page);
  const pageErrs = await getPageErrors(page);
  
  if (errors.length === 0 && pageErrs.length === 0) {
    log(`No console errors ${context}`, 'PASS', 'Clean console');
    return true;
  } else {
    log(`No console errors ${context}`, 'WARN', `${errors.length} console errors, ${pageErrs.length} page errors`);
    for (const err of errors.slice(0, 3)) {
      log(`  Console error`, 'INFO', err.substring(0, 200));
    }
    for (const err of pageErrs.slice(0, 3)) {
      log(`  Page error`, 'INFO', err.substring(0, 200));
    }
    return false;
  }
}

export async function closeBrowser(browser) {
  if (browser) {
    await browser.close();
  }
}

export async function printFinalSummary() {
  const passed = allResults.filter(r => r.status === 'PASS').length;
  const failed = allResults.filter(r => r.status === 'FAIL').length;
  const blocked = allResults.filter(r => r.status === 'BLOCKED').length;
  const warnings = allResults.filter(r => r.status === 'WARN').length;
  const info = allResults.filter(r => r.status === 'INFO').length;
  
  console.log('\n' + '='.repeat(90));
  console.log('FORGECIRCLE COMPREHENSIVE UI TEST SUMMARY');
  console.log('='.repeat(90));
  console.log(`Total: ${allResults.length} | PASS: ${passed} | FAIL: ${failed} | BLOCKED: ${blocked} | WARN: ${warnings} | INFO: ${info}`);
  console.log('='.repeat(90));
  
  // Group by phase
  const phases = [...new Set(allResults.map(r => r.phase))];
  for (const phase of phases) {
    const phaseResults = allResults.filter(r => r.phase === phase);
    const pPass = phaseResults.filter(r => r.status === 'PASS').length;
    const pFail = phaseResults.filter(r => r.status === 'FAIL').length;
    const pBlock = phaseResults.filter(r => r.status === 'BLOCKED').length;
    const pWarn = phaseResults.filter(r => r.status === 'WARN').length;
    console.log(`\n${phase}: ${phaseResults.length} tests | PASS: ${pPass} | FAIL: ${pFail} | BLOCKED: ${pBlock} | WARN: ${pWarn}`);
    
    // Show failures and blocks
    const issues = phaseResults.filter(r => r.status === 'FAIL' || r.status === 'BLOCKED');
    for (const issue of issues) {
      console.log(`  [${issue.status}] ${issue.test} — ${issue.details}`);
    }
  }
  
  // === UI/UX Issues Summary ===
  if (uiUxIssues.length > 0) {
    console.log('\n' + '='.repeat(90));
    console.log('UI/UX ISSUES COLLECTED FOR FIXING');
    console.log('='.repeat(90));
    
    const bySeverity = { P0: [], P1: [], P2: [], P3: [] };
    for (const issue of uiUxIssues) {
      if (bySeverity[issue.severity]) bySeverity[issue.severity].push(issue);
    }
    
    console.log(`\nP0 (Broken): ${bySeverity.P0.length} | P1 (Usability): ${bySeverity.P1.length} | P2 (Polish): ${bySeverity.P2.length} | P3 (Nice-to-have): ${bySeverity.P3.length}`);
    
    for (const severity of ['P0', 'P1', 'P2', 'P3']) {
      if (bySeverity[severity].length === 0) continue;
      console.log(`\n--- ${severity} Issues ---`);
      for (const issue of bySeverity[severity]) {
        console.log(`  ${issue.id} | ${issue.category} | ${issue.page}`);
        console.log(`    Issue: ${issue.description}`);
        console.log(`    Expected: ${issue.expected}`);
        console.log(`    Actual: ${issue.actual}`);
      }
    }
    
    console.log('\n' + '='.repeat(90));
  } else {
    console.log('\nNo UI/UX issues collected.\n');
  }
  
  return { passed, failed, blocked, warnings, info, total: allResults.length, uiUxIssues: uiUxIssues };
}
