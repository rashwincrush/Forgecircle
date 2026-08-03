# Eagle View: REVERSE AUDIT — Engineering Verification
## Corrected Gap Analysis After Code-Level Verification

**Generated:** 2026-08-03
**Method:** 4 parallel subagents read actual source code + live DB queries against production data
**Purpose:** Verify every claim in the original gap analysis against actual code, not subagent summaries

---

## EXECUTIVE SUMMARY

The reverse audit found that the original gap analysis was **mostly correct but had 5 material errors**, and discovered **3 critical issues that the original analysis completely missed** — including one that explains why the entire notification system is effectively dead.

### Original claims verified: 4 confirmed, 1 partially confirmed, 1 refuted
### New critical findings: 3 (one is a P0 system-wide failure)

---

## NEW CRITICAL FINDINGS (Missed by Original Analysis)

### 🔴 FINDING R1: `notifications` table is EMPTY (0 rows)

**Evidence:**
```sql
SELECT count(*) FROM public.notifications;  -- Returns 0
SELECT count(*) FROM public.admin_notifications;  -- Returns 0
```

**Impact:** No user has EVER received an in-app notification. The bell icon shows zero. The toast system never fires from DB notifications. The entire in-app notification system is dead.

**Root cause:** See FINDING R2 below.

### 🔴 FINDING R2: All notification triggers are on `public_legacy` tables, not `public` tables

**Evidence (live DB query):**
```
public.events        → 3 triggers (trg_notify_event_cancelled, event_update_notify, etc.)
public.jobs          → 1 trigger  (trg_notify_job_closed)
public.mentorship_relationships → 1 trigger (trg_notify_mentorship_completed)
public.connections   → 0 notification triggers
public.job_applications → 0 notification triggers
public.mentorship_requests → 0 notification triggers
public.group_memberships → 0 notification triggers
public.event_attendees → 0 notification triggers
public.event_feedback → 0 notification triggers
public.dm_messages → 0 notification triggers

public_legacy.connections → 5 notification triggers ✅
public_legacy.jobs → 4 notification triggers ✅
public_legacy.job_applications → 3 notification triggers ✅
public_legacy.mentorship_requests → 5 notification triggers ✅
public_legacy.mentorship_relationships → 2 notification triggers ✅
public_legacy.group_memberships → 2 notification triggers ✅
public_legacy.event_attendees → 1 notification trigger ✅
public_legacy.event_feedback → 1 notification trigger ✅
public_legacy.events → 4 notification triggers ✅
public_legacy.dm_messages → 1 notification trigger ✅
```

**The app writes to `public` tables (search_path = `public`).** The triggers are on `public_legacy` tables. When the frontend inserts a connection request into `public.connections`, the trigger on `public_legacy.connections` does NOT fire.

**Both schemas have the same row counts** (29 connections, 298 jobs, 10 job_applications, 6 mentorship_requests, 2 dm_messages, 36 events) — suggesting the data was copied/migrated at some point, but the triggers were never recreated on the `public` tables.

**Impact:** This is the root cause of R1. Since no notification triggers fire on the `public` tables, no notifications are ever inserted. The only notifications that could exist would come from:
- The 3 triggers that ARE on `public` tables (event cancelled, job closed, mentorship completed)
- Frontend `notify_user` RPC calls

But even the frontend `notify_user` RPC calls may be failing silently, since the `notifications` table is completely empty.

### 🔴 FINDING R3: `dispatch_notification()` is NOT CALLED BY ANYTHING

**Evidence:** Searched entire codebase for `dispatch_notification`:
- No trigger calls it
- No RPC calls it
- No edge function calls it
- No frontend code calls it

**Impact:** The central dispatcher we built — the entire "Force Multiplier" infrastructure — is dead code. The registry, the dispatch function, the 32 new templates: none of it is wired in. It's all sitting unused.

---

## CORRECTED GAP VERDICTS

### GAP-01: "32 email templates exist but triggers don't enqueue emails"
**VERDICT: ✅ CONFIRMED** (but understated)

