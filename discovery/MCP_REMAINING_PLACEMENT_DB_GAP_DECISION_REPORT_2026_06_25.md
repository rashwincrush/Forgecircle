# Phase 3 — Remaining Placement DB Gap Decision Report

**Date:** 2026-06-25  
**Project:** Alumni-Standalone (`sjksibkuxvduuuvakwqx`)  
**Branch:** `local-source-of-truth-2026-06-25`  

---

## Context

Fixes 1 and 2 were executed and verified. All available MCP-backed placement E2E tests pass. This report analyzes the remaining DB/RLS/RPC gaps discovered in Phase 5 and recommends whether to fix them now, later, or never.

---

## 1. Should `notifications` RLS include `placement_officer`?

### Current Behavior
- `notifications` RLS policies only allow `admin`/`super_admin` or the recipient.
- `placement_officer` is not included in any policy.

### Risk if Unchanged
- If placement officer workflow creates notifications (e.g., offer created, status updates), the placement officer may not be able to read/update them unless they are the recipient or an admin/super_admin.
- Could cause silent UI gaps where notifications don't appear for placement officers.

### Risk if Changed
- Adding a permissive policy for `placement_officer` could broaden read access if scoped incorrectly.
- Must be carefully scoped to placement-related notifications only.

### E2E / Manual Testing Need
- The current placement E2E tests do not exercise notifications for placement officers, so this is not blocking.
- Manual testing of the placement officer dashboard may reveal whether notifications are expected.

### Recommended Decision
**hold_until_test_failure** — Do not change now. If a manual test or future E2E reveals missing placement officer notifications, add a narrowly scoped policy.

---

## 2. Should `get_batch_placement_report` allow `placement_officer` and enforce `placements_enabled`?

### Current Behavior
- `get_batch_placement_report` only allows `admin`/`super_admin`.
- It does not call `require_feature_flag('placements_enabled')`.

### Risk if Unchanged
- Placement officers cannot view batch placement reports, which is inconsistent with their role in managing placement drives.
- The report can be run even if the placement feature flag is disabled.

### Risk if Changed
- Broadens access to placement reports to a new role.
- Must ensure the report data is appropriate for placement officer access (no admin-only data).

### E2E / Manual Testing Need
- Current E2E tests do not call this RPC, so not blocking.
- The UI may have a batch report button that placement officers should see.

### Recommended Decision
**hold_as_product_decision** — The role intent is unclear. If product confirms placement officers should see batch reports, then approve the fix (add `placement_officer` via `fc_is_placement_admin()` and enforce `placements_enabled`).

---

## 3. Should `get_department_placement_report` allow `placement_officer` and enforce `placements_enabled`?

### Current Behavior
- Same as `get_batch_placement_report`: only `admin`/`super_admin`, no feature flag enforcement.

### Risk if Unchanged
- Same as above: placement officers cannot view department reports.
- Inconsistent with other placement admin functions.

### Risk if Changed
- Same as above.

### E2E / Manual Testing Need
- Not exercised by current E2E tests.

### Recommended Decision
**hold_as_product_decision** — Treat together with `get_batch_placement_report`. Same reasoning.

---

## 4. Is `placement_module_enabled=false` used anywhere, or is `placements_enabled=true` the real active flag?

### Current Behavior
- `placements_enabled` = `true`
- `placement_module_enabled` = `false`

### Risk if Unchanged
- If `placement_module_enabled` is checked by the UI, the placement module could be hidden even though `placements_enabled` is true.
- Could cause confusion about which flag controls the feature.

### Risk if Changed
- If `placement_module_enabled` is obsolete, changing it has no effect.
- If it is used, changing it to `true` would enable the module UI.

### E2E / Manual Testing Need
- The placement feature flag test checks `placements_enabled` and passes.
- The lifecycle and role tests pass, suggesting the UI is accessible.

### Recommended Decision
**hold_as_product_decision** — Search the codebase for `placement_module_enabled` usage to determine if it is obsolete. If obsolete, remove references from code. If used, decide whether to enable it.

---

## 5. Should `forgeashtech@gmail.com` be rotated later?

### Current Behavior
- `forgeashtech@gmail.com` exists as a `student` test account.
- It is a real-looking Gmail address, not a clearly test-only domain.
- `student1@example.com` was created as the canonical student test account.

### Risk if Unchanged
- Test emails/offer letters could go to a real-looking domain.
- Risk of confusion with real user data.
- If the address is ever used by a real person, test notifications could be sent there.

### Risk if Changed
- Existing mentorship and placement E2E tests reference `forgeashtech@gmail.com` as the student account.
- Rotating requires updating all E2E references and possibly seed data.
- May require re-running E2E tests to confirm.

### E2E / Manual Testing Need
- Not blocking current tests.
- Should be done as a cleanup task after the canonical `student1@example.com` account is fully adopted.

### Recommended Decision
**rotate_later** — Do not rotate in this phase. After `student1@example.com` is fully integrated into E2E tests, schedule a rotation of `forgeashtech@gmail.com` to a test-only domain.

---

## Decision Summary Table

| Gap | Current | Risk if Unchanged | Risk if Changed | E2E Need | Recommended Decision |
|-----|---------|---------------------|-------------------|----------|---------------------|
| `notifications` RLS | placement_officer excluded | Missing notifications for placement officers | Access-control broadening | Not blocking | hold_until_test_failure |
| `get_batch_placement_report` | admin/super_admin only, no feature flag | Placement officer cannot view reports | Access-control broadening | Not blocking | hold_as_product_decision |
| `get_department_placement_report` | admin/super_admin only, no feature flag | Placement officer cannot view reports | Access-control broadening | Not blocking | hold_as_product_decision |
| `placement_module_enabled` | `false` | Potential UI confusion | Could enable hidden UI | Not blocking | hold_as_product_decision |
| `forgeashtech@gmail.com` | Legacy student test account | Real-looking domain risk | Requires E2E updates | Not blocking | rotate_later |

---

## Next Recommended Actions

1. **Manual smoke test:** Log in as `placement.officer@forgecircle.in` and navigate the placement dashboard to confirm real-world UX.
2. **Product decision:** Confirm whether placement officers should access batch/department reports and notifications.
3. **Code cleanup:** Search for `placement_module_enabled` usage and decide if it should be removed or enabled.
4. **Future rotation:** Update E2E tests to use `student1@example.com` and then rotate `forgeashtech@gmail.com`.

---

**Stop Condition Met:** No further DB/RLS/RPC changes are made. Only decisions are documented.
