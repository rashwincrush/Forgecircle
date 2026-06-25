# Black-Box Placement Validation — ClaimSafety Report

**Date:** 2026-06-25  
**Project:** Alumni-Standalone (`sjksibkuxvduuuvakwqx`)  
**Branch:** `local-source-of-truth-2026-06-25`  

---

## Proven: API Behavior (Black-Box)

| Claim | Evidence | Status |
|-------|----------|--------|
| placement_officer can sign in via app auth client | `placement-api-black-box.spec.ts` | ✅ Proven |
| student can sign in via app auth client | `placement-api-black-box.spec.ts` | ✅ Proven |
| placement_officer role helpers return true | `placement-api-black-box.spec.ts` | ✅ Proven |
| student role helpers return false | `placement-api-black-box.spec.ts` | ✅ Proven |
| placement_officer can call allowed summary RPC | `placement-api-black-box.spec.ts` | ✅ Proven |
| student cannot call admin-only summary RPC | `placement-api-black-box.spec.ts` | ✅ Proven |
| `placements_enabled` feature flag is true via app-facing API | `placement-api-black-box.spec.ts` | ✅ Proven |
| `placements_enabled` feature flag is respected by app RPC | `placement-api-black-box.spec.ts` | ✅ Proven |

## Proven: UI Behavior (Human-Like)

| Claim | Evidence | Status |
|-------|----------|--------|
| Placement officer can log in and see scoped dashboard | `placement-officer-role-closure.spec.ts` | ✅ Proven |
| Placement officer sees placement navigation | `placement-officer-role-closure.spec.ts` | ✅ Proven |
| Placement officer can access Companies page | `placement-ui-navigation-black-box.spec.ts` + lifecycle | ✅ Proven |
| Placement officer can access Placement Drives page | `placement-ui-navigation-black-box.spec.ts` + lifecycle | ✅ Proven |
| Placement officer can create company, drive, job, eligibility, publish | `placement-lifecycle-closure.spec.ts` | ✅ Proven |
| Placement officer cannot access admin routes | `placement-officer-role-closure.spec.ts` + permission-negative | ✅ Proven |
| Student can access student-facing job portal and My Applications | `placement-ui-navigation-black-box.spec.ts` + lifecycle | ✅ Proven |
| Student cannot access placement admin routes | `placement-permission-negative.spec.ts` + UI nav | ✅ Proven |
| Student can complete profile, apply, accept offer | `placement-lifecycle-closure.spec.ts` | ✅ Proven |
| Employer cannot access placement admin routes | `placement-permission-negative.spec.ts` | ✅ Proven |
| Alumni can access student-facing placement routes | `placement-permission-negative.spec.ts` | ✅ Proven |
| Feature flag controls placement route visibility | `placement-feature-flag.spec.ts` | ✅ Proven |

## Proven: DB Setup (MCP Only, Not Product Behavior)

| Claim | Evidence | Status |
|-------|----------|--------|
| placement.officer@forgecircle.in exists in MCP | MCP / seed scripts | ✅ Proven (setup only) |
| student1@example.com exists in MCP | MCP / seed scripts | ✅ Proven (setup only) |
| Profiles have correct roles | MCP / seed scripts | ✅ Proven (setup only) |

## Unknown

| Claim | Reason |
|-------|--------|
| Whether placement reports page (`/admin/placement-reports`) exists in UI | Not tested in current UI |
| Whether notifications are sent to placement officers | No UI test observed this |
| Whether batch/department RPCs should be accessible to placement officers | Product decision needed |
| Whether `placement_module_enabled` is used by the app | Code search not completed |
| Mobile responsive behavior of placement screens | Not tested in headless mode |

## Not Tested

| Item | Reason |
|------|--------|
| Placement reports screen UI | No confirmed UI route |
| Bulk applicant review actions | Partially covered in lifecycle, not exhaustive |
| Full form validation error messages | Basic assertions only |
| Real-time toast/notification UX | Not explicitly asserted |
| File upload (offer letter, resume) | Not part of current E2E scope |
| Edge function behavior for placement | Not part of black-box test scope |

## Blocked

None.

## Forbidden Claims

The following claims are NOT made and must NOT be inferred from this report:

- ❌ Production-ready
- ❌ Enterprise-ready
- ❌ Fully secure
- ❌ Fully tested
- ❌ Sellable
- ❌ Compliant
- ❌ RC-approved
- ❌ All edge cases covered
- ❌ No remaining bugs
- ❌ Ready to merge to main without further review

## Test Summary

| Layer | Tests | Pass | Fail | Skip |
|-------|-------|------|------|------|
| API black-box | 8 | 8 | 0 | 0 |
| UI human-like | 20 | 20 | 0 | 0 |
| **Total** | **28** | **28** | **0** | **0** |

## Build & Lint

| Check | Result |
|-------|--------|
| `npm run build` | ✅ PASS (warnings only) |
| `npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60` | ✅ PASS (51 warnings, 0 errors) |

## MCP Used as Product Test Evidence?

No. MCP was used only for account creation, schema inspection, and precondition verification. All product behavior evidence comes from app-facing API responses and UI browser state.

---

**ClaimSafety Verdict:**
- API black-box behavior is proven for the tested endpoints.
- UI human-like behavior is proven for the tested flows.
- DB setup is proven via MCP but not counted as product behavior.
- Several product-intent questions remain unknown and require product decisions.
- No claims of production readiness, enterprise readiness, or full security are made.
