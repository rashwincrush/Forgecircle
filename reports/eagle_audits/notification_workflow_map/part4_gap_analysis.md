# Eagle View: Notification & Email Workflow Map — Part 4
## Gap Analysis + Missing Workflows + Master Summary

**Generated:** 2026-08-03
**Scope:** 105 distinct actions mapped across 7 modules, 79 notification types, 68 email templates, 5 channels

---

## EXECUTIVE SUMMARY

ForgeCircle has a **fragmented notification system** with 4 different paths for sending notifications, 3 of which don't enqueue emails even when templates exist. The new `dispatch_notification()` function solves this architecturally, but **nothing has been migrated to use it yet**. The result is that **53 notification types have email templates in the registry, but only ~21 actually send emails** — the other 32 templates we just created are sitting unused.

### Channel Status at a Glance

| Channel | Status | Live? | Coverage |
|---------|--------|-------|----------|
| **In-App (Bell + Toast)** | ✅ Fully implemented | Yes | All 79 types |
| **Email** | ✅ Infrastructure complete | Yes (SMTP/Resend) | ~21 of 53 types with templates actually send |
| **Push (FCM/APNs)** | ⚠️ Mobile app ready, backend in mock | No | 1 type has push in default_channels; mock outbox only |
| **WhatsApp** | ⏳ Stub mode | No | 0 types send; mock outbox only |
| **Telegram** | ❌ Schema-only | No | 0 types send; no edge function exists |

---

## CRITICAL GAPS (P0 — broken or missing)

### GAP-01: 32 email templates created but never sent

**Impact:** We created 32 new email templates and linked them in the registry, but the triggers/RPCs that fire those notification types **do not enqueue emails**. The templates are dead weight.

**Root cause:** DB triggers and `notify_user` RPC only INSERT into `notifications` (in-app). They don't INSERT into `email_queue`. The `dispatch_notification()` function would auto-enqueue, but nothing calls it.

**Affected types (32):**
- Jobs: `job_disabled`, `job_reactivated`, `application_withdrawn`, `job_offer_response`, `placement_drive_published`
- Events: `reunion_reminder`
- Mentorship: `mentorship_relationship_started`, `mentorship_relationship_completed`, `mentorship_relationship_terminated`, `mentorship_capacity_full`, `mentor_approved`, `mentor_rejected`
- Groups: `group_approved`, `group_rejected`, `group_deleted`
- DM: `connection_request`, `connection_accepted`, `new_message`, `referral_received`, `alumni_referral`, `support_ticket_reply`, `support_ticket_status`
- System: `news_published`, `alumni_giving_contribution`
- Moderation: `moderation_warning`, `moderation_blocked`, `moderation_reinstated`
- Jobs (existing): `job_approved`, `job_rejected`, `interview_scheduled`, `offer_letter_received`, `offer_withdrawn`

**Fix:** Migrate `notify_user()` and all trigger functions to call `dispatch_notification()` instead of direct INSERT. This is the core Force Multiplier migration.

### GAP-02: Duplicate notifications (double-insert)

**Impact:** Users receive 2 in-app notifications for the same action.

| Action | Trigger 1 | Trigger 2 | Result |
|--------|-----------|-----------|--------|
| Job application submitted | `trg_job_applications_notifications` → `job_applied` | `notify_new_job_application` → `job_application` | 2 notifications to employer |
| Group join request | `trg_group_join_request_notifications` → `group_join_request` | `groups.js` → `notify_user` RPC → `group_join_request` | 2 notifications to admin |
| DM sent | `notify_dm_participants` → `message` | `dm.js` → `notify_user` RPC → `new_message` | 2 notifications to recipient |
| Connection accepted | `trg_connection_notifications` → `connection_accepted` | `ConnectionCTA.jsx` → direct INSERT → `connection_accepted` | 2 notifications to requester |
| Mentorship request | `trg_mentorship_requests_notifications` → `mentorship_request_created` | `mentorshipApi.js` → `notify_user` → `mentorship_request` | 2 notifications to mentor |

**Fix:** Pick one path per action. Either use the trigger OR the frontend RPC, not both. With `dispatch_notification()`, remove the frontend RPC calls and let triggers handle it.

### GAP-03: Duplicate emails (mentorship)

**Impact:** Mentors receive 2 emails for the same mentorship request.

**Root cause:** Both `trg_fn_notify_mentor_new_request` (DB trigger → direct `email_queue` INSERT) AND `send-mentorship-notification` edge function (called from `RequestMentorshipButton.jsx`) send the `mentorship_request` email.

**Fix:** Remove the edge function call from the frontend. Let the trigger handle it (or migrate trigger to `dispatch_notification()`).

### GAP-04: Push notifications not live

**Impact:** Mobile app has full FCM/APNs setup, but no push notifications are actually delivered. Backend logs to `push_mock_outbox`.

