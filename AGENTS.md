# AGENTS.md — Forge OS Library Always-On Repository Instructions

This repository uses the Forge OS Library as the single active AI operating system.

## Canonical Forge OS Library Folder

- `prompts/FADOS_V4/`

## Start With These Core Files

- `prompts/FADOS_V4/00_FADOS_CORE_CONTRACT.md`
- `prompts/FADOS_V4/FADOS_QUICK_START_5MIN.md`
- `prompts/FADOS_V4/15_FADOS_50_OS_COMPLETE.md`

## For Code, Repo, Debug, Security, or Database Work

Also reference:

- `prompts/FADOS_V4/08_CODE_VALIDATION_MASTER.md`
- `prompts/FADOS_V4/16_VALIDATION_GATE_HANDOFF_PROTOCOL.md`
- `prompts/FADOS_V4/17_DEEP_SECURITY_DEBUG_PLAYBOOK.md`
- `prompts/FADOS_V4/19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md`

---

## Non-Negotiable Rules

1. **Use evidence before confidence.**
2. **Do not ask for context already available** in thread, memory, repo, docs, logs, handoff packets, or MCP tools.
3. **Do not claim anything is complete, secure, compliant, enterprise-grade, production-ready, or tested unless verified.**
4. **For repo/code/debug/security work, use Discovery Mode before Fix Mode.**
5. **Inspect first, then propose, then patch.**
6. **Make small reversible changes only.**
7. **Do not touch secrets, credentials, raw PII, JWT tokens, API keys, or production env values.**
8. **Run available lint/build/tests after edits.**
9. **Produce rollback notes and a handoff packet for major work.**
10. **Ignore old prompt workflows unless explicitly requested by the user.**
11. **LOCKED PENPOT TEMPLATE:** Do not modify the Employer Dashboard Map template in Penpot (File ID: `62c64f36-5474-816c-8008-4966822ac04c`, Page ID: `f64b61a4-508e-8005-8008-4a17144ab354`). This template with the teal/green sidebar design (`#111b2e` sidebar background) is the approved design system foundation. Use it as reference only. Do not create, modify, or delete any elements in this specific Penpot file/page even if requested.
12. **PROJECT SCOPE LOCK:** When a task is given for ForgeCircle, stay strictly within ForgeCircle. Do not query, modify, deploy, or call MCP tools for other projects unless Ashwin explicitly asks. References to other projects are examples only.

---

## Persona Activation

Use the 50-OS library with `@PersonaName` syntax:

- `@FounderCEO`
- `@FounderCOO`
- `@FounderCFO`
- `@FounderCRO`
- `@FounderCTO`
- `@ProductManager`
- `@SaaSArchitect`
- `@DatabaseRLS`
- `@DebugDeep`
- `@SecurityAudit`
- `@QAEngineer`
- `@UIUXAudit`
- `@SalesGTM`
- `@PricingArchitect`
- `@ProposalCFO`
- `@ClaimSafety`
- `@HandoverOS`
- `@DocumentationOS`
- `@CredibilityAudit`
- `@AutomationArchitect`

### Council Mode

For high-risk decisions, use multiple personas:

```text
@Council: FounderCEO + SaaSArchitect + SecurityAudit + QAEngineer
Decision: [task]
```

---

## Default Safe Repo Audit Command

```text
@DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer:
Use Forge OS Library Discovery Mode only.
Audit this repository without editing files.
Map stack, modules, roles, database, RLS, auth, storage, API, tests, deployment, and P0-P4 risks.
End with a handoff packet for Fix Mode.
```

---

## Human Usage Guide

Ashwin's practical usage guide is:

- `prompts/FADOS_V4/README_FOR_ASHWIN.md`

When Ashwin asks:
- "how do I use Forge OS Library?"
- "which persona should I use?"
- "how do I run this in Windsurf?"
- "how do I run this in Devin?"
- "what prompt should I paste?"

First read `prompts/FADOS_V4/README_FOR_ASHWIN.md`, then answer with the correct copy-paste command.

---

## File Locations

- **Devin Rule:** `.devin/rules/fados-core.md`
- **Windsurf Rule:** `.windsurf/rules/fados-core.md` (symlink to Devin rule)
- **Canonical Forge OS Library:** `prompts/FADOS_V4/`
- **Project Documentation Index:** `prompts/PROJECT/INDEX.md` — Master index of all module docs, audit reports, Forge OS artifacts, and run manifests

---

## CI/CD Pipeline

