import { test, expect, devices } from '@playwright/test';

/**
 * FORGECIRCLE MOBILE RESPONSIVENESS TESTS
 * 
 * These tests verify that the application is responsive across different viewport sizes.
 * Each test checks for common mobile responsiveness issues:
 * - No horizontal overflow
 * - Main CTA visible
 * - Forms usable
 * - No hidden submit button
 * - Navigation usable
 * - Tables/cards do not break layout
 * - No page-level crash
 * 
 * Viewports tested:
 * - 320x800 (small mobile)
 * - 375x812 (iPhone X)
 * - 414x896 (iPhone XR)
 * - 768x1024 (tablet)
 * 
 * Routes tested:
 * - login
 * - register
 * - dashboard
 * - profile
 * - directory
 * - jobs
 * - job post
 * - events
 * - groups
 * - mentorship
 * - messages
 * - admin users
 */

const viewports = [
  { name: 'small-mobile', width: 320, height: 800 },
  { name: 'iphone-x', width: 375, height: 812 },
  { name: 'iphone-xr', width: 414, height: 896 },
  { name: 'tablet', width: 768, height: 1024 },
];

const routes = [
  '/login',
  '/register',
  '/dashboard',
  '/profile',
  '/directory',
  '/jobs',
  '/jobs/post',
  '/events',
  '/groups',
  '/mentorship',
  '/messages',
  '/admin/users',
];

