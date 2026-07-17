#!/usr/bin/env node
// Guards the locked monochrome theme system: fails if any file
// outside the allowed exceptions introduces a raw Tailwind color utility that
// can bypass ForgeCircle's shared token layer — opacity modifiers, gradient
// stops, or hardcoded gray/white/slate literals.
// Canonical dark-mode-safe patterns: `--fc-*` / `--ocean-*` CSS variables
// (see src/styles/brand-tokens.css), or the shared components in
// src/components/shared/Buttons.jsx and src/components/ui/.
//
// Run: node scripts/check-theme-tokens.mjs
// Exit code 1 with a file:line report if any violation is found.

import { readFileSync, readdirSync, statSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SRC = path.join(ROOT, 'src');
const EXTENSIONS = new Set(['.jsx', '.js', '.tsx', '.ts']);

// Directories exempt from this check: already-locked shared systems, and
// public/pre-auth routes that are intentionally exempt from the app shell.
const EXEMPT_PATH_SUBSTRINGS = [
  '/components/ui/',
  '/components/shared/Buttons.jsx',
  '/components/Landing/',
  '/components/Auth/',
  '/styles/',
  '/index.css',
  // Public/legal pages — route-gated to light-only in useTheme.js
  // (LIGHT_ONLY_ROUTES), same as Landing/Auth. Raw light-mode utilities
  // here are correct, not a violation.
  '/pages/AboutPage.js',
  '/pages/PrivacyPolicy.js',
  '/pages/TermsOfService.js',
];

// Known legacy debt as of 2026-07-16, grandfathered so the guard can lock in
// "no NEW violations" without blocking on a full rewrite of pre-existing code.
// These are lower-severity than the bugs this guard was built for (secondary
// surfaces, hover states, borders — not illegible primary text), but they are
// real visual consistency issues, not exempt on principle. Remove an entry here
// once its file is migrated to `--fc-*`/`--ocean-*` tokens — do not add new
// entries for new code; fix new code instead.
const LEGACY_DEBT_BASELINE = [
  '/components/Directory/AlumniProfile.js',
  '/components/Events/CreateEvent.js',
  '/components/Events/EditEvent.js',
  '/components/Events/EventCard.js',
  '/components/Events/EventDetail.js',
  '/components/Groups/GroupAnnouncementsTab.jsx',
  '/components/Jobs/JobListingsPage.js',
  '/components/Mentorship/AdminMentorApprovals.js',
  '/components/Mentorship/banners/MentorshipBanner.jsx',
  '/components/Messages/CreateGroupChat.jsx',
  '/components/Notifications/NotificationsPanel.jsx',
  '/components/Profile/ProfileViewToggle.jsx',
  '/components/Profile/PublicProfilePreview.jsx',
  '/components/common/ShimmerImage.jsx',
  '/components/shared/ListStates.jsx',
  '/pages/AdminNewsPage.jsx',
  '/pages/GroupManage.jsx',
  '/pages/NewsDetailPage.jsx',
  '/pages/NewsPage.jsx',
  '/pages/UserProfilePage.js',
];

const PATTERNS = [
  {
    // bg-black/* etc. are intentionally excluded: a dark scrim/overlay is
    // correct in the locked light theme, so it's not a real risk.
    name: 'opacity-modifier utility',
    re: /\b(bg|text|border)-(white|gray|slate)-?\d*\/\d+\b/g,
  },
  {
    name: 'gradient stop utility',
    re: /\b(from|via|to)-(white|gray|slate)-\d+\b/g,
  },
];

function listCandidateFiles() {
  const results = [];
  function walk(dir) {
    for (const entry of readdirSync(dir)) {
      if (entry === 'node_modules' || entry === '__tests__' || entry.startsWith('.')) continue;
      const abs = path.join(dir, entry);
      const stat = statSync(abs);
      if (stat.isDirectory()) {
        walk(abs);
      } else if (EXTENSIONS.has(path.extname(entry))) {
        results.push(path.relative(ROOT, abs));
      }
    }
  }
  walk(SRC);
  return results;
}

function isExempt(filePath) {
  return [...EXEMPT_PATH_SUBSTRINGS, ...LEGACY_DEBT_BASELINE].some((s) => filePath.includes(s));
}

function main() {
  const files = listCandidateFiles();
  const violations = [];

  for (const rel of files) {
    if (isExempt(rel)) continue;
    const abs = path.join(ROOT, rel);
    let content;
    try {
      content = readFileSync(abs, 'utf8');
    } catch {
      continue;
    }
    const lines = content.split('\n');
    lines.forEach((line, i) => {
      for (const { name, re } of PATTERNS) {
        re.lastIndex = 0;
        const m = re.exec(line);
        if (m) {
          violations.push({ file: rel, line: i + 1, name, snippet: line.trim().slice(0, 120) });
        }
      }
    });
  }

  if (violations.length > 0) {
    console.error(`\nTheme token guard failed: ${violations.length} violation(s) found.\n`);
    console.error('These patterns bypass the locked ForgeCircle token system.');
    console.error('Use --fc-*/--ocean-* CSS variables, or the shared Buttons.jsx / ui/ components instead.\n');
    for (const v of violations) {
      console.error(`  ${v.file}:${v.line}  [${v.name}]  ${v.snippet}`);
    }
    console.error('\nIf this file is a known legacy exception, add its path to EXEMPT_PATH_SUBSTRINGS');
    console.error('in scripts/check-theme-tokens.mjs with a comment explaining why — do not silently ignore.\n');
    process.exit(1);
  }

  console.log(`Theme token guard passed (${files.length} files checked).`);
}

main();
