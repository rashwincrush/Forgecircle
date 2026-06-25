# Phase 3 — MCP Production DB Operating Mode

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Operating model:** Supabase MCP Alumni-Standalone project is the canonical DB/runtime source of truth.

---

## Source-of-Truth Agreement

| Layer | Canonical Source | Notes |
|-------|------------------|-------|
| Source code and Git history | Local repo + GitHub (`local-source-of-truth-2026-06-25`) | The branch `local-source-of-truth-2026-06-25` is the dated source-of-truth for the codebase. |
| Database schema, auth users, RLS, RPCs, edge functions, feature flags | Supabase MCP Alumni-Standalone project | All runtime validation must read from this project. |
| Local Supabase stack | **NOT the source of truth** | Do not use `supabase start`, `supabase db reset`, or any local DB commands unless Ashwin explicitly changes this rule. |
| Local `.env.e2e.local` files | Environment-specific only | Do not assume these override the MCP project. They are for local frontend runtime only. |

## Rules of Engagement

1. **No `supabase start` / `supabase db reset` / local Supabase CLI commands.**
2. **All DB/runtime reads and non-destructive writes go through Supabase MCP tools.**
3. **Destructive operations are forbidden without explicit Ashwin approval.** This includes:
   - Drop table / drop column
   - Delete production data rows
   - Delete auth users
   - Disable RLS
   - Make tables public
   - Grant broad anonymous access
   - Grant `placement_officer` `access:all`
   - Convert `placement_officer` to `admin` or `super_admin`
   - Mass updates
   - Deployment changes
   - Tenant/sandbox creation
4. **Allowed non-destructive MCP operations (without separate approval) if required for the existing placement workflow:**
   - Create/update placement officer test auth/profile account
   - Create/update student test auth/profile account
   - Add missing enum value if absent
   - Add restrictive RLS policy
   - Create-or-replace safe RPC with same intended behavior
   - Insert/update feature flag rows
   - Add seed data required for E2E validation
5. **All evidence must come from MCP reads**, not from local migration files or assumptions.
6. **No secrets or credentials may be printed or committed.**

## Local Repo Role

The local repo remains canonical for:
- Source code
- Tests
- Playwright configuration
- Discovery reports
- Migration files (as reference documentation only — not the runtime DB source of truth)

The local repo is **not** canonical for:
- Live database schema
- Auth users
- RLS policies
- RPC definitions
- Feature flag values
- Edge function deployment status

## Change Control

Any code change that affects the MCP project must eventually be applied through a Supabase migration or the MCP project console, but the timing and approval of that application is a separate deployment decision. This session does **not** perform migrations or deploys.

---

**Gate:** ✅ Phase 3 complete — MCP operating mode documented.
