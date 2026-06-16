# REMEDIATION_PRODUCTION_PREFLIGHT_APPROVAL

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026
**Execution Mode:** Controlled Production P0 Remediation

---

## PREFLIGHT CHECKLIST

| Item | Status | Evidence |
|------|--------|----------|
| **Human approved production remediation** | **YES** | User explicitly granted approval: "app is not live yet, so production remediation is acceptable" |
| **App live?** | **NO** | Human confirmation: app is not live yet |
| **Target Supabase URL** | `https://sjksibkuxvduuuvakwqx.supabase.co` | MCP get_project_url |
| **Project ref** | `sjksibkuxvduuuvakwqx` | Extracted from URL |
| **Rollback files available** | **YES** | All rollback files created and verified |
| **Pre-snapshot captured** | **IN PROGRESS** | See `REMEDIATION_PRODUCTION_PREFLIGHT_SNAPSHOT.md` |
| **Execution mode** | Controlled production P0 remediation | One migration at a time, verify after each |

---

## APPROVED MIGRATIONS (Apply in order)

| Step | Migration | File | Status |
|------|-----------|------|--------|
| 1 | SEC-002 corrective | `20260607_sec002_corrective_harden_missed_search_paths.sql` | Ready |
| 2 | SEC-001 guard patch (2 overloads) | `20260607_sec001_patch_guards.sql` | Ready |
| 3 | SEC-001 guard patch (admin_delete_group_post) | `20260607_sec001_patch_admin_delete_group_post_guard.sql` | Ready |
| 4 | Batch 1B admin/security | `20260607_sec001_batch_1b_revoke_anon_admin_security_functions.sql` | Ready |
| 5 | Batch 1C trigger-only | TBD | Not started |
| 6 | Batch 1D test/dev/utility | TBD | Not started |
| 7 | Batch 1E user write | TBD | Not started |
| 8 | Batch 1F helper/RLS | TBD | Not started |
| 9 | Batch 1G public read + unknown | TBD | Not started |

---

## ROLLBACK FILES CONFIRMED

| Migration | Rollback File | Status |
|-----------|--------------|--------|
| SEC-002 corrective | `20260607_sec002_corrective_harden_missed_search_paths_rollback.sql` | ✅ Exists |
| SEC-001 patch guards | `20260607_sec001_patch_guards_rollback.sql` | ✅ Exists |
| SEC-001 patch admin_delete_group_post | `20260607_sec001_patch_admin_delete_group_post_guard_rollback.sql` | ✅ Exists |
| Batch 1B | `20260607_sec001_batch_1b_rollback_regrant_anon_admin_security_functions.sql` | ✅ Exists |
| Phase 1A (already applied) | `20260607_sec001_phase_1a_rollback_regrant_explicit_anon.sql` | ✅ Exists |

---

## SAFETY RULES

1. ✅ Confirm rollback file exists before each migration
2. ✅ Capture before snapshot
3. ✅ Apply only one migration/batch at a time
4. ✅ Verify immediately after each migration
5. ✅ If verification fails, STOP
6. ✅ If app/security is worse, ROLLBACK
7. ✅ Document everything in `REMEDIATION_PRODUCTION_P0_RESULTS.md`

---

**Status:** PREFLIGHT APPROVAL COMPLETE — READY TO PROCEED
**Next Action:** Capture pre-snapshot, then apply SEC-002 corrective migration