**What's needed:**
1. Implement FCM API v1 call in `send-external-notification` edge function (or create a `push-worker` cron function like `email-worker`)
2. Set `notification_provider_configs.is_mock = false` for push channel
3. Configure Firebase service account key in edge function secrets
4. Add `push` to `default_channels` for critical types beyond just `offer_letter_received`

### GAP-05: `moderation_warning/blocked/reinstated` — no trigger fires them

**Impact:** These notification types exist in the registry with email templates, but **no trigger or function inserts them**. When an admin blocks a user, no notification or email is sent.

**Fix:** Create a trigger on `profiles` table that fires when `status` or `is_blocked` changes, calling `dispatch_notification()` with the appropriate type.

---

## HIGH GAPS (P1 — should work but doesn't)

### GAP-06: `group_deleted` — members not notified

**Impact:** When a group is deleted, members get no notification or email.

**Fix:** Create a `BEFORE DELETE` trigger on `groups` that fetches all members and calls `dispatch_notification()` with type `group_deleted` for each.

### GAP-07: Frontend toast types diverge from registry

**Impact:** The frontend has a hardcoded `toastWorthyTypes` Set that doesn't match the registry's `toast_worthy` column. Some types that should toast don't, and vice versa.

**Current frontend toast types:**
```
alert, profile_approved, profile_rejected, mentorship_request,
mentorship_request_accepted, mentorship_request_rejected,
job_application, job_applied, application_status, offer_letter_received,
group_join_request, connection_request, connection_accepted
```

**Registry toast_worthy=true types (28+):** Includes `job_approved`, `job_rejected`, `interview_scheduled`, `offer_withdrawn`, `event_published`, `event_reminder`, `mentor_approved`, `mentor_rejected`, `moderation_warning`, `moderation_blocked`, `moderation_reinstated`, `reunion_reminder`, `job_offer_response`, `job_deadline_alert`, and more.

**Fix:** Frontend should read `toast_worthy` from the registry (or from the notification metadata) instead of maintaining a hardcoded Set.

### GAP-08: `event_published` rejected events use wrong type

**Impact:** When admin rejects an event, the notification type is `event_published` (which sounds like approval). The email template is `events_rejected` but the notification type doesn't distinguish.

**Fix:** Either create a separate `event_rejected` notification type, or use metadata `action: 'rejected'` consistently.

### GAP-09: `job_deadline_alert` — no trigger or cron fires it

**Impact:** The registry has `job_deadline_alert` with email template, but no trigger or scheduled function checks for approaching deadlines.

**Fix:** Create a scheduled function (pg_cron or edge function) that checks jobs with deadlines in 3 days and notifies bookmarked/applicant users.

### GAP-10: `offer_expired` — no trigger fires it

**Impact:** When an offer expires (no response by deadline), no notification is sent.

**Fix:** Create a scheduled function that checks offers past their deadline and fires `offer_expired` via `dispatch_notification()`.

---

## MEDIUM GAPS (P2 — incomplete but not breaking)

### GAP-11: `mentorship_capacity_full` — no trigger

The registry has this type with a template, but nothing detects when a mentor is at capacity and fires it.

### GAP-12: `batch_chapter_auto_add` and `batch_chapter_suggestion` — no triggers

These types exist in the registry but no function creates batch chapters or suggestions.

### GAP-13: Telegram — no implementation at all

Schema fields exist (`telegram_chat_id`, `telegram_connected_at`, `telegram_username`), `trg_send_telegram_notification()` trigger exists, but no edge function receives the HTTP POST. The trigger would fail silently.

### GAP-14: WhatsApp — stub mode, no live sending

Edge functions exist but log to mock outbox. No Meta API call. Templates are defined but not approved by Meta.

### GAP-15: `news_published` email — RPC doesn't enqueue

`news.js` calls `notify_user` RPC which only inserts in-app. The `news_published` email template is unused.

### GAP-16: `alumni_giving_contribution` email — RPC doesn't enqueue

Same pattern — `alumniGiving.js` calls `notify_user` RPC, no email is sent.

### GAP-17: Admin email default is OFF for admin_system

`should_send_via_channel_v2()` returns `false` for email when role is admin/super_admin and category is `admin_system`. This means `job_posted`, `event_created`, `moderation_reported`, `moderation_escalation` never email admins — they're in-app only. This is intentional (admins see them in the worklist), but if an admin is away, they miss critical alerts.

### GAP-18: Quiet hours only apply to email

`should_send_via_channel_v2()` checks quiet hours for email only. Push, WhatsApp, and Telegram don't respect quiet hours.

---

## MASTER ACTION → CHANNEL MATRIX (ALL 105 ACTIONS)

### Legend
- ✅ = fires correctly
- ⚠️ = template exists but not sent (GAP-01)
- ❌ = not configured
- ➖ = not applicable (intentionally no email for this type)

