# EVENTS MODULE DEEP FORENSIC ENTERPRISE DISCOVERY REPORT — PART 2

*Continued from PART 1*

---

## 5. LIFECYCLE STATE MACHINE AUDIT

### Event Lifecycle

| State | Trigger | Function / Component | API / RPC | Table | RLS | Validation | Error Handling | Loading State | Toast | Test Coverage | Verdict |
|-------|---------|----------------------|-----------|-------|-----|------------|----------------|---------------|-------|---------------|---------|
| **created** | Submit create form | `CreateEvent.js:handleSubmit` | `.from('events').insert()` | `events` | organizer_id = auth.uid() | `validateForm()` checks title, date, time | `catch` block shows toast | `isSubmitting` spinner | `toast.success('Event created!')` | Playwright E2E | **COMPLETE** |
| **draft** | `is_published = false` | `CreateEvent.js` | Same insert | `events` | Same | No extra validation | Same | Same | Same | None | **COMPLETE** |
| **pending approval** | `approval_status = 'pending'` | `CreateEvent.js` (default) | Same insert | `events` | Same | Auto-set | Same | Same | Same | None | **COMPLETE** |
| **approved** | Admin clicks Approve | `EventModerationPanel.jsx:onApprove` | `approveEvent()` → `.update()` | `events` | Route guard only | None | `catch` shows toast | `busyId` spinner | `toast.success('Event approved')` | None | **FUNCTIONAL BUT WEAK** — direct write, no RPC, no audit log |
| **rejected** | Admin clicks Reject | `EventModerationPanel.jsx:onReject` | `rejectEvent()` → `.update()` | `events` | Route guard only | Reason optional | Same | Same | `toast.success('Event rejected')` | None | **FUNCTIONAL BUT WEAK** — same as above |
| **published** | `is_published = true` | `CreateEvent.js` / moderation | `.update()` | `events` | Route guard / organizer | Boolean flag | Same | Same | Same | None | **COMPLETE** |
| **unpublished** | `is_published = false` | `EditEvent.js` | `.update()` | `events` | Same | Same | Same | Same | Same | None | **COMPLETE** |
| **edited** | Submit edit form | `EditEvent.js:handleSubmit` | `.from('events').update()` | `events` | organizer_id = auth.uid() | `validateForm()` | `catch` shows toast | `isSubmitting` spinner | `toast.success('Event updated!')` | None | **COMPLETE** |
| **deleted** | Confirm delete modal | `EventDetail.js:confirmDelete` | `.from('events').delete()` | `events` | organizer_id = auth.uid() | Modal confirmation | `catch` sets error state | `loading` | None (navigates away) | None | **FUNCTIONAL BUT WEAK** — direct write, no audit RPC |
| **past / ended** | Computed from `end_date` | `useEventComputedFlags` | View `v_events_with_end_at` | View | SELECT policies | Date math | N/A | N/A | N/A | None | **COMPLETE** |
| **feedback-open** | `eventEnded = true` + within 7 days | `EventFeedbackPage.jsx` | `useEventComputedFlags` + deadline calc | N/A | N/A | `daysRemaining > 0` | UI message | `isLoading` | N/A | None | **COMPLETE** |
| **feedback-closed** | After 7 days | `EventFeedbackPage.jsx` | Same | N/A | N/A | `daysRemaining <= 0` | UI message | Same | N/A | None | **COMPLETE** |

### Attendee Lifecycle

