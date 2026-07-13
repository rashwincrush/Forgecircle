# AGENTS.md — FADOS V4 Always-On Repository Instructions

This repository uses FADOS V4 as the single active AI operating system.

## Canonical FADOS Folder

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
Use FADOS V4 Discovery Mode only.
Audit this repository without editing files.
Map stack, modules, roles, database, RLS, auth, storage, API, tests, deployment, and P0-P4 risks.
End with a handoff packet for Fix Mode.
```

---

## Human Usage Guide

Ashwin's practical usage guide is:

- `prompts/FADOS_V4/README_FOR_ASHWIN.md`

When Ashwin asks:
- "how do I use FADOS?"
- "which persona should I use?"
- "how do I run this in Windsurf?"
- "how do I run this in Devin?"
- "what prompt should I paste?"

First read `prompts/FADOS_V4/README_FOR_ASHWIN.md`, then answer with the correct copy-paste command.

---

## File Locations

- **Devin Rule:** `.devin/rules/fados-core.md`
- **Windsurf Rule:** `.windsurf/rules/fados-core.md` (symlink to Devin rule)
- **Canonical FADOS:** `prompts/FADOS_V4/`
- **Project Documentation Index:** `prompts/PROJECT/INDEX.md` — Master index of all module docs, audit reports, FADOS artifacts, and run manifests

---

## CI/CD Pipeline

### Workflows
- `.github/workflows/ci.yml` — Runs on every push/PR: lint → build → unit tests → E2E smoke → security scan
- `.github/workflows/release.yml` — Runs on main branch push: pre-deploy validation gate

### Required GitHub Secrets
| Secret | Purpose |
|--------|---------|
| `REACT_APP_SUPABASE_URL` | Supabase project URL |
| `REACT_APP_SUPABASE_ANON_KEY` | Supabase anon key |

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
3. **Verify** the change applied via `execute_sql` or `get_advisors`
4. **Archive** the migration file by moving it to `supabase/migrations_legacy_archived/`
5. Also archive any corresponding rollback file

**Reason:** Every time a migration is pushed via MCP, the file and production state diverge. Archiving after push prevents confusion and accidental re-application.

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

*Generated: 2026-06-08 | FADOS V4 Only Cleanup | Updated: 2026-07-13 | Tool-sprawl cleanup*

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
