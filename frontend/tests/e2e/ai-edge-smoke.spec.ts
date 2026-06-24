/**
 * AI edge function smoke test.
 *
 * Verifies the deployed `ai-job-post-assistant` edge function returns a
 * non-empty, non-hardcoded suggestion for a simple job description.
 *
 * NOTE: This test is skipped by default because:
 *   - It requires the edge function to be deployed with a configured LLM provider key.
 *   - It requires the `ai-job-post-assistant` function to be exposed to authenticated users.
 *
 * Enable this test only after DevOps confirms deployment and provides a passing run.
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_ACCOUNTS, CANONICAL_PASSWORD } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const AI_SMOKE_ENABLED = false; // Set to true only after DevOps confirms deployed edge function + provider key

async function login(page: any, email: string) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill(CANONICAL_PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 10000 });
}

async function invokeAiEdgeFunction(page: any, fn: string, body: Record<string, any>): Promise<{ data: any; error: any }> {
  return page.evaluate(async ({ fn, body }) => {
    const sb = (window as any).__sb__;
    const { data, error } = await sb.functions.invoke(fn, { body });
    return { data, error };
  }, { fn, body });
}

test.describe('AI edge function smoke', () => {
  test.setTimeout(30000);

  test.beforeEach(() => {
    test.skip(!AI_SMOKE_ENABLED, 'AI edge function smoke test disabled until DevOps confirms deployment and provider key');
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  });

  test('ai-job-post-assistant returns a non-empty suggestion for a simple job', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);

    const { data, error } = await invokeAiEdgeFunction(page, 'ai-job-post-assistant', {
      title: 'Junior Frontend Engineer',
      company: 'Example Corp',
      description: 'Build user interfaces with React and TypeScript.',
      requirements: 'React, TypeScript, CSS',
      location: 'Remote',
    });

    expect(error).toBeFalsy();
    expect(data).toBeTruthy();

    const text = JSON.stringify(data).toLowerCase();
    expect(text).not.toMatch(/example suggestion|placeholder|fallback|lorem ipsum/);
    expect(text.length).toBeGreaterThan(20);
  });
});
