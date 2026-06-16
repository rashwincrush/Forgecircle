import { test as base, BrowserContext, Page } from '@playwright/test';
import { getTestUsers, TestUser } from './users';

// Define the different roles we support
export type UserRole = 'student' | 'alumni' | 'employer' | 'admin' | 'super_admin';

// Extended test fixture that includes role-based authentication
export const test = base.extend<{
  authenticatedPage: Page;
  context: BrowserContext;
  loginAs: (role: UserRole) => Promise<Page>;
  switchRole: (role: UserRole) => Promise<Page>;
  getCurrentUser: () => TestUser;
  logout: () => Promise<void>;
}>({
  // Override the default page fixture to include authentication
  authenticatedPage: async ({ page, context }, use) => {
    // Default to student role for authenticated pages
    const users = getTestUsers();
    await page.goto('/login');
    await page.fill('#email', users.student.email);
    await page.fill('#password', users.student.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    await expect(page).not.toHaveURL(/\/login/);
    
    await use(page);
  },

  // Provide role switching functionality
  loginAs: async ({ page, context }, use) => {
    const loginFunction = async (role: UserRole): Promise<Page> => {
      const users = getTestUsers();
      const user = users[role];
      
      // Clear existing session
      await context.clearCookies();
      await page.evaluate(() => {
        try {
          window.localStorage.clear();
          window.sessionStorage.clear();
        } catch (_) {}
      });
      
      // Login with specified role
      await page.goto('/login');
      await page.fill('#email', user.email);
      await page.fill('#password', user.password);
      await page.click('[data-testid="login-submit-button"]');
      await page.waitForTimeout(3000);
      
      // Verify successful login
      const errorLocator = page.locator('[data-testid="login-error-message"]');
      if (await errorLocator.isVisible({ timeout: 2000 }).catch(() => false)) {
        const errorText = await errorLocator.textContent();
        throw new Error(`Login failed for ${role}: ${errorText}`);
      }
      
      await expect(page).not.toHaveURL(/\/login/, { timeout: 30_000 });
      
      return page;
    };
    
    await use(loginFunction);
  },

  // Provide role switching with new contexts
  switchRole: async ({ browser }, use) => {
    const switchFunction = async (role: UserRole): Promise<Page> => {
      const users = getTestUsers();
      const user = users[role];
      
      // Create new context for clean session
      const newContext = await browser.newContext();
      
      // Load saved storage state if available
      const storageStatePath = `tests/.auth/${role}.json`;
      try {
        await newContext.addCookies([]);
        // You could load storage state here if saved
      } catch (_) {
        // Continue without saved state
      }
      
      const newPage = await newContext.newPage();
      
      // Login with specified role
      await newPage.goto('/login');
      await newPage.fill('#email', user.email);
      await newPage.fill('#password', user.password);
      await newPage.click('[data-testid="login-submit-button"]');
      await newPage.waitForTimeout(3000);
      
      // Verify successful login
      await expect(newPage).not.toHaveURL(/\/login/, { timeout: 30_000 });
      
      // Save storage state for future use
      try {
        await newContext.storageState({ path: storageStatePath });
      } catch (_) {
        // Continue if saving fails
      }
      
      return newPage;
    };
    
    await use(switchFunction);
  },

  // Get current user information
  getCurrentUser: async ({ page }, use) => {
    const getUserFunction = (): TestUser => {
      // This would ideally get the current user from the page
      // For now, return a default or detect from session
      return getTestUsers().student;
    };
    
    await use(getUserFunction);
  },

  // Logout functionality
  logout: async ({ page }, use) => {
    const logoutFunction = async (): Promise<void> => {
      const logoutBtn = page.locator('button', { hasText: 'Logout' });
      if (await logoutBtn.isVisible()) {
        await logoutBtn.click();
      }
      await page.waitForURL((url) => url.pathname === '/' || url.pathname.includes('/login'), {
        timeout: 15_000,
      });
      
      // Clear session data
      await page.context().clearCookies();
      await page.evaluate(() => {
        try {
          window.localStorage.clear();
          window.sessionStorage.clear();
        } catch (_) {}
      });
    };
    
    await use(logoutFunction);
  },
});

// Role-specific test fixtures
export const studentTest = test.extend<{ studentPage: Page }>({
  studentPage: async ({ page }, use) => {
    const users = getTestUsers();
    await page.goto('/login');
    await page.fill('#email', users.student.email);
    await page.fill('#password', users.student.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    await expect(page).not.toHaveURL(/\/login/);
    
    await use(page);
  },
});

export const alumniTest = test.extend<{ alumniPage: Page }>({
  alumniPage: async ({ page }, use) => {
    const users = getTestUsers();
    await page.goto('/login');
    await page.fill('#email', users.alumni.email);
    await page.fill('#password', users.alumni.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    await expect(page).not.toHaveURL(/\/login/);
    
    await use(page);
  },
});

export const employerTest = test.extend<{ employerPage: Page }>({
  employerPage: async ({ page }, use) => {
    const users = getTestUsers();
    await page.goto('/login');
    await page.fill('#email', users.employer.email);
    await page.fill('#password', users.employer.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    await expect(page).not.toHaveURL(/\/login/);
    
    await use(page);
  },
});

export const adminTest = test.extend<{ adminPage: Page }>({
  adminPage: async ({ page }, use) => {
    const users = getTestUsers();
    await page.goto('/login');
    await page.fill('#email', users.admin.email);
    await page.fill('#password', users.admin.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    await expect(page).not.toHaveURL(/\/login/);
    
    await use(page);
  },
});

export const superAdminTest = test.extend<{ superAdminPage: Page }>({
  superAdminPage: async ({ page }, use) => {
    const users = getTestUsers();
    await page.goto('/login');
    await page.fill('#email', users.super_admin.email);
    await page.fill('#password', users.super_admin.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    await expect(page).not.toHaveURL(/\/login/);
    
    await use(page);
  },
});

// Multi-context test utilities
export class MultiRoleTestHelper {
  constructor(private browser: any) {}

  async createRoleContext(role: UserRole): Promise<{ context: BrowserContext; page: Page }> {
    const users = getTestUsers();
    const user = users[role];
    
    // Create new context
    const context = await this.browser.newContext();
    
    // Try to load saved storage state
    const storageStatePath = `tests/.auth/${role}.json`;
    try {
      await context.addInitScript(() => {
        // Initialize any required scripts
      });
    } catch (_) {
      // Continue without saved state
    }
    
    const page = await context.newPage();
    
    // Login
    await page.goto('/login');
    await page.fill('#email', user.email);
    await page.fill('#password', user.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    
    // Verify login
    await expect(page).not.toHaveURL(/\/login/);
    
    // Save storage state
    try {
      await context.storageState({ path: storageStatePath });
    } catch (_) {
      // Continue if saving fails
    }
    
    return { context, page };
  }

  async switchRoleInPage(page: Page, role: UserRole): Promise<void> {
    const users = getTestUsers();
    const user = users[role];
    
    // Logout current user
    const logoutBtn = page.locator('button', { hasText: 'Logout' });
    if (await logoutBtn.isVisible()) {
      await logoutBtn.click();
      await page.waitForURL((url) => url.pathname === '/' || url.pathname.includes('/login'));
    }
    
    // Clear session
    await page.context().clearCookies();
    await page.evaluate(() => {
      try {
        window.localStorage.clear();
        window.sessionStorage.clear();
      } catch (_) {}
    });
    
    // Login as new role
    await page.goto('/login');
    await page.fill('#email', user.email);
    await page.fill('#password', user.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    
    await expect(page).not.toHaveURL(/\/login/);
  }

  async createMultipleRoles(roles: UserRole[]): Promise<Map<UserRole, { context: BrowserContext; page: Page }>> {
    const roleMap = new Map<UserRole, { context: BrowserContext; page: Page }>();
    
    for (const role of roles) {
      const { context, page } = await this.createRoleContext(role);
      roleMap.set(role, { context, page });
    }
    
    return roleMap;
  }

  async cleanupRoles(roleMap: Map<UserRole, { context: BrowserContext; page: Page }>): Promise<void> {
    for (const [role, { context, page }] of roleMap) {
      try {
        await page.close();
        await context.close();
      } catch (_) {
        // Continue cleanup even if individual cleanup fails
      }
    }
  }
}

// Export types for use in tests
export { UserRole, TestUser };

// Helper function to create role-based test groups
export function createRoleTest(role: UserRole, testName: string, testFn: (page: Page) => Promise<void>) {
  test(`${role}: ${testName}`, async ({ page }) => {
    const users = getTestUsers();
    const user = users[role];
    
    await page.goto('/login');
    await page.fill('#email', user.email);
    await page.fill('#password', user.password);
    await page.click('[data-testid="login-submit-button"]');
    await page.waitForTimeout(3000);
    await expect(page).not.toHaveURL(/\/login/);
    
    await testFn(page);
  });
}

// Helper for cross-role testing
export async function testCrossRoleInteraction(
  browser: any,
  role1: UserRole,
  role2: UserRole,
  testFn: (page1: Page, page2: Page) => Promise<void>
) {
  const helper = new MultiRoleTestHelper(browser);
  const roleMap = await helper.createMultipleRoles([role1, role2]);
  
  try {
    const { page: page1 } = roleMap.get(role1)!;
    const { page: page2 } = roleMap.get(role2)!;
    
    await testFn(page1, page2);
  } finally {
    await helper.cleanupRoles(roleMap);
  }
}

export default test;