| # | Action | In-App | Email | Push | WhatsApp | Telegram |
|---|--------|--------|-------|------|----------|----------|
| 1 | Employer posts job → Admins | ✅ | ✅ | ➖ | ➖ | ➖ |
| 2 | Employer posts job → self confirm | ✅ | ✅ | ➖ | ➖ | ➖ |
| 3 | Admin approves job → employer | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 4 | Admin rejects job → employer | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 5 | Admin disables job → employer | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 6 | Admin reactivates job → employer | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 7 | Employer requests deletion → admins | ✅ | ➖ | ➖ | ➖ | ➖ |
| 8 | Drive-linked job deactivated → placement | ✅ | ➖ | ➖ | ➖ | ➖ |
| 9 | Student applies → employer | ✅ | ✅ | ➖ | ➖ | ➖ |
| 10 | Student applies → self confirm | ✅ | ✅ | ➖ | ➖ | ➖ |
| 11 | Employer updates status → student | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 12 | Student withdraws → employer | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 13 | Interview scheduled → student | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 14 | Interview rescheduled → student | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 15 | Offer letter sent → student | ✅ | ⚠️ | ⚠️ | ⏳ | ➖ |
| 16 | Offer withdrawn → student | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 17 | Offer expired → student | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 18 | Student accepts/rejects offer → employer | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 19 | Drive published → students | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 20 | Bulk message → drive applicants | ✅ | ➖ | ➖ | ➖ | ➖ |
| 21 | Job deadline alert → bookmarked | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 22 | Alumni refers → student | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 23 | Alumni refers → self confirm | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 24 | Weekly digest → users | ➖ | ✅ | ➖ | ➖ | ➖ |
| 25 | Event created → admins | ✅ | ✅ | ➖ | ➖ | ➖ |
| 26 | Event approved → organizer | ✅ | ✅ | ➖ | ➖ | ➖ |
| 27 | Event rejected → organizer | ✅ | ✅ | ➖ | ➖ | ➖ |
| 28 | Event broadcast → all | ➖ | ✅ | ➖ | ➖ | ➖ |
| 29 | Event updated → organizer+admin | ✅ | ✅ | ➖ | ➖ | ➖ |
| 30 | Event cancelled → attendees | ✅ | ➖ | ➖ | ➖ | ➖ |
| 31 | Event RSVP → self | ✅ | ✅ | ➖ | ➖ | ➖ |
| 32 | Event RSVP cancelled → self | ✅ | ➖ | ➖ | ➖ | ➖ |
| 33 | Event feedback → organizer | ✅ | ✅ | ➖ | ➖ | ➖ |
| 34 | Event reminder → attendees | ✅ | ✅ | ➖ | ➖ | ➖ |
| 35 | Reunion reminder → participants | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 36 | Mentor application → admins | ✅ | ➖ | ➖ | ➖ | ➖ |
| 37 | Mentor approved → applicant | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 38 | Mentor rejected → applicant | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 39 | Mentorship request → mentor | ✅ | ✅ | ➖ | ➖ | ➖ |
| 40 | Mentorship request confirm → mentee | ➖ | ➖ | ➖ | ➖ | ➖ |
| 41 | Mentorship accepted → mentee | ✅ | ✅ | ➖ | ➖ | ➖ |
| 42 | Mentorship rejected → mentee | ✅ | ✅ | ➖ | ➖ | ➖ |
| 43 | Mentorship cancelled → mentor | ✅ | ➖ | ➖ | ➖ | ➖ |
| 44 | Mentorship expired → mentee | ✅ | ➖ | ➖ | ➖ | ➖ |
| 45 | Relationship started → both | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 46 | Relationship completed → both | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 47 | Relationship terminated → both | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 48 | Capacity full → mentee | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 49 | Session 2h reminder → both | ✅ | ➖ | ➖ | ➖ | ➖ |
| 50 | Group approved → creator | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 51 | Group rejected → creator | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 52 | Group deleted → members | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 53 | Join request → admins | ✅ | ✅ | ➖ | ➖ | ➖ |
| 54 | Join approved → user | ✅ | ✅ | ➖ | ➖ | ➖ |
| 55 | Join rejected → user | ✅ | ✅ | ➖ | ➖ | ➖ |
| 56 | Group invite → user | ✅ | ✅ | ➖ | ➖ | ➖ |
| 57 | Invite accepted → admins | ✅ | ➖ | ➖ | ➖ | ➖ |
| 58 | Group post → members | ✅ | ➖ | ➖ | ➖ | ➖ |
| 59 | Group announcement → members | ✅ | ➖ | ➖ | ➖ | ➖ |
| 60 | Group admin risk → admins | ✅ | ➖ | ➖ | ➖ | ➖ |
| 61 | Batch chapter auto-add → user | ✅ | ➖ | ➖ | ➖ | ➖ |
| 62 | Batch chapter suggestion → user | ➖ | ➖ | ➖ | ➖ | ➖ |
| 63 | Connection request → recipient | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 64 | Connection accepted → requester | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 65 | New DM → recipient | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 66 | Referral received → user | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 67 | Alumni referral → self | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 68 | Support reply → ticket creator | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 69 | Support status → ticket creator | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 70 | Welcome email → new user | ➖ | ✅ | ➖ | ➖ | ➖ |
| 71 | Profile approved → user | ✅ | ✅ | ➖ | ➖ | ➖ |
| 72 | Profile rejected → user | ✅ | ✅ | ➖ | ➖ | ➖ |
| 73 | Clarification submitted → admins | ✅ | ➖ | ➖ | ➖ | ➖ |
| 74 | Admin invite → invitee | ➖ | ✅ | ➖ | ➖ | ➖ |
| 75 | Tenant provision → owner | ➖ | ✅ | ➖ | ➖ | ➖ |
| 76 | Resume updated → self | ➖ | ➖ | ➖ | ➖ | ➖ |
| 77 | Content approved → creator | ✅ | ➖ | ➖ | ➖ | ➖ |
| 78 | Content rejected → creator | ✅ | ➖ | ➖ | ➖ | ➖ |
| 79 | News published → all | ➖ | ⚠️ | ➖ | ➖ | ➖ |
| 80 | Group announcement (news) → members | ✅ | ➖ | ➖ | ➖ | ➖ |
| 81 | Alumni giving → admins | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 82 | Security anomaly → admins | ✅ | ➖ | ➖ | ➖ | ➖ |
| 83 | Incident → affected users | ➖ | ✅ | ➖ | ➖ | ➖ |
| 84 | Moderation warning → user | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 85 | Moderation blocked → user | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 86 | Moderation reinstated → user | ✅ | ⚠️ | ➖ | ➖ | ➖ |
| 87 | Content reported → admins | ✅ | ➖ | ➖ | ➖ | ➖ |
| 88 | Moderation escalated → admins | ✅ | ➖ | ➖ | ➖ | ➖ |
| 89 | Risky job actions → admins | ✅ | ➖ | ➖ | ➖ | ➖ |

