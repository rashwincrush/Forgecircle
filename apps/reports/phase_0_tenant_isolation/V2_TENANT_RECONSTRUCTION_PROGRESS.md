# V2 Tenant Reconstruction — Progress and Next Steps

**Date:** 2026-07-19  
**Scope:** Stages 7–16 (founder mapping, final migration pack, real-data rehearsal, app/storage/audit/onboarding/support/cutover/pilot validation)  
**Status:** Stage 7 complete; Stage 8 WIP; Stages 9–16 pending.

---

## Done

### Stage 7 — Founder Mapping Decisions
- Output: `V2_FOUNDER_MAPPING_DECISIONS.md`
- Evidence gathered from `forgecircle_live` and `postgres` (V2) databases.
- Key findings:
  - Core live source tables (`events`, `jobs`, `group_posts`, `notifications`) are **missing**; only child/satellite tables remain, mostly empty.
  - V2 seed data (`tenants`, `module_catalog`, `tenant_module_entitlements`, `platform_memberships`, `tenant_memberships`) is authoritative.
  - Role mapping from legacy `admin`/`super_admin` to V2 `tenant_role_enum` / `platform_role_enum` defined.
  - Drop/archive/merge/quarantine list produced.

### Stage 8 — Final Migration SQL Pack (WIP)
- Created `supabase/schema_blueprints/forgecircle_v2/final_migration/`:
  - `00_master.sql` — load order and `\ir` chain.
  - `01_quarantine_and_helpers.sql` — `migration_failed_rows`, `migration_row_counts`, and helper functions.
  - `06_messaging_notifications_imports.sql` — finalized with deterministic casts, orphan quarantine, row-count ledger, parent `EXISTS` guards, and rollback notes.
- `06_messaging...sql` syntax-tested in a rollback transaction with a minimal `live` schema; no errors after fixing `messages` `ON CONFLICT` (no `updated_at` column in V2 `messages`).
- `db_health_check.sql` restored to PASS after dropping a stray duplicate index `idx_fk_dm_messages_3` created by an earlier `pg_dump | sed` experiment.

### Anti-Hallucination / Scope / Safety
- Scope freeze: `V2_TENANT_RECONSTRUCTION_STAGES_7_16_SCOPE_FREEZE.md`
- All DB routing evidence recorded (personas, councils, engines, layers, playbooks).
- No secrets, production env values, or locked Penpot templates touched.

---

## Open Work (Remaining Stages)

| Stage | Deliverable | Status | Blocker / Next Action |
|---|---|---|---|
| 8 | Final migration pack: `02_identity_core.sql`, `03_global_catalogs.sql`, `04_alumni_directory.sql`, `05_community_events_jobs.sql`, `07_audit_support_merge.sql`, `99_post_load_validation.sql` | Pending | Convert remaining stubs with same pattern used for `06_messaging...sql` |
| 9 | `V2_REAL_DATA_REHEARSAL_REPORT.md` | Pending | Need a clean `live` schema loaded from `forgecircle_live` without corrupting `public` |
| 10 | `V2_APP_COMPATIBILITY_AUDIT.md` | Pending | Run codebase scan for old table/column/role references |
| 11 | `V2_STORAGE_TENANT_ISOLATION_AUDIT.md` | Pending | Audit Supabase Storage buckets and RLS policies |
| 12 | `V2_ADMIN_PERMISSION_UI_GAP_REPORT.md` | Pending | Map UI to `tenant_role_enum` / `platform_role_enum` |
| 13 | `V2_TENANT_ONBOARDING_RUNBOOK.md` | Pending | Document institute creation, owner invite, module enablement |
| 14 | `V2_SUPPORT_AUDIT_WORKFLOW.md` | Pending | Document break-glass support access and `audit_events` logging |
| 15 | `V2_PILOT_CUTOVER_RUNBOOK.md` | Pending | Backup, freeze, migration, smoke test, rollback |
| 16 | `V2_PILOT_LAUNCH_VALIDATION.md` | Pending | Two-tenant isolation, role, module, import, job, placement smoke tests |

---

## Technical Notes and Risks

1. **Live schema loading is fragile.** The first attempt used `pg_dump -s | sed` and accidentally created stray indexes in `public` (e.g., `idx_fk_dm_messages_3`). The duplicate was removed and `db_health_check` passes, but the `live` schema must be reloaded cleanly for Stage 9.
   - Recommended: use `pg_dump --schema-only --format=custom` + `pg_restore --schema-only --schema=live` or `postgres_fdw` from a host the DB server can reach.
   - Do **not** use a simple global `sed` to rename `public` -> `live`; it misses `SET search_path`, `REFERENCES` without leading space, and function references.

2. **`forgecircle_live` is effectively empty.** Core tables have 0 rows; only a few audit/satellite tables have any rows. The migration is currently schema/code alignment, not a large data move. If a populated dump appears later, re-run the Stage 7 mapping decisions against it.

3. **`messages` target has no `updated_at` column.** The migration stub was corrected; verify other stubs for similar target-column mismatches.

4. **`live` schema currently empty.** The syntax test used hand-created minimal tables. A real Stage 9 rehearsal requires restoring the `live` source schema from `forgecircle_live`.

---

## Recommended Next Actions

1. Convert the remaining 5 migration stubs into `final_migration/` using the pattern from `06_messaging_notifications_imports.sql`.
2. Create a clean `live` schema load script (do not mutate `public`).
3. Run the full `00_master.sql` in a rollback transaction and fix any syntax/cast errors.
4. Execute Stage 9 real-data rehearsal against the loaded `live` schema.
5. Proceed with Stages 10–16 in order.
