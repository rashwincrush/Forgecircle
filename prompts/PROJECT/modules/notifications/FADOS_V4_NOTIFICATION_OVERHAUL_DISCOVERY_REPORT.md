# FADOS V4 Notification Overhaul — Discovery Report

**Date:** 2026-06-12
**Mode:** Discovery Only (no edits)
**Personas:** @ProductManager @UIUXAudit @SaaSArchitect @DatabaseRLS @SecurityAudit @QAEngineer @NotificationSystemsArchitect

---

## 1. EXECUTIVE SUMMARY

| Metric | Value |
|--------|-------|
| DB notification types (CHECK constraint) | 56 |
| Frontend recognized types | 25 |
| Types silently filtered out | **31** |
| Edge functions with NO auth | **5** |
| DB triggers auto-creating notifications | 27 |
| Schema drift (recipient ID columns) | 3 (`recipient_id`, `profile_id`, `user_id`) |
| Overlapping RLS policies | 14+ |
| Orphaned types (never created) | 28 |
| Mocked email queue processor | 1 (`process_email_queue()`) |
| Email preferences UI | **None** |
| Telegram/WhatsApp/SMS | **None** |

**Verdict:** The notification system is functional for in-app use but has critical security gaps, massive schema/type drift, no external channel controls, and no spam-prevention mechanisms. A controlled overhaul is required before adding Telegram.

---

## 2. CURRENT-STATE MAP

### 2.1 Database Schema

#### Core Tables

| Table | Purpose | Key Issues |
|-------|---------|------------|
| `public.notifications` | In-app notification store | 3 recipient ID columns (drift), no FKs, CHECK constraint = 56 types |
| `public.notification_preferences` | Per-user toggles | Only `in_app_enabled` exposed in UI; `email_enabled`, `push_enabled` exist but unused |
| `public.email_queue` | Outbound email queue | `process_email_queue()` is mocked — marks "sent" without sending |
| `public.email_logs` | Email audit trail | Good structure |
| `public.email_templates` | Templated emails | With approval workflow |
| `public.email_preferences` | Per-user email settings | Has quiet_hours, timezone, categories — **NO UI** |
| `public.smtp_settings` | SMTP/Resend config | Password stored as plaintext (comment says "encrypt this") |
| `public.email_suppression` | Bounce/complaint suppression | Functional |
| `public.email_rate_limits` | Rate limit buckets | Functional |
| `public.admin_notifications` | Separate admin alerts table | Should be unified with `notifications` |
| `public.notification_events` | Event queue before fan-out | `notification_type_enum` = 16 types (incomplete) |
| `public.notification_audit` | Audit trail | Functional |
| `public.notification_audit_log` | Delivery channel audit | `sent_via[]` array — good for multi-channel tracking |

#### Views

| View | Purpose |
|------|---------|
| `bell_notifications` | Filters by preferences + `is_bell_worthy()` + derived links |
| `v_notification_prefs` | User-scoped preference view |
| `notification_stats` | Analytics: total_sent, read_count, unread_count by type |

#### Type Systems (CRITICAL DRIFT)

| System | Count | Location | Status |
|--------|-------|----------|--------|
| `chk_notifications_type` CHECK | 56 | Table constraint | Active |
| `notification_type_enum` | 16 | `CREATE TYPE` | **Unused** (type_enum column always NULL) |
| `create_notification()` allowlist | 56 | Function body | Active |
| Frontend `CANONICAL_NOTIFICATION_TYPES` | 25 | `notifications.ts` | Active |

**Impact:** Types created by triggers but not in frontend allowlist are silently invisible to users.

### 2.2 Notification Creation Sources

| Source | Count | Types Created |
|--------|-------|---------------|
| DB triggers (auto on INSERT/UPDATE) | 27 | 20+ types |
| RPC functions (`notify()`, `notify_validated()`, `create_notification()`) | 38+ | All types |
| Cron jobs | 3 | `job`, `event_reminder` |
| Edge functions | 0 | Edge functions send email, not in-app notifications |

### 2.3 Frontend Layer