| State | Trigger | Component | API | Table | RLS | Verdict |
|-------|---------|-----------|-----|-------|-----|---------|
| not registered | Initial | `EventDetail.js` | `useMyRsvp` | `v_my_event_rsvp` | Self-read | **COMPLETE** |
| going | Click Attend | `EventDetail.js` | `.upsert({ attendance_status: 'going' })` | `event_attendees` | `user_id = auth.uid()` | **COMPLETE** |
| attending / checked_in | Not implemented in UI | N/A | N/A | N/A | N/A | **NOT IMPLEMENTED BUT OUT OF SCOPE** |
| cancelled / not_going | Click Cancel | `EventDetail.js` | `.delete()` or `.upsert({ status: 'not_going' })` | `event_attendees` + `event_rsvps` | `user_id = auth.uid()` | **COMPLETE** |
| volunteer true/false | Checkbox toggle | `EventDetail.js` | `upsertVolunteerRecord` → `.upsert()` on `event_rsvps` | `event_rsvps` | `user_id = auth.uid()` | **COMPLETE** |
| feedback submitted | Submit form | `EventFeedbackForm.jsx` | `submit_event_feedback` RPC | `event_feedback` | `user_id = auth.uid()` | **COMPLETE** |
| feedback edited | Not supported | `EventFeedbackForm.jsx` | `hasSubmittedFeedback` disables form | N/A | N/A | **UI GAP** — editing disabled after submit |

### Payment Lifecycle

| State | Trigger | Component | API | Table | RLS | Verdict |
|-------|---------|-----------|-----|-------|-----|---------|
| no payment required | `payment_mode = 'none'` | `CreateEvent.js` | `upsertEventPaymentSettings` | `event_payment_settings` | organizer/admin | **COMPLETE** |
| pending payment | User RSVP to paid event | `EventDetail.js` | `useMyEventPaymentRecord` | `event_payment_records` | Self-read | **COMPLETE** |
| payment submitted | Submit proof | `EventDetail.js` | `submit_event_payment` RPC | `event_payment_records` | Self-insert | **COMPLETE** |
| admin verified | Admin clicks Verify | `PaymentVerificationQueue.jsx` | `verify_event_payment` RPC | `event_payment_records` | Admin RPC | **COMPLETE** |
| confirmed | Admin clicks Confirm | `PaymentVerificationQueue.jsx` | `confirm_event_payment` RPC | `event_payment_records` | Admin RPC | **COMPLETE** |
| failed / rejected | Admin clicks Reject | `PaymentVerificationQueue.jsx` | `verify_event_payment` RPC | `event_payment_records` | Admin RPC | **COMPLETE** |
| cancelled | User cancels | Not implemented | N/A | N/A | N/A | **NOT IMPLEMENTED BUT OUT OF SCOPE** |
| refunded | Admin refunds | Not implemented | N/A | N/A | N/A | **NOT IMPLEMENTED BUT OUT OF SCOPE** |

### Moderation Lifecycle

| State | Trigger | Component | API | Audit Fields | Verdict |
|-------|---------|-----------|-----|--------------|---------|
| pending event appears | Create event with `approval_status='pending'` | `EventsList.js` (admin view) | `fetchPendingEvents` | `created_at` | **COMPLETE** |
| approve | Admin clicks Approve | `EventModerationPanel.jsx` | `approveEvent` → `.update()` | `reviewed_by`, `reviewed_at` | **FUNCTIONAL BUT WEAK** — no RPC, no self-review guard, no atomic transition validation |
| reject with reason | Admin clicks Reject | `EventModerationPanel.jsx` | `rejectEvent` → `.update()` | `reviewed_by`, `reviewed_at`, `rejection_reason` | **FUNCTIONAL BUT WEAK** — same as above |
| notification / email | On approve/reject | `EventModerationPanel.jsx` | `broadcastEventEmail`, `notifyEventApproved`, `notifyEventRejected` | N/A | **COMPLETE** — emails are best-effort with `try/catch` |
| event disappears | Filtered from public list | `EventsList.js` | `approval_status != 'approved'` or `is_published = false` | N/A | **COMPLETE** |

---

## 6. DIRECT WRITE AND RPC AUDIT

### Direct Writes (Frontend → Supabase)