### Workflows
- `.github/workflows/ci.yml` — Runs on every push/PR: lint → build → unit tests → E2E smoke → security scan → DB health check
- `.github/workflows/release.yml` — Runs on main branch push: pre-deploy validation gate

### Required GitHub Secrets
| Secret | Purpose |
|--------|---------|
| `REACT_APP_SUPABASE_URL` | Supabase project URL |
| `REACT_APP_SUPABASE_ANON_KEY` | Supabase anon key |
| `SUPABASE_DB_URL` | Postgres connection string for DB health check CI gate |

### DB Health Check (CI Gate)

The Supabase `get_advisors()` MCP tool reads from a **cached background scan** that can lag real database state by hours. It also has known false positives (e.g., `unindexed_fk` uses a broken `indkey::int2[]` cast). **Do not use `get_advisors()` as a CI gate or to verify your own fixes.**

Instead, use the source-of-truth verification script:

- **Script:** `supabase/scripts/db_health_check.sql`
- **CI Job:** `db-health-check` in `.github/workflows/ci.yml` (runs on main pushes)
- **Manual:** Run via `execute_sql` MCP tool with the script contents, or via psql

The script checks 9 invariants directly against `pg_catalog` / `information_schema`:

| Check | Expected | Source |
|-------|----------|--------|
| `auth_rls_initplan` | 0 | `pg_policies` regex for direct `auth.uid()`/`auth.email()`/`current_setting()` |
| `multiple_permissive` | ≤69 | `pg_policies` GROUP BY |
| `no_primary_key` | 0 | `pg_indexes` |
| `unindexed_fk` | 0 | `pg_constraint` + `pg_index` (array_to_string) |
| `duplicate_index` | 0 | `pg_index` GROUP BY |
| `anon_executable_sd` | 0 | `has_function_privilege('anon', ...)` on SECURITY DEFINER functions |
| `anon_executable_non_sd` | 0 | `has_function_privilege('anon', ...)` on non-SD functions (P22) |
| `rls_enabled_no_policy` | 0 | `pg_tables` + `pg_policies` |
| `for_all_missing_using` | 0 | `pg_policies` WHERE cmd='ALL' and qual IS NULL |

**Rule:** Always verify fixes against this script, not `get_advisors()`. The advisor is useful for discovery but not for verification.

### RLS Policy Pattern: FOR ALL Missing USING (P16 Incident RCA)

**Root cause:** Batch-creating 22 RLS policies in one migration led to 7 `FOR ALL` policies being created with `WITH CHECK` but no `USING` clause. In Postgres, a `FOR ALL` policy with no `USING` means:
- SELECT: all rows visible (unrestricted)
- DELETE: all rows deletable (unrestricted)
- INSERT: protected by WITH CHECK (correct)
- UPDATE: old row unrestricted, new row checked by WITH CHECK (partially correct)

**Impact:** Any authenticated user could SELECT and DELETE from admin-only tables (admin_actions, admin_analytics_audit_log, admin_impersonation_sessions, content_moderation, email_suppression, event_groups, resources).

**Fix:** Drop and recreate each affected policy with matching `USING` and `WITH CHECK` expressions.

**Prevention:** The `for_all_missing_using` check in `db_health_check.sql` now catches this pattern. Run the verification script after every migration that creates or modifies RLS policies.

**Pattern lesson:** Broad batch fixes (22 tables at once) are efficient but prone to copy-paste gaps. When creating `FOR ALL` policies, always specify BOTH `USING` and `WITH CHECK` — even if they're identical expressions.

### Non-SD Function Anon Exposure (P22 Incident RCA)

**Root cause:** Check #6 (`anon_security_definer`) only filtered `prosecdef = true` (SECURITY DEFINER) functions. Non-SD functions — which run as the caller (anon) instead of the owner — were invisible to the check. 160 non-SD functions retained default `anon:EXECUTE` and `PUBLIC:EXECUTE` grants, including two catastrophic ones: `drop_all_policies(text)` and `purge_old_logs(integer)`.

**Impact:** The health check reported `anon_security_definer: 0 PASS` while 160 functions were actually anon-callable. This is a **false-positive verification** — the check passed for the wrong reason because its scope didn't match the actual exposure surface.

**Additional finding:** `REVOKE FROM PUBLIC` does NOT remove `anon` grants in Postgres. `PUBLIC` is a pseudo-role for all roles, but `anon` is a specific named role with its own grant. Always revoke from BOTH `anon` AND `PUBLIC`.

