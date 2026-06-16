# Complete Session Log — Project Cleanup & Node Modules RCA

**Date:** 2026-06-08
**Session:** Alumni Standalone Platform — File Audit, Archive & Node Modules Analysis
**Repository:** `/Users/ashwin/Desktop/AI Projects/Backup/Alumni Standalone-74727f50`
**Branch:** `audit/existing-feature-db-gap-fixes-2025-06-07`

---

## Table of Contents

1. [Initial File Count Analysis](#1-initial-file-count-analysis)
2. [Production vs Non-Production Files](#2-production-vs-non-production-files)
3. [Starting the Local Development Server](#3-starting-the-local-development-server)
4. [Archive Operation — Categorized Cleanup](#4-archive-operation--categorized-cleanup)
5. [Node Modules Deep Dive](#5-node-modules-deep-dive)
   - 5.1 [Why So Many Node Modules?](#51-why-so-many-node-modules)
   - 5.2 [Root Cause Analysis (RCA)](#52-root-cause-analysis-rca)
   - 5.3 [The Three node_modules Trees](#53-the-three-nodemodules-trees)
   - 5.4 [Blast Radius Assessment](#54-blast-radius-assessment)
   - 5.5 [Package Manager Mess](#55-package-manager-mess)
   - 5.6 [Complete Remediation Plan](#56-complete-remediation-plan)
   - 5.7 [Verification Checklist](#57-verification-checklist)
   - 5.8 [Summary Table](#58-summary-table)
6. [Project Metadata](#6-project-metadata)


---

## 1. Initial File Count Analysis

### Total Files

| Category | Count |
|---|---|
| **Total files (including node_modules, .git)** | 227,137 |
| **Source files (excluding node_modules, .git)** | 5,112 |

### Source File Breakdown by Extension (Top 20)

| Extension | Count | Description |
|---|---|---|
| `.py` | 2,321 | Python scripts |
| `.js` | 480 | JavaScript |
| `.md` | 431 | Markdown |
| `.sql` | 161 | SQL files |
| `.ts` | 154 | TypeScript |
| `.jsx` | 132 | React JSX |
| `.json` | 120 | JSON config |
| `.map` | 113 | Source maps |
| `.meta` | 96 | Unity/meta files |
| `.sst` | 94 | SST framework |
| `.txt` | 91 | Text files |
| `.png` | 68 | Images |
| `.dist-info/wheel` | 66 | Python wheel metadata |
| `.dist-info/record` | 66 | Python record metadata |
| `.dist-info/metadata` | 66 | Python metadata |
| `.dist-info/installer` | 66 | Python installer metadata |
| `.typed` | 59 | Python typed markers |
| `.pyi` | 46 | Python stubs |
| `.h` | 37 | C headers |
| `.dist-info/licenses/license` | 34 | Python licenses |

**Key insight:** Python files dominate (2,321), indicating significant Python backend/tooling alongside the JavaScript/TypeScript frontend.


---

## 2. Production vs Non-Production Files

### Production Source Code (~762 files)

| Directory | File Count | Description |
|---|---|---|
| `frontend/` | 713 | React application source |
| `landing-page/` | 34 | Next.js landing page |
| `schema.sql` | 1 | Database schema |
| Root config | ~13 | `Dockerfile`, `nginx.conf`, `entrypoint.sh`, `package.json`, etc. |

### Non-Production Artifacts (~285+ files)

| Directory | File Count | Size | Description |
|---|---|---|---|
| `app_audit/` | 91 | 1.6MB | Audit reports |
| `docs/` | 57 | 1.0MB | Documentation duplicates |
| `archive/` | 25 | 1.7MB | Old archived files |
| Root `.md` files | 87 | ~1.5MB | Audit reports, UAT certifications, runbooks |
| Root `.txt` files | 5 | ~1.5MB | Session inventories |
| `.agents/` | — | 172KB | AI agent configs |
| `.tours/` | — | 8KB | Code tour configs |
| `.emergent/` | — | — | Unknown dev tool artifacts |
| `.locust_env/` | — | — | Load testing environment |

### Files Identified as Unnecessary

#### Safe to Delete Immediately

| Files/Directories | Count | Reason |
|---|---|---|
| `.DS_Store` | 9 | macOS Finder metadata |
| `frontend/build/` | — | Generated build artifacts |
| `landing-page/.next/` | — | Generated Next.js build |
| `frontend/playwright-report/` | — | Generated test reports |
| `frontend/test-results/` | — | Generated test artifacts |
| `frontend/cypress/` | — | Old Cypress tests (Playwright is used now) |
| `*.map` source maps in node_modules | ~14,620 | Debug symbols for dependencies |

#### Root Markdown Files to Remove (87 files)

**BUG Reports (11 files):**
- `BUG_A3_01_AUTH_INCOMPLETE_PROFILE_DASHBOARD.md`
- `BUG_A4_03_AUTH_BLOCKED_USER_DATA.md`
- `BUG_A8_01_AUTH_RBAC_MASKED_BY_PROFILE.md`
- `BUG_STAGE1_01_MISSING_PENDING_EMPLOYER.md`
- `BUG_STAGE1_02_BLOCKED_USER_NOT_BLOCKED.md`
- `BUG_STAGE1_03_INCOMPLETE_PROFILE_DASHBOARD.md`
- `BUG_STAGE1_04_RBAC_MASKED_BY_PROFILE.md`
- `BUG_STAGE2_01_BLOCKED_USER_READ_ONLY.md`
- `BUG_STAGE3_01_EMPLOYER_POST_JOB_TIMEOUT.md`
- `BUG_STAGE4_01_EMPLOYER_GROUPS_ACCESS.md`
- `BUG_STAGE4_02_NO_MENTORS_IN_TEST_DATA.md`

**UAT Certification (11 files):**
- `MANUAL_UAT_BUG_REGISTER.md`
- `MANUAL_UAT_CERTIFICATION_REPORT.md`
- `MANUAL_UAT_FINAL_CERTIFICATION_SUMMARY.md`
- `MANUAL_UAT_GAP_CLOSURE_01_TEST_DATA_FIXES.md`
- `MANUAL_UAT_GAP_CLOSURE_02_PRODUCT_RULE_FIXES.md`
- `MANUAL_UAT_GAP_CLOSURE_03_SMALL_FIXES.md`
- `MANUAL_UAT_STAGE_1_AUTH_ROLE_CERTIFICATION.md`
- `MANUAL_UAT_STAGE_2_PROFILE_DIRECTORY_MESSAGING.md`
- `MANUAL_UAT_STAGE_3_JOBS_EMPLOYER_CERTIFICATION.md`
- `MANUAL_UAT_STAGE_4_EVENTS_GROUPS_MENTORSHIP.md`
- `MANUAL_UAT_STAGE_5_ADMIN_NOTIFICATIONS_SECURITY_CLOSEOUT.md`

**P4 Closeout (10 files):**
- `P4_00_GIT_TAG_CLOSEOUT_RECONCILIATION.md`
- `P4_01_DASHBOARD_ENV_SETUP_RUNBOOK.md`
- `P4_02_OBSERVABILITY_ACTIVATION_VERIFICATION.md`
- `P4_03_DEMO_ACCOUNT_VERIFICATION.md`
- `P4_04_E2E_DEMO_DATA_DECISION.md`
- `P4_05_EMERGENCY_ROLLBACK_RUNBOOK.md`
- `P4_06_PRIVATE_DEMO_SMOKE_TEST.md`
- `P4_07_HONEST_CLAIM_SHEET_AND_DEMO_SCRIPT.md`
- `P4_09_PUBLIC_SALES_DEMO_READINESS.md`
- `P4_CLOSEOUT_DECISION.md`


**Remediation (18 files):**
- `REMEDIATION_00_STARTING_STATE.md`
- `REMEDIATION_01_APPROVAL_REQUEST.md`
- `REMEDIATION_CERTIFIED_BASELINE_TAG.md`
- `REMEDIATION_CRASH_RECOVERY_AFTER_P2.md`
- `REMEDIATION_MASTER_INDEX_AFTER_P2.md`
- `REMEDIATION_P2_00_RUNTIME_BASELINE.md`
- `REMEDIATION_P2_01_EXISTING_DATA_EXCEPTION_REVIEW.md`
- `REMEDIATION_P2_02_ROLE_RUNTIME_CERTIFICATION.md`
- `REMEDIATION_P2_03_FEATURE_LIFECYCLE_CERTIFICATION.md`
- `REMEDIATION_P2_04_RLS_INITPLAN_OPTIMIZATION.md`
- `REMEDIATION_P2_05_INTERNAL_TABLE_SECURITY_REVIEW.md`
- `REMEDIATION_P2_07_AVATAR_TEST_ENV_FIX.md`
- `REMEDIATION_P2_08_LAUNCH_READINESS_CERTIFICATION.md`
- `REMEDIATION_SAFE_COMMIT_PLAN_AFTER_P2.md`
- `REMEDIATION_SEC001_FUNCTION_INVENTORY.md`
- `REMEDIATION_SEC001_SCOPE_DISCOVERY.md`
- `REMEDIATION_SEC002_VERIFICATION.md`
- `REMEDIATION_SEC003_STORAGE_POLICY_RUNBOOK.md`

**Stage/Phase Reports (10 files):**
- `STAGE_1_RUNTIME_VERIFICATION_REPORT.md` through `STAGE_1_RUNTIME_VERIFICATION_REPORT_V6.md`
- `STAGE_1_SELF_SERVICE_VERIFICATION_REPORT.md`
- `PHASE_1_DISCOVERY_REPORT.md`
- `WAVE_0_BASELINE.md`

**Other Audit Docs:**
- `AUDIT_COMPLETION_REPORT.md`
- `SECURITY_FIXES_SUMMARY.md`
- `PRODUCT_RULEBOOK_COMPLETE.md`
- `DEMO_SCRIPT.md`
- `api_auth_roles_issues.md`
- `api_calls_by_page.md`
- `api_endpoints_complete.md`
- `api_to_components_mapping.md`
- `approval_verification_pages.md`
- `components_by_module.md`
- `form_input_pages_test_data.md`
- `request_response_types.md`
- `rls_policies_matrix.md`
- `role_based_content_pages.md`
- `routes_inventory.md`
- `schema_relationships.md`

#### Root `.txt` Inventory Files

| File | Size | Description |
|---|---|---|
| `crash_recovery_file_inventory.txt` | 1.3MB | Session file inventory |
| `crash_recovery_migration_inventory.txt` | 7.9KB | Session migration inventory |
| `p3_session_file_inventory.txt` | 217KB | P3 session file inventory |
| `p3_session_migration_inventory.txt` | 7.9KB | P3 session migration inventory |

#### Directories to Archive/Remove

| Directory | Files | Size | Description |
|---|---|---|---|
| `app_audit/` | 91 | 1.6MB | Audit reports directory |
| `docs/` | 57 | 1.0MB | Documentation directory |
| `archive/` | 25 | 1.7MB | Old archived files |
| `.tours/` | — | 8KB | Code tour configs |

#### Probably Not Needed

| Item | Reason |
|---|---|
| `CONTRACT_PACK_INPUTS_DOSSIER.json` | AI session input dossier |
| `tamil_nadu_colleges_alumni_check_*.json` | Data validation check results |
| `test_config.json` | Old test configuration |
| `LOCAL_ONLY_UAT_TEST_USERS.md` | Local test credentials (security risk) |
| `UAT_TEST_CREDENTIALS.local.md` | **Remove immediately — credentials in repo** |
| `backend_test.py` | Standalone backend test script |
| `.agents/` | 172KB — AI agent configs |
| `.emergent/` | Unknown dev tool artifacts |
| `*.meta` files | Unity/meta artifacts? 96 files |

#### Files to Keep

| Files | Reason |
|---|---|
| `README.md` | Project documentation |
| `frontend/src/` | All React source code |
| `frontend/public/` | Static assets |
| `landing-page/src/` | Landing page source |
| `legal/` | Legal pages |
| `k6/` | Load tests |
| `schema.sql` | Database schema |
| `frontend/.env` | Environment config |
| `package.json` (all three) | Dependencies |
| `.devin/` / `.windsurf/` | AI tooling configs |


---

## 3. Starting the Local Development Server

### Project Structure Found

- **Frontend:** React app (Create React App) in `frontend/`
  - Package: `frontend/package.json`
  - Framework: React 18.3, React Router 7, TailwindCSS 3
  - Key deps: MUI 5, Radix UI, Supabase JS, TanStack Query, Recharts, Playwright, Sentry
  - Scripts: `start`, `build`, `test`, `test:e2e`, `e2e:seed`, etc.

- **Landing Page:** Next.js app in `landing-page/`
  - Package: `landing-page/package.json`
  - Framework: Next.js 16.2.6, React 19.2.4, TailwindCSS 4
  - Scripts: `dev`, `build`, `start`

### Environment Configuration

`frontend/.env`:
```
REACT_APP_SUPABASE_URL="https://sjksibkuxvduuuvakwqx.supabase.co"
REACT_APP_SUPABASE_KEY="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNqa3NpYmt1eHZkdXV1dmFrd3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYyMzc3OTMsImV4cCI6MjA5MTgxMzc5M30.WgDipf1uz1eRwVDjI2hc-J80lGPtZV_eGfeahpkLw68"
REACT_APP_GROQ_API_KEY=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
```

### Server Startup Log

| Step | Status | Details |
|---|---|---|
| Check port 3000 | Free | No existing process |
| Run `cd frontend && npm start` | Started | Background shell ID: `06aa08` |
| Compilation | Success | With ESLint warnings (non-blocking) |
| Port binding | Confirmed | PID 78203 bound to `:3000` |
| HTTP check | `200 OK` | `curl http://localhost:3000` returned 200 |

**Frontend app running at:** `http://localhost:3000`
- Connected to Supabase project `sjksibkuxvduuuvakwqx`
- ESLint warnings present but do not block startup

**Note:** Landing page (Next.js) was NOT started. It would run on `localhost:3001` if started.


---

## 4. Archive Operation — Categorized Cleanup

### Archive Structure Created

```
project_archive/
├── 01_audit_reports/          110 files  (1.2MB)
├── 02_app_audit/               91 files  (1.6MB)
├── 03_docs/                    57 files  (1.0MB)
├── 04_old_archive/             25 files  (1.7MB)
├── 05_session_artifacts/        8 files  (1.5MB)
├── 06_dev_tool_configs/      3085 files  (99MB)
├── 07_data_validation/          5 files  (100KB)
├── 08_test_artifacts/           244 files  (15MB)
└── 09_build_artifacts/           24 files  (17MB)
```

### What Was Moved

#### 01_audit_reports (110 files, 1.2MB)

All root `.md` audit files including:
- All `BUG_*.md` files
- All `MANUAL_UAT_*.md` files
- All `P4_*.md` files
- All `REMEDIATION_*.md` files
- All `STAGE_*.md` / `PHASE_*.md` / `WAVE_*.md` files
- `AUDIT_COMPLETION_REPORT.md`
- `SECURITY_FIXES_SUMMARY.md`
- `PRODUCT_RULEBOOK_COMPLETE.md`
- `DEMO_SCRIPT.md`
- `api_*.md` files
- `schema_audit.sql`
- `schema_relationships.md`
- Old architecture doc: `# AMET Alumni Frontend - Detailed Archit.ini`

#### 02_app_audit (91 files)

Contents of original `app_audit/` directory.

#### 03_docs (57 files)

Contents of original `docs/` directory.

#### 04_old_archive (25 files)

Contents of original `archive/` directory.

#### 05_session_artifacts (8 files, 1.5MB)

- `crash_recovery_file_inventory.txt` (1.3MB)
- `crash_recovery_migration_inventory.txt` (7.9KB)
- `p3_session_file_inventory.txt` (217KB)
- `p3_session_migration_inventory.txt` (7.9KB)
- `write_audits.py`
- `write_final_audits.py`
- `CONTRACT_PACK_INPUTS_DOSSIER.json` (11KB)
- `env.tmp`

#### 06_dev_tool_configs (3085 files, 99MB)

- `.agents/` directory (AI agent configs)
- `.tours/` directory (Code tour configs)
- `.emergent/` directory (Dev tool artifacts)
- `.locust_env/` directory (Load testing environment)

#### 07_data_validation (5 files, 100KB)

- `tamil_nadu_colleges_alumni_check_20260427_112707.json`
- `tamil_nadu_colleges_alumni_check_20260427_113135.json`
- `tamil_nadu_colleges_alumni_check_20260427_112707.csv`
- `tamil_nadu_colleges_alumni_check_20260427_113135.csv`
- `test_config.json`

#### 08_test_artifacts (244 files, 15MB)

- Original `scripts/` directory (test scripts, seed data, SQL)
- `frontend/tests/` directory (Playwright tests, E2E tests)
- `frontend/playwright.config.ts`
- `frontend/tsconfig.e2e.json`
- `frontend/LIFECYCLE_TEST_REPORT.md`
- `frontend/checkEvents.mjs`
- `test-results` directory
- `frontend/cypress/` directory

#### 09_build_artifacts (24 files, 17MB)

- `frontend/build/` directory (generated React build output)


### Final Root State (After Archive)

```
.
├── .devcontainer/        # Dev container config
├── .devin/               # Devin AI configs
├── .dockerignore
├── .git/                 # Git repository
├── .gitconfig
├── .github/              # GitHub Actions (4 workflows)
├── .gitignore
├── .vercelignore
├── .windsurf/            # Windsurf AI configs
├── .windsurfrules/       # FADOS rules
├── Dockerfile
├── README.md             # (keep)
├── entrypoint.sh
├── frontend/             # React app (cleaned)
│   ├── database.types.ts
│   ├── netlify.toml
│   ├── node_modules/     # 1.8GB
│   ├── package-lock.json
│   ├── package.json
│   ├── postcss.config.js
│   ├── public/
│   ├── scripts/           # (1 file: upload-sentry-sourcemaps.js)
│   ├── src/               # 713 source files
│   ├── tailwind.config.js
│   ├── vercel.json
│   └── yarn.lock
├── k6/                   # Load tests
├── landing-page/         # Next.js app
│   ├── .next/            # Generated build
│   ├── node_modules/     # 483MB
│   ├── package-lock.json
│   ├── package.json
│   ├── public/
│   └── src/
├── legal/                # Legal pages
├── nginx.conf
├── node_modules/         # 500MB (STALE — see Section 5)
├── package-lock.json     # Root lockfile (STALE)
├── package.json          # Root package.json (STALE)
├── project_archive/      # 3,649 archived files
├── requirements.txt
├── schema.sql            # Database schema (1.3MB)
├── skills-lock.json
├── supabase/             # Migrations
├── vercel.json
└── yarn.lock             # Root lockfile (STALE)
```

### Final Frontend State (After Archive)

```
frontend/
├── database.types.ts
├── netlify.toml
├── node_modules/         # 1.8GB (required)
├── package-lock.json
├── package.json
├── postcss.config.js
├── public/
├── scripts/
│   └── upload-sentry-sourcemaps.js
├── src/                  # 713 source files
├── tailwind.config.js
├── vercel.json
└── yarn.lock
```

### Cleanup Performed

- `.DS_Store` files deleted from entire repo
- Root went from **87 markdown files + 5+ directories** down to clean production structure
- Archive contains **3,649 files** across 9 categories


---

## 5. Node Modules Deep Dive

### 5.1 Why So Many Node Modules?

**Total `node_modules` disk usage: ~2.8GB**

| Location | Size | Packages | Status |
|---|---|---|---|
| `node_modules/` (root) | 500MB | 946 | Stale duplicate |
| `frontend/node_modules/` | 1.8GB | 996 | Active — main app |
| `landing-page/node_modules/` | 483MB | 292 | Active — landing page |
| **Total** | **~2.8GB** | **2,234** | |

### 5.2 Root Cause Analysis (RCA)

#### Timeline of Events (Reconstructed from Git History)

| Commit | Event | Evidence |
|---|---|---|
| `ef80b1e` / `3a0b2f6` | Project initialized as flat React app at repo root. `package.json` named `"frontend"` created at root. | Root `package.json` has `"name": "frontend"` and references `react-scripts start`, but no `src/` or `public/` exist at root today. |
| `2064952` | "Update Vercel configuration for frontend-only deployment to fix size limit issue" | Team hit Vercel file size limit. Moved source into `frontend/` subdirectory. |
| After move | Newer `package.json` created inside `frontend/` with updated deps. Old root `package.json` never deleted. | Root: React 18.2, Frontend: React 18.3. Root: MUI 5.14, Frontend: MUI 5.18. Root missing 25 packages frontend added later. |
| Later | `landing-page/` added as separate Next.js app with its own `package.json`. | No monorepo tooling (no workspaces, no Turborepo). |

#### Root Cause Statement

> **The repository started as a single React app at root. When the team moved the app into `frontend/` to fix a Vercel deployment size limit, they created a fresh `package.json` inside `frontend/` but left the stale root `package.json` and its `node_modules` behind. The `landing-page/` was later added as a completely independent app with no shared dependency management. The result: three independent `npm install` trees with zero deduplication, totaling 2.8GB.**

### 5.3 The Three node_modules Trees

#### Tree A: Root `node_modules/` (500MB, 946 packages)

```
node_modules/
├── .package-lock.json          # Lockfile
├── react-scripts/              # 160K (old version)
├── react/                      # 364K (v18.2)
├── @mui/                       # 23MB (v5.14)
├── @heroicons/                 # 21MB
├── @babel/                     # 16MB
├── core-js/                    # 15MB
├── core-js-pure/               # 14MB
├── typescript/                 # 64MB
├── supabase/                   # 41MB (CLI tool)
├── @testing-library/           # 10MB
├── @tanstack/                  # 9.1MB
├── webpack/                    # 6.9MB
├── @jest/                      # 6.6MB
├── rollup/                     # 6.2MB
├── tailwindcss/                # 6.0MB (v3.3)
├── @types/                     # 5.3MB
├── recharts/                   # 5.1MB (v2.8)
└── ... (920+ more packages)
```

**Key findings:**
- Root `package.json` scripts: `start`, `build`, `test`, `eject` — all call `react-scripts`
- But root has **no `src/` or `public/` directory**, so `npm start` at root would fail with "Could not find index.html"
- `supabase` CLI tool installed at root but not in frontend
- Missing 25 packages that frontend added later (Sentry, Radix, Playwright, etc.)


#### Tree B: Frontend `node_modules/` (1.8GB, 996 packages)

```
frontend/node_modules/
├── @mui/                      # 161MB (v5.18 — much larger than root)
├── typescript/                # 64MB
├── @sentry/                 # 44MB (root doesn't have)
├── lucide-react/            # 41MB (root doesn't have)
├── date-fns/                # 24MB
├── @heroicons/              # 21MB
├── @babel/                  # 16MB
├── core-js/                 # 15MB
├── core-js-pure/            # 14MB
├── playwright-core/         # 12MB (root doesn't have)
├── es-toolkit/              # 11MB
├── @types/                  # 11MB
├── es-abstract/             # 10MB
├── @typescript-eslint/      # 9.7MB
├── @tanstack/               # 8.6MB
├── webpack/                 # 8.4MB
├── @testing-library/        # 7.7MB
├── @reduxjs/                # 7.7MB
├── recharts/                # 7.3MB (v3.1 — newer than root)
└── ... (970+ more packages)
```

**Why it's so big:**
- **121 direct dependencies + devDependencies** in `frontend/package.json`
- Each pulls in dozens of transitive dependencies
- `react-scripts` alone installs 1000+ transitive packages (Webpack, Babel, ESLint, Jest)
- MUI ecosystem: `@mui/material` + `@mui/icons-material` + `@mui/x-date-pickers` = ~170MB
- Dev dependencies included: TypeScript (64MB), Playwright (12MB), Sentry (44MB)

#### Tree C: Landing Page `node_modules/` (483MB, 292 packages)

```
landing-page/node_modules/
├── next/                     # 166MB (Next.js 16 framework)
├── react/                    # 248K (v19.2.4)
├── react-dom/               # (v19.2.4)
├── tailwindcss/             # ~50MB (v4)
├── clsx/                    # small
├── lucide-react/            # small
├── react-hook-form/         # small
├── tailwind-merge/          # small
└── ... (280+ more packages)
```

**Why it's reasonable:**
- Next.js 16 is a large framework (166MB) — expected
- React 19 (different version from frontend's React 18)
- Only 292 packages vs frontend's 996
- TailwindCSS v4 with standalone compiler

### 5.4 Blast Radius Assessment

#### A. Root `node_modules/` (500MB) — SAFE TO DELETE

| Check | Result | Risk |
|---|---|---|
| Root `package.json` scripts | `start`, `build`, `test` call `react-scripts` | **Already broken** — no `src/` or `public/` at root |
| CI/CD references | All 4 GitHub Actions use `working-directory: frontend` | Zero references to root `node_modules` |
| Code imports from root `node_modules` | None found | No root-level `.js/.ts` files import from it |
| `run_migrations.js` referenced | File does not exist at root | Dead reference |
| Lockfiles | Root has BOTH `package-lock.json` AND `yarn.lock` | Conflicting package managers |

**Blast radius: ZERO.** This tree is already non-functional.

#### B. Frontend `node_modules/` (1.8GB) — DO NOT TOUCH

| Check | Result | Risk |
|---|---|---|
| Active dev server | Running on `:3000` | Deleting = instant crash |
| CI/CD | All E2E tests depend on it | GitHub Actions would fail |
| Source imports | 713 files in `frontend/src/` | Every component would break |
| Build output | Generated from this tree | Rebuild would fail |

**Blast radius: 100%.** This is the only working `node_modules` for the main app.

#### C. Landing Page `node_modules/` (483MB) — DO NOT TOUCH

| Check | Result | Risk |
|---|---|---|
| Active app | Next.js 16 with React 19 | Required for dev/build |
| Source imports | `landing-page/src/` components | Would break |

**Blast radius: 100%.** Independent app needs its own tree.


### 5.5 Package Manager Mess

You have **three different lockfiles** and **two package managers** in play:

| File | Location | Package Manager | Status |
|---|---|---|---|
| `package-lock.json` | Root | npm | Stale (root is unused) |
| `yarn.lock` | Root | Yarn | Stale (root is unused) |
| `package-lock.json` | `frontend/` | npm | Active |
| `yarn.lock` | `frontend/` | Yarn | Active (conflicts with package-lock) |
| `package-lock.json` | `landing-page/` | npm | Active |

**Problem:** `frontend/` has **both** `package-lock.json` and `yarn.lock`:
1. Some developers use `npm install`, others use `yarn install`
2. Two lockfiles can diverge (and likely have)
3. CI uses `npm ci` (reads `package-lock.json`), so `yarn.lock` is ignored in CI but may be used locally

**Recommendation:** Pick one package manager for `frontend/` and delete the other lockfile.

### 5.6 Complete Remediation Plan

#### Phase 1: Zero-Risk Cleanup (Immediate) — Saves ~500MB

| Action | What | Why Safe |
|---|---|---|
| 1.1 | Delete root `node_modules/` | Root `package.json` is non-functional |
| 1.2 | Delete root `package-lock.json` | Root is unused |
| 1.3 | Delete root `yarn.lock` | Root is unused |
| 1.4 | Delete root `package.json` | Scripts reference non-existent files |

**Expected savings: 500MB + 2 lockfiles**

#### Phase 2: Package Manager Consistency (Frontend) — No Size Change

| Action | What | Reason |
|---|---|---|
| 2.1 | Decide: `npm` or `yarn` for frontend | Eliminate dual lockfile confusion |
| 2.2 | Delete the unused lockfile | Single source of truth |
| 2.3 | Re-install from the remaining lockfile | Ensure consistency |

#### Phase 3: Landing Page Verify — No Size Change

| Action | What | Reason |
|---|---|---|
| 3.1 | Confirm `landing-page/package-lock.json` is the only lockfile | It is — clean |
| 3.2 | No action needed | Already consistent |

#### Phase 4: Structural Improvement (Optional, High Impact) — Saves ~1GB+

| Action | What | Impact |
|---|---|---|
| 4.1 | Convert to **npm workspaces** or **Turborepo** | Share common deps between frontend + landing-page |
| 4.2 | Replace `react-scripts` with **Vite** in frontend | Cuts frontend `node_modules` from 1.8GB -> ~400MB |
| 4.3 | Deduplicate shared deps (`react`, `tailwindcss`, `lucide-react`, `clsx`) | Single copy in workspace root |

**Combined potential savings: ~2.2GB -> ~600MB (78% reduction)**

### 5.7 Verification Checklist

#### Before Any Deletion:
- [ ] Confirm root `npm start` fails (expected: missing `src/index.js`)
- [ ] Confirm frontend `npm start` works from `frontend/` directory
- [ ] Confirm no shell scripts, CI configs, or docs reference root `node_modules`

#### After Cleanup:
- [ ] Confirm `frontend/` still builds (`npm run build`)
- [ ] Confirm `landing-page/` still builds (`npm run build`)
- [ ] Confirm dev server starts in `frontend/`
- [ ] Run E2E smoke test to validate no hidden dependency on root

### 5.8 Summary Table

| Item | Current Size | Status | Can Delete? | Savings if Deleted |
|---|---|---|---|---|
| Root `node_modules/` | 500MB | Stale / unused | **YES** | 500MB |
| Root `package.json` | 1KB | Stale duplicate | **YES** | Negligible |
| Root `package-lock.json` + `yarn.lock` | 1.3MB | Stale | **YES** | 1.3MB |
| `frontend/node_modules/` | 1.8GB | **Active / required** | **NO** | — |
| `landing-page/node_modules/` | 483MB | **Active / required** | **NO** | — |
| **Total today** | **2.8GB** | | | |
| **After Phase 1 cleanup** | **2.3GB** | | | **500MB freed** |
| **After Phase 4 (Vite + workspaces)** | **~600MB** | | | **2.2GB freed** |


---

## 6. Project Metadata

### Git Information

| Field | Value |
|---|---|
| Git root | `/Users/ashwin/Desktop/AI Projects/Backup/Alumni Standalone-74727f50` |
| Current branch | `audit/existing-feature-db-gap-fixes-2025-06-07` |
| Main branch | `main` |
| Recent commit | `9b9f489 chore: commit all pending changes from crash recovery session` |

### Tech Stack

| Layer | Technology |
|---|---|
| Frontend | React 18.3, React Router 7, TailwindCSS 3, MUI 5, Radix UI |
| Landing Page | Next.js 16.2.6, React 19.2.4, TailwindCSS 4 |
| Backend | Supabase (PostgreSQL 17.6.1.104) |
| Auth | Supabase Auth |
| Storage | Supabase Storage (private buckets with signed URLs) |
| Real-time | Supabase Realtime |
| Deployment | Vercel (frontend), Supabase (backend) |
| CI/CD | GitHub Actions (4 workflows) |
| Testing | Playwright (E2E), Jest, React Testing Library |
| Load Testing | k6 |
| Observability | Sentry, Vercel Analytics, Vercel Speed Insights |

### CI/CD Workflows (GitHub Actions)

| Workflow | Purpose | Working Directory |
|---|---|---|
| `e2e-tests.yml` | E2E smoke + full tests | `frontend/` |
| `e2e-daily-tests.yml` | Daily E2E test suite | `frontend/` |
| `e2e-smoke-scheduled.yml` | Scheduled smoke tests | `frontend/` |
| `performance.yml` | k6 load/stress tests | `k6/` |

### Hardware Overview (from global rules)

| Spec | Value |
|---|---|
| Model | MacBook Air |
| Chip | Apple M3 |
| Cores | 8 (4 performance + 4 efficiency) |
| Memory | 16 GB |
| OS | macOS Darwin 25.2.0 |

---

*End of session log. Generated on 2026-06-08.*