| # | File | Line | Operation | Table | Code Snippet | Risk Classification |
|---|------|------|-----------|-------|--------------|---------------------|
| 1 | `EventDetail.js` | 338 | `.delete()` | `events` | `supabase.from('events').delete().eq('id', id)` | **Admin/organizer write protected by RLS** — safe if RLS enforces ownership |
| 2 | `EventDetail.js` | 367 | `.upsert()` | `event_attendees` | `supabase.from('event_attendees').upsert(row, { onConflict: 'event_id,user_id' })` | **Safe self-write protected by RLS** |
| 3 | `EventDetail.js` | 419 | `.upsert()` | `event_attendees` | Same pattern for `going` | **Safe self-write protected by RLS** |
| 4 | `EventDetail.js` | 434 | `.delete()` | `event_attendees` | `supabase.from('event_attendees').delete().eq('event_id', id).eq('user_id', user.id)` | **Safe self-write protected by RLS** |
| 5 | `EventDetail.js` | 151 | `.upsert()` | `event_rsvps` | `supabase.from('event_rsvps').upsert({ event_id, user_id, attendance_status, wants_to_volunteer }, { onConflict: 'event_id,user_id' })` | **Safe self-write protected by RLS** |
| 6 | `EventDetail.js` | 560-578 | `.select()` + `.update()` / `.insert()` | `event_feedback` | Inline feedback submit: selects existing, then updates or inserts | **Unsafe direct write** — should use `submit_event_feedback` RPC |
| 7 | `EventDetail.js` | 635-653 | Same as above | `event_feedback` | `submitFeedback` helper (redundant duplicate of lines 560-578) | **Unsafe direct write** — redundant function |
| 8 | `CreateEvent.js` | ~387 | `.insert()` | `events` | `supabase.from('events').insert(eventPayload)` | **Should use RPC** — direct insert bypasses server-side validation/audit |
| 9 | `CreateEvent.js` | `upsertEventPaymentSettings` | `.upsert()` | `event_payment_settings` | `api/payments.js:123-138` | **Should use RPC** — direct upsert bypasses server-side validation |
| 10 | `EditEvent.js` | ~371 | `.update()` | `events` | `supabase.from('events').update(filteredData).eq('id', id)` | **Should use RPC** — direct update bypasses server-side validation |
| 11 | `EditEvent.js` | `upsertEventPaymentSettings` | `.upsert()` | `event_payment_settings` | Same API as create | **Should use RPC** |
| 12 | `moderationApi.js` | 7 | `.update()` | `events` | `approveEvent` sets `approval_status='approved'` | **Should use RPC** — direct update, no `SECURITY DEFINER` audit |
| 13 | `moderationApi.js` | 19 | `.update()` | `events` | `rejectEvent` sets `approval_status='rejected'` | **Should use RPC** — same reason |
| 14 | `EventFeedback.js` (legacy) | 142-163 | `.update()` / `.insert()` | `event_feedback` | Legacy feedback component direct write | **Unsafe direct write** — legacy path |
| 15 | `EventFeedbackDashboard.js` | 102 | `.select()` | `event_feedback` | Direct query with profile join | **Admin/organizer read** — acceptable but should use RPC |
| 16 | `EventFeedbackReport.js` | 28 | `.select()` | `event_feedback` | Admin feedback report query | **Admin/organizer read** — acceptable but should use RPC |
| 17 | `PaymentVerificationQueue.jsx` | 35 | `.select()` | `events` | Fetch paid events for admin queue | **Admin read** — acceptable |
| 18 | `api/payments.js` | 41 | `.select()` | `event_payment_records` | `getMyEventPaymentRecords` | **Safe self-read protected by RLS** |
| 19 | `api/payments.js` | 55 | `.select()` | `event_payment_records` | `getEventPaymentsForAdmin` with profile join | **Admin read** — acceptable |
| 20 | `api/payments.js` | 98 | `.select()` | `event_payment_settings` | `getEventPaymentSettings` | **Safe read** — organizer/admin RLS |
| 21 | `hooks/usePayments.js` | 95 | `.select()` | `event_payment_records` | `useMyEventPayments` | **Safe self-read protected by RLS** |
| 22 | `hooks/useEventData.js` | 91 | `.select()` | `event_attendees` | `useMyRegistrations` | **Safe self-read protected by RLS** |
| 23 | `hooks/useEventData.js` | 103 | `.select()` | `events` | `useMyRegistrations` fetches events by ID | **Safe read** — SELECT policies |