All 8 checked functions only INSERT into `notifications`, none insert into `email_queue`:
- `notify_user()` — notifications only
- `trg_jobs_notifications()` — notifications only
- `trg_job_applications_notifications()` — notifications only
- `trg_mentorship_relationships_notifications()` — notifications only
- `trg_mentorship_requests_notifications()` — notifications only
- `trg_group_join_request_notifications()` — notifications only
- `trg_connection_notifications()` — notifications only
- `notify_dm_participants()` — notifications only (calls `notify()`)

**CORRECTION:** The original claim of "21 emails actually send" was **UNDERSTATED**. The reverse audit found **35+ unique template_keys** that are actually sent via 3 paths:
1. **17 DB triggers/functions** that DO insert into `email_queue` (separate from the notification triggers above — these are dedicated email functions like `notify_job_approved()`, `notify_job_rejected()`, `notify_employer_job_application()`, etc.)
2. **5 edge functions** that call Resend API directly (bypassing the queue)
3. **10 frontend emailService.js calls** that invoke edge functions

**However**, since the notification triggers are on `public_legacy` tables (R2), even these 17 email-sending triggers may not be firing for new data. The 733 emails in `email_queue` were sent between June-July 2026, with the last one on July 22. No new emails have been enqueued since.

### GAP-02: "5 actions produce duplicate notifications"
**VERDICT: ✅ CONFIRMED** (5/5)

All 5 duplicate pairs verified against actual code:
1. Job applications: `trg_job_applications_notifications` + `trg_notify_new_job_application` (both on same table)
2. Group join: `trg_group_join_request_notifications` + `groups.js` `notify_user` RPC
3. DM: `notify_dm_participants` + `dm.js` `notify_user` RPC
4. Connection accepted: `trg_connection_notifications` + `ConnectionCTA.jsx` direct INSERT
5. Mentorship request: `trg_mentorship_requests_notifications` + `mentorshipApi.js` `notify_user` RPC

**However**, since the triggers are on `public_legacy` tables (R2), the trigger side of each duplicate pair is NOT firing. Only the frontend RPC side fires. So in practice, there's **no duplication** — but also **no trigger-based notifications at all**.

### GAP-03: "Duplicate mentorship emails"
**VERDICT: ✅ CONFIRMED**

- DB trigger `trg_fn_notify_mentor_new_request` inserts into `email_queue` with `template_key='mentorship_request'`
- Edge function `send-mentorship-notification` sends via Resend API with `templateKey='mentorship_request'`
- Frontend `RequestMentorshipButton.jsx` calls BOTH (line 54 creates the request → fires trigger, line 58 calls edge function)

**However**, the trigger is on `public_legacy.mentorship_requests`, so it's NOT firing. Only the edge function sends the email. The 533 `mentorship_request` emails in the queue were likely sent by the trigger before the schema split, or by the edge function directly.

### GAP-04: "Push not live, mock mode only"
**VERDICT: ✅ CONFIRMED**

Exact code evidence:
```typescript
// send-external-notification/index.ts, line 264-277
case 'push': {
  // ... gets tokens ...
  // FCM dispatch would go here; for now queue in delivery log
  results.push({ channel, status: 'pending', note: 'FCM dispatch not yet implemented' });
  await logDelivery(supabase, user_id, category, 'push', 'pending', idempotency_key, 'FCM not yet implemented');
  break;
}
```

The code literally says "FCM dispatch not yet implemented". No FCM API call exists anywhere in the backend. `push_mock_outbox` table has 0 rows (never used).

### GAP-05: "moderation_warning/blocked/reinstated — no trigger fires them"
**VERDICT: ⚠️ PARTIALLY CONFIRMED** (2/3 missing)

| Type | Fires? | Evidence |
|------|---------|----------|
| `moderation_warning` | ✅ YES | `admin_warn_user()` function inserts into `notifications` with type `moderation_warning` |
| `moderation_blocked` | ❌ NO | `admin_block_user()` function does NOT insert any notification — only updates `profiles.is_active` and logs to `blocked_user_actions_log` |
| `moderation_reinstated` | ❌ NO | `admin_unblock_user()` function does NOT insert any notification — only updates `profiles.is_active` and logs |

**Correction to original analysis:** The original claim said all 3 are missing. Actually, `moderation_warning` DOES fire via `admin_warn_user()`. Only `moderation_blocked` and `moderation_reinstated` are missing.

