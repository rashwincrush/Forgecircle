# P1 Fix Batch 1 DB / Source-of-Truth Capture

**Date:** 2026-06-25  
**Project:** Supabase MCP project `sjksibkuxvduuuvakwqx`  
**Local commit:** `da16123` plus pending migration file addition  

---

## DB Objects Changed

The following four Supabase functions were updated via MCP `apply_migration` during P1 Fix Batch 1:

1. `public.fc_is_super_admin()` — no args
2. `public.mentorship_request_create(p_mentor_id uuid, p_message text, p_goals text)`
3. `public.list_groups_for_current_user()`
4. `public.list_active_alumni_giving_items_with_stats()`

No tables, RLS policies, or data were modified. The employer company lookup fix (P1.4) used the existing `public.ensure_employer_company()` RPC; no DB-side change was required for that.

---

## Migration File

**Path:** `supabase/migrations/20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql`

**Status:** Created and staged in this branch. It contains the exact `CREATE OR REPLACE FUNCTION` statements that were applied via MCP.

**Idempotency:** The migration uses only `CREATE OR REPLACE FUNCTION` with no `DROP` or data-modifying statements. It is safe to re-run.

**Contents verified against MCP project:**
- `fc_is_super_admin()` now calls `public.is_super_admin()`
- `mentorship_request_create` rejects non-`alumni`/`student` callers
- `list_groups_for_current_user` rejects `employer` callers
- `list_active_alumni_giving_items_with_stats` filters by caller role

---

## Repo vs MCP Consistency

| Object | MCP Applied | Repo Migration Captured | Match |
|--------|-------------|------------------------|-------|
| `fc_is_super_admin()` | Yes | Yes | Yes |
| `mentorship_request_create` role guard | Yes | Yes | Yes |
| `list_groups_for_current_user` role guard | Yes | Yes | Yes |
| `list_active_alumni_giving_items_with_stats` role filter | Yes | Yes | Yes |

**Drift risk:** Low. The migration file is the source-of-truth SQL for the already-applied changes. Future `supabase db push` will apply the same definitions if needed.

---

## Rollback Notes

If any of these changes must be reversed, apply the original function definitions captured in the pre-fix root-cause report (`discovery/P1_FIX_BATCH_1_ROOT_CAUSE_AND_FIX_PLAN_2026_06_25.md`). The migration file can also be reverted by replacing the functions with their pre-P1 bodies.

---

## ClaimSafety Classification

| Item | Status |
|------|--------|
| DB changes are captured in repo | Proven |
| Migration is non-destructive | Proven |
| Repo and MCP project are consistent | Proven (definitions verified) |
| No data was modified | Proven |
| No new RLS/table/schema changes | Proven |

---

## Forbidden Claims

- Not production-ready.
- Not enterprise-ready.
- Not fully secure.
- Not fully tested.
- Not compliant.
- Not sellable.
- Not RC-approved.
- Not ready to deploy.
- Not ready to merge to `main`.