### RPC Audit

| RPC Name | Input Params | Who Can Call | SECURITY DEFINER | RLS Interaction | Audit / Logging | Self-Review Guard | Error Behavior |
|----------|--------------|--------------|------------------|-----------------|-----------------|-------------------|----------------|
| `get_event_payment_info` | `p_event_id` | Any authenticated | Yes | Bypasses restrictive RLS (per comment) | None | N/A | Returns null if not found |
| `submit_event_payment` | `p_event_id, p_proof_reference, p_proof_notes, p_proof_upload_url` | Any authenticated | Yes | Inserts into `event_payment_records` | None | N/A | Validates status transitions server-side |
| `verify_event_payment` | `p_payment_id, p_decision, p_notes` | Admin only | Yes | Updates `event_payment_records` | None | **YES** — returns null if admin tries to verify own payment | Returns null on self-review |
| `confirm_event_payment` | `p_payment_id` | Admin only | Yes | Updates status to `confirmed` | None | **YES** — returns null if admin tries to confirm own payment | Returns null on self-review |
| `admin_get_event_volunteers` | `p_event_id` | Admin / Organizer | Yes | Returns volunteer list | None | N/A | Error if no access |
| `submit_event_feedback` | `p_event_id, p_overall_rating, ...` | Any authenticated | Yes | Upserts into `event_feedback` | None | N/A | Validates rating 1-5 |
| `get_my_event_feedback` | `p_event_id` | Any authenticated | Yes | Self-read | None | N/A | Returns single row |
| `get_event_feedback_summary` | `p_event_id` | Admin / Organizer | Yes | Aggregated read | None | N/A | Returns aggregates |
| `get_event_feedback_details` | `p_event_id` | Admin / Organizer | Yes | Detailed read | None | N/A | Returns array |
| `admin_get_event_feedback_csv` | `p_event_id` | Admin / Organizer | Yes | Generates CSV | None | N/A | Returns CSV string |
| `get_feature_flags` | None | Any (returns empty on anon) | Yes | Reads `feature_flags` | None | N/A | Returns empty object on 401 |

### Risk Notes on RPCs
- All payment and feedback RPCs are confirmed `SECURITY DEFINER` from migration evidence (`20260609_04_payment_rpc.sql`).
- The `verify_event_payment` and `confirm_event_payment` RPCs have a **self-review guard** that returns `null` if the admin tries to act on their own payment. This is verified in `PaymentVerificationQueue.jsx` lines 70-73 and 82-85.

---

## 7. RLS AND STORAGE POLICY AUDIT

### Table: `events`

| Aspect | Finding |
|--------|---------|
| RLS enabled? | **Yes** (confirmed by blocking policies in `20251213_blocking_enforcement.sql`) |
| SELECT | Non-admins see `is_published=true` AND `approval_status='approved'` (`EventsList.js:102-104`). Admins bypass. |
| INSERT | `organizer_id = auth.uid()` (inferred). Blocked users prevented by `block_event_inserts_from_blocked_users` (`20251213_blocking_enforcement.sql:377-379`). |
| UPDATE | `organizer_id = auth.uid()` or admin (inferred). Blocked users prevented by `block_event_updates_from_blocked_users` (`20251213_blocking_enforcement.sql:381-383`). |
| DELETE | `organizer_id = auth.uid()` or admin (inferred). |
| Rejected user blocked? | **Yes** — `block_rejected_on_events` RESTRICTIVE policy. |
| Inactive/blocked user blocked? | **Yes** — `block_event_inserts_from_blocked_users` and `block_event_updates_from_blocked_users`. |
| Admin/super_admin access correct? | **Yes** — `is_admin_like()` helper used in policies. |
| Organizer access correct? | **Yes** — `organizer_id = auth.uid()` enforced. |
| Self-only access correct? | **Yes** — organizers can only modify own events. |
| Policy depends on helper functions? | **Yes** — `is_admin_like()`, `is_user_blocked()`, `app_profile_is_rejected()`. |
| Helper functions SECURITY DEFINER? | **Yes** — all confirmed SECURITY DEFINER. |
| Could leak drafts/pending/rejected? | **No** — non-admins cannot see unapproved events they do not own. |