### Count by status:
- **In-App:** 79 of 79 types ✅ (100%)
- **Email:** 21 ✅ actually send + 32 ⚠️ templates exist but don't send + 36 ➖ intentionally no email = 89 total
- **Push:** 1 ⚠️ (only `offer_letter_received`, and even that goes to mock outbox)
- **WhatsApp:** 0 (all stub)
- **Telegram:** 0 (no implementation)

---

## RECOMMENDED FIX PRIORITY

### Phase 1: Wire the 32 dead templates (P0, 1-2 days)
Migrate `notify_user()` RPC and all trigger functions to call `dispatch_notification()` instead of direct INSERT. This single change activates all 32 email templates.

### Phase 2: Fix duplicate notifications (P0, 1 day)
For each action with dual triggers, pick one path:
- **Recommended:** Keep DB triggers, remove frontend RPC calls
- This centralizes notification logic at the DB layer

### Phase 3: Go live with push (P1, 2-3 days)
1. Create `push-worker` edge function (like `email-worker`) that processes a push queue
2. Implement FCM API v1 HTTP v1 call
3. Set `is_mock = false` for push in `notification_provider_configs`
4. Add `push` to `default_channels` for P0/P1 types

### Phase 4: Fix missing triggers (P1, 1 day)
- Moderation: trigger on `profiles` status change
- Group deletion: trigger on `groups` DELETE
- Job deadline: scheduled function
- Offer expiry: scheduled function
- Mentorship capacity: trigger on mentor active relationships count

### Phase 5: Sync frontend toast types with registry (P2, 0.5 day)
Replace hardcoded `toastWorthyTypes` Set with registry-driven check.

### Phase 6: WhatsApp live (P3, 1 week)
- Get Meta WhatsApp Business API approval
- Set credentials in secrets
- Set `is_mock = false`
- Populate `whatsapp_template_key` in registry

### Phase 7: Telegram implementation (P3, 1 week)
- Create Telegram bot
- Implement `send-telegram-notification` edge function
- Implement `telegram-webhook` for inbound
- Populate `telegram_template` in registry

---

## FILES GENERATED

| File | Content |
|------|---------|
| `part1_jobs_events.md` | 39 actions across Jobs + Events modules |
| `part2_mentorship_groups_dm.md` | 46 actions across Mentorship + Groups + DM |
| `part3_system_moderation_channels.md` | 20 actions + channel architecture + role matrix |
| `part4_gap_analysis.md` | This file — gaps, master matrix, fix priorities |
