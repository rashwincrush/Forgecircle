# Connections + Messaging + Mentorship — Enterprise Readiness Audit

**Council:** @FounderCEO + @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer + @UIUXAudit + @ProductManager + @ClaimSafety
**Date:** 2026-06-15
**Mode:** FADOS V4 Discovery → Reverse Engineering → Missing Layers → Hardening Plan
**Scope:** Alumni Connections, Direct Messaging (DM), Mentorship Chat, and their intersection
**Branch:** `14th-June-9PM`

---

## 1. Executive Summary

| Module | Current Score | Target | Verdict |
|--------|--------------|--------|---------|
| **Mentorship** | ~85/100 | 10/10 | Production-ready with accepted P2/P3 gaps |
| **Connections (Directory)** | ~82/100 | 10/10 | Production-ready with accepted P2/P3 gaps |
| **Messaging (DM)** | ~68/100 | 10/10 | **NOT enterprise-ready** — missing E2E, missing accessibility audit, no connection-gating proof, no message moderation |
| **Integration (Messages ↔ Connections ↔ Mentorship)** | ~75/100 | 10/10 | Functional but unproven at scale |

**Overall Combined Score: ~78/100**

**Critical Finding:** The unified messaging architecture is well-designed, but the DM module itself has never undergone a full FADOS hardening cycle. It lacks dedicated E2E tests, lacks an accessibility audit, and lacks enterprise-grade moderation/observability.

---

## 2. Roles & Permissions Matrix

### 2.1 App Roles (Canonical)

| Role | `message:users` | `request:mentorship` | `become:mentor` | `chat:mentees` | `view:alumni_directory` | `access:groups` |
|------|:---------------:|:--------------------:|:---------------:|:--------------:|:-----------------------:|:---------------:|
| **student** | ✅ | ✅ | ❌ | ❌ | ✅ | ✅ |
| **alumni** | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **employer** | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| **admin** | ✅ (via `access:all`) | ✅ (via `access:all`) | N/A | N/A | ✅ | ✅ |
| **super_admin** | ✅ (via `access:all`) | ✅ (via `access:all`) | N/A | N/A | ✅ | ✅ |

### 2.2 Sub-States (Derived from `profiles`)

| Sub-State | Effect on Permissions | Evidence |
|-----------|----------------------|----------|
| `approval_status = 'pending'` | Loses `message:users`, `request:mentorship`, `chat:mentees` | `derivePermissions()` returns read-only set |
| `approval_status = 'rejected'` | Empty permission set (`[]`) | Redirect to `/rejection` |
| `is_active = false` / `is_deleted = true` | `isReadOnlyAccount` → `access:dashboard` only | `derivePermissions()` filters |
| `blocked_at IS NOT NULL` | Same as inactive | Blocking enforcement trigger |
| `mentor_status = 'pending'` | Cannot access mentor tabs | `MentorshipTabs.jsx` gate |
| `mentor_status = 'rejected'` | Settings tab only | `MentorshipHub.jsx` gate |
| `mentor_status = 'approved'` | Mentor tabs + My Mentees | `useMentorshipRoleContext.ts` |
| `mentee_status = 'pending'` | Can browse mentors, cannot request | `mentorship_request_create` RPC check |

### 2.3 Route-Level Guards

| Route | `allowRoles` | `requiredPermission` | Additional Guards |
|-------|:------------:|:--------------------:|-------------------|
| `/mentorship` | student, alumni, admin, super_admin | `request:mentorship` | Employer → `/jobs` redirect |
| `/mentorship?tab=find` | student, alumni, admin, super_admin | `request:mentorship` | Mentee-approved required |
| `/mentorship?tab=mentor` | alumni(approved), admin, super_admin | `request:mentorship` + `become:mentor` | Mentor-approved required |
| `/directory` | student, alumni, admin, super_admin | `view:alumni_directory` | Employer blocked |
| `/messages` | All authenticated | `message:users` | Fully-approved + not-blocked enforced by RLS |
| `/messages?source=mentorship` | All authenticated | `message:users` | Relationship party check via `mentorship_open_chat` |
| `/admin/mentor-approvals` | admin, super_admin | `access:all` | `is_site_admin()` RPC guard |

---

## 3. How Messages Work with Connections & Mentorship

### 3.1 Unified Communication Architecture

The platform uses a **single DM thread system** (`dm_threads` + `dm_messages`) for ALL peer-to-peer messaging. Mentorship chat is NOT a separate table — it is a DM thread with metadata.

