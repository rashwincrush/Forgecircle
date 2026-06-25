# Phase 1 — Placement API Black-Box Validation

**Date:** 2026-06-25  
**Project:** Alumni-Standalone (`sjksibkuxvduuuvakwqx`)  
**Branch:** `local-source-of-truth-2026-06-25`  
**Test file:** `frontend/tests/e2e/placement-api-black-box.spec.ts`

---

## Methodology

All tests use the app-facing Supabase JS client with anon/authenticated sessions. No MCP SQL or direct table inspection is used as pass/fail evidence.

## Test Results

| # | Test | Role | API / RPC | Expected | Actual | Result |
|---|------|------|-----------|----------|--------|--------|
| 1 | placement_officer login/session works | placement_officer | `auth.signInWithPassword` | Session returned | Session returned | ✅ PASS |
| 2 | student login/session works | student | `auth.signInWithPassword` | Session returned | Session returned | ✅ PASS |
| 3 | placement_officer can invoke role-check RPCs | placement_officer | `fc_is_placement_officer`, `fc_is_placement_admin`, `fc_is_placement_staff` | All return `true` | All returned `true` | ✅ PASS |
| 4 | student cannot invoke placement admin role-check RPCs as true | student | `fc_is_placement_officer`, `fc_is_placement_admin` | All return `false` | All returned `false` | ✅ PASS |
| 5 | placement_officer can call `get_placement_drive_summary` | placement_officer | `get_placement_drive_summary` | Allowed (no auth error) | Allowed | ✅ PASS |
| 6 | student cannot call `get_placement_drive_summary` | student | `get_placement_drive_summary` | Denied with auth/permission error | Denied with "Admin access required" | ✅ PASS |
| 7 | `placements_enabled` flag is true via app-facing table API | placement_officer | `from('feature_flags').select()` | `enabled = true` | `enabled = true` | ✅ PASS |
| 8 | `placements_enabled` feature flag is respected through app RPC | placement_officer | `create_placement_offer` | No feature-flag disabled error | No feature-flag disabled error | ✅ PASS |

## Failure Categories

None. All 8 API black-box tests passed.

## Key Observations

- `get_placement_drive_summary` allows `placement_officer` (uses `fc_is_placement_admin()`), confirming the helper functions correctly include placement officers.
- `get_placement_drive_summary` denies `student` with an admin-access error, confirming permission boundaries.
- The `placements_enabled` feature flag is `true` and respected by the app-facing RPC.

## API Black-Box Proven Behavior

- ✅ placement_officer auth session works
- ✅ student auth session works
- ✅ placement_officer role helpers return true
- ✅ student role helpers return false
- ✅ placement_officer can access allowed summary RPC
- ✅ student cannot access admin-only summary RPC
- ✅ feature flag is enabled and respected
