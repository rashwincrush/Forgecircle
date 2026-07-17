# FADOS E2E Runtime Proof Report — ForgeCircle Gate 3 Core Data Importer

**Run ID:** `2026-07-18-0140`  
**Scope:** Non-secret local validation and Playwright test loading for the Gate 3 importer proof.  
**Environment:** macOS, pnpm monorepo at `apps/web`, Node 20 (with deprecation notice for `@supabase/supabase-js`).  
**Verifier persona council:** `@QAEngineer + @DebugDeep + @SecurityAudit + @ClaimSafety`

---

## ClaimSafety Checkpoint

| Category | Statement |
|----------|-----------|
| **Proven from runtime** | `pnpm lint` exits `0` with 42 warnings and 0 errors. |
| **Proven from runtime** | `pnpm build` completes and emits `apps/web/build/index.html` and asset chunks. |
| **Proven from runtime** | `npx playwright test --list` successfully loads all 101 E2E tests in `apps/web/tests/e2e` and exits `0`. |
| **Proven from runtime** | Playwright config loads `apps/web/.env.e2e.local` and root `.env.e2e.local` (env count messages), but no values are printed. |
| **Not run** | No full `npx playwright test` execution was performed against a live or local Supabase backend. |
| **Safety assertion** | No app code edited. No secrets, tokens, or credentials are printed below. No destructive DB operations executed. |

---

## Commands Run

### 1. `pnpm lint`

**Working directory:** `apps/web`  
**Command:** `pnpm lint`  
**Exit code:** `0`  
**Output summary:**

```
> @forgecircle/web@0.1.0 lint
> eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 50

... 42 warnings across src/ ...
✖ 42 problems (0 errors, 42 warnings)
```

**Interpretation:** The app compiles lint-clean with warnings only. None of the warnings are in `CSVImportExport.js` or `CSVExport.js`, so the import/export source is lint-clean.

---

### 2. `pnpm build`

**Working directory:** `apps/web`  
**Command:** `pnpm build`  
**Exit code:** `0`  
**Output summary:**

```
vite v7.3.6 building client environment for production...
transforming...
✓ 16597 modules transformed.
rendering chunks...
computing gzip size...
build/index.html                                 1.80 kB │ gzip:   0.66 kB
build/assets/CSVImportExport-XXXX.js            ... kB
...
```

**Interpretation:** The production build succeeds. `build/index.html` and all JS/CSS chunks (including `CSVImportExport` and `csv` helper chunks) are emitted. This confirms the importer UI can be bundled and served.

---

### 3. `npx playwright test --list`

**Working directory:** `apps/web`  
**Command:** `npx playwright test --list`  
**Exit code:** `0`  
**Output summary:**

```
◇ injected env (5) from .env.e2e.local // tip: ⌘ enable debugging { debug: true }
◇ injected env (2) from .env.local // tip: ⌘ enable debugging { debug: true }
⚠️  Node.js 20 and below are deprecated ...
Listing tests:

=== Skip Rate Report ===
Total tests:  0
Skipped tests: 0
Skip rate:    0.0%
Threshold:    80.0%
✅ Skip rate (0.0%) is within threshold (80.0%).
  [chromium] › check-login.spec.ts:23:7 › Login smoke — all roles › alumni can log in ...
  ...
  [chromium] › visual-inconsistency/visual-consistency.spec.ts:49:11 › ...
... 101 total lines shown ...
```

**Interpretation:** Playwright can load the config, parse all 101 tests, and is ready to run. The env files are loaded by `dotenv` in `playwright.config.ts:12-17` and by Playwright's env injection, but values are not echoed. **No browser was launched and no test code executed.**

---

## What Was NOT Run and Why

| Activity | Why Not Run |
|----------|-------------|
| `npx playwright test` (full E2E) | This skill's instructions and safety constraints require avoiding live Supabase-backed E2E unless `.env.e2e.local` is present and approved for mutation. Although `apps/web/.env.e2e.local` and root `.env.e2e.local` exist, executing E2E would (a) run `global-setup.ts` which calls `seed-mentorship-e2e.js` and `seed-local-canonical-accounts.js` with a service-role key, mutating auth/users; (b) the throw-away import test would upload a file to `storage.csv_files` and insert a `csv_import_history` row in a live project; (c) no rollback mechanism exists to clean up such artifacts. Therefore no full E2E was executed. |
| Screenshot / trace / video capture | No browser tests ran, so no Playwright artifacts were produced. |
| DB query / RPC verification against Supabase | No live DB queries were issued. Schema claims rely on `supabase/migrations/20241207_000000_baseline_schema.sql` and `supabase/types/database.types.ts`. |

---

## Runtime Proof Summary by Capability

| Capability | Runtime Evidence | Status |
|------------|------------------|--------|
| UI compiles and builds | `pnpm build` exit 0, `CSVImportExport` chunk emitted | **PASS** |
| UI passes lint | `pnpm lint` exit 0, no errors | **PASS** |
| Playwright test framework loads | `npx playwright test --list` exit 0, 101 tests listed | **PASS** |
| Admin login scenario | Covered by existing `check-login.spec.ts` (not executed this run) | **Not re-verified** |
| CSV upload → preview → mapping scenario | No runtime execution performed | **Not verified** |
| Dry-run validation | No runtime execution performed; no backend processor found | **FAIL** |
| Execute import | No runtime execution performed; no backend processor found | **FAIL** |
| Verify target rows | Not reachable without S7 | **FAIL** |
| Duplicate handling | Not reachable; enum mismatch in schema | **FAIL** |
| Rollback | No UI/API for rollback | **FAIL** |
| Audit history | UI fetches `csv_import_history`; no runtime test executed | **Not verified** |

---

## Raw Command Artifacts

The full unredacted terminal outputs are available in the session overflow logs. This report intentionally excludes any values from `.env.e2e.local` or `.env.local`. No secrets are stored in these artifacts.

---

## Blockers

1. **No safe non-mutating E2E path** — to verify the importer end-to-end, a test must log in (requires seeded canonical accounts / live auth), upload a file, and write to `csv_import_history`. A local Supabase stack or a dedicated test project with deterministic cleanup is required.  
2. **Missing backend processor** — even with E2E running, the import would never complete because no processor updates the target table or history status.  
3. **Schema/type mismatch** — `validation_mode`/`duplicate_strategy` columns are in `baseline_schema.sql` but missing from `supabase/types/database.types.ts`, and `CHECK` constraints conflict with UI options.