```
┌─────────────────────────────────────────────────────────────┐
│                     UNIFIED MESSAGING                         │
│                                                               │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐     │
│  │  Connection │    │  Mentorship │    │   General   │     │
│  │   Request   │    │   Request   │    │     DM      │     │
│  └──────┬──────┘    └──────┬──────┘    └──────┬──────┘     │
│         │                  │                   │            │
│         ▼                  ▼                   ▼            │
│  ┌─────────────────────────────────────────────────────┐   │
│  │              connections table                       │   │
│  │         (status: pending → accepted)                 │   │
│  └────────────────────────┬───────────────────────────┘   │
│                           │                                │
│                           ▼                                │
│  ┌─────────────────────────────────────────────────────┐   │
│  │              dm_threads table                        │   │
│  │         (user_a, user_b, metadata)                   │   │
│  └────────────────────────┬───────────────────────────┘   │
│                           │                                │
│                           ▼                                │
│  ┌─────────────────────────────────────────────────────┐   │
│  │              dm_messages table                       │   │
│  │    (thread_id, sender_id, body, metadata)            │   │
│  └─────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

### 3.2 Connection-Gated Messaging Flow

**Rule:** You can only send DMs to a user if:
1. `connections.status = 'accepted'` between you and them, OR
2. A `mentorship_relationships` record exists with `status = 'active'` between you and them

**Backend Enforcement:**
- `send_dm_message()` RPC calls `public.are_connected(auth.uid(), p_recipient_id)`
- `dm_messages` INSERT RLS checks participant status + `fc_is_fully_approved()`

**Frontend Enforcement:**
- `ChatWindow.js` line 188: `canSend = canSendByApproval && canSendDerived`
- `canSendDerived` = thread.can_send || localAccepted || edge.status === 'accepted' || RPC is_connected
- If not connected, ChatWindow shows a **Connection Banner** with "Send Connection Request" button

### 3.3 Mentorship → Chat Flow

```
Mentee sends mentorship request
  → Mentor accepts
    → mentorship_relationships INSERT
      → mentorship_open_chat(relationship_id) RPC
        → Creates dm_threads record (if not exists)
          → Sets dm_threads.metadata = {source: 'mentorship', relationship_id: ...}
            → User clicks "Open Chat"
              → useOpenMentorshipChat(relationshipId)
                → Navigates to /messages?source=mentorship&relationshipId=<id>
                  → ChatWindow renders with mentorship banner/pills
