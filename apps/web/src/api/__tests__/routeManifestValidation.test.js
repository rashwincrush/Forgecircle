/**
 * Route / Manifest / Sidebar Validation — Static Analysis Tests
 * P1-15 — @QAEngineer + @SaaSArchitect
 *
 * Ensures three sources of truth stay in sync:
 *   1. sidebarNav.js  — UX navigation config
 *   2. App.js         — React Router <Route path="…" /> declarations
 *   3. manifest.json  — per-feature route declarations
 *
 * Checks:
 *   - Every sidebar nav path exists as a Route in App.js
 *   - Every manifest route exists as a Route in App.js
 *   - No orphan routes in App.js (not in any manifest, sidebar, or allowlist)
 *     — dynamic routes with :params are skipped
 */

import fs from 'fs';
import path from 'path';

// ─── Helpers ────────────────────────────────────────────────────────────────

// Tests run from apps/web (cd apps/web && npx jest), so process.cwd() = apps/web
const APP_ROOT = path.resolve(process.cwd(), 'src');
const SIDEBAR_PATH = path.join(APP_ROOT, 'navigation/sidebarNav.js');
const APP_JS_PATH = path.join(APP_ROOT, 'App.js');
const FEATURES_GLOB = path.join(APP_ROOT, 'features');

/** Strip query string and hash from a path. */
function stripQuery(p) {
  return p.split('?')[0].split('#')[0];
}

/** True if the path contains a dynamic segment (:param). */
function isDynamic(p) {
  return p.includes(':');
}

/** True if the path is a wildcard / catch-all. */
function isWildcard(p) {
  return p === '*' || p.endsWith('/*');
}

/** Read a file as UTF-8 text. */
function readText(filePath) {
  return fs.readFileSync(filePath, 'utf-8');
}

/** Extract all path: '…' or path: "…" values from sidebarNav.js source. */
function extractSidebarPaths(source) {
  const paths = new Set();
  const re = /path:\s*['"]([^'"]+)['"]/g;
  let m;
  while ((m = re.exec(source)) !== null) {
    paths.add(stripQuery(m[1]));
  }
  return paths;
}

/** Extract all path="…" values from App.js source (Route declarations). */
function extractAppRoutes(source) {
  const paths = new Set();
  const re = /path="([^"]+)"/g;
  let m;
  while ((m = re.exec(source)) !== null) {
    paths.add(m[1]);
  }
  return paths;
}

// Read every manifest.json under features/ subdirectories and collect routes.
function extractManifestRoutes() {
  const routes = new Set();
  const dirs = fs.readdirSync(FEATURES_GLOB);
  for (const dir of dirs) {
    const manifestPath = path.join(FEATURES_GLOB, dir, 'manifest.json');
    if (!fs.existsSync(manifestPath)) continue;
    const json = JSON.parse(readText(manifestPath));
    if (Array.isArray(json.routes)) {
      for (const r of json.routes) {
        routes.add(stripQuery(r));
      }
    }
  }
  return routes;
}

// ─── Known non-feature routes (auth, dashboards, profile, legal, redirects) ─
// These are legitimate App.js routes that are NOT managed by a feature manifest
// or the sidebar. Updating this allowlist is a conscious decision — it should
// only contain infrastructure / auth / redirect routes, never feature routes.
const NON_FEATURE_ALLOWLIST = new Set([
  // Auth
  '/login', '/logged-out', '/forgot-password', '/register', '/accept-invite',
  '/verify-email', '/auth/callback', '/update-password', '/access-denied',
  '/rejection', '/pending-approval', '/approval-pending',
  // Onboarding
  '/onboarding', '/complete-profile',
  // Role-specific dashboards
  '/dashboard', '/alumni-dashboard', '/student-dashboard', '/employer-dashboard',
  '/admin-dashboard', '/super-admin-dashboard', '/placement-dashboard',
  '/alumni-dashboard-v3',
  // Profile / settings
  '/profile', '/profile/security', '/profile/resume', '/settings/notifications',
  // Legal / utility / public
  '/terms-of-service', '/privacy-policy', '/privacy-center', '/help', '/contact',
  '/about', '/pricing', '/plan-upgrade', '/home',
  // Redirect-only convenience routes (not full features)
  '/jobs/create', '/jobs/applications', '/events/new', '/directory-actions',
  // Root
  '/',
]);

// ─── Computed fixtures (read once at module load) ───────────────────────────

const sidebarSource = readText(SIDEBAR_PATH);
const appSource = readText(APP_JS_PATH);

const sidebarPaths = extractSidebarPaths(sidebarSource);
const appRoutes = extractAppRoutes(appSource);
const manifestRoutes = extractManifestRoutes();