| Component | File | Status | Issues |
|-----------|------|--------|--------|
| `Bell.tsx` | `Bell.tsx` | Active | Minimal, no toast on arrival |
| `Bell.jsx` | `Bell.jsx` | Alternative | More features, not imported |
| `NotificationBell.js` | `NotificationBell.js` | **DEPRECATED** | Console warning, old RPCs |
| `NotificationsPanel.tsx` | `NotificationsPanel.tsx` | Active | Minimal (no tabs, no filtering) |
| `NotificationsPanel.jsx` | `NotificationsPanel.jsx` | Alternative | Full features, not imported |
| `NotificationItem.tsx` | `NotificationItem.tsx` | Active | Good |
| `NotificationIcons.tsx` | `NotificationIcons.tsx` | Active | Missing `resume` icon |
| `DigestCard.jsx` | `DigestCard.jsx` | Active | Only covers jobs |
| `NotificationSettings.jsx` | `NotificationSettings.jsx` | Active | Only 6 groups, only `in_app_enabled`, no email/Telegram |
| `NotificationCenter.js` | `NotificationCenter.js` | Active | Toast provider (react-hot-toast) |

**Missing from frontend:**
- No toast on realtime notification arrival
- No sound notifications
- No email preferences UI
- No Telegram controls
- No digest frequency controls beyond "daily/weekly/never"
- No per-channel toggles
- No quiet hours UI
- No notification priority indicators
- No frequency caps

### 2.4 Edge Functions Security

| Function | Auth | Authz | XSS | Rate Limit | CORS | Severity |
|----------|------|-------|-----|------------|------|----------|
| `send-resend-email` | Bearer token | None | No | No | Wildcard | HIGH |
| `send-templated-email` | Bearer token | None | No | No | Wildcard | HIGH |
| `send-job-notification` | **NONE** | None | **YES** (unescaped vars) | No | Wildcard | **CRITICAL** |
| `send-mentorship-notification` | **NONE** | None | **YES** (unescaped vars) | No | Wildcard | **CRITICAL** |
| `send-event-broadcast` | **NONE** | None | No | No | Wildcard | **CRITICAL** |
| `send-event-reminders` | **NONE** | None | No | No | No CORS | **CRITICAL** |
| `send-weekly-digest` | **NONE** | None | No | No | No CORS | **CRITICAL** |
| `email-worker` | Service role | Good | Good | **YES** | No CORS | MEDIUM |
| `email-webhook` | HMAC-SHA256 | Good | Good | No | No CORS | MEDIUM |
| `email-unsubscribe` | None (by design) | Weak | No | No | No CORS | MEDIUM |
| `configure-smtp` | Bearer token | None | No | No | Wildcard | HIGH |
| `admin-narrative` | **NONE** | None | No | **YES** | Wildcard | **CRITICAL** |

**CRITICAL FINDINGS:**
1. 5 functions have **NO authentication** — anyone can spam emails
2. `send-mentorship-notification` has **XSS via unescaped HTML template variables**
3. `configure-smtp` stores passwords and API keys as **plaintext** in DB
4. All functions using `_shared/cors.ts` have **wildcard CORS** (`*`)
5. `email-worker` logs **PII (email addresses)** in `console.error`
6. `email-unsubscribe` has **no signature verification** — queue_id can be enumerated

---

## 3. TYPE COVERAGE GAP (31 Missing Frontend Types)

**Frontend `CANONICAL_NOTIFICATION_TYPES` (25):**
```
system, connection, message,
event, event_created, event_published, event_updated,
job, job_posted, job_approved, job_applied,
application, application_status,
mentorship,
group, group_join_request, group_membership_approved, group_membership_rejected,
group_admin_risk, group_invite_received, group_invite_accepted,
group_approved, group_rejected, group_deleted,
alert
```

