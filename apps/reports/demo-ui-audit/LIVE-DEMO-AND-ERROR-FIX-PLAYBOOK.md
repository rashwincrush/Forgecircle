# Live Demo + UI/UX Audit + Console Error Fix Playbook

**A validated, reusable playbook for running a watchable live browser demo of any role's module flow, simultaneously capturing UI/UX metadata for audit, capturing all console errors, investigating root causes against the production database, and iteratively fixing them to production quality.**

**Source:** Tenant Admin pilot (2026-07-31) — 3 demo iterations + 992 → 83 error reduction (91.6%) across 6 SQL migrations and 10 frontend files. Pilot was run against local Supabase; this playbook updates the process for **production**.

**Pilot proven on:** Tenant Admin role, 21 screens. Production target: `https://sjksibkuxvduuuvakwqx.supabase.co` (ForgeCircle Supabase project).

---

## When to Use This Playbook

- You need to **demo the product to a college/institute/university** and want a live, watchable browser walkthrough
- You want to **audit the UI/UX** of a role's screens using evidence-backed persona verdicts
- You want to **capture and fix console errors** that would embarrass you during a live demo
- You want a **reusable harness** you can re-run for any role without rebuilding from scratch

---

## Prerequisites

| Requirement | How to Verify |
|-------------|---------------|
| Vite dev server running on `:3000` | `lsof -i :3000` shows a node process |
| ForgeCircle MCP server enabled | `mcp_list_servers` shows `ForgeCircle` (project ref `sjksibkuxvduuuvakwqx`) |
| Playwright + Chromium installed | `npx playwright --version` and `npx playwright install chromium` |
| `.env.e2e.local` with `CANONICAL_TEST_PASSWORD` + role emails | `grep CANONICAL_TEST_PASSWORD apps/web/.env.e2e.local` returns a value |
| App's `.env` points to production Supabase (`https://sjksibkuxvduuuvakwqx.supabase.co`) | `grep REACT_APP_SUPABASE_URL apps/web/.env` |
| `curl` available for RPC endpoint testing | `curl --version` |

**Critical:** The app and all DB operations target **production** Supabase (`https://sjksibkuxvduuuvakwqx.supabase.co`). The ForgeCircle MCP server's `execute_sql` and `apply_migration` tools are the canonical interface to this DB. Do NOT use `psql` or local Supabase — the local schema has diverged from production (per the Phase D cutover notes in AGENTS.md).

**Security:** Per AGENTS.md rule 7 — do NOT touch secrets, credentials, raw PII, JWT tokens, API keys, or production env values. Read credentials only from `.env.e2e.local` for test accounts. Never print credential values to logs or shell history.

**MCP Server Setup:** If `ForgeCircle` is not listed by `mcp_list_servers`, enable it in `~/.config/devin/mcp_config.json` by setting `"disabled": false` for the ForgeCircle entry (project ref `sjksibkuxvduuuvakwqx`).

---

## Phase 1: Forge-Router Routing (5 min)

**Goal:** Route the task through `forge-router` per `AGENTS.md` to select the correct personas/council for the demo + audit work.

1. Invoke `forge-router` with the task description
2. Confirm the routing output selects:
   - **DemoScriptWriter** (demo flow design)
   - **QAEngineer + TestStrategyDesigner** (test strategy)
   - **QAEvidenceCouncil** (evidence quality verdict)
3. Verify risk flags: `touches_secrets: false`. Note: `touches_production` will be `true` since DB fixes go to production via MCP — ensure Ashwin has approved production changes before proceeding to Phase 9.
4. If `forge-router` fails to load, **STOP and report to Ashwin** (per AGENTS.md fallback rule)

---

## Phase 2: Codebase Exploration (10 min)

**Goal:** Map the role's routes, modules, and test account credentials before building the demo spec.

1. **Read the route file** for the target role:
   - Admin roles → `src/routes/AdminRoutes.jsx`
   - Dashboard → `src/routes/DashboardRoutes.jsx`
   - Main app → `src/routes/AppRoutes.jsx`
2. **Map all routes** the role can access (note any permission gates like `ProtectedRoute requiredPermission="..."`)
3. **Read canonical test accounts** from `tests/e2e/fixtures/canonicalAccounts.ts`:
   - Identify the email for the target role (e.g., `V2_TENANT_A_ADMIN_EMAIL`)
   - Confirm `CANONICAL_TEST_PASSWORD` is set in `.env.e2e.local`
