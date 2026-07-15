import { chromium } from '@playwright/test';
import * as dotenv from 'dotenv';
dotenv.config({ path: '.env.e2e.local' });
dotenv.config({ path: '../../.env.e2e.local', override: true });
const PWD = process.env.CANONICAL_TEST_PASSWORD;
const BASE = 'http://localhost:3000';
const browser = await chromium.launch();

async function testLogin(email, label) {
  const page = await browser.newPage();
  await page.addInitScript(() => localStorage.setItem('FC_DEV_BYPASS_AUTH', '0'));
  await page.goto(`${BASE}/login`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(1500);
  await page.fill('input[type="email"]', email);
  await page.fill('input[type="password"]', PWD);
  await page.click('button[type="submit"]');
  // Wait longer — AuthContext needs to fetch profile after login
  await page.waitForTimeout(5000);
  const url = page.url();
  console.log(`[${label}] → ${url}`);
  await page.close();
  return url;
}

await testLogin('ashwinproject2024@gmail.com', 'superAdmin');
await testLogin('forgeash320@gmail.com', 'alumni');
await testLogin('forgeash83@gmail.com', 'employer');
await testLogin('forgeashtech@gmail.com', 'student');
await testLogin('rashwin.kumar0120@gmail.com', 'admin');
await testLogin('placement.officer@forgecircle.in', 'placementOfficer');

await browser.close();
