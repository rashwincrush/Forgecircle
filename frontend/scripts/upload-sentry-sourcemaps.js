/**
 * Sentry Source Map Upload Guard Script
 *
 * Behavior:
 * - Checks for required environment variables.
 * - If any are missing, prints a warning and exits 0 (does NOT fail the build).
 * - If all are present, injects debug IDs into source maps and uploads them to Sentry.
 * - Optionally deletes .map files from build output after successful upload.
 *
 * Required env vars:
 *   SENTRY_AUTH_TOKEN
 *   SENTRY_ORG
 *   SENTRY_PROJECT
 *   REACT_APP_RELEASE_VERSION (or REACT_APP_APP_VERSION)
 *
 * Usage:
 *   node scripts/upload-sentry-sourcemaps.js
 *
 * This script is NOT wired into the default build pipeline.
 * It must be invoked manually or from a CI step after env vars are confirmed.
 */

const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const REQUIRED = [
  'SENTRY_AUTH_TOKEN',
  'SENTRY_ORG',
  'SENTRY_PROJECT',
];

const release =
  process.env.REACT_APP_RELEASE_VERSION ||
  process.env.REACT_APP_APP_VERSION ||
  null;

function checkEnv() {
  const missing = REQUIRED.filter((key) => !process.env[key]);
  if (!release) {
    missing.push('REACT_APP_RELEASE_VERSION (or REACT_APP_APP_VERSION)');
  }
  return missing;
}

function run(cmd, opts = {}) {
  console.log(`> ${cmd}`);
  execSync(cmd, { stdio: 'inherit', ...opts });
}

function main() {
  const missing = checkEnv();
  if (missing.length > 0) {
    console.warn(
      '[Sentry Source Maps] Skipping upload. Missing env vars:\n  - ' +
        missing.join('\n  - ')
    );
    console.warn(
      'Set them in Vercel dashboard or CI secrets, then run:\n  npm run sentry:sourcemaps:upload'
    );
    process.exit(0);
  }

  const buildDir = path.join(__dirname, '..', 'build', 'static', 'js');
  if (!fs.existsSync(buildDir)) {
    console.warn(`[Sentry Source Maps] Build directory not found: ${buildDir}`);
    process.exit(0);
  }

  const mapFiles = fs
    .readdirSync(buildDir)
    .filter((f) => f.endsWith('.map'));

  if (mapFiles.length === 0) {
    console.warn('[Sentry Source Maps] No .map files found. Nothing to upload.');
    process.exit(0);
  }

  console.log(`[Sentry Source Maps] Found ${mapFiles.length} map file(s).`);

  // 1. Inject debug IDs into source maps (required for Sentry v8+)
  try {
    run(
      `npx sentry-cli sourcemaps inject --output ${buildDir} ${buildDir}`
    );
  } catch (e) {
    console.error('[Sentry Source Maps] Inject failed:', e.message);
    process.exit(1);
  }

  // 2. Upload source maps to Sentry
  try {
    run(
      `npx sentry-cli sourcemaps upload --release "${release}" ${buildDir}`
    );
  } catch (e) {
    console.error('[Sentry Source Maps] Upload failed:', e.message);
    process.exit(1);
  }

  // 3. Delete .map files from build output so they are not publicly served
  const cleanup = process.env.SENTRY_CLEANUP_MAPS !== 'false';
  if (cleanup) {
    mapFiles.forEach((f) => {
      const p = path.join(buildDir, f);
      try {
        fs.unlinkSync(p);
        console.log(`[Sentry Source Maps] Removed ${p}`);
      } catch (e) {
        console.warn(`[Sentry Source Maps] Could not remove ${p}:`, e.message);
      }
    });
  } else {
    console.log('[Sentry Source Maps] Cleanup skipped (SENTRY_CLEANUP_MAPS=false).');
  }

  console.log('[Sentry Source Maps] Done.');
}

main();
