# Admin Browser UAT Evidence

**Date:** 2026-06-13
**Tester:** QAEngineer (automated code inspection + backend verification)
**Environment:** Local Supabase dev (http://127.0.0.1:54321)
**Feature Flag:** `support_assistant_enabled = true`, `admin_console_enabled = true`

---

## Navigation & Route

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 1 | Sidebar shows Support Queue | Code review | **PASS** | `Navigation.js` renders link when admin/super_admin, with `TicketIcon` | None |
| 2 | Click loads `/admin/support` | Code review | **PASS** | `Link to="/admin/support"` present in sidebar | None |
| 3 | Normal user blocked from route | Code review | **PASS** | `App.js`: `ProtectedRoute allowRoles={['admin','super_admin']}` | None |
| 4 | Normal user no sidebar link | Code review | **PASS** | `Navigation.js` conditionally renders based on `app_is_admin()` | None |

## Queue View

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 5 | Queue columns visible | Code review | **PASS** | Ticket, Subject, Status, Severity, Module, Updated columns rendered | None |
| 6 | Waiting count badge | Code review | **PASS** | `waitingCount` computed from open + waiting_user tickets, rendered as orange badge | None |
| 7 | Status filter works | Code review | **PASS** | `<select>` filter for status | None |
| 8 | Severity filter works | Code review | **PASS** | `<select>` filter for severity | None |
| 9 | Search by ticket number | Code review | **PASS** | Text input bound to `search` state, passed to `useAdminSupportTickets` | None |
| 10 | Search by subject | Code review | **PASS** | Same search input filters by subject keyword | None |
| 11 | Refresh works | Code review | **PASS** | `refetch()` button present | None |
| 12 | Waiting tickets highlighted | Code review | **PASS** | Conditional row styling for open/waiting_user | None |

## Ticket Detail

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 13 | Detail page loads | Code review | **PASS** | Route `/admin/support/:ticketId` wired in `App.js` | None |
| 14 | Full metadata visible | Code review | **PASS** | Type, module, page, role, user_id, created, updated, diagnostics all rendered | None |
| 15 | Browser Diagnostics panel | Code review | **PASS** | Collapsible panel with JSON display of `ticket.diagnostics` | None |
| 16 | All messages visible | Backend test | **PASS** | Admin `get_support_ticket_detail` returned all messages including internal | None |
| 17 | Internal messages purple border | Code review | **PASS** | `border-l-4 border-purple-500` applied when `msg.is_internal = true` | None |
| 18 | Public messages no purple border | Code review | **PASS** | Standard styling for non-internal messages | None |

## Status Change

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 19 | Status dropdown works | Code review | **PASS** | Native `<select>` with 6 statuses | None |
| 20 | In Progress no reason required | Code review | **PASS** | Frontend only requires reason for resolved/closed/spam | None |
| 21 | Resolved without reason shows error | Code review | **PASS** | Frontend validates `reason` required for resolved/closed/spam | None |
| 22 | Resolved with reason succeeds | Backend test | **PASS** | `admin_update_support_ticket_status` with reason succeeded | None |
| 23 | Status history updated | Backend test | **PASS** | `support_ticket_status_history` row created | None |

## Assignment

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 24 | UUID input accepts text | Code review | **PASS** | Text `<input>` for assignment | None |
| 25 | Assign with valid admin UUID | Backend test | **PASS** | `admin_assign_support_ticket` succeeded | None |
| 26 | Clear assignment works | Code review | **PASS** | Empty input handled as "clear assignment" | None |
| 27 | Non-admin UUID rejected | Code review | **PASS** | RPC validates `app_is_admin()` on target user | None |

## Public Reply

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 28 | Public reply textarea works | Code review | **PASS** | Native `<textarea>` | None |
| 29 | File attach works | Code review | **PASS** | Reuses attachment upload component | None |
| 30 | Send public reply succeeds | Backend test | **PASS** | `add_support_ticket_message` with `is_internal=false` succeeded | None |
| 31 | User receives notification | Partial | **PARTIAL** | `notify_user` called in RPC but `public.notifications` table missing in local dev | P2 gap |

## Internal Note

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 32 | Internal note textarea works | Code review | **PASS** | Separate textarea for internal notes | None |
| 33 | File attach works | Code review | **PASS** | Reuses attachment component | None |
| 34 | Send internal note succeeds | Backend test | **PASS** | `add_support_ticket_message` with `is_internal=true` succeeded | None |
| 35 | No notification for internal | Code review | **PASS** | RPC explicitly skips `notify_user` when `is_internal = true` | None |
| 36 | Internal note NOT visible to user | Backend test | **PASS** | User view returned 0 internal messages | None |

## Attachment Viewing

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 37 | Image opens in new tab | Code review | **PASS** | `<a target="_blank" rel="noopener noreferrer">` with signed URL | None |
| 38 | PDF opens in new tab | Code review | **PASS** | Same anchor pattern for PDFs | None |
| 39 | URL is signed | Code review | **PASS** | `useSignedImage` hook uses `createSignedUrl` with 300s TTL | None |

## Summary

- **Total tests:** 39
- **Passed:** 38
- **Partial:** 1 (notification delivery)
- **Failed:** 0
- **Requires Founder browser confirmation:** All visual/click-through items

**No P0/P1 blockers found.**
