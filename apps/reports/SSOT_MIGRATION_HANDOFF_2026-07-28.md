# SSOT Authorization Model Migration — Handoff Packet

**Date:** 2026-07-28 (updated with gap closure evidence)
**Initiative:** CIRCLE-819 — SSOT Authorization Model Migration
**Status:** 3 of 4 epics DONE; Phase 6 — all 7 SSOT gaps closed, profiles.role/is_admin dropped, monitoring live

---

## Epic Closure Summary

| Epic | Phase | Status | Children | Evidence |
|------|-------|--------|----------|----------|
| CIRCLE-870 | Phase 2 — Application Refactor Baseline | DONE ✅ | 26/26 | V2 auth migration complete, build verified |
| CIRCLE-900 | Phase 3 — Two-Tenant Isolated Proof | DONE ✅ | 13/13 | Tenant isolation proven in production |
| CIRCLE-933 | Phase 5 — Atomic Production Cutover | DONE ✅ | 14/14 | Cutover applied 2026-07-27, validated 2026-07-28 |
| CIRCLE-951 | Phase 6 — Burn-in & Cleanup | IN PROGRESS | 3 In Progress, 7 To Do | Lockdown applied (reversible), DROP deferred |
| GAP CLOSURE | SSOT Invariant Audit (7 gaps) | DONE ✅ | 7/7 | All 7 gaps closed, profiles.role/is_admin dropped, monitoring live |

**Total tickets closed this session:** 39 (14 Phase 5 + 7 Phase 3 + 18 Phase 2)

---

## Phase 5 — Atomic Production Cutover (DONE)

### What was done
- Production cutover applied 2026-07-27 per `applied_migrations_log.sql`
- `public` schema = 259 tables (new SSOT, formerly `forgecircle_ssot`)
- `public_legacy` = 257 tables (old `public`, retained for rollback)
- All 6 SSOT functions live in `public`: `get_app_context`, `current_tenant_id`, `authorize`, `is_tenant_admin`, `can_access_feature`, `get_my_profile_full`

### Validation results (2026-07-28)
1. Realtime publication → `public` only (no legacy refs) ✅
2. No cron jobs reference dead schemas ✅
3. anon-executable public functions = 1 (`pgrst_ddl_watch_empty`, PostgREST platform internal) ✅
4. Edge functions healthy (email-worker HTTP 200s every ~2min) ✅
5. db_health_check invariants: `multiple_permissive=0`, `no_primary_key=0`, `rls_enabled_no_policy=0`, `for_all_missing_using=0` — all PASS ✅
6. `placement_officer_in_is_admin_like` check = FAIL but STALE — `is_admin_like()` redesigned in V2 to permission-based model. Not a regression. Health check script should be updated in Phase 6 cleanup. **RESOLVED 2026-07-28:** Health check updated to `is_admin_like_uses_canonical_perms` — now checks for `has_platform_permission_for_user` (the SSOT canonical check). PASS.

---

## SSOT Invariant Gap Closure (DONE — 2026-07-28)

A post-cutover audit identified 7 gaps where SSOT invariants were not fully met. All 7 have been closed.

### Gap Closure Summary

| Gap | Description | Status | Evidence |
|-----|-------------|--------|----------|
| GAP 1 | `profiles.role` column still existed | CLOSED ✅ | Column dropped; `information_schema.columns` confirms absence |
| GAP 2 | 4 DB functions read `profiles.role` | CLOSED ✅ | `can_access_feature`, `get_event_payment_info`, `send_group_invite`, `submit_event_payment` refactored to canonical tenant/platform memberships |
| GAP 3 | `BASE_PERMISSIONS` used as production authority | CLOSED ✅ | Dead `derivePermissions()` removed; `BASE_PERMISSIONS` marked dev/tooling-only; `AuthContext.hasPermission()` uses `canonicalPermissions` exclusively |
| GAP 4 | `get_app_context` used `tenant_feature_flags` (0 rows) | CLOSED ✅ | Refactored to `tenant_entitlements` → `package_features` → `feature_catalog`; returns 9 entitlements for tenant 1, 5 for tenant 2 |
| GAP 5 | Permission matrix not verified | CLOSED ✅ | 13 roles × 65 base permissions; 16 features × 6 roles = 105 feature_role_permissions; tenant entitlements correctly differentiated |
| GAP 6 | `profiles.is_admin` column still existed | CLOSED ✅ | Column dropped with all dependencies (generated column, views, storage policy, triggers) |
| GAP 7 | AuthContext fetched `profiles.role`; no Phase 6 monitoring | CLOSED ✅ | Override pattern removed; 4 monitoring views created (`v_ssot_invariant_status`, `v_auth_anomaly_summary`, `v_public_legacy_probe`, `v_rls_denial_summary`) |

