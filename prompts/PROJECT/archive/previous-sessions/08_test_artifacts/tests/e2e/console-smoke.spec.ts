import { test, expect } from '@playwright/test';
import { captureConsoleErrors, assertNoCriticalErrors, logConsoleErrors, clearConsoleErrorListeners } from '../utils/consoleCapture';

/**
 * FORGECIRCLE CONSOLE ERROR SMOKE TESTS
 * 
 * These tests verify that no P0/P1 console errors occur on critical routes.
 * Each test navigates to a route and captures console errors.
 * 
 * Error Classification:
 * - P0: Crash, security, data leak
 * - P1: Core workflow broken
 * - P2: Degraded feature
 * - P3: Warning/noise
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
 * - notifications
 * - admin users
 * - admin analytics
 */

test.describe('Console Error Smoke Tests', () => {
  
  test.afterEach(async ({ page }) => {
    // Clean up listeners
    clearConsoleErrorListeners(page);
  });

  test('login route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/login');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000); // Wait for any async errors
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('register route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/register');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('dashboard route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/dashboard');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('profile route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/profile');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('directory route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/directory');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('jobs route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/jobs');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('job post route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/jobs/post');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('events route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/events');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('groups route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/groups');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('mentorship route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/mentorship');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('messages route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/messages');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('notifications route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/notifications');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('admin users route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/admin/users');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    // Admin routes may redirect if not authenticated - that's OK
    // We're just checking for console errors during navigation
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('admin analytics route - no critical console errors', async ({ page }) => {
    const result = await captureConsoleErrors(page);
    
    await page.goto('/admin/analytics');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    
    // Admin routes may redirect if not authenticated - that's OK
    // We're just checking for console errors during navigation
    assertNoCriticalErrors(result);
    logConsoleErrors(result);
  });

  test('all routes - comprehensive console error check', async ({ page }) => {
    const allResults: any[] = [];
    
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
      '/notifications',
      '/admin/users',
      '/admin/analytics',
    ];
    
    for (const route of routes) {
      const result = await captureConsoleErrors(page);
      
      await page.goto(route);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(2000);
      
      allResults.push({
        route,
        p0Count: result.p0Count,
        p1Count: result.p1Count,
        p2Count: result.p2Count,
        p3Count: result.p3Count,
        hasCriticalErrors: result.hasCriticalErrors,
      });
      
      clearConsoleErrorListeners(page);
    }
    
    // Log summary
    console.log('\n📊 Comprehensive Console Error Summary:');
    allResults.forEach(result => {
      console.log(`  ${result.route}: P0=${result.p0Count}, P1=${result.p1Count}, P2=${result.p2Count}, P3=${result.p3Count}`);
    });
    
    // Assert no critical errors on any route
    const routesWithCriticalErrors = allResults.filter(r => r.hasCriticalErrors);
    if (routesWithCriticalErrors.length > 0) {
      throw new Error(
        `Critical console errors found on ${routesWithCriticalErrors.length} route(s):\n` +
        routesWithCriticalErrors.map(r => `  - ${r.route}`).join('\n')
      );
    }
  });
});