4. **Check for existing demo specs** in `tests/e2e/demo/` — clone if one exists for a similar role
5. **Read the sidebar nav** (`src/navigation/sidebarNav.js`) to understand the nav structure the role sees

**Output:** A ordered list of screens to walk through (e.g., login → dashboard → worklist → users → groups → ... → logout)

---

## Phase 3: Environment Verification (5 min)

**Goal:** Confirm everything is running and production DB is reachable before committing to a live run.

```bash
# 1. App running?
lsof -i :3000 | grep LISTEN

# 2. App points to production Supabase?
grep "REACT_APP_SUPABASE_URL" apps/web/.env
# Expected: https://sjksibkuxvduuuvakwqx.supabase.co

# 3. Test credentials present? (keys only, never print values)
grep -c "CANONICAL_TEST_PASSWORD" apps/web/.env.e2e.local
grep -c "V2_TENANT_A_ADMIN_EMAIL" apps/web/.env.e2e.local

# 4. Playwright installed?
npx playwright --version

# 5. ForgeCircle MCP server reachable?
#    Use mcp_list_servers to confirm ForgeCircle is listed and not disabled
#    Then use mcp_list_tools for ForgeCircle to confirm execute_sql + apply_migration are available

# 6. Quick auth test against production (verify the login actually works)
ANON_KEY=$(grep REACT_APP_SUPABASE_ANON_KEY apps/web/.env | cut -d= -f2-)
ADMIN_EMAIL=$(grep V2_TENANT_A_ADMIN_EMAIL apps/web/.env.e2e.local | cut -d= -f2-)
PASSWORD=$(grep CANONICAL_TEST_PASSWORD apps/web/.env.e2e.local | cut -d= -f2-)
curl -s "https://sjksibkuxvduuuvakwqx.supabase.co/auth/v1/token?grant_type=password" \
  -X POST -H "apikey: $ANON_KEY" -H "Content-Type: application/json" \
  -d "{\"email\":\"$ADMIN_EMAIL\",\"password\":\"$PASSWORD\"}" | python3 -c "import json,sys; d=json.load(sys.stdin); print('LOGIN OK' if 'access_token' in d else f'FAIL: {d}')"
```

**Do NOT proceed** if any check fails. Fix the environment first.

**Production safety note:** All curl tests and Playwright runs hit the **production** Supabase project. Use only the canonical test accounts from `.env.e2e.local`. Do NOT run destructive operations (DROP, DELETE, TRUNCATE) unless explicitly approved by Ashwin.

---

## Phase 4: Demo Spec Creation (15 min)

**Goal:** Build a Playwright spec that drives a live, watchable, narrated browser demo with per-step screenshots and video.

### 4.1 Create the Demo Config

Create `playwright.demo.config.ts` (or reuse the existing one):

```typescript
import { defineConfig } from '@playwright/test';
import * as dotenv from 'dotenv';
import * as path from 'path';

const e2eEnvPath = path.resolve(__dirname, '.env.e2e.local');
dotenv.config({ path: e2eEnvPath });

export default defineConfig({
  testDir: './tests/e2e/demo',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  timeout: 300000, // 5 min per test (slow demo needs time)
  expect: { timeout: 20000 },
  use: {
    // App runs locally on :3000 but connects to PRODUCTION Supabase backend
    baseURL: process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000',
    headless: false,        // VISIBLE browser window
    video: 'on',            // always-on video recording
    screenshot: 'on',
    trace: 'on',
    slowMo: 400,            // ms delay between actions (watchable)
    actionTimeout: 30000,
    viewport: { width: 1280, height: 720 },
  },
});
```

**Note:** The Vite dev server runs locally on `:3000` but the app's `.env` points `REACT_APP_SUPABASE_URL` to `https://sjksibkuxvduuuvakwqx.supabase.co` (production). So the browser demo hits the production backend. If you want to run the full app from production instead, set `PRODUCTION_E2E_BASE_URL=https://circle.forgeash.in` in `.env.e2e.local`.

### 4.2 Create the Demo Spec

Create `tests/e2e/demo/<role>-live-demo.spec.ts`:

**Required elements:**
- **Login flow** with character-by-character typing (40ms per keystroke)
- **On-screen narration banner** — inject a teal-bordered overlay at the top of each screen describing what's happening
- **7-second holds** per screen so the viewer can read it
- **Per-step screenshots** saved to `test-results/demo/<role>/`
- **Manifest file** logging each step (PASS/FAIL + URL reached)
- **Isolated steps** — one failure never aborts the run
- **Logout** as the final step