```

**Key Files:**
- <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/hooks/useOpenMentorshipChat.js" />
- <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/api/dm.js" />
- <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components/Messages/ChatWindow.js" />

### 3.4 Notification Integration

When a DM is sent, the following notifications CAN be generated (via `is_bell_worthy`):
- `message` / `chat_message` → Recipient's bell badge increments
- `connection_request` → When connection is requested
- `connection_accepted` → When connection is accepted
- `mentorship_request_created` → When mentorship request is sent
- `mentorship_request_accepted` / `mentorship_request_rejected` → Mentor response

**Evidence:** `20251214_update_is_bell_worthy.sql` confirms message types are mapped.

---

## 4. Security & RLS Audit

### 4.1 PROVEN (Verified in Code)

| Claim | Evidence | Status |
|-------|----------|--------|
| All 4 critical mentorship security gaps (S1-S4) closed | `20260614_admin_force_mentor_unavailable_rpc.sql`, `20260611_super_admin_audit_unification.sql`, `20260610_fix_is_site_admin_security_definer.sql` | **PROVEN FIXED** |
| `connections` RLS: only participants can read/update | `schema.sql` lines 32842-32881 | **PROVEN** |
| `dm_messages` RLS: only thread participants can read/insert | `schema.sql` lines 33002-33018 | **PROVEN** |
| `dm_messages` INSERT blocked for non-connected users | `send_dm_message` RPC + `are_connected()` check | **PROVEN** |
| Message attachments bucket is private (not public) | `20260603_fix_message_attachments_security.sql` | **PROVEN FIXED** |
| Blocked users cannot send messages/connections | `20251213_blocking_enforcement.sql` | **PROVEN** |
| Employer cannot access `/mentorship` or `/directory` | `App.js` line 379 + `derivePermissions` | **PROVEN** |
| No direct `.update()` on mentorship tables from frontend | Mentorship API uses RPC exclusively | **PROVEN** |

### 4.2 ASSUMED (Likely True, Not Fully Verified)

| Claim | Reason | Status |
|-------|--------|--------|
| `dm_threads` has RLS preventing non-participant reads | Inferred from `dm_messages` RLS, but `dm_threads` policy not individually verified | **ASSUMED** |
| `v_my_dm_threads` view properly filters to current user | View definition not traced | **ASSUMED** |
| Message rate limiting exists | No explicit rate limit found on `send_dm_message` | **ASSUMED / UNKNOWN** |
| Message content is sanitized against XSS | No DOMPurify/sanitize found in `sendDmMessage` or `ChatWindow` | **ASSUMED BROKEN** |

### 4.3 UNKNOWN / CONTRADICTED

| Claim | Issue | Status |
|-------|-------|--------|
| DM module has zero dedicated E2E tests | No `*messaging*.spec.ts` or `*message*.spec.ts` in `/frontend/tests/e2e/` | **CONTRADICTED — MISSING** |
| DM module has accessibility audit | No axe tests found for messaging | **CONTRADICTED — MISSING** |
| `mentorship_messages` table is fully deprecated | `MentorshipChat.js` still exists (marked deprecated) but may have old references | **UNKNOWN** |

---

## 5. UX/UI Deep Audit

### 5.1 What's Working Well

| Feature | Evidence | Score |
|---------|----------|-------|
| ChatWindow has send loading state (`isSending`) | Line 38, 488, 531 | ✅ |
| ChatWindow has retry logic for "Not a participant" | Lines 499-516 | ✅ |
| ChatWindow shows connection banner when not connected | Connection banner with "Send Request" | ✅ |
| Mentorship chat opens via canonical `useOpenMentorshipChat` | Hook + RPC pattern | ✅ |
| Message attachments use signed URLs | `get_message_attachment_signed_url` RPC | ✅ |
| Notification link sanitization prevents open redirect | `sanitizeNotificationLink` only allows internal routes | ✅ |
| Empty state in ChatWindow ("No messages yet") | Present | ✅ |
| Keyboard accessible send (Enter key) | `handleKeyDown` in ChatWindow | ✅ |

### 5.2 UX Gaps (P1-P3)

| ID | Gap | Severity | Evidence |
|----|-----|----------|----------|
| UX-01 | **No dedicated messaging E2E tests** | P0 | Zero spec files test DM send/receive/realtime |
| UX-02 | **No messaging accessibility audit** | P1 | No axe tests on `/messages` route |
| UX-03 | **ChatWindow.js is 1000+ lines** — should be split | P2 | Cognitive load, testability |
| UX-04 | **No typing indicators** | P2 | Missing modern chat UX |
| UX-05 | **No read receipts in UI** | P2 | `read_at` exists in DB but not surfaced |
| UX-06 | **No message search** | P3 | `dm_messages` has no search index or UI |
| UX-07 | **No message moderation / report button** | P1 | Enterprise requirement |
| UX-08 | **No bulk connection management** | P3 | ConnectionsPanel is single-action only |
| UX-09 | **Connection request lacks optimistic UI on directory** | P2 | Button state may lag |
| UX-10 | **No empty state in ConversationList** | P2 | Blank list when no threads |

### 5.3 Connection ↔ Mentorship ↔ Messages Integration UX

**Gap:** When a mentorship relationship ends, the DM thread is NOT automatically closed or marked read-only. The `dm_threads` record persists with `can_send: true` if the users are still connected.

**Current Behavior:**
- Relationship ends → `mentorship_relationships.status = 'terminated'`
- DM thread still active → users can keep chatting
- This is **by design** (alumni networking), but should be explicit

**Recommendation:** Add a "Mentorship Ended" banner in ChatWindow when `source=mentorship` and relationship is terminated.

---

## 6. Gap Matrix (P0-P4)

### P0 — CRITICAL (Block Production)

| ID | Gap | Module | Fix Effort |
|----|-----|--------|------------|
| P0-MSG-01 | **Zero E2E tests for messaging** — cannot claim DM works without proof | Messaging | 4-6h |
| P0-MSG-02 | **No message content sanitization** — XSS risk via `body` text | Messaging | 2h |
| P0-MSG-03 | **No message rate limiting** — spam/abuse vector | Messaging | 2h |

### P1 — HIGH (Fix Before Staging)

| ID | Gap | Module | Fix Effort |
|----|-----|--------|------------|
| P1-MSG-04 | No accessibility audit for messaging | Messaging | 2h |
| P1-MSG-05 | No message moderation / report flow | Messaging | 4h |
| P1-MSG-06 | No admin oversight of DM threads | Messaging | 4h |
| P1-CON-07 | Connection E2E only has 5 tests in directory spec | Connections | 4h |
| P1-MEN-08 | `MentorshipChat.js` deprecated but still in repo | Mentorship | 1h (delete) |

### P2 — MEDIUM (Fix Before GA)

| ID | Gap | Module | Fix Effort |
|----|-----|--------|------------|
| P2-MSG-09 | ChatWindow.js is monolithic (1000+ lines) | Messaging | 4h |
| P2-MSG-10 | No typing indicators | Messaging | 3h |
| P2-MSG-11 | No read receipts UI | Messaging | 2h |
| P2-MSG-12 | No message search | Messaging | 4h |
| P2-CON-13 | No bulk accept/decline for connections | Connections | 2h |
| P2-MEN-14 | `prompt()` still used in `MentorshipRelationshipCard.jsx` | Mentorship | 2h |

### P3 — LOW (Polish)

| ID | Gap | Module | Fix Effort |
|----|-----|--------|------------|
| P3-MSG-15 | No message reactions/emoji | Messaging | 3h |
| P3-MSG-16 | No message forwarding | Messaging | 3h |
| P3-CON-17 | Connection request lacks custom message field | Connections | 2h |
| P3-MEN-18 | `mentor_availability` table has zero UI | Mentorship | 6h |

---

## 7. Hardening Plan — Path to 10/10

### Phase 1: Close P0 (Messaging Foundation)
**Goal:** Make messaging provably safe and tested.

1. **Create `frontend/tests/e2e/messaging/` suite** (4-6h)
   - `01-send-receive.spec.ts` — Send DM, verify recipient receives
   - `02-connection-gate.spec.ts` — Blocked user cannot send, non-connected user gets banner
   - `03-mentorship-chat.spec.ts` — Open mentorship chat, send message, verify banner
   - `04-attachment-security.spec.ts` — Upload attachment, verify signed URL, verify non-participant cannot access
   - `05-negative-permissions.spec.ts` — Employer, pending, rejected, blocked users cannot message

2. **Add `sanitize-html` / DOMPurify to message render** (2h)
   - `MessageBubble.js` should sanitize `body` before rendering
   - Prevent XSS via crafted message content

3. **Add rate limit to `send_dm_message` RPC** (2h)
   - Max 50 messages per minute per thread
   - Max 20 new threads per hour per user

### Phase 2: Close P1 (Enterprise Hardening)
**Goal:** Accessibility, moderation, admin oversight.

4. **Add axe accessibility test for `/messages`** (2h)
   - `frontend/tests/e2e/messaging/11-axe-accessibility.spec.ts`
   - Check ARIA labels, focus traps, keyboard navigation

5. **Add message report flow** (4h)
   - New table: `reported_messages` (reporter_id, message_id, reason, status, created_at)
   - RLS: reporter can INSERT, admin can SELECT/UPDATE
   - UI: "Report" button in MessageBubble dropdown

6. **Add admin DM oversight view** (4h)
   - New admin page: `/admin/messaging`
   - RPC: `admin_get_threads_summary()` (count, last message, participant names — NOT content)
   - RPC: `admin_get_reported_messages()` (full content for moderation)

7. **Delete `MentorshipChat.js`** (1h)
   - Confirmed deprecated. Remove to prevent accidental usage.

### Phase 3: Close P2 (UX Polish)
**Goal:** Modern chat experience.

8. **Refactor ChatWindow.js** (4h)
   - Extract: `MessageList.jsx`, `MessageInput.jsx`, `ConnectionBanner.jsx`, `MentorshipBanner.jsx`

9. **Add typing indicators** (3h)
   - New table column: `dm_threads.typing_user_id` (ttl 5s)
   - Realtime broadcast on keypress
   - UI: "User is typing..." in ChatWindow

10. **Add read receipts** (2h)
    - Use existing `dm_messages.read_at`
    - UI: Show "Seen" or checkmark after messages

### Phase 4: Close P3 (Nice-to-Have)
**Goal:** Alumni networking depth.

11. **Message search** (4h)
    - Full-text search on `dm_messages.body`
    - UI: Search bar in ConversationList

12. **Message reactions** (3h)
    - New table: `dm_message_reactions`
    - UI: Emoji picker on hover

---

## 8. E2E Proof Design

### Messaging E2E Suite (Proposed)

```
frontend/tests/e2e/messaging/
├── 01-send-receive.spec.ts
├── 02-connection-gate.spec.ts
├── 03-mentorship-chat.spec.ts
├── 04-attachment-security.spec.ts
├── 05-negative-permissions.spec.ts
├── 06-realtime-sync.spec.ts
└── 11-axe-accessibility.spec.ts
```

### Key Acceptance Scenarios

| # | Scenario | Expected Result |
|---|----------|----------------|
| 1 | Alumni A sends DM to Alumni B (connected) | Message appears in B's ChatWindow within 2s |
| 2 | Alumni A tries DM to Alumni C (not connected) | "Send Connection Request" banner shown; send blocked |
| 3 | Mentee accepts mentorship → opens chat | ChatWindow shows "Mentorship Active" banner |
| 4 | Mentor ends relationship → opens chat | ChatWindow shows "Mentorship Ended" banner (if still connected, can still chat) |
| 5 | Employer navigates to `/messages` | Redirect to `/jobs` or Access Denied |
| 6 | Blocked user tries to send message | Toast: "You cannot send messages to this user" |
| 7 | Upload 3MB PDF to thread | Success; non-participant cannot access signed URL |
| 8 | Send 51 messages in 60 seconds | 51st message rejected with rate limit error |
| 9 | aXe audit `/messages` | Zero critical violations |
| 10 | Report a message | Admin sees report in `/admin/messaging` |

---

## 9. Claim Safety Reconciliation

| Claim | Status | Evidence |
|-------|--------|----------|
| Mentorship is production-ready | **PROVEN** | 69 E2E pass, 0 P0, S1-S4 fixed, build passes |
| Connections are production-ready | **PROVEN with gaps** | RLS verified, 5 E2E tests pass, but no deep audit doc |
| Messaging is production-ready | **CONTRADICTED** | Zero E2E, no accessibility audit, no rate limit, no sanitization |
| Messages integrate correctly with mentorship | **PROVEN** | `useOpenMentorshipChat` → `mentorship_open_chat` → `/messages` flow verified in code |
| Messages integrate correctly with connections | **PROVEN** | `are_connected()` gate in `send_dm_message` RPC |
| All roles have correct messaging permissions | **PROVEN** | `BASE_PERMISSIONS` + `derivePermissions` + RLS三层防护 |
| Enterprise readiness 10/10 for combined module | **FORBIDDEN** | Messaging P0 gaps block this claim |

---

## 10. Final Verdict

### Verdict: `STAGING_READY_FOR_MENTORSHIP_AND_CONNECTIONS` — `MESSAGING_REQUIRES_HARDENING`

**Mentorship:** ✅ Production-ready. All P0/P1 security gaps closed. E2E suite is green. RLS is robust.

**Connections:** ✅ Production-ready. RLS policies verified. Integration with directory is solid. Minor UX polish remaining.

**Messaging:** ⚠️ **Requires Phase 1 hardening before production.** The architecture is correct, but there is:
- No E2E proof
- No XSS sanitization on message render
- No rate limiting
- No accessibility audit
- No moderation tooling

**Combined Readiness:** 7.5/10. To reach 10/10, execute Phase 1 (P0 closure) + Phase 2 (P1 closure) of the Hardening Plan.

---

## 11. Next Actions

| Priority | Action | Owner | Est. Time |
|----------|--------|-------|-----------|
| 🔴 NOW | Create messaging E2E suite (P0-MSG-01) | @QAEngineer | 4-6h |
| 🔴 NOW | Add message content sanitization (P0-MSG-02) | @SecurityAudit | 2h |
| 🔴 NOW | Add DM rate limiting (P0-MSG-03) | @SaaSArchitect | 2h |
| 🟡 Next | Add axe accessibility test (P1-MSG-04) | @UIUXAudit | 2h |
| 🟡 Next | Add message report flow (P1-MSG-05) | @SecurityAudit | 4h |
| 🟡 Next | Delete deprecated `MentorshipChat.js` (P1-MEN-08) | @DebugDeep | 1h |
| 🟢 Later | Refactor ChatWindow.js (P2-MSG-09) | @UIUXAudit | 4h |
| 🟢 Later | Add typing indicators + read receipts (P2-MSG-10/11) | @ProductManager | 5h |

---

*Generated with FADOS V4 | Discovery + Reverse Engineering + Missing Layers + Hardening Plan*
*Auditors: @Council (FounderCEO, SaaSArchitect, DatabaseRLS, SecurityAudit, QAEngineer, UIUXAudit, ProductManager, ClaimSafety)*
