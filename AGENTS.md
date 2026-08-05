# AGENTS.md — Forge OS Library Always-On Repository Instructions

This repository uses the Forge OS Library as the single active AI operating system.

## Persona / Task Routing

- Use `forge-router` to select personas/councils from the Founder OS DB (schema `founder_operating_system_library_v1` — V1 Library, canonical since 2026-07-22). Source of truth: `https://github.com/forgeashtechnologies-wq/Founder-OS-Library` under `forge-os/forge-router/`. For autonomous readiness loops, use `forge-autopilot`.
- The `fos-db.py` connector defaults to V1. Use `--schema public` only for legacy queries.
- Do not use hardcoded persona lists; the canonical source is the Founder OS DB.
- **Router Fallback Rule:** If `forge-router` fails to load, STOP and report the failure to Ashwin. Do NOT silently substitute `forge-autopilot`, `forge-router-v2`, `forge-router-legacy`, `founders-os-persona-router`, or any other orchestrator without explicit Ashwin approval. Only invoke `forge-autopilot` when Ashwin explicitly says "activate autopilot", "start autopilot", or "use autopilot".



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

## Persona / Task Routing

Personas and councils are selected live from the Founder OS DB via `forge-router`. Do not use a hardcoded `@PersonaName` list.

---

## Default Safe Repo Audit Command

```text
Use forge-router to select an audit council from the Founder OS DB.
Use Discovery Mode only.
Audit this repository without editing files.
Map stack, modules, roles, database, RLS, auth, storage, API, tests, deployment, and P0-P4 risks.
End with a handoff packet for Fix Mode.
```

---



---

## File Locations

- **Canonical Persona/Council Source:** Founder OS Supabase DB (schema `founder_operating_system_library_v1`)
- **Project Documentation Index:** `prompts/PROJECT/INDEX.md` — Master index of all module docs, audit reports, and run manifests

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

The script checks 21 invariants directly against `pg_catalog` / `information_schema` (consolidated from `ssot_compliance_scan.sql` on 2026-07-28):

| Check | Expected | Source |
|-------|----------|--------|
| `auth_rls_initplan` | 0 | `pg_policies` regex for direct `auth.uid()`/`auth.email()`/`current_setting()` |
| `multiple_permissive` | ≤54 | `pg_policies` GROUP BY |
| `no_primary_key` | 0 | `pg_indexes` |
| `unindexed_fk` | 0 | `pg_constraint` + `pg_index` (array_to_string) |
| `duplicate_index` | 0 | `pg_index` GROUP BY |
| `anon_executable_sd` | 0 | No dangerous SD functions (drop/purge/truncate) anon-executable (P22, revised 2026-07-31) |
| `anon_executable_non_sd` | 0 | No dangerous non-SD functions (drop/purge/truncate) anon-executable (P22, revised 2026-07-31) |
| `rls_enabled_no_policy` | 0 | `pg_tables` + `pg_policies` |
| `for_all_missing_using` | 0 | `pg_policies` WHERE cmd='ALL' and qual IS NULL |
| `is_admin_like_uses_canonical_perms` | 1 | `pg_get_functiondef` contains `has_platform_permission_for_user` |
| `legacy_profile_authz_columns` | 0 | `information_schema.columns` — `profiles.is_admin` must not exist |
| `generic_membership_role_column` | 0 | Membership tables must use `tenant_role`/`platform_role`, not `role` |
| `rls_with_legacy_role_read` | 0 | RLS policies must not read `profiles.role`/`profiles.is_admin` for authz |
| `storage_policy_with_legacy_role_read` | 0 | Storage policies must not read `profiles.role`/`profiles.is_admin` for authz |
| `security_definer_unsafe_search_path` | 0 | SD functions must set explicit safe `search_path` |
| `tenant_root_nullable_tenant_id` | 0 | Tenant-scoped tables must have `tenant_id NOT NULL` |
| `public_legacy_app_accessible` | 0 | `public_legacy` schema must be inaccessible to `anon`/`authenticated` |
| `get_app_context_uses_entitlements` | 1 | `get_app_context` must use `tenant_entitlements`/`package_features`/`feature_catalog` |
| `can_access_feature_uses_canonical` | 1 | `can_access_feature` must use canonical membership/entitlement tables |
| `legacy_role_functions_exist` | 0 | Legacy role functions (`derive_legacy_role`, etc.) must not exist |
| `feature_role_permissions_in_rls` | 0 | No RLS policy may reference `feature_role_permissions` (P3 non-authoritative) |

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

### Non-SD Function Anon Exposure (P22 Incident RCA — Revised 2026-07-31)