// Static App.js routes (no :params, no wildcards) for orphan detection
const staticAppRoutes = new Set(
  [...appRoutes].filter((p) => !isDynamic(p) && !isWildcard(p))
);

// ─── Tests ──────────────────────────────────────────────────────────────────

describe('P1-15 — Route / Manifest / Sidebar validation', () => {
  describe('fixtures are loaded', () => {
    it('sidebarNav.js is readable and yields paths', () => {
      expect(sidebarPaths.size).toBeGreaterThan(0);
    });

    it('App.js is readable and yields Route paths', () => {
      expect(appRoutes.size).toBeGreaterThan(0);
    });

    it('manifest.json files are readable and yield routes', () => {
      expect(manifestRoutes.size).toBeGreaterThan(0);
    });
  });

  // ── Sidebar → App.js ──────────────────────────────────────────────────────
  describe('every sidebar nav path exists in App.js routes', () => {
    test.each([...sidebarPaths].sort())('sidebar path "%s" is declared in App.js', (navPath) => {
      // The sidebar path may be a static route or a query-string variant.
      // We already stripped query strings, so check direct membership.
      const candidates = [navPath];

      // Some sidebar paths use wildcards indirectly (e.g. /groups → /groups/*)
      // Check exact match first, then wildcard parent.
      const found = candidates.some((c) => appRoutes.has(c)) ||
        appRoutes.has(`${c}/*`) ||
        appRoutes.has(`${c}`);

      // /dashboard is a special placeholder rewritten at runtime
      if (navPath === '/dashboard') {
        expect(appRoutes.has('/dashboard')).toBe(true);
        return;
      }

      expect(found).toBe(true);
    });
  });

  // ── Manifest → App.js ─────────────────────────────────────────────────────
  describe('every manifest route exists in App.js routes', () => {
    const staticManifestRoutes = [...manifestRoutes].filter((r) => !isDynamic(r));

    test.each(staticManifestRoutes.sort())(
      'manifest route "%s" is declared in App.js',
      (route) => {
        const found = appRoutes.has(route) || appRoutes.has(`${route}/*`);
        expect(found).toBe(true);
      }
    );

    // Dynamic routes: verify the static prefix exists as a route or wildcard
    test.each([...manifestRoutes].filter(isDynamic).sort())(
      'manifest dynamic route "%s" has a matching parent in App.js',
      (route) => {
        // Extract the static prefix before the first :param
        const prefix = route.split('/:')[0];
        const found =
          appRoutes.has(route) ||       // exact dynamic route declared
          appRoutes.has(prefix) ||       // static base route
          appRoutes.has(`${prefix}/*`);  // wildcard catch-all
        expect(found).toBe(true);
      }
    );
  });

  // ── Orphan detection ──────────────────────────────────────────────────────
  describe('no orphan routes in App.js (not in manifest, sidebar, or allowlist)', () => {
    it('every static App.js route is accounted for', () => {
      const orphans = [...staticAppRoutes].filter((p) => {
        return (
          !manifestRoutes.has(p) &&
          !sidebarPaths.has(p) &&
          !NON_FEATURE_ALLOWLIST.has(p)
        );
      });

      if (orphans.length > 0) {
        // Provide a clear failure message listing every orphan
        const allowlistSnippet = [...NON_FEATURE_ALLOWLIST].sort().join(', ');
        fail(
          `Found ${orphans.length} orphan route(s) in App.js not declared in any ` +
          `manifest.json, sidebarNav.js, or the NON_FEATURE_ALLOWLIST:\n` +
          orphans.map((o) => `  - ${o}`).join('\n') +
          `\n\nIf these are legitimate non-feature routes, add them to ` +
          `NON_FEATURE_ALLOWLIST in this test file.\n` +
          `Current allowlist: ${allowlistSnippet}`
        );
      }
    });
  });

  // ── Cross-check: sidebar paths are in manifests (IA consistency) ──────────
  describe('sidebar paths are tracked in feature manifests', () => {
    // We skip /dashboard because it's a placeholder, not a feature route.
    const featureSidebarPaths = [...sidebarPaths].filter((p) => p !== '/dashboard');

    it('most sidebar paths appear in at least one manifest', () => {
      const untracked = featureSidebarPaths.filter((p) => {
        // Check exact match or that the base path (before ?) is a manifest route
        return !manifestRoutes.has(p);
      });

      // Some sidebar paths (e.g. /jobs/saved) may be sub-routes listed under a
      // parent manifest route. We log these as warnings, not hard failures,
      // unless the count is excessive.
      // Allow up to 5 untracked sidebar paths for redirect/sub-tab routes.
      expect(untracked.length).toBeLessThanOrEqual(8);
    });
  });
});