**However**, since the `notifications` table is empty (R1), even `moderation_warning` may not be working if the function is failing silently.

---

## CORRECTED CLAIMS FROM ORIGINAL ANALYSIS

### ❌ WRONG: "job_approved email doesn't send"
**Original claim:** "trigger doesn't enqueue, but frontend emailService.js does"
**Reverse audit:** The DB trigger `notify_job_approved()` at line 30372 of `main_schema.sql` DOES insert into `email_queue`:
```sql
INSERT INTO public.email_queue (template_key, to_email, template_data)
VALUES ('job_approved', employer_record.email, ...);
```
**But:** This trigger is on `public_legacy.jobs`, not `public.jobs`. So it's not firing for new data. The 5 `job_approved` emails in the queue were sent before the schema split.

### ❌ WRONG: "job_rejected email doesn't send"
**Same correction as above.** `notify_job_rejected()` at line 30419 DOES insert into `email_queue`, but the trigger is on `public_legacy.jobs`.

### ✅ CONFIRMED: "interview_scheduled email doesn't send"
`notify_interview_invite()` at line 30152 only creates in-app notification. No `email_queue` insert. Template exists but is dead.

### ✅ CONFIRMED: "offer_letter_received email doesn't send"
`send_offer_letter()` at line 36957 only creates in-app notification. No `email_queue` insert. Template exists but is dead.

### ✅ CONFIRMED: "connection_request_received email doesn't send"
`notify_connection_request()` at line 29687 only creates in-app notification. No `email_queue` insert. Template exists but is dead.

### ✅ CONFIRMED: "new_message_received email doesn't send"
`notify_new_message()` at line 30708 only sends `pg_notify` for realtime. No `email_queue` insert. Template exists but is dead.

---

## NEW BUG FOUND: should_send_via_channel_v2() logic error

**File:** `supabase/main_schema.sql`, line 37803

```sql
IF v_last_active > now() - interval '5 minutes' OR NOT v_has_unread THEN
  RETURN false;
END IF;
```

**The problem:** `OR NOT v_has_unread` means: if the user has NO unread notifications of this type older than 30 minutes, skip the email. This is backwards — you'd want to skip email if the user IS active (they're in the app, they'll see the in-app notification) OR if they already HAVE unread notifications (avoid spamming). The current logic skips email when there are NO unread notifications, which means the FIRST notification never gets an email — only subsequent ones might.

**Recommended fix:** Change `OR NOT v_has_unread` to `AND v_has_unread` or remove the unread check entirely:
```sql
IF v_last_active > now() - interval '5 minutes' THEN
  RETURN false;
END IF;
```

---

## CORRECTED CHANNEL STATUS

| Channel | Original Claim | Reverse Audit Finding | Actual Status |
|---------|---------------|----------------------|---------------|
| In-App | ✅ Fully implemented (79/79) | 🔴 `notifications` table is EMPTY (0 rows). Triggers on wrong schema. | **DEAD** — no notifications have ever been created |
| Email | 21 actually send | 35+ template_keys have code paths, but triggers on `public_legacy` may not fire. Last email sent July 22. | **PARTIALLY DEAD** — edge functions still work, DB trigger emails don't fire |
| Push | Mock mode | ✅ Confirmed — "FCM dispatch not yet implemented" in code | **NOT LIVE** |
| WhatsApp | Stub mode | ✅ Confirmed — writes to `whatsapp_mock_outbox` (0 rows) | **NOT LIVE** |
| Telegram | Schema-only | ✅ Confirmed — no edge function exists | **NOT LIVE** |

---

## CORRECTED FIX PRIORITY

### Phase 0: Fix the schema split (P0 CRITICAL — everything else is moot)

Before any other fix, the notification triggers need to be recreated on `public` tables. Options:

**Option A: Recreate all triggers on `public` tables**
- Copy each trigger from `public_legacy` to `public` schema
- Update function references from `public_legacy.*` to `public.*`
- This is the fastest fix but creates trigger duplication

**Option B: Migrate triggers to call `dispatch_notification()`**
- Instead of recreating old triggers, create new triggers on `public` tables that call `dispatch_notification()`
- This activates the entire Force Multiplier infrastructure (registry, email templates, channel routing)
- This is the correct long-term fix