**Missing from frontend (31 types):**
- `new_message`
- `connection_request`, `connection_accepted`
- `job_application`, `job_application_status_change`, `job_delete_request`, `job_approval`
- `application_withdrawn`
- `offer_letter_received`, `offer_withdrawn`, `job_offer_response`
- `mentorship_request`, `mentorship_accepted`, `mentorship_request_accepted`, `mentorship_request_rejected`, `mentorship_request_expired`, `mentorship_request_created`, `mentorship_request_confirmation`, `mentorship_request_cancelled_by_user`, `mentorship_relationship_started`, `mentorship_relationship_completed`, `mentorship_relationship_terminated`, `mentorship_capacity_full`
- `group_join_approved`, `group_join_rejected`
- `content_approved`, `content_rejected`
- `resume`
- `mentor_approved`, `mentor_rejected`

**Impact:** Any notification of these types is created in DB but silently filtered out by frontend `ALLOWED_TYPES` in `fetchNotifications()`.

---

## 4. ORPHANED TYPES (28 Never Created)

Types in CHECK constraint but **never actually created by any trigger or function:**

- `event_published`
- `job_application_status_change`
- `job_delete_request`
- `application_withdrawn`
- `offer_letter_received`
- `offer_withdrawn`
- `job_offer_response`
- `mentorship_accepted`
- `mentorship_request_expired`
- `mentorship_request_confirmation`
- `mentorship_request_cancelled_by_user`
- `mentorship_relationship_started`
- `mentorship_relationship_completed`
- `mentorship_relationship_terminated`
- `mentorship_capacity_full`
- `group` (generic)
- `group_join_approved`
- `group_join_rejected`
- `group_membership_approved` (in constraint but not consistently created)
- `group_membership_rejected`
- `group_invite_received`
- `group_invite_accepted`
- `group_approved`
- `group_rejected`
- `group_deleted`
- `content_approved`
- `content_rejected`
- `resume`

---

## 5. SECURITY GAPS SUMMARY

### P0 — CRITICAL

| # | Issue | Impact | File |
|---|-------|--------|------|
| 1 | 5 edge functions have **NO auth** | Anyone can spam emails | `send-job-notification`, `send-mentorship-notification`, `send-event-broadcast`, `send-event-reminders`, `send-weekly-digest` |
| 2 | `send-mentorship-notification` **XSS** | Unescaped HTML template variables | `supabase/functions/send-mentorship-notification/index.js` |
| 3 | `process_email_queue()` is **mocked** | Marks "sent" without actually sending | `20260603_harden_search_path_functions.sql` |
| 4 | **Plaintext SMTP password** | Credential exposure | `supabase/functions/configure-smtp/index.ts` |
| 5 | **Wildcard CORS** on all functions | Any origin can call | `_shared/cors.ts` |
| 6 | **Email PII in logs** | `console.error` prints emails | `email-worker/index.ts` |
| 7 | **Unsubscribe enumeration** | queue_id can be guessed | `email-unsubscribe/index.ts` |
| 8 | **3 recipient ID columns** | Schema drift, RLS gaps | `notifications` table |
| 9 | **Overly permissive INSERT policy** | Authenticated users can insert | `notifications_insert_via_function` |

### P1 — HIGH

| # | Issue | Impact |
|---|-------|--------|
| 10 | 31 frontend types missing | Notifications silently filtered |
| 11 | No email preferences UI | `email_preferences` table exists but unreachable |
| 12 | No toast on notification arrival | Users miss new notifications |
| 13 | No sound notifications | Silent arrival |
| 14 | No rate limiting on notification creation | Spam/DoS possible |
| 15 | `NotificationBell.js` deprecated but present | Confusion, console warnings |
| 16 | `is_bell_worthy()` complex logic | Inconsistent bell visibility |

### P2 — MEDIUM

| # | Issue | Impact |
|---|-------|--------|
| 17 | Digest only covers jobs | No mentorship/event/connection digest |
| 18 | `smart-digest-summary` edge function missing | Digest may fail silently |
| 19 | No notification cleanup/expiration | Database bloat |
| 20 | `message` type has NO trigger in some paths | Users never notified of new messages |
| 21 | `resume` type has no icon mapping | Wrong icon/label |

---

## 6. END-USER PERSONA ANALYSIS

### Student
- **Primary notifications:** Messages, events, jobs, connections, groups
- **Email preference:** Only critical (profile approval, security)
- **Telegram:** Opt-in for job alerts and event reminders
- **Noise sensitivity:** High — wants minimal distractions

