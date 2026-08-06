# FADOS Session Log — Alumni Directory & Profiles Audit

**Session date:** 2026-08-08  
**Target project:** /Users/ashwin/Desktop/AI Projects/ForgeCircle  
**Scope:** Audit the alumni directory, profiles, filters, and flows for alumni, students, employers, and admins. No fixes applied; Discovery Mode only.  
**Router:** `forge-router` selected `ParallelAuditCouncil` (audit verdict with P0/P1/P2 evidence). Supporting skills invoked: `flow-completeness-blast-radius-os`, `stakeholder-journey-mapper`, `workflow-reality-checker`.

---

## Stages

### 1. Scope Gate

User requested a full-stack audit of the Alumni Directory and Profiles module, including:
- Directory screen, tabs, filters, features.
- Profile mapping to alumni card.
- Logic flows and workflows.
- Flows for alumni, students, employers, and admins.

Mode: Discovery only.

### 2. Exploration

Parallel background subagents launched:
- `eb756af8` — Frontend exploration (Directory, Profile, Mentorship, Admin screens).
- `d1883bfe` — Backend exploration (DB schema, RLS, RPCs, feature/entitlement gating).
- `6b50a1d8` — Workflow exploration (stakeholder journeys and reality gaps).

Additional direct verification:
- `pg_policies`, `pg_get_functiondef`, `pg_get_viewdef`, `information_schema.table_privileges`, and `pg_class.reloptions` queries.

### 3. Key Findings

P0 blockers:
1. `get_directory_public_profile_by_id` lacks tenant/approval/privacy/role checks.
2. `update_connection_status` references `addressee_id`, never set by `request_connection`.
3. Directory views (`directory_profiles_base`, etc.) lack `security_invoker` and have excessive `authenticated` DML grants.
4. `request_connection` does not validate caller/recipient approval, blocked, or visibility status.

P1 issues:
- Client-side filters break pagination and `totalCount`.
- Live `profiles` and `connections` RLS is tenant-wide, not row-specific.
- Employer directory access is inconsistent (frontend allows, backend blocks, no candidate browse flow).
- Two parallel mentor discovery systems (directory vs mentorship hub).
- No dedicated directory profile moderation queue.
- `get_directory_public_profile_by_id` returns a different, incomplete shape from the list RPC.

P2 issues:
- Inconsistent connection request UX (`ConnectionCTA` modal vs `ActionRow` direct call).
- Connection status terminology mismatch (`removed` vs UI "Cancel").
- Legacy role references (`get_user_role()`, `profiles.role`) still in directory code.
- Profile tab navigation scroll-spy not fully verified.
- Android directory feature parity gaps.

### 4. Artifacts

- `part1_logic_flow_map.md` — full-stack surface map (routes, components, DB, views, RPCs, RLS, auth helpers, role matrix).
- `part2_workflow_reality_gaps.md` — forensic findings and workflow reality gaps by stakeholder.
- `part3_risk_handoff.md` — P0/P1/P2 fix queue with rollback notes and verification checklist.
- `FADOS_SESSION_LOG.md` (this file).

### 5. Handoff

Fix Mode can begin with P0-1 through P0-4. Each fix should:
1. Write a failing test/repro.
2. Apply a Supabase migration.
3. Verify with `execute_sql` and `supabase/scripts/db_health_check.sql`.
4. Run `pnpm lint` and `pnpm build` in `apps/web`.
5. Run relevant Playwright E2E.
6. Commit.

No files were modified in this session other than the four report artifacts.
