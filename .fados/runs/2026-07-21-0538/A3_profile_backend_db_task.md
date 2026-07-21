# Agent A3 — Profile Backend / DB / RLS Audit

## Objective
Audit the Supabase data layer for CIRCLE-27 Profile: schema, RLS, functions, indexes, and data integrity.

## Scope
- Tables: `profiles`, `profile_settings`, `professional_achievements`, `additional_degrees`, `security_questions`, `change_email_requests`, `profile_approval` (and any profile-related tables you find)
- Functions and triggers used by profile operations
- RLS policies on profile tables
- Indexes and FKs

## Allowed File Writes
- `.fados/runs/2026-07-21-0538/FADOS_PROFILE_03_DB_RLS_AUDIT.md`
- `.fados/runs/2026-07-21-0538/*.sql` (recommended migration/fix scripts only — do NOT apply without approval)

## Forbidden
- Do NOT edit `supabase/migrations/*` files directly in this phase.
- Do NOT apply migrations to the DB.
- Do NOT commit/push.
- Do NOT touch secrets.

## Steps
1. Read `supabase/migrations/20241207_000000_baseline_schema.sql` for table definitions related to profile. Use grep for `CREATE TABLE` and `profiles`.
2. Run `supabase/scripts/db_health_check.sql` via the ForgeCircle MCP `execute_sql` tool or psql if available.
3. Query `pg_catalog` for:
   - RLS policies on profile tables
   - Indexes and foreign keys
   - Function grants (anon/authenticated/service_role)
   - Triggers on profile tables
4. Identify any missing columns referenced by the frontend (e.g., `approval_status`, `is_active`, `blocked_at`, `role`, etc.).
5. Check that `profiles.tenant_id` resolution works with `current_tenant_id()`.
6. Record P0/P1/P2 issues with SQL evidence.

## Output
Write `.fados/runs/2026-07-21-0538/FADOS_PROFILE_03_DB_RLS_AUDIT.md` with:
- Summary of DB/RLS health
- Tables/policies/functions reviewed
- P0/P1/P2 issues
- Recommended SQL fixes (in code blocks)
- Evidence from `db_health_check.sql` and MCP queries