**Helper functions to include:**

```javascript
// Inject a narration banner at the top of the page
async function showBanner(page, text) {
  await page.addStyleTag({ content: `
    .demo-banner { position: fixed; top: 0; left: 0; right: 0; z-index: 99999;
      background: #2D9D7D; color: white; padding: 12px 20px; font-family: sans-serif;
      font-size: 16px; font-weight: 600; box-shadow: 0 2px 8px rgba(0,0,0,0.3); }
  `});
  await page.evaluate((t) => {
    const b = document.createElement('div');
    b.className = 'demo-banner';
    b.textContent = t;
    document.body.prepend(b);
  }, text);
}

// Type character-by-character for watchable input
async function typeSlow(page, selector, text, msPerKey = 40) {
  await page.locator(selector).click();
  for (const char of text) {
    await page.locator(selector).press(char);
    await page.waitForTimeout(msPerKey);
  }
}

// Hold on a screen so the viewer can read it
async function hold(page, ms = 7000) {
  await page.waitForTimeout(ms);
}
```

### 4.3 Screen Walkthrough Order

For each role, define the ordered screen list. Example for Tenant Admin:

```
1. login          → /login?test-mode=1
2. admin-dashboard → /admin-dashboard
3. worklist        → /admin/worklist
4. users           → /admin/users
5. groups          → /admin/groups
6. news            → /admin/news
7. alumni-giving   → /admin/alumni-giving
8. activity-logs   → /admin/activity-logs
9. settings        → /admin/settings (may redirect to /access-denied)
10. sidebar-nav    → click through sidebar links
11. logout         → return to /login
```

---

## Phase 5: Live Demo Execution (3-5 min per run)

**Goal:** Run the demo live so you can watch it, with video evidence captured.

### 5.1 Run the Demo

```bash
cd apps/web
npx playwright test --config=playwright.demo.config.ts tests/e2e/demo/<role>-live-demo.spec.ts
```

A Chromium window will open on screen. **Do not close it manually** — let the test finish so the video saves.

### 5.2 Verify Evidence

```bash
# Screenshots
ls -la apps/web/test-results/demo/<role>/

# Manifest
cat apps/web/test-results/demo/<role>/manifest.txt

# Video
find apps/web/test-results/ -name "video.webm" -newer apps/web/test-results/demo/<role>/manifest.txt
```

### 5.3 Iterate on Speed

If the viewer says it's too fast:
- Increase `slowMo` (120 → 250 → 400)
- Increase hold times (2s → 4s → 7s)
- Add character-by-character typing
- Add on-screen narration banners

The pilot took 3 iterations: 34s (too fast) → 1.9 min (watchable) → 3.3 min (very slow + audited)

---

## Phase 6: UI/UX Audit Capture (10 min to build, 3-5 min to run)

**Goal:** Capture rich UI metadata per screen for post-run audit analysis.

### 6.1 Create the UI/UX Demo Spec

Create `tests/e2e/demo/<role>-uiux-demo.spec.ts` — same flow as the live demo but with metadata capture per screen:

```javascript
// Capture rich UI metadata for each screen
const metadata = await page.evaluate(() => {
  const body = document.body;
  const computedStyle = window.getComputedStyle(body);
  return {
    url: window.location.href,
    title: document.title,
    viewport: { w: window.innerWidth, h: window.innerHeight },
    scroll: {
      height: document.documentElement.scrollHeight,
      viewport: window.innerHeight,
      needsScroll: document.documentElement.scrollHeight > window.innerHeight,
    },
    bodyStyle: {
      bg: computedStyle.backgroundColor,
      color: computedStyle.color,
      font: computedStyle.fontFamily,
    },
    layout: {
      hasMain: !!document.querySelector('main'),
      hasSidebar: !!document.querySelector('[class*="sidebar"], aside, nav'),
      mainWidth: document.querySelector('main')?.offsetWidth || 0,
      sidebarWidth: document.querySelector('[class*="sidebar"], aside, nav')?.offsetWidth || 0,
    },
    headings: Array.from(document.querySelectorAll('h1,h2,h3,h4')).map(h => ({
      tag: h.tagName, text: h.textContent.trim().substring(0, 100)
    })),
    buttons: Array.from(document.querySelectorAll('button')).map(b => ({
      text: b.textContent.trim().substring(0, 50), disabled: b.disabled
    })),
    mainLinks: Array.from(document.querySelectorAll('nav a, .sidebar a')).map(a => ({
      text: a.textContent.trim().substring(0, 50), href: a.getAttribute('href')
    })),
    formFields: Array.from(document.querySelectorAll('input, textarea, select')).map(f => ({
      type: f.type || f.tagName, label: f.labels?.[0]?.textContent?.trim() || f.placeholder || ''
    })),
    loadingIndicators: Array.from(document.querySelectorAll('[class*="loading"], [class*="spinner"], [role="progressbar"]')).length,
    images: Array.from(document.querySelectorAll('img')).map(i => ({
      src: i.src, alt: i.alt, width: i.width, height: i.height
    })),
    tables: Array.from(document.querySelectorAll('table')).length,
    cards: Array.from(document.querySelectorAll('[class*="card"]')).map(c => c.textContent.trim().substring(0, 80)),
    a11y: {
      ariaLabelCount: document.querySelectorAll('[aria-label]').length,
      roleCount: document.querySelectorAll('[role]').length,
      imgWithoutAlt: document.querySelectorAll('img:not([alt])').length,
      buttonWithoutText: Array.from(document.querySelectorAll('button')).filter(b => !b.textContent.trim()).length,
      inputWithoutLabel: Array.from(document.querySelectorAll('input')).filter(i => !i.labels?.[0] && !i.placeholder).length,
    },
    overflowCount: document.querySelectorAll('*').length,
    totalInteractiveElements: document.querySelectorAll('button, a, input, select, textarea').length,
    screenName: currentScreen,
    capturedAt: new Date().toISOString(),
  };
});
```

### 6.2 Run and Save JSON

```bash
npx playwright test --config=playwright.demo.config.ts tests/e2e/demo/<role>-uiux-demo.spec.ts
```

The spec should write the captured metadata to `apps/reports/demo-ui-audit/<role>.json`.

### 6.3 Generate the Audit Report

1. Read the captured JSON
2. Use `forge-router` to select UI/UX audit personas from the Founder OS DB
3. Query the DB for persona details (use `fos-db.py` or MCP `execute_sql` on the **Founder OS** project, not ForgeCircle)
4. For each persona, evaluate the captured metadata against their lens
5. Write the report to `apps/reports/demo-ui-audit/<role>-audit-report.md`