**Root cause:** Check #6 (`anon_security_definer`) only filtered `prosecdef = true` (SECURITY DEFINER) functions. Non-SD functions — which run as the caller (anon) instead of the owner — were invisible to the check. 160 non-SD functions retained default `anon:EXECUTE` and `PUBLIC:EXECUTE` grants, including two catastrophic ones: `drop_all_policies(text)` and `purge_old_logs(integer)`.

**Impact:** The health check reported `anon_security_definer: 0 PASS` while 160 functions were actually anon-callable. This is a **false-positive verification** — the check passed for the wrong reason because its scope didn't match the actual exposure surface.

**Additional finding:** `REVOKE FROM PUBLIC` does NOT remove `anon` grants in Postgres. `PUBLIC` is a pseudo-role for all roles, but `anon` is a specific named role with its own grant. Always revoke from BOTH `anon` AND `PUBLIC`.

**Original fix (P22, 2026-07-29):** Revoke `anon, PUBLIC` EXECUTE on all 160 non-SD functions. `authenticated` and `service_role` retain access via their own direct grants (163/163 confirmed).

**P22 fix was WRONG — broke the entire REST API (P0, 2026-07-31):**
PostgREST builds its schema cache from the `anon` role's permissions. If `anon` lacks EXECUTE on a function, the function is NOT included in the schema cache, and NO ONE can call it via the REST API — not even authenticated users. The P22 fix revoked anon EXECUTE on ALL functions, causing every RPC call to return `PGRST202 "Could not find the function in the schema cache"`. The entire frontend was broken: login succeeded but all post-login RPCs failed, redirecting every user to `/access-denied`.

**Revised fix (2026-07-31):**
1. Grant `anon` EXECUTE on ALL functions in the public schema (PostgREST schema cache requirement).
2. Security is enforced by `auth.uid()` checks inside SECURITY DEFINER function bodies and RLS policies on underlying tables.
3. The `anon` role has no `auth.uid()` (not authenticated), so any function checking `auth.uid()` returns NULL/empty for anon.
4. The two dangerous functions (`drop_all_policies`, `purge_old_logs`) do NOT exist in the public schema — verified via `pg_proc` query.
5. Updated `db_health_check.sql` checks 6a/6b to use a **dangerous function blocklist** (name patterns: `drop_`, `purge_`, `truncate_`, `recreate_`, `_all_policies/tables/rows/data`) instead of counting ALL anon-executable functions.

**Prevention:** Checks 6a/6b now look for dangerous function name patterns rather than counting all anon-executable functions. This correctly allows PostgREST to function while still catching truly dangerous functions.

**Pattern lessons:**
1. When a check says PASS, ask: "PASS for what scope?" A check that covers 670 of 844 functions is not a complete check — it's a partial check with a misleading name. Always verify that the check's scope matches the full exposure surface, not just the subset you happened to fix.
2. **PostgREST schema cache requires `anon` EXECUTE.** Revoking `anon` EXECUTE on functions breaks the REST API for ALL users, not just anonymous ones. The `anon` role in PostgREST is the schema cache builder, not just the unauthenticated caller.
3. **Security through function body checks, not GRANT/REVOKE.** The correct Supabase pattern is: grant `anon` EXECUTE on all functions, then enforce authorization inside the function body via `auth.uid()` checks and RLS policies on underlying tables.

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

## Route Naming Convention (Locked 2026-08-04 — RCA: Placement Role Mismatch)

Route path prefixes MUST match the role that accesses them. This is enforced by convention and reviewed in PRs.

| Prefix | Role | Gate | Example |
|--------|------|------|---------|
| `/admin/*` | Admin (`admin`, `super_admin`) | `<AdminGate>` + `<ProtectedRoute requiredPermission="admin.console.access\|tenant.*">` | `/admin/users`, `/admin/settings` |
| `/placement-staff/*` | Placement Officer | `<ProtectedRoute requiredPermission="manage:company_crm\|manage:placement_drives\|view:placement_reports">` + `<FeatureGate flag="placements_enabled">` | `/placement-staff/companies`, `/placement-staff/drives` |
| `/placement/*` | Student / Alumni | `<ProtectedRoute requiredPermission="access:profile_settings">` | `/placement/drives`, `/placement/profile` |
| `/platform/*` | Platform Owner / Platform Admin | `<ProtectedRoute requiredPermission="platform.*">` | `/platform/tenants`, `/platform/users` |
| `/employer/*` | Employer | `<ProtectedRoute requiredPermission="manage:company_profile">` | `/employer/profile` |

### Rules