**Recommended: Option B** — it fixes R1, R2, and R3 in one pass.

### Phase 1: Wire dispatch_notification() into triggers (P0)

Create triggers on `public` tables that call `dispatch_notification()`:
- `public.connections` → INSERT/UPDATE trigger → `dispatch_notification('connection_request')` / `dispatch_notification('connection_accepted')`
- `public.job_applications` → INSERT/UPDATE trigger → `dispatch_notification('job_applied')` / `dispatch_notification('application_status')`
- `public.jobs` → INSERT/UPDATE trigger → `dispatch_notification('job_posted')` / `dispatch_notification('job_approved')` / `dispatch_notification('job_rejected')`
- `public.mentorship_requests` → INSERT/UPDATE trigger → `dispatch_notification('mentorship_request')` / etc.
- `public.mentorship_relationships` → INSERT/UPDATE trigger → `dispatch_notification('mentorship_relationship_started')` / etc.
- `public.group_memberships` → INSERT/UPDATE trigger → `dispatch_notification('group_join_request')` / etc.
- `public.event_attendees` → INSERT/DELETE trigger → `dispatch_notification('event')` / etc.
- `public.event_feedback` → INSERT trigger → `dispatch_notification('event')`
- `public.dm_messages` → INSERT trigger → `dispatch_notification('new_message')`

### Phase 2: Remove duplicate frontend RPC calls (P0)

After triggers are wired, remove the frontend `notify_user` RPC calls that duplicate trigger-based notifications:
- `groups.js` line 779: Remove `notify_user` call for `group_join_request`
- `dm.js` line 81: Remove `notify_user` call for `new_message`
- `ConnectionCTA.jsx` line 128: Remove direct INSERT for `connection_accepted`
- `mentorshipApi.js` line 246: Remove `notify_user` call for `mentorship_request`

### Phase 3: Fix should_send_via_channel_v2() bug (P1)

Change line 37803 from `OR NOT v_has_unread` to `AND v_has_unread` (or remove the unread check).

### Phase 4: Fix missing moderation triggers (P1)

Add notification inserts to:
- `admin_block_user()` → call `dispatch_notification('moderation_blocked')`
- `admin_unblock_user()` → call `dispatch_notification('moderation_reinstated')`

### Phase 5: Go live with push (P1)

Implement FCM API v1 call in `send-external-notification` edge function.

### Phase 6: Fix missing scheduled functions (P2)

- Job deadline alert: scheduled function checking approaching deadlines
- Offer expiry: scheduled function checking expired offers
- Mentorship capacity: trigger on mentor active relationships count

---

## SUMMARY: WHAT THE ORIGINAL ANALYSIS GOT RIGHT vs WRONG

### ✅ Got Right:
1. GAP-01: Triggers don't enqueue emails (confirmed)
2. GAP-02: Duplicate notifications exist (confirmed)
3. GAP-03: Duplicate mentorship emails (confirmed)
4. GAP-04: Push not live (confirmed)
5. GAP-05: Missing moderation triggers (partially confirmed)
6. Channel architecture descriptions (all accurate)
7. Role-based notification matrix (all accurate)
8. Edge function inventory (all accurate)

### ❌ Got Wrong:
1. "21 emails actually send" — understated, actual is 35+ (but many are dead due to schema split)
2. "job_approved email doesn't send" — it DOES have a trigger that enqueues, but the trigger is on the wrong schema
3. "job_rejected email doesn't send" — same as above
4. "moderation_warning doesn't fire" — it DOES fire via `admin_warn_user()`
5. "In-App: 79/79 types (100%)" — the notifications table is EMPTY, so 0/79 are actually working

### 🔴 Completely Missed:
1. **The `public` vs `public_legacy` schema split** — the root cause of all notification failures
2. **The `notifications` table being empty** — the most critical evidence
3. **`dispatch_notification()` not being called by anything** — the Force Multiplier is dead code
4. **The `should_send_via_channel_v2()` logic bug** — the `OR NOT v_has_unread` error
5. **No new emails since July 22** — the email system is also effectively dead for new data