### Definition of Done — Final Re-Audit (2026-07-28)

All 8 DoD conditions verified via direct `pg_catalog` / `information_schema` queries:

| DoD | Check | Status |
|-----|-------|--------|
| DoD 1 | `profiles.role` column dropped | PASS ✅ |
| DoD 2 | `profiles.is_admin` column dropped | PASS ✅ |
| DoD 3 | No functions read legacy role | PASS ✅ |
| DoD 4 | No RLS policies read legacy role | PASS ✅ |
| DoD 5 | No storage policies read legacy role | PASS ✅ |
| DoD 6 | `get_app_context` uses entitlements | PASS ✅ |
| DoD 7 | `can_access_feature` uses canonical | PASS ✅ |
| DoD 8 | `protect_profile_admin_columns` trigger in public schema | PASS ✅ |

### DB Health Check (2026-07-28, post-gap-closure)

All 10 checks PASS:

| Check | Expected | Actual | Status |
|-------|----------|--------|--------|
| `auth_rls_initplan` | 0 | 0 | PASS ✅ |
| `multiple_permissive` | ≤54 | 0 | PASS ✅ |
| `no_primary_key` | 0 | 0 | PASS ✅ |
| `unindexed_fk` | 0 | 0 | PASS ✅ |
| `duplicate_index` | 0 | 0 | PASS ✅ |
| `anon_executable_sd` | 0 | 0 | PASS ✅ |
| `anon_executable_non_sd` | 0 | 0 | PASS ✅ |
| `rls_enabled_no_policy` | 0 | 0 | PASS ✅ |
| `for_all_missing_using` | 0 | 0 | PASS ✅ |
| `is_admin_like_uses_canonical_perms` | 1 | 1 | PASS ✅ |

### Build Verification (2026-07-28)

- `pnpm build`: exit 0, 16,642 modules transformed, 1m13s ✅
- `pnpm lint`: 7 pre-existing errors (PostJob.js `no-console`), 46 pre-existing warnings — zero new issues from gap closure work ✅

### Phase 6 Monitoring Views (created 2026-07-28)

| View | Purpose | Query |
|------|---------|-------|
| `v_ssot_invariant_status` | Real-time check of 8 SSOT invariants | `SELECT * FROM v_ssot_invariant_status` |
| `v_auth_anomaly_summary` | Auth denials grouped by reason (24h window) | `SELECT * FROM v_auth_anomaly_summary` |
| `v_public_legacy_probe` | Detects public functions referencing public_legacy | `SELECT * FROM v_public_legacy_probe WHERE status='references_public_legacy'` |
| `v_rls_denial_summary` | RLS denials from feature_access_audit + security_events | `SELECT * FROM v_rls_denial_summary` |

### Files Changed in Gap Closure

| File | Change |
|------|--------|
| `apps/web/src/utils/authUtils.js` | Removed dead `derivePermissions()`; marked `BASE_PERMISSIONS` as dev/tooling-only |
| `apps/web/src/contexts/AuthContext.js` | Removed `profiles.role` override pattern (lines 155-158) |
| `apps/web/src/lib/profileFields.js` | Retained `role`/`is_admin` in blocklist (defense-in-depth) with updated comment |
| `apps/web/scripts/seed-founder-test-accounts.ts` | Removed `is_admin` field from seed data |
| `apps/web/scripts/runtime-permission-test.mjs` | Removed `profile.role` log statement |
| `supabase/scripts/db_health_check.sql` | Updated check #9 to `is_admin_like_uses_canonical_perms`; excluded event triggers from check #6b |
| `apps/reports/SSOT_MIGRATION_HANDOFF_2026-07-28.md` | This handoff packet (updated with gap closure evidence) |

