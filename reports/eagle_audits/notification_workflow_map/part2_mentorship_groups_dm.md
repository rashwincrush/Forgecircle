# Eagle View: Notification & Email Workflow Map — Part 2
## Mentorship + Groups + DM (Connections/Messages) Modules

**Generated:** 2026-08-03

---

## MODULE 3: MENTORSHIP

### 3.1 Mentor Application Lifecycle

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 40 | User applies to become mentor | User (student/alumni) | Admins | `alert` (via `notify_admin`) | ✅ Bell (admin only) + toast | ➖ (in-app only) | ➖ | ➖ | ➖ |
| 41 | Admin approves mentor application | Admin | Mentor applicant | `mentor_approved` | ✅ Bell + toast (success) | ✅ `mentor_approved` (via `notify_user` RPC from `adminMentorship.js`) | ➖ | ➖ | ➖ |
| 42 | Admin rejects mentor application | Admin | Mentor applicant | `mentor_rejected` | ✅ Bell + toast (warning) | ✅ `mentor_rejected` (via `notify_user` RPC) | ➖ | ➖ | ➖ |

### 3.2 Mentorship Request Lifecycle

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 43 | Student requests mentorship | Student (mentee) | Mentor | `mentorship_request` | ✅ Bell + toast (action required) | ✅ `mentorship_request` (via trigger `trg_fn_notify_mentor_new_request` → **direct INSERT into `email_queue`**) | ➖ | ➖ | ➖ |
| 44 | Student requests mentorship | Student (mentee) | Mentor | `mentorship_request_created` | ✅ Bell (via trigger `trg_mentorship_requests_notifications`) | ➖ (trigger doesn't email) | ➖ | ➖ | ➖ |
| 45 | Student requests mentorship | Student (mentee) | Student (self, confirmation) | `mentorship_request_confirmation` | ➖ (NOT bell-worthy, P4_bulk) | ➖ | ➖ | ➖ | ➖ |
| 46 | Student requests mentorship | Student (mentee) | Mentor | `mentorship_request` (via frontend) | ✅ Bell | ✅ `mentorship_request` (via `send-mentorship-notification` edge function, called from `RequestMentorshipButton.jsx`) | ➖ | ➖ | ➖ |
| 47 | Mentor accepts request | Mentor | Student (mentee) | `mentorship_request_accepted` | ✅ Bell + toast (success) | ✅ `mentorship_response` (via trigger `trg_mentorship_requests_notifications`) | ➖ | ➖ | ➖ |
| 48 | Mentor accepts request | Mentor | Student (mentee) | `mentorship_accepted` | ✅ Bell (via trigger `trg_mentorship_notifications`) | ✅ `mentorship_response` (via `send-mentorship-notification` edge function) | ➖ | ➖ | ➖ |
| 49 | Mentor rejects request | Mentor | Student (mentee) | `mentorship_request_rejected` | ✅ Bell + toast (warning) | ✅ `mentorship_response` (via trigger) | ➖ | ➖ | ➖ |
| 50 | Student cancels request | Student (mentee) | Mentor | `mentorship_request_cancelled_by_user` | ✅ Bell | ➖ (in-app only, P3_low) | ➖ | ➖ | ➖ |
| 51 | Request expires (no response) | System (cron) | Student (mentee) | `mentorship_request_expired` | ✅ Bell | ➖ (in-app only, P3_low) | ➖ | ➖ | ➖ |

### 3.3 Mentorship Relationship Lifecycle

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 52 | Relationship starts (request accepted) | System (trigger) | Mentor + Mentee | `mentorship_relationship_started` | ✅ Bell (via trigger `trg_mentorship_relationships_notifications`) | ✅ `mentorship_relationship_started` (in registry, but trigger doesn't enqueue email) | ➖ | ➖ | ➖ |
| 53 | Relationship completes | System / Mentor | Mentor + Mentee | `mentorship_relationship_completed` | ✅ Bell (via trigger) | ✅ `mentorship_relationship_completed` (in registry, but trigger doesn't enqueue email) | ➖ | ➖ | ➖ |
| 54 | Relationship terminated | System / Either party | Mentor + Mentee | `mentorship_relationship_terminated` | ✅ Bell (via trigger) | ✅ `mentorship_relationship_terminated` (in registry, but trigger doesn't enqueue email) | ➖ | ➖ | ➖ |
| 55 | Mentor reaches capacity | System | Mentee (trying to request) | `mentorship_capacity_full` | ✅ Bell | ✅ `mentorship_capacity_full` (in registry) | ➖ | ➖ | ➖ |

### 3.4 Mentorship Session Reminders

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 56 | Session due in 2 hours | System (scheduled function) | Mentor + Mentee | `mentorship` (kind=session_reminder_2h) | ✅ Bell (via `notify_mentorship_sessions_due_in_2h()`) | ➖ (in-app only) | ➖ | ➖ | ➖ |

### ⚠️ MENTORSHIP GAPS

1. **Dual email path for `mentorship_request`:** Both the DB trigger (`trg_fn_notify_mentor_new_request` → direct `email_queue` INSERT) AND the frontend (`send-mentorship-notification` edge function) send the same email. This causes **duplicate emails**.
2. **`mentorship_relationship_started/completed/terminated`:** Registry has `email_template_key` set, but the DB triggers don't enqueue emails. No email is sent unless frontend separately calls an email function — which it doesn't.
3. **`mentorship_capacity_full`:** Registry has template, but no trigger/function inserts this notification type. It's unclear what fires it.

---

## MODULE 4: GROUPS

### 4.1 Group Creation & Approval

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 57 | User creates group | Any authenticated user | Admins | `group_join_request` (admin review) | ✅ Bell (admin only) | ✅ `groups_join_request` (via `notify_user` RPC from `groups.js`) | ➖ | ➖ | ➖ |
| 58 | Admin approves group | Admin | Group creator | `group_approved` | ✅ Bell | ✅ `group_approved` (via `notify_user` RPC from `groups.js`) | ➖ | ➖ | ➖ |
| 59 | Admin rejects group | Admin | Group creator | `group_rejected` | ✅ Bell | ✅ `group_rejected` (via `notify_user` RPC) | ➖ | ➖ | ➖ |
| 60 | Admin deletes group | Admin | All group members | `group_deleted` | ✅ Bell | ✅ `group_deleted` (in registry, but no trigger sends it) | ➖ | ➖ | ➖ |

### 4.2 Group Membership

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 61 | User requests to join group | User | Group admins | `group_join_request` | ✅ Bell (admin only) | ✅ `groups_join_request` (via `notify_user` RPC from `groups.js`) | ➖ | ➖ | ➖ |
| 62 | User requests to join group | User | Group admins | `group_join_request` (trigger) | ✅ Bell (via trigger `trg_group_join_request_notifications`) | ➖ (trigger doesn't email) | ➖ | ➖ | ➖ |
| 63 | Admin approves join request | Group Admin | User (requester) | `group_join_approved` | ✅ Bell (via trigger) | ➖ (in-app only, P3_low) | ➖ | ➖ | ➖ |
| 64 | Admin approves join request | Group Admin | User (requester) | `group_membership_approved` | ✅ Bell | ✅ `groups_membership_approved` (via `notify_user` RPC from `groups.js`) | ➖ | ➖ | ➖ |
| 65 | Admin rejects join request | Group Admin | User (requester) | `group_join_rejected` | ✅ Bell (via trigger) | ➖ (in-app only, P3_low) | ➖ | ➖ | ➖ |
| 66 | Admin rejects join request | Group Admin | User (requester) | `group_membership_rejected` | ✅ Bell | ✅ `groups_membership_rejected` (via `notify_user` RPC) | ➖ | ➖ | ➖ |

### 4.3 Group Invites

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 67 | Group admin invites user | Group Admin | Invited user | `group_invite_received` | ✅ Bell + toast (action required) | ✅ `group_invite` (via `emailService.js` → `sendGroupInviteEmail()` → `send-templated-email` edge function) | ➖ | ➖ | ➖ |
| 68 | User accepts group invite | User | Group admins | `group_invite_accepted` | ✅ Bell | ➖ (in-app only, P3_low) | ➖ | ➖ | ➖ |

### 4.4 Group Content

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 69 | New group post | Group Admin / Member | Group members | `group` (new post) | ✅ Bell (via `notify_user` RPC from `groups.js`) | ➖ (in-app only) | ➖ | ➖ | ➖ |
| 70 | New group announcement | Group Admin | Group members | `group` (announcement) | ✅ Bell (via `notify_user` RPC) | ➖ (in-app only) | ➖ | ➖ | ➖ |

### 4.5 Group Admin Risk

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 71 | Group admin risk detected | System | Admins | `group_admin_risk` | ✅ Bell (admin only, action required) | ➖ (in-app only) | ➖ | ➖ | ➖ |

### 4.6 Batch Chapter

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 72 | Auto-added to batch chapter | System | User | `batch_chapter_auto_add` | ✅ Bell | ➖ (in-app only, P3_low) | ➖ | ➖ | ➖ |
| 73 | Batch chapter suggestion | System | User | `batch_chapter_suggestion` | ➖ (NOT bell-worthy, P4_bulk) | ➖ | ➖ | ➖ | ➖ |

### ⚠️ GROUPS GAPS

1. **Duplicate `group_join_request` notifications:** Both the DB trigger (`trg_group_join_request_notifications`) and the frontend (`notify_user` RPC from `groups.js`) insert the same notification. **Duplicate in-app notifications.**
2. **`group_deleted`:** Registry has `email_template_key = 'group_deleted'`, but no trigger or function sends this notification. Members are not notified by email when a group is deleted.
3. **`group_approved` / `group_rejected`:** Email template exists in registry, but the `notify_user` RPC from `groups.js` doesn't enqueue email — it only inserts into `notifications`. The email template is unused.
4. **Group posts/announcements:** No email is sent for group posts or announcements. Only in-app.

---

## MODULE 5: DM (Connections + Messages)

### 5.1 Connection Requests

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 74 | User sends connection request | Any authenticated user | Recipient | `connection_request` | ✅ Bell + toast (action required) (via trigger `trg_connection_notifications`) | ✅ `connection_request_received` (in registry, but trigger doesn't enqueue email) | ➖ | ➖ | ➖ |
| 75 | User sends connection request | Any authenticated user | Recipient | `connection_request` (frontend) | ✅ Bell (via direct INSERT from `ConnectionCTA.jsx`) | ➖ (frontend doesn't call email function) | ➖ | ➖ | ➖ |
| 76 | User accepts connection | Recipient | Requester | `connection_accepted` | ✅ Bell (via trigger `trg_connection_notifications`) | ✅ `connection_accepted` (in registry, but trigger doesn't enqueue email) | ➖ | ➖ | ➖ |
| 77 | User accepts connection | Recipient | Requester | `connection_accepted` (frontend) | ✅ Bell (via direct INSERT from `ConnectionCTA.jsx`) | ➖ | ➖ | ➖ | ➖ |

### 5.2 Direct Messages

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 78 | User sends DM | Any authenticated user | Thread recipient | `new_message` | ✅ Bell + toast (via `notify_user` RPC from `dm.js`) | ✅ `new_message_received` (in registry, but RPC doesn't enqueue email) | ➖ | ➖ | ➖ |
| 79 | User sends DM | Any authenticated user | Thread recipient | `message` | ✅ Bell (via trigger `notify_dm_participants`) | ➖ (trigger doesn't email) | ➖ | ➖ | ➖ |
| 80 | Realtime new message | System (pg_notify) | Thread participants | `new_message` (realtime) | ✅ Realtime channel `new_message` (via `pg_notify`) | ➖ | ➖ | ➖ | ➖ |

### 5.3 Referrals

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 81 | Alumni refers user | Alumni | Referred user | `referral_received` | ✅ Bell (via `notify_user` RPC from `placementApi.js`) | ✅ `referral_received` (in registry, but RPC doesn't enqueue email) | ➖ | ➖ | ➖ |
| 82 | Alumni refers user | Alumni | Alumni (self) | `alumni_referral` | ✅ Bell (via `notify_user` RPC from `jobs.js`) | ✅ `alumni_referral` (in registry, but RPC doesn't enqueue email) | ➖ | ➖ | ➖ |

### 5.4 Support Tickets

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 83 | Support staff replies to ticket | Support Staff | Ticket creator | `support_ticket_reply` | ✅ Bell (via `notify_user` RPC from `support.js`) | ✅ `support_ticket_reply` (in registry, but RPC doesn't enqueue email) | ➖ | ➖ | ➖ |
| 84 | Ticket status changes | Support Staff / System | Ticket creator | `support_ticket_status` | ✅ Bell (via `notify_user` RPC) | ✅ `support_ticket_status` (in registry, but RPC doesn't enqueue email) | ➖ | ➖ | ➖ |

### ⚠️ DM GAPS

1. **`connection_request` / `connection_accepted`:** Email templates exist in registry (`connection_request_received`, `connection_accepted`), but **neither the DB trigger nor the frontend enqueues an email**. The templates are unused.
2. **`new_message`:** Email template exists (`new_message_received`), but the `notify_user` RPC from `dm.js` only inserts in-app. No email is sent for new messages.
3. **`referral_received` / `alumni_referral`:** Same pattern — template exists, RPC doesn't enqueue email.
4. **`support_ticket_reply` / `support_ticket_status`:** Same — template exists, RPC doesn't enqueue email.
5. **Duplicate `message` vs `new_message`:** Both the trigger (`notify_dm_participants` → `message`) and the frontend (`dm.js` → `notify_user` → `new_message`) fire for the same DM. Two notification rows per message.

---

## SUMMARY: MENTORSHIP + GROUPS + DM

### Email Sending Paths:

| Path | How it works | Modules using it |
|------|-------------|-----------------|
| DB Trigger → `email_queue` | Trigger directly inserts into email_queue | Mentorship (`trg_fn_notify_mentor_new_request` only) |
| Frontend → Edge Function → `email_queue` | emailService.js calls edge function | Groups (`sendGroupInviteEmail`), Mentorship (`sendMentorshipNotification`) |
| Frontend → `notify_user` RPC → `notifications` only | RPC inserts in-app, NO email | Groups, DM, Support — **most notifications** |
| DB Trigger → `notifications` only | Trigger inserts in-app, NO email | Connections, Groups, DM |

### The Core Problem:

**Most `notify_user` RPC calls and DB triggers insert in-app notifications only.** They do NOT enqueue emails, even though:
1. The `notification_type_registry` has `email_template_key` set for these types
2. The email templates exist in the `email_templates` table
3. The `dispatch_notification()` function would auto-enqueue the email

**The fix:** Migrate `notify_user` RPC and all trigger functions to call `dispatch_notification()` instead of direct INSERT. This is the gradual migration planned in the original Force Multiplier recommendation.
