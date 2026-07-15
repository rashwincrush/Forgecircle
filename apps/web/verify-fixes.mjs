import { chromium } from '@playwright/test';
import * as dotenv from 'dotenv';
dotenv.config({ path: '.env.e2e.local' });
dotenv.config({ path: '../../.env.e2e.local', override: true });
const PWD = process.env.CANONICAL_TEST_PASSWORD;
const BASE = 'http://localhost:3000';
const browser = await chromium.launch();

const ACCOUNTS = [
  { email: 'ashwinproject2024@gmail.com', role: 'super_admin', label: 'superAdmin', dashboard: '/admin-dashboard' },
  { email: 'forgeash320@gmail.com', role: 'alumni', label: 'alumni', dashboard: '/alumni-dashboard' },
  { email: 'forgeash83@gmail.com', role: 'employer', label: 'employer', dashboard: '/employer-dashboard' },
  { email: 'forgeashtech@gmail.com', role: 'student', label: 'student', dashboard: '/student-dashboard' },
  { email: 'rashwin.kumar0120@gmail.com', role: 'admin', label: 'admin', dashboard: '/admin-dashboard' },
  { email: 'placement.officer@forgecircle.in', role: 'placement_officer', label: 'placementOfficer', dashboard: '/placement-dashboard' },
];

const results = [];

async function loginAndTest(acc) {
  const page = await browser.newPage();
  await page.addInitScript(() => localStorage.setItem('FC_DEV_BYPASS_AUTH', '0'));
  const errors = [];
  page.on('pageerror', e => errors.push(e.message.slice(0,150)));
  
  // Login
  await page.goto(`${BASE}/login`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(1500);
  await page.fill('input[type="email"]', acc.email);
  await page.fill('input[type="password"]', PWD);
  await page.click('button[type="submit"]');
  await page.waitForURL(/dashboard|complete-profile|pending|rejection/, { timeout: 15000 }).catch(()=>{});
  await page.waitForTimeout(2000);
  const landedUrl = page.url();
  const loginOk = landedUrl.includes('dashboard');
  
  // Test key routes based on role
  const routeTests = {};
  const routes = getRoutesForRole(acc.role);
  for (const route of routes) {
    await page.goto(`${BASE}${route}`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const body = await page.locator('body').innerText().catch(()=>'');
    const hasError = body.includes('temporarily unavailable') || body.includes('Error fetching') || body.includes('not enabled yet') || body.includes('Failed to load');
    const isEmpty = body.length < 100;
    routeTests[route] = hasError ? 'ERROR' : isEmpty ? 'EMPTY' : 'OK';
  }
  
  results.push({ ...acc, loginOk, landedUrl, routeTests, errors: errors.slice(0,3) });
  await page.close();
}

function getRoutesForRole(role) {
  const common = ['/mentorship', '/notifications'];
  const roleRoutes = {
    super_admin: ['/admin/users', '/admin/analytics', '/admin/settings', '/admin/invites', ...common],
    admin: ['/admin/users', '/admin/analytics', '/admin/settings', ...common],
    alumni: ['/alumni-giving', ...common],
    employer: ['/jobs/post', '/company', ...common],
    student: [...common],
    placement_officer: ['/placement-dashboard', '/admin/placement-drives'],
  };
  return roleRoutes[role] || common;
}

for (const acc of ACCOUNTS) {
  console.log(`Testing ${acc.label}...`);
  await loginAndTest(acc);
}

console.log('\n=== RESULTS ===');
for (const r of results) {
  console.log(`\n[${r.label}] Login: ${r.loginOk ? 'PASS' : 'FAIL'} → ${r.landedUrl}`);
  if (r.errors.length) console.log(`  Errors: ${r.errors.join('; ')}`);
  for (const [route, status] of Object.entries(r.routeTests)) {
    const icon = status === 'OK' ? '✓' : status === 'ERROR' ? '✗' : '⚠';
    console.log(`  ${icon} ${route}: ${status}`);
  }
}

await browser.close();
