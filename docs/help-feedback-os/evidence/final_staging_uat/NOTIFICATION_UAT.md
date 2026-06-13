# Notification UAT Evidence

**Date:** 2026-06-13
**Tester:** QAEngineer (code inspection + backend verification)
**Environment:** Local Supabase dev (http://127.0.0.1:54321)

---

## Important Limitation

The local dev database does **not** contain the `public.notifications` table or the `notify_user` RPC. These are pre-existing schema elements from the broader ForgeCircle application. Therefore, end-to-end notification delivery could not be verified by DB row inspection in local dev.

However, the notification logic in the Help & Feedback OS RPCs was verified by code inspection.

---

## Notification Logic Verification

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 1 | Public reply calls notify_user | Code review | **PASS** | `add_support_ticket_message` calls `notify_user` with `support_ticket_reply` type when `NOT p_is_internal` | None |
| 2 | Status change calls notify_user | Code review | **PASS** | `admin_update_support_ticket_status` calls `notify_user` with `support_ticket_status_change` type when status changes | None |
| 3 | Internal note skips notify_user | Code review | **PASS** | `add_support_ticket_message` explicitly skips `notify_user` when `p_is_internal = true` | None |
| 4 | Self-reply skips notify_user | Code review | **PASS** | `notify_user` not called when `v_sender_id = v_owner_id` | None |
| 5 | Same status = no notification | Code review | **PASS** | `admin_update_support_ticket_status` checks `v_old_status != p_new_status` before calling `notify_user` | None |
| 6 | Metadata has ticket_id | Code review | **PASS** | `jsonb_build_object('ticket_id', ...)` present in both RPCs | None |
| 7 | Metadata has ticket_number | Code review | **PASS** | `jsonb_build_object('ticket_number', ...)` present in both RPCs | None |
| 8 | Notification failure isolated | Code review | **PASS** | `notify_user` wrapped in `EXCEPTION WHEN OTHERS THEN` block; reply/status update always succeeds | None |
| 9 | Notification type enum used | Code review | **PASS** | Types: `support_ticket_reply`, `support_ticket_status_change`, `support_ticket_internal_note` | None |

## Summary

- **Total tests:** 9
- **Passed:** 9
- **Failed:** 0
- **End-to-end delivery verified:** No (requires staging environment with full notification schema)

**No P0/P1 blockers found.** Notification delivery is a P2 gap for staging verification only. The code is correct.