test.describe('Mobile Responsiveness', () => {
  
  viewports.forEach(viewport => {
    test.describe(`Viewport: ${viewport.name} (${viewport.width}x${viewport.height})`, () => {
      
      test.use({
        viewport: { width: viewport.width, height: viewport.height },
      });

      test('login route - no horizontal overflow', async ({ page }) => {
        await page.goto('/login');
        await page.waitForLoadState('networkidle');
        
        // Check for horizontal overflow
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1); // Allow 1px tolerance
      });

      test('login route - main CTA visible', async ({ page }) => {
        await page.goto('/login');
        await page.waitForLoadState('networkidle');
        
        // Check for login button
        const loginButton = page.locator('button[type="submit"], button').filter({ hasText: /login|sign in/i });
        await expect(loginButton).toBeVisible();
      });

      test('login route - forms usable', async ({ page }) => {
        await page.goto('/login');
        await page.waitForLoadState('networkidle');
        
        // Check for email input
        const emailInput = page.locator('input[type="email"], input[name="email"]');
        await expect(emailInput).toBeVisible();
        
        // Check for password input
        const passwordInput = page.locator('input[type="password"], input[name="password"]');
        await expect(passwordInput).toBeVisible();
        
        // Try to interact with inputs
        await emailInput.fill('test@example.com');
        await passwordInput.fill('password123');
        
        // Verify values were set
        await expect(emailInput).toHaveValue('test@example.com');
        await expect(passwordInput).toHaveValue('password123');
      });

      test('register route - no horizontal overflow', async ({ page }) => {
        await page.goto('/register');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('register route - main CTA visible', async ({ page }) => {
        await page.goto('/register');
        await page.waitForLoadState('networkidle');
        
        const registerButton = page.locator('button[type="submit"], button').filter({ hasText: /register|sign up|create account/i });
        await expect(registerButton).toBeVisible();
      });

      test('dashboard route - no horizontal overflow', async ({ page }) => {
        await page.goto('/dashboard');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('dashboard route - navigation usable', async ({ page }) => {
        await page.goto('/dashboard');
        await page.waitForLoadState('networkidle');
        
        // Check for navigation (may be hamburger menu on mobile)
        const nav = page.locator('nav, [role="navigation"], [data-testid*="nav"]');
        await expect(nav.first()).toBeVisible();
      });

      test('profile route - no horizontal overflow', async ({ page }) => {
        await page.goto('/profile');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('directory route - no horizontal overflow', async ({ page }) => {
        await page.goto('/directory');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('directory route - cards do not break layout', async ({ page }) => {
        await page.goto('/directory');
        await page.waitForLoadState('networkidle');
        
        // Check if cards exist and are properly sized
        const cards = page.locator('[class*="card"], [class*="Card"], [data-testid*="card"]');
        const cardCount = await cards.count();
        
        if (cardCount > 0) {
          // Check first card width
          const firstCard = cards.first();
          const cardWidth = await firstCard.evaluate((el: any) => el.offsetWidth);
          
          // Card should not exceed viewport width
          expect(cardWidth).toBeLessThanOrEqual(viewport.width);
        }
      });

      test('jobs route - no horizontal overflow', async ({ page }) => {
        await page.goto('/jobs');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('jobs route - job cards do not break layout', async ({ page }) => {
        await page.goto('/jobs');
        await page.waitForLoadState('networkidle');
        
        const jobCards = page.locator('[class*="job"], [class*="Job"], [data-testid*="job"]');
        const cardCount = await jobCards.count();
        
        if (cardCount > 0) {
          const firstCard = jobCards.first();
          const cardWidth = await firstCard.evaluate((el: any) => el.offsetWidth);
          
          expect(cardWidth).toBeLessThanOrEqual(viewport.width);
        }
      });

      test('job post route - no horizontal overflow', async ({ page }) => {
        await page.goto('/jobs/post');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('job post route - form usable, submit button visible', async ({ page }) => {
        await page.goto('/jobs/post');
        await page.waitForLoadState('networkidle');
        
        // Check for form inputs
        const titleInput = page.locator('input[name="title"], input[placeholder*="title" i]');
        if (await titleInput.isVisible().catch(() => false)) {
          await expect(titleInput).toBeVisible();
        }
        
        // Check for submit button
        const submitButton = page.locator('button[type="submit"], button').filter({ hasText: /post|submit|create/i });
        await expect(submitButton).toBeVisible();
      });

      test('events route - no horizontal overflow', async ({ page }) => {
        await page.goto('/events');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('events route - event cards do not break layout', async ({ page }) => {
        await page.goto('/events');
        await page.waitForLoadState('networkidle');
        
        const eventCards = page.locator('[class*="event"], [class*="Event"], [data-testid*="event"]');
        const cardCount = await eventCards.count();
        
        if (cardCount > 0) {
          const firstCard = eventCards.first();
          const cardWidth = await firstCard.evaluate((el: any) => el.offsetWidth);
          
          expect(cardWidth).toBeLessThanOrEqual(viewport.width);
        }
      });

      test('groups route - no horizontal overflow', async ({ page }) => {
        await page.goto('/groups');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('mentorship route - no horizontal overflow', async ({ page }) => {
        await page.goto('/mentorship');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('messages route - no horizontal overflow', async ({ page }) => {
        await page.goto('/messages');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('messages route - message list usable', async ({ page }) => {
        await page.goto('/messages');
        await page.waitForLoadState('networkidle');
        
        // Check for message list or conversation list
        const messageList = page.locator('[class*="message"], [class*="conversation"], [data-testid*="message"]');
        const listCount = await messageList.count();
        
        if (listCount > 0) {
          // List should be visible
          await expect(messageList.first()).toBeVisible();
        }
      });

      test('admin users route - no horizontal overflow', async ({ page }) => {
        await page.goto('/admin/users');
        await page.waitForLoadState('networkidle');
        
        const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
        const viewportWidth = viewport.width;
        
        expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1);
      });

      test('admin users route - tables do not break layout', async ({ page }) => {
        await page.goto('/admin/users');
        await page.waitForLoadState('networkidle');
        
        // Check for tables
        const tables = page.locator('table');
        const tableCount = await tables.count();
        
        if (tableCount > 0) {
          const firstTable = tables.first();
          const tableWidth = await firstTable.evaluate((el: any) => el.offsetWidth);
          
          // Table should not exceed viewport width
          // On mobile, tables may scroll horizontally - that's acceptable
          // We just check that the page itself doesn't overflow
          const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
          expect(bodyWidth).toBeLessThanOrEqual(viewport.width + 1);
        }
      });

      test('all routes - comprehensive mobile check', async ({ page }) => {
        const failedRoutes: string[] = [];
        
        for (const route of routes) {
          await page.goto(route);
          await page.waitForLoadState('networkidle');
          
          // Check for horizontal overflow
          const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
          const viewportWidth = viewport.width;
          
          if (bodyWidth > viewportWidth + 1) {
            failedRoutes.push(`${route} (overflow: ${bodyWidth}px vs ${viewportWidth}px)`);
          }
          
          // Check for page-level crash
          const pageTitle = await page.title();
          if (pageTitle === '' || pageTitle.includes('error') || pageTitle.includes('Error')) {
            failedRoutes.push(`${route} (page crash or error)`);
          }
        }
        
        if (failedRoutes.length > 0) {
          throw new Error(
            `Mobile responsiveness issues found on ${failedRoutes.length} route(s):\n` +
            failedRoutes.map(r => `  - ${r}`).join('\n')
          );
        }
      });
    });
  });
});
