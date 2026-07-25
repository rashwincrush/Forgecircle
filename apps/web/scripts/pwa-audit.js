/**
 * ForgeCircle PWA Installability Audit
 *
 * Validates all PWA installability criteria that Lighthouse 12 no longer
 * checks (the PWA category was removed in Lighthouse 10+). This script
 * replicates the Chrome PWA installability checks:
 *
 *  1. Web app manifest exists and is linked from index.html
 *  2. Manifest has required fields (name/short_name, start_url, display, icons)
 *  3. At least one icon is 192x192+ with purpose "any" or "maskable"
 *  4. display is "standalone", "fullscreen", or "minimal-ui"
 *  5. Service worker exists at /sw.js and is registered in app code
 *  6. SW has a fetch handler (required for offline support)
 *  7. Served over HTTPS (checked at deploy time, not here)
 *  8. apple-touch-icon link present (iOS)
 *  9. theme-color meta tag present
 * 10. offline.html fallback exists
 *
 * Run: node scripts/pwa-audit.js
 */
import fs from 'fs';
import path from 'path';

const BUILD_DIR = path.join(process.cwd(), 'build');
const SRC_DIR = path.join(process.cwd(), 'src');
const PUBLIC_DIR = path.join(process.cwd(), 'public');

let passed = 0;
let failed = 0;
const results = [];

function check(name, condition, detail = '') {
  const status = condition ? 'PASS' : 'FAIL';
  if (condition) passed++;
  else failed++;
  results.push({ name, status, detail });
  console.log(`  [${status}] ${name}${detail ? ` — ${detail}` : ''}`);
}

function fileExists(p) {
  try {
    return fs.statSync(p).isFile();
  } catch {
    return false;
  }
}

function readJSON(p) {
  try {
    return JSON.parse(fs.readFileSync(p, 'utf-8'));
  } catch (e) {
    return null;
  }
}

console.log('\n========================================');
console.log(' ForgeCircle PWA Installability Audit');
console.log('========================================\n');

// ── 1. index.html manifest link ────────────────────────────────────────
console.log('─ index.html PWA tags ─');
const indexHtml = fs.readFileSync(path.join(BUILD_DIR, 'index.html'), 'utf-8');
check(
  'manifest link in index.html',
  /rel=["']manifest["']/.test(indexHtml),
  'rel="manifest" href="/manifest.json"'
);
check(
  'theme-color meta in index.html',
  /name=["']theme-color["']/.test(indexHtml),
  'content="#2D9D7D"'
);
check(
  'apple-touch-icon in index.html',
  /rel=["']apple-touch-icon["']/.test(indexHtml),
  'href="/logo.jpeg"'
);

// ── 2. Manifest required fields ────────────────────────────────────────
console.log('\n─ manifest.json required fields ─');
const manifest = readJSON(path.join(BUILD_DIR, 'manifest.json'));
check('manifest.json is valid JSON', manifest !== null);
if (manifest) {
  check('has name', !!manifest.name, manifest.name);
  check('has short_name', !!manifest.short_name, manifest.short_name);
  check('has start_url', !!manifest.start_url, manifest.start_url);
  check(
    'display is standalone/fullscreen/minimal-ui',
    ['standalone', 'fullscreen', 'minimal-ui'].includes(manifest.display),
    manifest.display
  );
  check('has theme_color', !!manifest.theme_color, manifest.theme_color);
  check('has background_color', !!manifest.background_color, manifest.background_color);
  check('has icons array', Array.isArray(manifest.icons) && manifest.icons.length > 0,
    `${manifest.icons?.length || 0} icons`);

  // ── 3. Icon size + purpose ───────────────────────────────────────────
  console.log('\n─ icon installability criteria ─');
  const icons = manifest.icons || [];
  const has192 = icons.some(
    (i) => parseInt(i.sizes?.split('x')[0], 10) >= 192
  );
  const has512 = icons.some(
    (i) => parseInt(i.sizes?.split('x')[0], 10) >= 512
  );
  const hasMaskable = icons.some(
    (i) => i.purpose && i.purpose.includes('maskable')
  );
  const hasAny = icons.some(
    (i) => !i.purpose || i.purpose.includes('any')
  );
  check('has 192x192+ icon', has192, 'required for Android install');
  check('has 512x512+ icon', has512, 'required for splash screen');
  check('has maskable icon', hasMaskable, 'required for Android adaptive icons');
  check('has "any" purpose icon', hasAny, 'required for iOS home screen');
}

// ── 4. Service worker ──────────────────────────────────────────────────
console.log('\n─ service worker ─');
const swPath = path.join(BUILD_DIR, 'sw.js');
check('sw.js exists in build output', fileExists(swPath));
if (fileExists(swPath)) {
  const sw = fs.readFileSync(swPath, 'utf-8');
  check('SW has install listener', /addEventListener\s*\(\s*['"]install['"]/.test(sw));
  check('SW has activate listener', /addEventListener\s*\(\s*['"]activate['"]/.test(sw));
  check('SW has fetch listener', /addEventListener\s*\(\s*['"]fetch['"]/.test(sw),
    'required for offline support');
  check('SW caches offline.html', /offline\.html/.test(sw));
  check('SW has skipWaiting', /skipWaiting/.test(sw));
  check('SW has clients.claim', /clients\.claim/.test(sw));
}

// ── 5. SW registration in app code ─────────────────────────────────────
console.log('\n─ SW registration ─');
const pwaUtil = fs.readFileSync(path.join(SRC_DIR, 'utils', 'pwa.js'), 'utf-8');
check(
  'SW registered in src/utils/pwa.js',
  /serviceWorker\.register/.test(pwaUtil),
  'navigator.serviceWorker.register("/sw.js")'
);

// ── 6. Offline fallback page ───────────────────────────────────────────
console.log('\n─ offline fallback ─');
const offlinePath = path.join(BUILD_DIR, 'offline.html');
check('offline.html exists in build', fileExists(offlinePath));
if (fileExists(offlinePath)) {
  const offline = fs.readFileSync(offlinePath, 'utf-8');
  check('offline.html is HTML5', /<!doctype html>/i.test(offline));
  check('offline.html has retry button', /location\.reload/.test(offline));
  check('offline.html has theme-color', /#2D9D7D/i.test(offline));
}

// ── 7. Role-scoped manifests ───────────────────────────────────────────
console.log('\n─ role-scoped manifests ─');
const roleManifests = [
  'manifest-alumni.json',
  'manifest-student.json',
  'manifest-employer.json',
  'manifest-admin.json',
  'manifest-super_admin.json',
  'manifest-placement_officer.json',
];
for (const f of roleManifests) {
  const m = readJSON(path.join(BUILD_DIR, f));
  check(`${f} exists and valid`, m !== null);
  if (m) {
    check(`${f} has distinct start_url`, m.start_url && m.start_url !== '/',
      m.start_url);
  }
}

// ── Summary ────────────────────────────────────────────────────────────
console.log('\n========================================');
console.log(` PWA Audit Summary`);
console.log(`   Passed: ${passed}`);
console.log(`   Failed: ${failed}`);
console.log(`   Total:  ${passed + failed}`);
console.log('========================================\n');

if (failed > 0) {
  console.log('Failed checks:');
  results.filter((r) => r.status === 'FAIL').forEach((r) => {
    console.log(`  ✗ ${r.name}${r.detail ? ` — ${r.detail}` : ''}`);
  });
  process.exit(1);
} else {
  console.log('✓ All PWA installability criteria met.');
  process.exit(0);
}
