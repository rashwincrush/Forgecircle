# Batch 5 Legacy Path and Cleanup Decision

**Date:** 2026-06-13
**Scope:** Legacy `FeedbackWidget`, `/admin/feedback`, `user_feedback`

---

## 1. Current Legacy State

| Legacy Asset | Location | Current Usage | Risk |
|-------------|----------|---------------|------|
| `FeedbackWidget` (common) | `components/common/FeedbackWidget.js` | Fallback when flag OFF | Low |
| `FeedbackWidget` (legacy dir) | `components/Feedback/FeedbackWidget.js` | Unknown if still imported | Low |
| `FeedbackWidget` barrel | `components/Feedback/index.js` | Barrel export | Low |
| `FeedbackReport` admin | `components/Admin/FeedbackReport.js` | `/admin/feedback` route | Low |
| `user_feedback` table | Database | Receives legacy data | Low |
| `admin_update_feedback_status` RPC | Migration 1A | Used by FeedbackReport | Low |

---

## 2. Feature Flag Fallback

```js
// App.js
function SupportWidgetGate() {
  const isEnabled = useFeatureFlagChecker();
  if (isEnabled('support_assistant_enabled')) {
    return <SupportWidget />;
  }
  return <FeedbackWidget />;
}
```

**Behavior:**
- Flag ON → New SupportWidget (tickets, help search, attachments)
- Flag OFF → Legacy FeedbackWidget (basic feedback form, screenshot upload to `feedback_screenshots`)

**This is safe and correct.** The legacy path provides continuity during UAT.

---

## 3. Security Analysis of Legacy Path

### `user_feedback` INSERT in FeedbackWidget
- Gated by `if (!user)` check
- `user_feedback` RLS hardened in Batch 1A:
  - `authenticated` role has `SELECT, INSERT` only
  - INSERT policy requires `is_fully_approved()`
  - No `anon` access
  - No direct `UPDATE` from frontend (uses `admin_update_feedback_status` RPC)

**Verdict:** Legacy INSERT is safe under hardened RLS.

### `/admin/feedback` route
- Route: `ProtectedRoute allowRoles={['super_admin']}`
- Uses `from('user_feedback').select()` (read-only)
- Status updates use `admin_update_feedback_status` RPC (Batch 1A)

**Verdict:** Read-only frontend, safe RPC for mutations.

---

## 4. Quick Action Routing Fix

**Issue found:** `supportActions.js` had `support_queue_placeholder` pointing to `/admin/feedback`.

**Fix applied:** Changed to `open_support_queue` pointing to `/admin/support`.

**Status:** RESOLVED

---

## 5. Decision Matrix

| Asset | Decision | Rationale |
|-------|----------|-----------|
| `FeedbackWidget` components | **KEEP_LEGACY_FOR_FALLBACK** | Safe fallback while `support_assistant_enabled` is off. Zero risk. |
| `/admin/feedback` route | **KEEP_LEGACY_FOR_FALLBACK** | Super_admin only. Read-only frontend. Safe to keep. |
| `user_feedback` table | **KEEP** | Contains legacy data. Backfill to `support_tickets` was done in Batch 1B. Table can be deprecated later. |
| `feedback_screenshots` bucket | **KEEP** | Legacy screenshots referenced by `user_feedback`. Do not delete until migration confirmed. |
| `AdminFeedbackReport` link in quick actions | **UPDATED** | Now points to `/admin/support`. Correct. |
| `components/Feedback/` directory | **DEFER_CLEANUP** | Not harming anything. Remove when flag is permanently enabled and UAT complete. |

---

## 6. Recommended Cleanup Timeline

| Phase | Trigger | Action |
|-------|---------|--------|
| Phase 1 (now) | Batch 5 complete | Fix quick action route (DONE) |
| Phase 2 | UAT complete + flag enabled permanently | Remove `SupportWidgetGate`, always render `SupportWidget` |
| Phase 3 | 30 days after Phase 2 | Remove `FeedbackWidget` components, `/admin/feedback` route, `FeedbackReport` |
| Phase 4 | 90 days after Phase 2 | Archive or drop `user_feedback` table after data migration confirmed |

---

## 7. Final Decision

**KEEP_LEGACY_FOR_FALLBACK**

The legacy `FeedbackWidget` and `/admin/feedback` are safe to keep as fallback paths while the feature flag is off. They are hardened by Batch 1A RLS policies and do not interfere with the new support system. Cleanup should be deferred until after UAT and permanent feature flag enablement.