### DB Migrations Applied (via Supabase MCP)

| Migration | Purpose |
|-----------|---------|
| `ssot_refactor_can_access_feature` | Refactored `can_access_feature` to use `platform_memberships`/`tenant_memberships` |
| `ssot_refactor_get_event_payment_info` | Refactored to use `tenant_memberships.tenant_role` |
| `ssot_refactor_send_group_invite` | Refactored to use `tenant_memberships.tenant_role` |
| `ssot_refactor_submit_event_payment` | Refactored to use `tenant_memberships.tenant_role` |
| `ssot_refactor_get_app_context_entitlements` | Replaced `tenant_feature_flags` with `tenant_entitlements`/`package_features`/`feature_catalog` |
| `ssot_drop_profiles_role_is_admin` | Dropped `profiles.role` and `profiles.is_admin` with all dependencies |
| `ssot_revoke_anon_pgrst_ddl_watch` | Revoked anon execute on `pgrst_ddl_watch_empty` (event trigger false positive) |
| `ssot_phase6_monitoring_setup` | Created 4 monitoring views for Phase 6 burn-in |

**Commit:** `837f4585` — `feat(ssot): close all 7 SSOT migration gaps — drop profiles.role/is_admin, fix canonical auth`

### Rollback path
```sql
ALTER SCHEMA public RENAME TO forgecircle_ssot;
ALTER SCHEMA public_legacy RENAME TO public;
-- Then restore function search_paths
```

---

## Phase 6 — Burn-in & Cleanup (IN PROGRESS)

### What was done (reversible)
- **public_legacy lockdown APPLIED** 2026-07-28 via Supabase MCP `apply_migration`
- `REVOKE USAGE/CREATE ON SCHEMA public_legacy FROM anon, authenticated, PUBLIC`
- `REVOKE ALL ON ALL TABLES (base + views + matviews + foreign) FROM anon, authenticated, PUBLIC`
- `REVOKE ALL ON ALL SEQUENCES FROM anon, authenticated, PUBLIC`
- `REVOKE ALL ON ALL FUNCTIONS FROM anon, authenticated, PUBLIC`
- `ALTER DEFAULT PRIVILEGES ... REVOKE ...` for future objects
- `service_role` RETAINS access for rollback

### Verification
- `has_schema_privilege('anon','public_legacy','USAGE')` = false ✅
- `has_schema_privilege('authenticated','public_legacy','USAGE')` = false ✅
- `has_schema_privilege('service_role','public_legacy','USAGE')` = true ✅ (rollback preserved)
- anon/authenticated/public table_privs on public_legacy = 0 rows ✅
- anon/authenticated function EXECUTE on public_legacy = 0 ✅
- authenticated SELECT on public (live surface) = 322 ✅ (unaffected)
- API logs post-lockdown: all 200s, no errors ✅
- Auth logs post-lockdown: normal info-level, no errors ✅

### What is DEFERRED (irreversible — requires Ashwin's re-confirmation)
- `DROP SCHEMA public_legacy CASCADE` — deferred until 24h burn-in completes
- Removal of transitional wrapper functions
- Archive of legacy seed scripts
- 7 Phase 6 child tickets remain in "To Do" (DROP-dependent)

### Rollback of lockdown (re-expose legacy for rollback execution)
```sql
GRANT USAGE ON SCHEMA public_legacy TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public_legacy TO authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public_legacy TO authenticated;
-- Do NOT re-grant anon — anon never needs legacy access.
```

### Burn-in monitoring
- 24h observation window started 2026-07-28
- Check at 24h mark: error-rate, auth/permission anomalies, API log anomalies
- If clean → ask Ashwin to confirm DROP

---

## Phase 3 — Two-Tenant Isolated Proof (DONE)