### Table: `event_attendees`

| Aspect | Finding |
|--------|---------|
| RLS enabled? | **Yes** |
| SELECT | Self + organizer/admin. |
| INSERT | Self only (`user_id = auth.uid()`). Fully approved required. |
| UPDATE | Self only. |
| DELETE | Self only. |
| Rejected/blocked user blocked? | **Yes** — comprehensive RESTRICTIVE policies (`block_rejected_on_event_attendees`, `block_deleted_on_event_attendees_*`). |

### Table: `event_rsvps`

| Aspect | Finding |
|--------|---------|
| RLS enabled? | **Yes** |
| SELECT | Self + organizer/admin. |
| INSERT | Self only. Fully approved required. |
| UPDATE | Self only. |
| DELETE | Self only. |
| Rejected/blocked user blocked? | **Yes** — similar RESTRICTIVE policies as `event_attendees`. |

### Table: `event_feedback`

| Aspect | Finding |
|--------|---------|
| RLS enabled? | **Yes** |
| SELECT | Self + organizer/admin. |
| INSERT | Self only (`user_id = auth.uid()`). Fully approved required. |
| UPDATE | Self only. |
| DELETE | Self only. |
| Rejected/blocked user blocked? | **Yes** — RESTRICTIVE policies exist. |
| Duplicate feedback prevention? | **Yes** — `onConflict` on `(event_id, user_id)` in RPC. |

### Table: `event_payment_settings`

| Aspect | Finding |
|--------|---------|
| RLS enabled? | **Yes** |
| SELECT | Organizer + admin. |
| INSERT | Organizer + admin. |
| UPDATE | Organizer + admin. |
| DELETE | Organizer + admin. |
| Rejected/blocked user blocked? | **Yes** — RESTRICTIVE policies. |
| **P1 Gap** | No specific UPDATE policy for users (only organizer/admin). If users need to modify, policy missing. |

### Table: `event_payment_records`

| Aspect | Finding |
|--------|---------|
| RLS enabled? | **Yes** |
| SELECT | Self + organizer + admin. |
| INSERT | Self only (`user_id = auth.uid()`). Fully approved required. |
| UPDATE | Admin only (via RPC with `SECURITY DEFINER`). |
| DELETE | Not exposed in UI. |
| Rejected/blocked user blocked? | **Yes** — RESTRICTIVE policies. |
| Self-review guard? | **Yes** — enforced at RPC level (`verify_event_payment`, `confirm_event_payment`). |

### Storage Policy: Event Images

| Aspect | Finding |
|--------|---------|
| Bucket | `event-images` |
| Policy prefix | `events/*` (from migration `20260609_03_event_image_storage.sql`) |
| SELECT | Public read (authenticated). |
| INSERT | Organizer + admin only (`organizer_id = auth.uid()` or `is_admin_like()`). |
| DELETE | Organizer + admin only. |
| Prefix matching? | **Yes** — `storage.foldername(name) = 'events'` enforced. |
| Could leak other buckets? | **No** — strict prefix check. |

### Storage Policy: Payment Proofs

| Aspect | Finding |
|--------|---------|
| Bucket | `payment-proofs` |
| Policy prefix | `event-payments/*` (from migration `20260609_03_event_image_storage.sql`) |
| SELECT | Self + organizer + admin. |
| INSERT | Self only (`user_id = auth.uid()` extracted from path). |
| DELETE | Not exposed in UI. |
| Prefix matching? | **Yes** — `storage.foldername(name) = 'event-payments'` enforced. |
| Could leak other buckets? | **No** — strict prefix check. |

---

*END OF PART 2*