**Fix (P22):** Revoke `anon, PUBLIC` EXECUTE on all 160 non-SD functions. `authenticated` and `service_role` retain access via their own direct grants (163/163 confirmed).

**Prevention:** Check #6 split into `anon_executable_sd` (6a, SD functions) and `anon_executable_non_sd` (6b, non-SD functions). Both must be 0.

**Pattern lesson:** When a check says PASS, ask: "PASS for what scope?" A check that covers 670 of 844 functions is not a complete check — it's a partial check with a misleading name. Always verify that the check's scope matches the full exposure surface, not just the subset you happened to fix.

### Local Verification Commands
```bash
# Install (from repo root)
pnpm install

# Lint (web app)
cd apps/web && pnpm lint

# Build (web app)
cd apps/web && pnpm build

# Build (landing page)
cd apps/landing && pnpm build

# Build all (via Turborepo)
pnpm build

# Dev (web app)
pnpm dev:web

# Dev (landing page)
pnpm dev:landing

# E2E (all messaging tests)
cd apps/web && npx playwright test tests/e2e/messaging/

# E2E (CI config)
cd apps/web && npx playwright test --config playwright.ci.config.ts
```

---

## Migration Workflow (Locked 2026-07-04)

All SQL migrations follow this exact sequence to prevent drift between migration files and the live Supabase project:

1. **Create** the migration file in `supabase/migrations/YYYYMMDD_HHMMSS_name.sql`
2. **Push** to Supabase via the project's Supabase MCP `apply_migration` tool
3. **Verify** the change applied via `execute_sql` (NOT `get_advisors` — it reads a stale cache)
4. **Archive** the migration file by moving it to `supabase/migrations_legacy_archived/`
5. Also archive any corresponding rollback file
6. **Append** the applied SQL to `supabase/applied_migrations_log.sql` with migration name, date, and verification result
7. **Commit immediately** — do not leave archived migration files untracked. Untracked files get swept into unrelated commits by other agents.

**Reason:** Every time a migration is pushed via MCP, the file and production state diverge. Archiving after push prevents confusion and accidental re-application. Committing immediately prevents files from being swept into unrelated commits by other agents working on the same repo. The `applied_migrations_log.sql` bridges the gap between MCP-applied SQL and git history so commits are auditable.

**Exception:** The active chain documented in `supabase/migrations/README_ACTIVE_CHAIN.md` stays in place for fresh local resets.

---

## Monorepo Structure (Locked 2026-07-08)

This repository is a **pnpm + Turborepo monorepo**.

### Layout
```
forgecircle/
├── apps/
│   ├── web/        ← Main Vite + React app (formerly apps/legacy)
│   ├── landing/    ← Next.js 16 landing page
│   └── reports/    ← Report/evidence output directory
├── packages/       ← Shared packages (future: ui, api, auth, config, types)
├── supabase/       ← Shared backend
├── pnpm-workspace.yaml
├── turbo.json
└── package.json    ← Root workspace config
```

### Backup
- Git tag: `backup/pre-monorepo-2026-07-08`
- Git branch: `backup/legacy-ui-complete-2026-07-08`
- Restore: `git checkout backup/pre-monorepo-2026-07-08`

### Key Config
- `.npmrc` — `shamefully-hoist=true` (required for CRA compatibility in pnpm)
- Root `package.json` — `tailwindcss@^3.4.17` in devDeps (ensures v3 resolves at root for CRA, not v4 from landing)

---

*Generated: 2026-06-08 | Forge OS Library Cleanup | Updated: 2026-07-13 | Tool-sprawl cleanup*

---

## Project Identity

- **Project ID:** `PROJ-FORGECIRCLE`
- **Git Origin:** `https://github.com/forgeashtechnologies-wq/Forgecircle.git`
- **Manifest:** `.forge/project.yaml`

## Work Orders

When working on a Notion Work Order for this project:
1. Verify `Project ID = PROJ-FORGECIRCLE`
2. Verify git origin matches `https://github.com/forgeashtechnologies-wq/Forgecircle.git`
3. Load the full execution profile from Notion's Project Configuration database (page ID: `399b90a6-8b7d-81c1-8cef-e23bb8799539`)
4. Follow the Devin Bootstrap Instructions from the execution profile
5. Create a scoped branch: `agent/PROJ-FORGECIRCLE/<WORK_ORDER_ID>-<slug>`
6. DO NOT modify the Penpot template (File ID: `62c64f36-5474-816c-8008-4966822ac04c`)
