# AUDIT_00_TOOLING_AND_ACCESS_REPORT.md

**Generated:** 2026-06-07  
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Commit:** b6f2eb4  
**Auditor:** Devin (Automated)  

---

## 1. MCP SERVERS

| Tool Name | Available? | Permission Level | Purpose | Risk | Fallback |
|---|---|---|---|---|---|
| Supabase MCP | YES | Read + Write (SQL DDL/DML, migrations, logs, advisors) | Database schema inspection, RLS audit, migration application, log retrieval, security advisor checks | HIGH for write operations (destructive to DB) | Local Supabase CLI (`npx supabase`) for local-first testing |
| GitHub MCP | NO | N/A | PR creation, repo file browsing, issues | N/A | Use `gh` CLI manually |
| Browser/Playwright MCP | NO | N/A | E2E automation, visual verification | N/A | Run Playwright locally via `npm run e2e` |
| Vercel MCP | NO | N/A | Deployment status, preview URLs, logs | N/A | Use `vercel` CLI or web dashboard |
| Sentry MCP | NO | N/A | Error tracking, source maps | N/A | Web dashboard only |

### Supabase MCP Tool Inventory

| Tool | Read/Write | Used For |
|---|---|---|
| `search_docs` | Read | Supabase documentation lookup |
| `list_tables` | Read | Schema discovery (public + other schemas) |
| `list_extensions` | Read | Extension audit (pg_cron, pg_graphql, etc.) |
| `list_migrations` | Read | Migration history verification |
| `apply_migration` | **Write/Destructive** | DDL changes — requires preflight validation |
| `execute_sql` | **Write/Destructive** | DML/SELECT — use read-only preference |
| `get_logs` | Read | Debug API/auth/edge-function/postgres issues |
| `get_advisors` | Read | Security + performance advisory notices |
| `get_project_url` | Read | API endpoint verification |
| `get_publishable_keys` | Read | Client-side key verification |

**Production Safety Note:** `apply_migration` and `execute_sql` are destructive. All database changes must follow: local dev → branch → staging → production with rollback files.

---

## 2. FILESYSTEM / CODE SEARCH

| Capability | Available? | Notes |
|---|---|---|
| File read/write | YES | Full access to `/Users/ashwin/.windsurf/worktrees/Alumni Standalone/Alumni Standalone-74727f50` |
| Code search (grep/ripgrep) | YES | `find_file_by_name`, `grep` tools available |
| Shell execution | YES | `exec` tool — bash on macOS |
| Git operations | YES | `git` CLI available |
| Node.js / npm | YES | Multiple package.json files found |

---

## 3. WEB SEARCH

| Capability | Available? | Notes |
|---|---|---|
| Web search | YES | `web_search` tool available |
| Web page fetch | YES | `webfetch` tool available |

---

## 4. VERIFICATION GAPS DUE TO MISSING TOOLS

| Gap | Missing Tool | Impact | Mitigation |
|---|---|---|---|
| Cannot open PRs programmatically | GitHub MCP | Audit fixes must be committed locally; PR creation manual | Use `gh pr create` when ready |
| Cannot run E2E in browser headlessly via MCP | Browser/Playwright MCP | Visual/E2E verification requires local Playwright run | Use `npm run e2e` locally |
| Cannot check Vercel deployment logs | Vercel MCP | Deployment health must be checked via CLI or dashboard | Use `vercel logs` or web dashboard |
| Cannot check Sentry errors | Sentry MCP | Error tracking verification unavailable | Web dashboard only |

---

## 5. UNVERIFIED BY TOOL LIMITATION

The following audit areas will be marked `UNVERIFIED_BY_TOOL_LIMITATION`:
- Live Vercel deployment health (no Vercel MCP)
- Sentry error rates/source map validity (no Sentry MCP)
- Browser-rendered UI state (no Playwright MCP — local runs only)
- GitHub branch protection / PR review status (no GitHub MCP)

---

## 6. SAFE EXECUTION GATE

**Rule:** No `apply_migration` or `execute_sql` write operations against production without:
1. Local/branch test first
2. Rollback SQL prepared
3. Snapshot or backup confirmed
4. Explicit approval documented

**Current Target:** This audit is READ-ONLY until fixes are classified, prioritized, and approved.