1. **`/admin/` prefix = AdminGate-wrapped.** If a route is NOT wrapped in `<AdminGate>`, it MUST NOT use the `/admin/` prefix. Placement staff routes use `/placement-staff/`, not `/admin/`.
2. **Component folder = role.** Components in `components/Admin/` are admin-only. Placement staff components go in `components/Placement/` (or `components/Admin/placement/` until A-5 folder move is complete).
3. **Defense-in-depth role check must match the role.** Admin components check `isAdminLike`. Placement components check `isPlacementStaff`. NEVER use `isAdminLike` in a placement component — it blocks placement officers from their own pages.
4. **`usePermissions()` exposes both `isAdminLike` and `isPlacementStaff`.** Use the correct one for the component's audience.
5. **Backward compatibility redirects.** When renaming routes, add `<Route path="/old-path" element={<Navigate to="/new-path" replace />} />` for at least one release cycle.

### Why This Exists

On 2026-08-04, an RCA found that 17 placement routes used `/admin/` prefix despite being placement-officer routes (not admin-gated). This caused confusion about which role accesses which pages, and led to a regression where `isAdminLike` checks were added to placement components, blocking placement officers from their own pages. See RCA in conversation history for full timeline.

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

*Generated: 2026-06-08 | Forge OS Library Cleanup | Updated: 2026-07-19 | Founder OS DB routing + DB health check alignment*

---

## Project Identity

- **Project ID:** `PROJ-FORGECIRCLE`
- **Git Origin:** `https://github.com/forgeashtechnologies-wq/Forgecircle.git`
- **Manifest:** `.forge/project.yaml`

---

## Local Supabase Phase D Cutover Notes (2026-07-27 → 2026-07-28)

The local Supabase stack was manually cut over to the V2 auth/membership surface
so that `get_app_context()` and `current_tenant_id()` resolve correctly for E2E:

1. `ALTER SCHEMA public RENAME TO public_legacy;`
2. `ALTER SCHEMA forge RENAME TO public;`
3. Replaced hardcoded `forge.` schema references in `public.*` function bodies
   with `public.` and updated `SET search_path` from `'forge'` to `'public'`.
4. Restarted the `supabase_rest_forgecircle` container and re-ran
   `supabase stop` / `supabase start` to pick up the current `config.toml`.
5. Applied the remaining Phase 6 gap-closure migrations from
   `supabase/migrations_legacy_archived/20260728_*.sql` and back-filled missing
   helper functions (`has_any_tenant_permission_for_user`,
   `has_platform_permission_for_user`, `get_role_priority`, `app_is_admin_of`).
6. Closed the remaining `db_health_check` violations:
   - added PK columns to the six rate-limit tables copied from the legacy schema,
   - set `tenant_id NOT NULL` on 150 tenant-scoped tables,
   - wrapped direct `auth.uid()` calls in 11 RLS policies,
   - revoked `anon`/`PUBLIC` EXECUTE on 14 SECURITY DEFINER functions,
   - set a safe `search_path` on `set_news_child_tenant_id`,
   - locked down `public_legacy` table/function grants,
   - created baseline RLS policies for 68 RLS-enabled tables that lacked them.

**Verification (local):**
- `db_health_check.sql` — 24/24 checks PASS.
- `pnpm lint` — 0 errors, 33 warnings.
- `pnpm build` — production build succeeds.
- `pnpm test` — 11 suites / 480 tests PASS.
- `supabase gen types typescript --local --schema public` regenerated
  `apps/web/database.types.ts` and `supabase/types/database.types.ts`.

**Caveat:** This is a local dev DB fix. A fresh `supabase db reset` still will
not reproduce it automatically because the active migration chain
(`supabase/migrations/`) does not contain the Phase B auth kernel, cutover, or
Phase 6 gap-closure scripts. To reset, either replay the blueprint build order
(`supabase/schema_blueprints/forge/BUILD_ORDER.md`) + data migration + cutover +
Phase 6, or consolidate the canonical schema into a single `seed.sql`/migration
and add it to the active chain.

## Tasks

## Local Supabase Freeze (2026-08-01)

- **Do NOT use local Supabase** (Docker, `supabase start`, `supabase db reset`, or any local Supabase stack) for any ForgeCircle work until Ashwin explicitly confirms the next cutover.
- The remote ForgeCircle Supabase project (`sjksibkuxvduuuvakwqx.supabase.co`) and the **ForgeCircle MCP** are the canonical targets for all dev/test/audit work.
- The local schema has diverged and produces false `PGRST202` / `42703` errors; prior local-only walkthroughs are not valid evidence.
- Test users and live UI/UX verification must be created/run against the remote project only.

For any work on this project:
1. Verify `Project ID = PROJ-FORGECIRCLE` and git origin match this repo.
2. Route the task through the Founder OS DB using `forge-router`. Never use static external task sources or hardcoded persona lists.
3. Load execution profiles, playbooks, and routing rules from the Founder OS DB (schema `public`), not from local markdown files.
4. Use the branch naming convention returned by `forge-router` for the selected engine/playbook.
