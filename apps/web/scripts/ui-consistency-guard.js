/**
 * UI Consistency Guard
 *
 * Lightweight regression guard for the FC-UI-03 consistency contract.
 * It inspects *added* lines in the current git diff inside `apps/legacy/src/`
 * and fails the check if any newly introduced line violates the brand/token
 * contract or re-introduces auth-v2-* class usage in JSX/JS files.
 *
 * Approved token/theme files are excluded because they are allowed to contain
 * concrete JS/CSS colour literals that mirror `--fc-*` tokens.
 *
 * Usage:
 *   node scripts/ui-consistency-guard.js
 *
 * Exit codes:
 *   0 = no new violations detected
 *   1 = one or more new violations detected
 *
 * This guard is intentionally simple and does not add new dependencies.
 */

const { execSync } = require('child_process');
const path = require('path');

const APPROVED_TOKEN_FILES = new Set([
  'src/styles/brand-tokens.css',
  'src/styles/muiForgeCircleTheme.js',
  'tailwind.config.js',
  'tailwind.config.ts',
]);

// Core ForgeCircle brand hex values that must only live in approved token files.
// These mirror the locked palette in brand-tokens.css.
const BRAND_HEX_PATTERN = new RegExp(
  [
    '#0[Dd]9488',
    '#0[Ff]766[Ee]',
    '#[Cc][Cc][Ff][Bb][Ff]1',
    '#115[Ee]59',
    '#[Ff]59[Ee]0[Bb]',
    '#[Ff][Ee][Ff]3[Cc]7',
    '#92400[Ee]',
    '#111[Bb]2[Ee]',
    '#[Ff]3[Ff]6[Ff][Bb]',
    '#102[Aa]43',
    '#486581',
    '#829[Aa][Bb]1',
    '#16[Aa]34[Aa]',
    '#[Dd][Cc]2626',
    '#2563[Ee][Bb]',
  ].join('|'),
  'i'
);

const AUTH_V2_CLASS_PATTERN = /auth-v2-[a-zA-Z0-9_-]+/;

function isApprovedTokenFile(filePath) {
  const relative = path.relative(process.cwd(), filePath).replace(/^apps\/legacy\//, '');
  return APPROVED_TOKEN_FILES.has(relative);
}

function run() {
  let diff;
  try {
    diff = execSync('git diff -- src/', { encoding: 'utf-8', cwd: process.cwd() });
  } catch (err) {
    console.error('Failed to run git diff:', err.message);
    process.exit(1);
  }

  const lines = diff.split('\n');
  const violations = [];
  let currentFile = null;

  for (const rawLine of lines) {
    // Track the file being inspected.
    if (rawLine.startsWith('+++ ')) {
      const match = rawLine.match(/^\+\+\+ b\/(.*)$/);
      currentFile = match ? match[1] : null;
      continue;
    }

    // Only inspect added lines.
    if (!rawLine.startsWith('+')) continue;
    if (!currentFile) continue;
    if (isApprovedTokenFile(currentFile)) continue;

    const line = rawLine.slice(1);

    // Skip lines that are purely comments or string literals that reference
    // the guard itself (avoid self-flagging).
    if (line.trim().startsWith('//') || line.trim().startsWith('*')) continue;

    const hexMatch = line.match(BRAND_HEX_PATTERN);
    if (hexMatch) {
      violations.push({ file: currentFile, type: 'raw-brand-hex', value: hexMatch[0] });
      continue;
    }

    // Only flag auth-v2-* classes in JS/JSX source files, not in CSS files
    // where the legacy classes are defined.
    if (/\.(js|jsx|ts|tsx)$/.test(currentFile) && AUTH_V2_CLASS_PATTERN.test(line)) {
      const classMatch = line.match(AUTH_V2_CLASS_PATTERN);
      violations.push({ file: currentFile, type: 'auth-v2-class', value: classMatch[0] });
    }
  }

  if (violations.length === 0) {
    console.log('UI Consistency Guard: no new violations detected.');
    process.exit(0);
  }

  console.error('UI Consistency Guard: new violations detected in changed lines:');
  for (const v of violations) {
    console.error(`  [${v.type}] ${v.file}: ${v.value}`);
  }
  console.error(
    '\nFix guidance:\n' +
      '  - Use --fc-* CSS custom properties or the MUI theme bridge for colours.\n' +
      '  - Do not introduce new auth-v2-* classes; migrate to Tailwind/shadcn instead.\n' +
      '  - See docs/UI_ARCHITECTURE.md for the full contract.'
  );
  process.exit(1);
}

run();