### Alumni
- **Primary notifications:** Jobs, mentorship, events, connections, groups
- **Email preference:** Important + digest (weekly)
- **Telegram:** Opt-in for mentorship requests and job matches
- **Noise sensitivity:** Medium — wants relevant updates

### Mentor
- **Primary notifications:** Mentorship requests, session reminders
- **Email preference:** Critical + immediate (mentorship-related)
- **Telegram:** Likely to opt-in for session reminders
- **Noise sensitivity:** Low — wants to respond quickly

### Employer
- **Primary notifications:** Job applications, applicant updates
- **Email preference:** Important + immediate
- **Telegram:** May opt-in for application alerts
- **Noise sensitivity:** Low — business-critical

### Admin / SuperAdmin
- **Primary notifications:** Admin alerts, content moderation, approvals
- **Email preference:** All admin alerts
- **Telegram:** Likely to opt-in for critical alerts
- **Noise sensitivity:** Very low — needs to see everything

---

## 7. CATEGORY → TYPE MAPPING (Proposed)

| User-Facing Category | DB Types | Default In-App | Default Email | Default Telegram | Priority |
|----------------------|----------|--------------|-------------|------------------|----------|
| `account_security` | `profile_approved`, `profile_rejected`, `system`, `alert` (security) | **ON** | **ON** | **OFF** | critical |
| `messages` | `message`, `new_message` | **ON** | OFF | OFF | normal |
| `connections` | `connection`, `connection_request`, `connection_accepted` | **ON** | OFF | OFF | normal |
| `jobs_applications` | `job`, `job_posted`, `job_approved`, `job_applied`, `application`, `application_status`, `job_application`, `job_application_status_change` | **ON** | digest | OFF | important |
| `mentorship` | `mentorship`, `mentorship_request`, `mentorship_request_accepted`, `mentorship_request_rejected` | **ON** | digest | OFF | important |
| `events` | `event`, `event_created`, `event_published`, `event_updated`, `event_reminder` | **ON** | digest | OFF | normal |
| `groups` | `group`, `group_join_request`, `group_invite_received`, `group_membership_approved` | **ON** | OFF | OFF | low |
| `admin_system` | `alert` (non-security), `group_admin_risk`, `content_approved`, `content_rejected` | Admin only | Admin only | Admin only | critical |

---

## 8. HANDOFF TO IMPLEMENTATION

### Implementation Order (User-Specified)

1. **Add auth checks** to 5 unprotected edge functions
2. **Sync frontend types** with all 56 DB canonical types
3. **Unify preference schema** around 8 user-facing categories
4. **Add channel preferences:** in_app, email, telegram, frequency, quiet_hours
5. **Add notification priority:** critical, important, normal, low
6. **Add frequency caps and dedupe keys**
7. **Build Notification Settings UI** with category/channel controls
8. **Add Telegram connection flow**
9. **Add send-telegram-notification edge function**
10. **Add selective toast** for critical/action-required notifications
11. **Add tests**

### Files to Change

**Edge Functions (Security Fixes):**
- `supabase/functions/send-job-notification/index.js` → add auth
- `supabase/functions/send-mentorship-notification/index.js` → add auth + XSS fix
- `supabase/functions/send-event-broadcast/index.js` → add auth
- `supabase/functions/send-event-reminders/index.ts` → add auth
- `supabase/functions/send-weekly-digest/index.ts` → add auth
- `supabase/functions/_shared/cors.ts` → restrict origin

**Frontend (Type Sync + UI):**
- `frontend/src/api/notifications.ts` → add missing 31 types
- `frontend/src/components/Notifications/NotificationIcons.tsx` → add missing icons
- `frontend/src/pages/Settings/NotificationSettings.jsx` → complete overhaul

**Database (Schema):**
- New migration: unified preference schema
- New migration: add `telegram_chat_id` to profiles
- New migration: add `notification_categories` table

**New Files:**
- `supabase/functions/send-telegram-notification/index.ts`
- `frontend/src/pages/Settings/TelegramSettings.jsx`

---

*Discovery Phase Complete. Ready for Fix Mode implementation.*
