import { test, expect } from '@playwright/test';
import path from 'path';

const SHOT_DIR = '/tmp/forgecircle-screenshots';

test.describe('ForgeCircle Landing Page UI/UX Audit', () => {
  test('Product Landing Page (Next.js) - full page', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    await page.screenshot({ path: path.join(SHOT_DIR, '01-product-landing-full.png'), fullPage: true });
    // Also capture just the hero
    await page.screenshot({ path: path.join(SHOT_DIR, '01a-product-landing-hero.png') });
  });

  test('Product Landing - Pricing section', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    // Scroll to pricing
    const pricing = page.locator('#pricing').first();
    if (await pricing.isVisible()) {
      await pricing.scrollIntoViewIfNeeded();
      await page.waitForTimeout(1000);
      await page.screenshot({ path: path.join(SHOT_DIR, '02-product-pricing.png') });
    }
  });

  test('Product Landing - Sandbox CTA section', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    // Find the sandbox CTA by text
    const sandboxText = page.getByText('See ForgeCircle in action');
    if (await sandboxText.isVisible()) {
      await sandboxText.scrollIntoViewIfNeeded();
      await page.waitForTimeout(1000);
      await page.screenshot({ path: path.join(SHOT_DIR, '03-product-sandbox-cta.png') });
    }
  });

  test('In-App Landing Page (React)', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3001/', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    await page.screenshot({ path: path.join(SHOT_DIR, '04-in-app-landing-full.png'), fullPage: true });
    await page.screenshot({ path: path.join(SHOT_DIR, '04a-in-app-landing-hero.png') });
  });

  test('Institute Landing - Alumni Network (Complete Campus)', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3001/institute/alumni-network', { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);
    await page.screenshot({ path: path.join(SHOT_DIR, '05-institute-alumni-network-full.png'), fullPage: true });
    await page.screenshot({ path: path.join(SHOT_DIR, '05a-institute-alumni-network-hero.png') });
  });

  test('Institute Landing - Test Provision (Alumni Connect)', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3001/institute/test-provision-20260730023123', { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);
    await page.screenshot({ path: path.join(SHOT_DIR, '06-institute-test-provision-full.png'), fullPage: true });
    await page.screenshot({ path: path.join(SHOT_DIR, '06a-institute-test-provision-hero.png') });
  });

  test('Template - Corporate', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000/templates/corporate', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    await page.screenshot({ path: path.join(SHOT_DIR, '07-template-corporate-full.png'), fullPage: true });
    await page.screenshot({ path: path.join(SHOT_DIR, '07a-template-corporate-hero.png') });
  });

  test('Template - Modern SaaS', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000/templates/modern-saas', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    await page.screenshot({ path: path.join(SHOT_DIR, '08-template-modern-saas-full.png'), fullPage: true });
    await page.screenshot({ path: path.join(SHOT_DIR, '08a-template-modern-saas-hero.png') });
  });

  test('Template - Storytelling', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000/templates/storytelling', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    await page.screenshot({ path: path.join(SHOT_DIR, '09-template-storytelling-full.png'), fullPage: true });
    await page.screenshot({ path: path.join(SHOT_DIR, '09a-template-storytelling-hero.png') });
  });

  test('Template - Immersive', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000/templates/immersive', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    await page.screenshot({ path: path.join(SHOT_DIR, '10-template-immersive-full.png'), fullPage: true });
    await page.screenshot({ path: path.join(SHOT_DIR, '10a-template-immersive-hero.png') });
  });

  test('Mobile view - Product Landing', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto('http://localhost:3000', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    await page.screenshot({ path: path.join(SHOT_DIR, '11-mobile-product-landing.png'), fullPage: true });
  });

  test('Mobile view - Institute Landing', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto('http://localhost:3001/institute/alumni-network', { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);
    await page.screenshot({ path: path.join(SHOT_DIR, '12-mobile-institute-landing.png'), fullPage: true });
  });
});
