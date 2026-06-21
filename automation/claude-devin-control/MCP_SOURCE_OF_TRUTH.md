# MCP SOURCE OF TRUTH

The Supabase MCP live schema is the authoritative source for DB state.

---

## Hierarchy

1. **Supabase MCP (live remote schema)** — authoritative for production/remote DB state
2. **Local DB (post-reset)** — authoritative for local validation after `supabase db reset`
3. **Migration files** — historical reconstruction; only authoritative AFTER reset validation passes
4. **fados-privacy-p0b1-db Docker container (port 54340)** — used for P0B1 privacy migration isolation testing

---

## Local DB State (post-reset 2026-06-22)

- **Connection:** `postgresql://postgres:postgres@127.0.0.1:55422/postgres` (temporary; container stopped)
- **Supabase project ID:** `forgecircle`
- **Tables:** 198 (public schema)
- **Policies:** 656
- **Triggers:** 246 (non-internal)

---

## Privacy P0B1 Isolation Container

- **Container:** `fados-privacy-p0b1-db`
- **Port:** 54340 (external) → 5432 (internal)
- **Status:** Up (as of 2026-06-22)
- **Tables:** 11 (10 privacy + profiles)
- **Privacy tables RLS:** All enabled

---

## DB Write Policy

| Target | Allowed Without Approval |
|--------|--------------------------|
| Local reset DB (post supabase db reset) | Read-only queries YES; DDL NO |
| fados-privacy-p0b1-db container | Read-only queries YES; DDL NO |
| Remote/staging Supabase DB | NO — requires GATE-PROD-DB approval |
| Production Supabase DB | NEVER without explicit Ashwin approval |

---

## Supabase MCP Tool Usage

- Use for reading remote schema state to verify migration sync
- DO NOT use MCP write tools without explicit approval
- Do not run `execute_approved_export` on remote DB
