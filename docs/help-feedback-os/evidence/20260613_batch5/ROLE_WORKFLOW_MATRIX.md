# Batch 5 Role Workflow Matrix

**Date:** 2026-06-13
**Scope:** End-to-end support ticket lifecycle by role

---

## 1. Approved User (Student / Alumni / Employer)

| Step | UI | RPC | Expected Result |
|------|-----|-----|----------------|
| Feature flag ON | `SupportWidgetGate` returns `<SupportWidget />` | — | Widget visible |
| Feature flag OFF | `SupportWidgetGate` returns `<FeedbackWidget />` | — | Legacy widget visible |
| Open widget | Click launcher | — | Panel opens |
| Help tab | Search input | `search_support_articles` | Seeded articles returned |
| No results | "Create a support ticket" CTA | — | Switches to Report tab |
| Report tab | Fill form | `create_support_ticket` | Ticket created, ticket number shown |
| After submit | Auto-switch | — | Tickets tab opens after 1.2s |
| Tickets tab | Ticket card | `list_my_support_tickets` | Ticket visible with status badge |
| Click ticket | Card click | `get_support_ticket_detail` | Detail opens with messages, history |
| Reply | Type + send | `add_support_ticket_message` | Reply saved, detail refetches |
| Reply with attachment | Select file + send | `uploadSupportAttachment` + RPC | Attachment uploaded, path stored |
| View attachment | Click attachment | `createSignedUrl` | Signed URL opens |
| Internal notes | Not visible | — | Internal messages filtered out by RPC |
| Status history | Visible | `get_support_ticket_detail` | Old → new transitions shown |

---

## 2. Pending / Rejected / Blocked User

| Step | UI | RPC | Expected Result |
|------|-----|-----|----------------|
| Not approved | `SupportWidget` returns `null` | — | Widget hidden |
| Direct RPC call | — | `create_support_ticket` | Denied by `is_fully_approved()` check |

---

## 3. Admin / Super Admin

| Step | UI | RPC | Expected Result |
|------|-----|-----|----------------|
| Route access | `/admin/support` | `ProtectedRoute` + `AdminGate` | Queue loads |
| Normal user block | `/admin/support` | `ProtectedRoute` | Blocked, redirect or error |
| Queue view | Table | `admin_list_support_tickets` | All tickets visible |
| Filters | Status / Severity / Search | Same RPC with params | Filtered results |
| Waiting indicator | Badge count + row tint | Client-side computed | Open + waiting_user highlighted |
| Click ticket | Row click | `get_support_ticket_detail` | Detail opens with full metadata |
| Internal messages | Visible | Same RPC (admin sees all) | Internal messages with purple border |
| Status change | Select + reason + submit | `admin_update_support_ticket_status` | Status updated, history inserted |
| Assignment | UUID input + submit | `admin_assign_support_ticket` | Assigned or cleared |
| Public reply | Type + send | `add_support_ticket_message` (isInternal=false) | Reply saved, user notified |
| Internal note | Type + send | `add_support_ticket_message` (isInternal=true) | Note saved, user NOT notified |
| Reply with attachment | File + send | `uploadSupportAttachment` + RPC | Attachment saved |

---

## 4. Notification Matrix

| Event | Trigger | Notified | Type | Internal |
|-------|---------|----------|------|----------|
| Admin public reply | Admin sends reply | Ticket owner | `support_ticket_reply` | No |
| Admin status change | Admin changes status | Ticket owner | `support_ticket_status_change` | No |
| Admin internal note | Admin sends note | Nobody | — | Yes |
| User reply | User sends reply | Nobody | — | No |
| Status unchanged | Admin selects same status | Nobody | — | No |

---

## 5. Anon / Unauthenticated

| Action | Result |
|--------|--------|
| Access support widget | Hidden (no auth) |
| Call `create_support_ticket` RPC | Denied — `unauthenticated` exception |
| Call `list_my_support_tickets` RPC | Denied — `unauthenticated` exception |
| Call `admin_list_support_tickets` RPC | Denied — `unauthenticated` exception |
| Access `/admin/support` | Blocked by `ProtectedRoute` |
| Upload to storage | Denied — no `authenticated` role |

**Verdict:** PASS