**Report structure:**
- Executive summary (screens audited, top findings)
- Per-screen findings (what was observed, not claimed)
- Persona verdicts (each persona's evaluation with evidence)
- Prioritized fix list (P0/P1/P2/P3)

---

## Phase 7: Console Error Capture (10 min to build, 2-3 min to run)

**Goal:** Capture every console error, warning, failed request, and HTTP 4xx/5xx across all screens.

### 7.1 Create the Console Capture Spec

Create `tests/e2e/demo/<role>-console-capture.spec.ts`:

```javascript
test('Capture all console errors across the <role> flow', async ({ page }) => {
  const errors = [];
  const currentScreen = { name: '' };

  // Listen to ALL console events
  page.on('console', (msg) => {
    errors.push({
      timestamp: new Date().toISOString(),
      screen: currentScreen.name,
      type: msg.type() === 'error' ? 'console.error' :
            msg.type() === 'warning' ? 'console.warn' : `console.${msg.type()}`,
      text: msg.text(),
      url: msg.location()?.url || '',
      location: msg.location() ? `${msg.location().url}:${msg.location().lineNumber}:${msg.location().columnNumber}` : '',
    });
  });

  // Listen to network responses (HTTP 4xx/5xx)
  page.on('response', (response) => {
    if (response.status() >= 400) {
      errors.push({
        timestamp: new Date().toISOString(),
        screen: currentScreen.name,
        type: 'response.error',
        text: `HTTP ${response.status()} ${response.statusText()}`,
        url: response.url(),
        status: response.status(),
        method: response.request().method(),
      });
    }
  });

  // Listen to failed requests
  page.on('requestfailed', (request) => {
    errors.push({
      timestamp: new Date().toISOString(),
      screen: currentScreen.name,
      type: 'requestfailed',
      text: request.failure()?.errorText || 'unknown',
      url: request.url(),
      method: request.method(),
    });
  });

  // Listen to page errors (uncaught exceptions)
  page.on('pageerror', (error) => {
    errors.push({
      timestamp: new Date().toISOString(),
      screen: currentScreen.name,
      type: 'pageerror',
      text: error.message,
      stack: error.stack?.substring(0, 500),
    });
  });

  // Login (same as demo spec)
  currentScreen.name = 'login';
  await page.goto(`${BASE_URL}/login?test-mode=1`, { waitUntil: 'networkidle' });
  // ... fill login, submit, wait for redirect ...

  // Walk every module screen
  const modules = [
    { name: 'admin-dashboard', path: '/admin-dashboard' },
    { name: 'worklist', path: '/admin/worklist' },
    // ... all screens ...
  ];

  for (const mod of modules) {
    currentScreen.name = mod.name;
    await page.goto(`${BASE_URL}${mod.path}`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000); // Let async queries fire
  }

  // Write JSON output
  const fs = require('fs');
  const outputPath = 'apps/reports/demo-ui-audit/<role>-console-errors.json';
  fs.writeFileSync(outputPath, JSON.stringify({
    capturedAt: new Date().toISOString(),
    role: '<role>',
    totalErrors: errors.length,
    byType: errors.reduce((acc, e) => { acc[e.type] = (acc[e.type] || 0) + 1; return acc; }, {}),
    byScreen: errors.reduce((acc, e) => { acc[e.screen] = (acc[e.screen] || 0) + 1; return acc; }, {}),
    errors,
  }, null, 2));

  console.log(`[console-capture] ${errors.length} errors captured → ${outputPath}`);
  console.log(`[console-capture] by type:`, JSON.stringify(errors.reduce((acc, e) => { acc[e.type] = (acc[e.type] || 0) + 1; return acc; }, {})));
});
```

### 7.2 Create Console Config

Create `playwright.console.config.ts`:

```typescript
import { defineConfig } from '@playwright/test';
import * as dotenv from 'dotenv';
import * as path from 'path';

const e2eEnvPath = path.resolve(__dirname, '.env.e2e.local');
dotenv.config({ path: e2eEnvPath });

export default defineConfig({
  testDir: './tests/e2e/demo',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  timeout: 300000,
  use: {
    // App runs locally on :3000 but connects to PRODUCTION Supabase backend
    baseURL: process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000',
    headless: true,         // no need to watch — this is for capture
    video: 'off',
    screenshot: 'off',
    trace: 'off',
    viewport: { width: 1280, height: 720 },
  },
});
```

### 7.3 Run and Analyze

```bash
cd apps/web
npx playwright test --config=playwright.console.config.ts tests/e2e/demo/<role>-console-capture.spec.ts
```

**Analyze the output:**

```bash
cat apps/reports/demo-ui-audit/<role>-console-errors.json | python3 -c "
import json, sys, re
from collections import Counter
data = json.load(sys.stdin)
errs = data['errors']

# Normalize UUIDs and numbers for grouping
def norm(t):
    t = re.sub(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', '<uuid>', t)
    t = re.sub(r'\d+', 'N', t)
    return t[:140]

# Group by type + normalized text
c = Counter((e['type'], norm(e['text'])) for e in errs if e['type'] in ('console.error','console.warn','pageerror'))
for (t, txt), n in c.most_common(20):
    print(f'  [{n:3d}] {t:20s} {txt}')

# Group HTTP errors by status + URL
c = Counter((e['status'], norm(e.get('url',''))) for e in errs if e['type'] == 'response.error')
for (st, u), n in c.most_common(20):
    print(f'  [{n:3d}] HTTP {st}  {u}')
"
```

---

## Phase 8: Database Investigation (20-40 min)

**Goal:** Identify the root cause of each error category by inspecting the **production** DB schema via the ForgeCircle MCP server.

### 8.1 Connect to the Production DB

Use the ForgeCircle MCP server's `execute_sql` tool (project ref `sjksibkuxvduuuvakwqx`). This is the canonical interface to the production database.

**Before starting:** Call `mcp_list_tools` for `ForgeCircle` to confirm `execute_sql` and `apply_migration` are available. If the ForgeCircle MCP server is disabled, enable it in `~/.config/devin/mcp_config.json`.

```
mcp_list_tools → server_name: "ForgeCircle"
```

### 8.2 Investigate Each Error Category

For each error category from Phase 7.3, use `mcp_call_tool` with `execute_sql` on the ForgeCircle server:

| Error Pattern | Investigation Query (via `execute_sql`) |
|---------------|------------------------------------------|
| HTTP 404 on `/rest/v1/<view_name>` | `SELECT * FROM pg_views WHERE schemaname='public' AND viewname='<view_name>';` |
| HTTP 400 on `/rest/v1/rpc/<func_name>` | `SELECT pg_get_functiondef(oid) FROM pg_proc WHERE proname = '<func_name>';` |
| HTTP 403 on RPC | `SELECT polname, pg_get_expr(polqual, polrelid), pg_get_expr(polwithcheck, polrelid) FROM pg_policy WHERE polrelid = '<table>'::regclass;` |
| HTTP 400 "column does not exist" | `SELECT column_name, data_type FROM information_schema.columns WHERE table_schema='public' AND table_name='<table>';` |
| "operator does not exist" | `SELECT column_name, data_type, udt_name FROM information_schema.columns WHERE table_name='<table>';` |
| "field name must not be null" | Check for NULL values in aggregate functions (jsonb_object_agg, etc.) |
| "no unique constraint matching ON CONFLICT" | `SELECT indexname, indexdef FROM pg_indexes WHERE tablename='<table>';` |
| CSP violations | Check `index.html` meta tag + `vite.config.js` headers + `public/_headers` (frontend files, not DB) |

### 8.3 Test RPC Endpoints with Auth (Production)

```bash
# Get a real JWT token from PRODUCTION auth
ANON_KEY=$(grep REACT_APP_SUPABASE_ANON_KEY apps/web/.env | cut -d= -f2-)
EMAIL=$(grep V2_TENANT_A_ADMIN_EMAIL apps/web/.env.e2e.local | cut -d= -f2-)
PASSWORD=$(grep CANONICAL_TEST_PASSWORD apps/web/.env.e2e.local | cut -d= -f2-)
TOKEN=$(curl -s "https://sjksibkuxvduuuvakwqx.supabase.co/auth/v1/token?grant_type=password" \
  -X POST -H "apikey: $ANON_KEY" -H "Content-Type: application/json" \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" \
  | python3 -c "import json,sys; print(json.load(sys.stdin).get('access_token',''))")

# Test an RPC against PRODUCTION
curl -s "https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/rpc/<func_name>" \
  -X POST -H "apikey: $ANON_KEY" -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" -d '{"param":"value"}'

# Test a table query against PRODUCTION
curl -s "https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/<table>?select=*&limit=1" \
  -H "apikey: $ANON_KEY" -H "Authorization: Bearer $TOKEN"
```

### 8.4 Search Frontend for Problematic Queries

```bash
# Find all references to a problematic table/view/RPC
grep -rn "<table_or_func_name>" apps/web/src/ --include="*.js" --include="*.jsx"

# Find all column references in select queries
grep -rn "\.select(.*<column_name>" apps/web/src/ --include="*.js" --include="*.jsx"
```

---

## Phase 9: Iterative Fix Loop (30-60 min per iteration)

**Goal:** Fix root causes, verify, repeat until error count is acceptable. All DB changes go to **production** via the ForgeCircle MCP `apply_migration` tool.

### 9.1 Fix Loop Pattern (Production Migration Workflow)

**Follow the AGENTS.md Migration Workflow (Locked 2026-07-04) exactly:**

```
For each error category:
  1. Identify root cause (Phase 8)
  2. If DB issue → create SQL migration file in supabase/migrations/YYYYMMDD_HHMMSS_<description>.sql
  3. Push to production via ForgeCircle MCP `apply_migration` tool
  4. Verify the change applied via ForgeCircle MCP `execute_sql` (NOT get_advisors — stale cache)
  5. Archive the migration file → move to supabase/migrations_legacy_archived/
  6. Append applied SQL to supabase/applied_migrations_log.sql with migration name, date, verification result
  7. Commit immediately (do not leave archived migration files untracked)
  8. If frontend issue → edit the file
  9. Verify fix with curl against production (authenticated)
  10. Re-run console capture
  11. Confirm error count dropped
```

### 9.2 SQL Migration Pattern

Each migration file: `supabase/migrations/YYYYMMDD_HHMMSS_<description>.sql`

```sql
BEGIN;

-- Fix description
CREATE OR REPLACE FUNCTION ...

REVOKE EXECUTE ON FUNCTION ... FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION ... TO authenticated;

COMMIT;
```

**Rules (from AGENTS.md):**
- Always wrap in `BEGIN/COMMIT`
- Always `REVOKE FROM anon, PUBLIC` on security-defined functions (per P22 RCA — `REVOKE FROM PUBLIC` does NOT remove `anon` grants)
- Push via MCP `apply_migration` — do NOT use `psql` against local DB
- Verify via MCP `execute_sql` — do NOT use `get_advisors()` (reads a stale cached background scan)
- Archive the migration file after push to prevent drift and accidental re-application
- Append to `supabase/applied_migrations_log.sql` for audit trail
- Commit immediately after archiving
- **Exception:** The active chain documented in `supabase/migrations/README_ACTIVE_CHAIN.md` stays in place for fresh local resets — do not archive those

### 9.3 Frontend Fix Pattern

Common frontend fixes:
- **Wrong column name** → update `.select('...')` to use actual DB column names
- **Missing null guard** → add `if (!param) return;` before RPC call
- **CSP violation** → update `index.html` meta + `vite.config.js` headers + `public/_headers`
- **PostgREST alias issue** → PostgREST doesn't support `as` aliases in view selects; use the view's actual column name
- **Page navigation race** → add UUID validation before DB queries (e.g., `/groups/all` is not a UUID)

### 9.4 When to Stop Iterating

Stop when all remaining errors are **non-actionable**:
- `requestfailed` with `net::ERR_ABORTED` (page navigation race conditions)
- `console.error` from axe-core accessibility warnings (dev-only checker)
- `console.error` from React deprecation warnings (defaultProps, etc.)
- `console.warn` that are non-fatal retry notices

**Zero HTTP 4xx/5xx errors should remain. Zero RPC errors should remain. Zero schema errors should remain.**

---

## Phase 10: Final Verification (10 min)

**Goal:** Confirm the fixes hold and produce a summary.

### 10.1 Final Console Capture

```bash
cd apps/web
npx playwright test --config=playwright.console.config.ts tests/e2e/demo/<role>-console-capture.spec.ts
```

### 10.2 Build Verification

```bash
cd apps/web && pnpm build
```

### 10.3 Lint Verification

```bash
cd apps/web && pnpm lint
```

### 10.4 Produce Summary

Document:
- Starting error count → final error count (% reduction)
- List of all fixes applied (migrations + frontend files)
- Categorization of remaining errors (all should be non-actionable)
- Artifacts produced (JSON, report, video, screenshots)

---

## Artifacts Produced

| Artifact | Location | Purpose |
|----------|----------|---------|
| Demo spec | `tests/e2e/demo/<role>-live-demo.spec.ts` | Reusable per-role demo |
| UI/UX demo spec | `tests/e2e/demo/<role>-uiux-demo.spec.ts` | Metadata capture |
| Console capture spec | `tests/e2e/demo/<role>-console-capture.spec.ts` | Error capture |
| Demo config | `playwright.demo.config.ts` | Headed + video + slowMo |
| Console config | `playwright.console.config.ts` | Headless error capture |
| UI/UX JSON | `apps/reports/demo-ui-audit/<role>.json` | Screen metadata |
| Audit report | `apps/reports/demo-ui-audit/<role>-audit-report.md` | Persona verdicts |
| Console errors JSON | `apps/reports/demo-ui-audit/<role>-console-errors.json` | Error data |
| Screenshots | `test-results/demo/<role>/*.png` | Per-step evidence |
| Video | `test-results/<role>-*-chromium/video.webm` | Full demo recording |
| Manifest | `test-results/demo/<role>/manifest.txt` | Step-by-step run log |
| SQL migrations | `supabase/migrations/*.sql` → archived to `supabase/migrations_legacy_archived/` | DB fixes (pushed via MCP `apply_migration`) |
| Applied migrations log | `supabase/applied_migrations_log.sql` | Audit trail of all production-applied SQL |

---

## Reusable Files (Clone Per Role)

To demo a new role, clone these files and swap the role name + email + screen list:

1. `tests/e2e/demo/<role>-live-demo.spec.ts` → clone, change email + modules
2. `tests/e2e/demo/<role>-uiux-demo.spec.ts` → clone, change email + modules
3. `tests/e2e/demo/<role>-console-capture.spec.ts` → clone, change email + modules

The configs (`playwright.demo.config.ts`, `playwright.console.config.ts`) are role-agnostic — no changes needed.

---

## Roles Available for Demo

From `canonicalAccounts.ts` + `.env.e2e.local`:

| Role | Email Env Var | Key Screens |
|------|---------------|-------------|
| Platform Owner | `V2_PLATFORM_OWNER_EMAIL` | Platform dashboard, tenants, packages |
| Platform Admin | `V2_PLATFORM_ADMIN_EMAIL` | Platform users, feature console |
| Tenant A Owner | `V2_TENANT_A_OWNER_EMAIL` | Admin dashboard, settings, billing |
| Tenant A Admin | `V2_TENANT_A_ADMIN_EMAIL` | Admin dashboard, worklist, users, news, analytics |
| Tenant A Placement | `V2_TENANT_A_PLACEMENT_EMAIL` | Placement drives, companies, outcomes |
| Tenant A Alumni | `V2_TENANT_A_ALUMNI_EMAIL` | Directory, jobs, mentorship, events |
| Tenant A Student | `V2_TENANT_A_STUDENT_EMAIL` | Jobs, mentorship, events, directory |
| Tenant B Owner | `V2_TENANT_B_OWNER_EMAIL` | (same as Tenant A Owner) |
| Tenant B Admin | `V2_TENANT_B_ADMIN_EMAIL` | (same as Tenant A Admin) |
| Tenant B Placement | `V2_TENANT_B_PLACEMENT_EMAIL` | (same as Tenant A Placement) |
| Tenant B Alumni | `V2_TENANT_B_ALUMNI_EMAIL` | (same as Tenant A Alumni) |
| Tenant B Student | `V2_TENANT_B_STUDENT_EMAIL` | (same as Tenant A Student) |

---

## Time Estimates

| Phase | Time | Notes |
|-------|------|-------|
| 1. Forge-Router routing | 5 min | One-time per session |
| 2. Codebase exploration | 10 min | One-time per role |
| 3. Environment verification | 5 min | Every run |
| 4. Demo spec creation | 15 min | One-time per role (clone for subsequent roles) |
| 5. Live demo execution | 3-5 min | Per run (may iterate 2-3x on speed) |
| 6. UI/UX audit capture | 10 min build + 3-5 min run | One-time per role |
| 7. Console error capture | 10 min build + 2-3 min run | Every time you want to check errors |
| 8. Database investigation | 20-40 min | Depends on error count |
| 9. Iterative fix loop | 30-60 min per iteration | Typically 3-5 iterations |
| 10. Final verification | 10 min | After all fixes |
| **Total (first role)** | **~3-4 hours** | Including all fixes |
| **Total (subsequent roles)** | **~30-45 min** | Clone specs, run, done |

---

## Key Lessons from the Pilot

1. **Production DB via MCP:** The ForgeCircle MCP server (project ref `sjksibkuxvduuuvakwqx`) is the canonical interface to the production DB. Use `execute_sql` for investigation and `apply_migration` for pushing changes. Do NOT use `psql` or local Supabase — the local schema has diverged from production (per Phase D cutover notes in AGENTS.md).

2. **Migration Workflow (Locked):** Per AGENTS.md, all SQL migrations follow: create file → push via MCP `apply_migration` → verify via `execute_sql` (NOT `get_advisors` — stale cache) → archive to `migrations_legacy_archived/` → append to `applied_migrations_log.sql` → commit immediately. This prevents drift between migration files and the live production DB.

3. **PostgREST view aliases:** PostgREST does NOT support `column as alias` in select queries against views. If the view has a `role` column, query `role` directly — don't use `effective_role as role`.

4. **Column name drift:** The `main_schema.sql` file and the actual production DB can diverge. Always verify column names via `execute_sql` against `information_schema.columns` before trusting schema files.

5. **SECURITY DEFINER + REVOKE:** When recreating functions, always `REVOKE EXECUTE FROM anon, PUBLIC` and `GRANT TO authenticated`. Per P22 RCA, `REVOKE FROM PUBLIC` does NOT remove `anon` grants in Postgres.

6. **CSP has two sources:** The Vite dev server sets CSP via HTTP headers (`vite.config.js`), AND the `index.html` has a CSP meta tag. Both are enforced. Update both. The `frame-ancestors` directive is ignored in meta tags — only works via headers.

7. **Demo speed:** 120ms slowMo is too fast. 400ms slowMo + 7s holds + character-by-character typing + narration banners = watchable. Plan for 2-3 iterations on speed.

8. **Console capture ≠ demo:** Use separate configs. Demo config is headed + video + slowMo. Console config is headless + fast + no video. Different purposes.

9. **Production safety:** All curl tests, Playwright runs, and MCP migrations hit **production**. Use only canonical test accounts. Never run destructive operations (DROP, DELETE, TRUNCATE) unless explicitly approved by Ashwin. The MCP `apply_migration` tool applies changes immediately and irreversibly to production.

---

*Generated: 2026-07-31 | Tenant Admin Pilot | Validated: 992 → 83 errors (91.6% reduction) across 21 screens | Updated for production DB (ForgeCircle MCP, project ref `sjksibkuxvduuuvakwqx`)*