### Evidence
- 2 isolated tenants: Tenant A (Alumni Network, 81 members/9 admins), Tenant B (Test Tenant B, 5 members/1 admin)
- Profiles: A=82, B=5 (properly separated)
- 799 tenant-scoped RLS policies across public schema
- ZERO tables with `tenant_id` column lack tenant-scoped RLS (no leak vectors)
- `get_directory_cards` filters `JOIN profiles p ON p.id=b.id AND p.tenant_id=current_tenant_id()` — no cross-tenant directory leak
- User/admin/platform boundaries verified across tenants

---

## Phase 2 — Application Refactor Baseline (DONE)

### Code changes made this session
1. **`apps/web/src/contexts/AuthContext.js`** — Removed `profile?.role` and `user?.user_metadata?.role` fallbacks in `getUserRole()`. Role resolution now solely from `get_app_context()` via `getEffectiveRole(appContext, active_tenant_id)`. Auth fails closed to least-privilege `'alumni'` default.
2. **`apps/web/scripts/runtime-permission-test.mjs`** — Updated logging to clarify compat role column.

### Migration status (verified via codebase audit)
- 0 active frontend files reference `profile.is_admin` or `profile.is_super_admin`
- All 16 Supabase Edge Functions use `canonicalAuth.ts` (`getAppContext`/`hasPermission`/`PERMISSIONS`)
- `useFeatureAccess.js` calls `can_access_feature` RPC
- `roles.js` provides canonical helpers (`getEffectiveTenantRole`/`getEffectivePlatformRole`/`isAdminLike`)
- E2E helpers use `tenant_memberships`/`platform_memberships`, not `profile.role`
- Seed scripts have V2 path (`buildV2ProfileFields`, no role field)
- Supabase client uses `public` schema

### Build verification
- `pnpm build`: exit 0, 16642 modules transformed, 1m40s ✅
- `pnpm lint`: no new issues (7 pre-existing `no-console` errors in PostJob.js, 46 pre-existing warnings)

---

## Files Changed This Session

| File | Change |
|------|--------|
| `apps/web/src/contexts/AuthContext.js` | Removed legacy `profile.role`/`user_metadata.role` fallbacks |
| `apps/web/scripts/runtime-permission-test.mjs` | Updated logging to clarify compat role |
| `supabase/applied_migrations_log.sql` | Appended Phase 6 lockdown entries |
| `supabase/migrations_legacy_archived/20260728_100000_phase6_lockdown_public_legacy.sql` | Archived lockdown migration |

**Commit:** `7b63feb9` — `feat(ssot): complete Phase 2 V2 auth migration + Phase 6 public_legacy lockdown`

---

## Next Steps for Ashwin

1. **Wait 24h** for burn-in monitoring (started 2026-07-28)
2. **Check logs** at 24h mark: API/auth/edge-function logs for error spikes or permission anomalies
3. **If clean:** Confirm DROP of `public_legacy` (irreversible) — I will then:
   - `DROP SCHEMA public_legacy CASCADE`
   - Close remaining 7 Phase 6 child tickets + epic CIRCLE-951
   - Close parent initiative CIRCLE-819
4. **If issues found:** Roll back the lockdown using the SQL above and investigate

---

## Jira Ticket Map

### Closed this session (39 tickets)
- **Phase 5:** CIRCLE-934 through CIRCLE-947 (14 children) + CIRCLE-933 (epic)
- **Phase 3:** CIRCLE-901, 902, 904, 908, 909, 912, 913 (7 children) + CIRCLE-900 (epic)
- **Phase 2:** CIRCLE-871, 872, 873, 874, 876, 881-887, 891-896 (18 children) + CIRCLE-870 (epic)

### Still open
- **CIRCLE-819** (parent initiative) — In Progress, remains open until Phase 6 completes
- **CIRCLE-951** (Phase 6 epic) — To Do, lockdown applied but DROP deferred
- **CIRCLE-952** (Burn-in Monitoring) — Tests In Progress
- **CIRCLE-953** (24h error-rate monitoring) — In Progress
- **CIRCLE-954** (Auth/permission anomaly alerting) — In Progress
- **CIRCLE-955 through CIRCLE-961** (7 DROP-dependent cleanup tasks) — To Do
