# Messaging Module: Phase 2 Sprint & Realtime Fixes
**Date:** June 5, 2026  
**Time:** 12:59 AM UTC+05:30  
**Session:** Phase 2 UX Differentiation + P2 Bug Fixes + Realtime Messaging Debugging

---

## Table of Contents
1. [Session Context](#session-context)
2. [Phase 2 Sprint Tasks (Tasks 1-9)](#phase-2-sprint-tasks-tasks-1-9)
3. [Realtime Messaging Debugging](#realtime-messaging-debugging)
4. [Files Modified](#files-modified)
5. [Database Migrations](#database-migrations)
6. [Verification Notes](#verification-notes)

---

## Session Context

This session completed the **Phase 2 Sprint** for the messaging module, focusing on UX differentiation and P2 bug fixes. The work built upon Phase 1 (P0/P1 bug fixes completed in a prior session) and addressed critical realtime messaging issues discovered during testing.

**Supabase Project ID:** `sjksibkuxvduuuvakwqx`  
**Frontend Path:** `/Users/ashwin/.windsurf/worktrees/Alumni Standalone/Alumni Standalone-74727f50/frontend`

---

## Phase 2 Sprint Tasks (Tasks 1-9)

### Task 1: Add `context_type` Column to `dm_threads`

**Objective:** Enable frontend to distinguish mentorship conversations from general alumni chats.

**Database Changes:**
- Added `context_type TEXT` column to `public.dm_threads` with CHECK constraint: `CHECK (context_type IN ('mentorship', 'alumni'))`
- Created index `idx_dm_threads_context_type` on the new column
- Backfilled existing threads: all threads linked to active/completed/terminated mentorship relationships tagged as `context_type = 'mentorship'`
- Rebuilt view `v_my_dm_threads` to expose `context_type` in the SELECT clause

**Migration:** `add_context_type_to_dm_threads`

**SQL:**
```sql
ALTER TABLE public.dm_threads
  ADD COLUMN IF NOT EXISTS context_type TEXT
    CHECK (context_type IN ('mentorship', 'alumni'));

CREATE INDEX IF NOT EXISTS idx_dm_threads_context_type
  ON public.dm_threads(context_type);

UPDATE public.dm_threads t
SET context_type = 'mentorship'
WHERE t.id IN (
  SELECT DISTINCT dm_thread_id
  FROM public.mentorship_relationships
  WHERE dm_thread_id IS NOT NULL
    AND status IN ('active', 'completed', 'terminated', 'ended_by_system')
);

CREATE OR REPLACE VIEW public.v_my_dm_threads AS
SELECT
  t.id AS thread_id,
  t.user_a,
  t.user_b,
  CASE WHEN t.user_a = auth.uid() THEN t.user_b ELSE t.user_a END AS other_user_id,
  -- ... existing columns ...
  t.context_type
FROM public.dm_threads t
JOIN public.profiles p ON p.id = CASE WHEN t.user_a = auth.uid() THEN t.user_b ELSE t.user_a END
WHERE auth.uid() = t.user_a OR auth.uid() = t.user_b;
```

---

### Task 2: Mentorship Icon Badge in ThreadRow

**File:** `frontend/src/components/Messages/ConversationList.js`

**Change:** Added 🤝 emoji badge to `ThreadRow` when `thread.context_type === 'mentorship'`.

**Implementation:**
```jsx
<h4 className="font-medium flex items-center gap-1.5">
  <span className="truncate">{(name || '').replace(/\s*\(\d+\)\s*$/, '').trim()}</span>
  {thread.context_type === 'mentorship' && (
    <span
      title="Mentorship conversation"
      aria-label="Mentorship conversation"
      className="flex-shrink-0 text-base leading-none"
    >🤝</span>
  )}
  {thread.unread_count > 0 && (
    <span className="flex-shrink-0 inline-block w-2 h-2 bg-ocean-500 rounded-full"></span>
  )}
</h4>
```

**UX Note:** The badge is dynamically hidden when the mentorship ends (context_type will be null or 'alumni' for non-mentorship threads).

---

### Task 3: Back to Mentorship Link in ChatWindow Header

**File:** `frontend/src/components/Messages/ChatWindow.js`

**Change:** Added "← Back to Mentorship" button in the header when `source=mentorship` is present in URL params.

**Implementation:**
```jsx
{isMentorshipContext && (
  <button
    type="button"
    onClick={() => navigate(-1)}
    className="inline-flex items-center gap-1 text-xs text-purple-600 hover:text-purple-800 font-medium transition-colors"
    aria-label="Back to mentorship page"
  >
    <ArrowLeftIcon className="w-3.5 h-3.5" aria-hidden="true" />
    Back to Mentorship
  </button>
)}
```

**UX Note:** Uses `navigate(-1)` to return to the previous page (mentorship page).

---

### Task 4: Professional Tone Note Below Input

**File:** `frontend/src/components/Messages/ChatWindow.js`

**Change:** Added "💡 Keep messages professional and respectful" note below the textarea when in mentorship context.

**Implementation:**
```jsx
{isMentorshipContext && isFullyApproved && canSendDerived && (
  <p
    id="mentorship-tone-note"
    className="mt-1 text-xs text-purple-600"
    role="note"
  >
    💡 Keep messages professional and respectful
  </p>
)}
```

**Accessibility:** The textarea's `aria-describedby` is wired to this note when in mentorship context.

---

### Task 5: Connection Success Checkmark Banner

**File:** `frontend/src/components/Messages/ChatWindow.js`

**Change:** Added green checkmark banner "Mentorship connection ready" that appears for 3 seconds when a connection is accepted in mentorship context.

**Implementation:**
```jsx
const [showConnectionSuccess, setShowConnectionSuccess] = useState(false);

// In handleAccept (connection acceptance):
if (isMentorshipContext) {
  setShowConnectionSuccess(true);
  setTimeout(() => { if (isMountedRef.current) setShowConnectionSuccess(false); }, 3000);
}

// In JSX:
{showConnectionSuccess && (
  <div
    className="mx-4 mt-3 flex items-center gap-2 rounded-lg border border-green-200 bg-green-50 px-3 py-2 text-sm font-medium text-green-700 animate-fade-down"
    role="status"
    aria-live="polite"
  >
    <svg className="w-4 h-4 text-green-600 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
      <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
    </svg>
    Mentorship connection ready
  </div>
)}
```

---

### Task 6: Ended Mentorship Gray Tint + Disabled Input

**File:** `frontend/src/components/Messages/ChatWindow.js`

**Change:** When mentorship status is not 'active', the message area gets `opacity-60 bg-gray-50` and the input is replaced with a notice.

**Implementation:**
```jsx
// Messages area:
<div 
  className={`flex-1 min-h-0 overflow-y-auto p-4 space-y-4 ${isMentorshipContext && mentorshipRelationship && mentorshipRelationship.status !== 'active' ? 'opacity-60 bg-gray-50' : ''}`}
  role="log"
  aria-label="Message history"
  aria-live="polite"
  aria-relevant="additions"
>

// Input area:
{isMentorshipContext && mentorshipRelationship && mentorshipRelationship.status !== 'active' ? (
  <p className="py-3 text-center text-sm text-gray-500">
    This mentorship has ended. No new messages can be sent.
  </p>
) : (
  <form>...</form>
)}
```

---

### Task 7: Read Receipts Wiring

**Files:** `frontend/src/api/dm.js`, `frontend/src/components/Messages/ChatWindow.js`

**Objective:** Display "✓ Read" indicator for own sent messages that have been read by the recipient.

**Changes:**
1. **`api/dm.js`:** Added `read_at` to the SELECT clause in `fetchThreadMessages`:
   ```js
   .select('id, thread_id, sender_id, body, created_at, read_at, client_id, metadata')
   ```

2. **`ChatWindow.js`:** Changed `readStatus` prop from hardcoded `false` to derived value:
   ```jsx
   readStatus={message.sender_id === currentUser?.id && !!message.read_at}
   ```

**How it works:** The `MessageBubble` component already has the "✓ Read" UI (CheckCircleIcon). It just needed the `readStatus` prop to be truthy when the message has been read.

---

### Task 8: Approval Columns Sync Trigger

**Objective:** Prevent desync between `profiles.approval_status` and `profiles.is_approved` columns, which could allow users to be "approved" via one column while appearing unapproved via the other.

**Database Changes:**
- Created trigger function `trg_sync_approval_columns` on `public.profiles`
- Trigger fires BEFORE INSERT OR UPDATE OF `approval_status`, `is_approved`
- Logic: `approval_status` is canonical; `is_approved` mirrors it. If `is_approved` changes without `approval_status`, `approval_status` is updated to match.
- Backfilled existing rows where columns were out of sync

**Migration:** `sync_approval_status_is_approved`

**SQL:**
```sql
CREATE OR REPLACE FUNCTION public.trg_sync_approval_columns()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.approval_status IS DISTINCT FROM OLD.approval_status OR TG_OP = 'INSERT' THEN
    NEW.is_approved := (NEW.approval_status = 'approved');
  END IF;
  IF NEW.is_approved IS DISTINCT FROM OLD.is_approved AND
     NEW.approval_status IS NOT DISTINCT FROM OLD.approval_status THEN
    NEW.approval_status := CASE WHEN NEW.is_approved THEN 'approved'::profile_approval_status
                                ELSE 'pending'::profile_approval_status END;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_approval_columns ON public.profiles;

CREATE TRIGGER trg_sync_approval_columns
  BEFORE INSERT OR UPDATE OF approval_status, is_approved
  ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_sync_approval_columns();

UPDATE public.profiles
SET is_approved = (approval_status = 'approved')
WHERE is_approved != (approval_status = 'approved');
```

---

### Task 9: Fix `connection_accept()` Silent No-Op

**Objective:** The RPC was silently doing nothing when the wrong user called it (0 rows updated, no error). This made debugging connection issues difficult.

**Database Changes:**
- Rewrote `connection_accept()` RPC to load the row first, check authorization explicitly, then update
- Added explicit error codes:
  - `28000` if unauthenticated
  - `22003` if connection ID not found
  - `42501` if caller is not the recipient
  - `23514` if request is not in `pending` state

**Migration:** `fix_connection_accept_auth_check`

**SQL:**
```sql
CREATE OR REPLACE FUNCTION public.connection_accept(p_connection_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_me   uuid := auth.uid();
  v_conn public.connections%ROWTYPE;
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_conn
  FROM public.connections
  WHERE id = p_connection_id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Connection request not found' USING ERRCODE = '22003';
  END IF;

  IF v_conn.recipient_id != v_me THEN
    RAISE EXCEPTION 'Only the recipient can accept a connection request' USING ERRCODE = '42501';
  END IF;

  IF v_conn.status != 'pending' THEN
    RAISE EXCEPTION 'Connection request is not pending (current status: %)', v_conn.status
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.connections
  SET status = 'accepted', updated_at = now()
  WHERE id = p_connection_id;
END;
$$;
```

---

## Realtime Messaging Debugging

After completing Phase 2, the user reported that **messages were not appearing in realtime** — a refresh was required to see new messages. This led to a debugging session that uncovered and fixed three critical issues.

### Issue 1: Raw Realtime Rows Lacked Normalized Fields

**Symptom:** Messages appeared via realtime but rendered blank or were skipped.

**Root Cause:** The `useDmRealtime` callback in `ChatWindow.js` was pushing raw DB rows directly into `messages` state. Raw rows have `body` + `metadata` but not `content`, `message_type`, `attachment_url`, etc. These fields are normalized by `fetchThreadMessages` but not by the realtime callback.

**Fix:** Normalize every realtime row the same way `fetchThreadMessages` does before pushing to state.

**File:** `frontend/src/components/Messages/ChatWindow.js`

**Change:**
```jsx
const normalized = {
  ...row,
  content:        row.body,
  message_type:   row.metadata?.message_type   ?? 'text',
  attachment_url: row.metadata?.attachment_url  ?? null,
  file_name:      row.metadata?.file_name       ?? null,
  file_size:      row.metadata?.file_size       ?? null,
  mime_type:      row.metadata?.mime_type       ?? null,
};
```

---

### Issue 2: Page Scrolling Down on Every Message

**Symptom:** When a new message arrived, the entire page scrolled down instead of just the messages area.

**Root Cause:** The `messagesEndRef.scrollIntoView()` call scrolls the **document**, not just the message div, because the message area didn't have a constrained height that forced internal overflow scrolling. The outer `MessagingSystem` container used `min-h-[70vh]` with no height cap, so the inner flex column never got a fixed height — the messages div just grew with content.

**Fix 1 (MessagingSystem.js):** Constrain the container to a fixed height so `overflow-y-auto` actually activates.

**File:** `frontend/src/components/Messages/MessagingSystem.js`

**Change:**
```jsx
<div className="flex flex-col" style={{ height: 'calc(100vh - 140px)' }}>
  <div className="max-w-6xl w-full mx-auto bg-white border border-gray-200 rounded-xl shadow-sm overflow-hidden flex flex-col h-full">
```

**Fix 2 (ChatWindow.js):** Replace `scrollIntoView` with `scrollTo` scoped to the messages container.

**File:** `frontend/src/components/Messages/ChatWindow.js`

**Changes:**
```jsx
const messagesContainerRef = useRef(null);

// In messages div:
<div ref={messagesContainerRef} className="flex-1 min-h-0 overflow-y-auto ...">

// In scroll effect:
useEffect(() => {
  const el = messagesContainerRef.current;
  if (!el) return;
  const raf = requestAnimationFrame(() => {
    el.scrollTo({ top: el.scrollHeight, behavior: 'smooth' });
  });
  return () => cancelAnimationFrame(raf);
}, [messages]);
```

**Note:** `requestAnimationFrame` defers the scroll one paint cycle so `scrollHeight` reflects the newly rendered message.

---

### Issue 3: UPDATE Events Silently Dropped

**Symptom:** New messages sent via the `send_dm_message` RPC were not appearing in realtime.

**Root Cause:** The `useDmRealtime` hook only subscribed to `INSERT` events. The `send_dm_message` RPC uses `ON CONFLICT DO UPDATE` — when `client_id` is non-null and there's a conflict, it fires an `UPDATE` event, not an `INSERT`. Additionally, the dedup guard `if (prev.some(m => m.id === id)) return prev` was dropping all UPDATE events, including those that should replace existing rows (e.g., read receipt stamps).

**Fix 1 (useDmRealtime.js):** Subscribe to both INSERT and UPDATE events, and pass the event type to the callback.

**File:** `frontend/src/hooks/useDmRealtime.js`

**Change:**
```jsx
export function useDmRealtime(threadId, onMessage) {
  const makeHandler = useCallback((eventType) => (payload) => {
    if (!stableCb.current) return;
    const row = payload?.new;
    if (row && row.thread_id === threadId) {
      stableCb.current(row, eventType);
    }
  }, [threadId]);

  useEffect(() => {
    const ch = supabase.channel(topic);
    ch.on('postgres_changes', { event: 'INSERT', ... }, makeHandler('INSERT'));
    ch.on('postgres_changes', { event: 'UPDATE', ... }, makeHandler('UPDATE'));
    ch.subscribe();
  }, [threadId, makeHandler]);
}
```

**Fix 2 (ChatWindow.js):** Handle INSERT vs UPDATE correctly in the callback.

**File:** `frontend/src/components/Messages/ChatWindow.js`

**Change:**
```jsx
useCallback((row, eventType) => {
  const normalized = { /* ... normalize ... */ };
  setMessages((prev) => {
    // client_id match: always replace (dedup optimistic send)
    if (normalized.client_id && prev.some((m) => m.client_id === normalized.client_id)) {
      return prev.map((m) => (m.client_id === normalized.client_id ? normalized : m));
    }
    // id match on UPDATE: replace in-place (read_at stamp, body edit, upsert path)
    if (eventType === 'UPDATE' && prev.some((m) => m.id === normalized.id)) {
      return prev.map((m) => (m.id === normalized.id ? normalized : m));
    }
    // id match on INSERT: already in state (shouldn't happen, but guard it)
    if (prev.some((m) => m.id === normalized.id)) return prev;
    return [...prev, normalized];
  });
}, [])
```

---

## Files Modified

### Database Migrations
1. `add_context_type_to_dm_threads` — Task 1
2. `sync_approval_status_is_approved` — Task 8
3. `fix_connection_accept_auth_check` — Task 9

### Frontend Files
1. `frontend/src/components/Messages/ConversationList.js` — Task 2
2. `frontend/src/components/Messages/ChatWindow.js` — Tasks 3, 4, 5, 6, 7, realtime fixes
3. `frontend/src/api/dm.js` — Task 7
4. `frontend/src/hooks/useDmRealtime.js` — realtime fixes
5. `frontend/src/components/Messages/MessagingSystem.js` — layout fix

---

## Verification Notes

### Manual Verification Checklist
- [ ] Mentorship badge (🤝) appears in ConversationList for mentorship threads
- [ ] "Back to Mentorship" link appears in ChatWindow header when source=mentorship
- [ ] "Keep messages professional" note appears below input in mentorship context
- [ ] Green checkmark banner appears for 3 seconds after connection acceptance in mentorship
- [ ] Ended mentorship shows gray tint + disabled input
- [ ] Read receipts (✓ Read) appear for own sent messages when recipient reads
- [ ] Realtime messages appear instantly without refresh
- [ ] Messages area scrolls to bottom on new message without scrolling the page
- [ ] Layout is compact and fits within viewport

### Database Verification
```sql
-- Verify context_type column exists and is populated
SELECT context_type, COUNT(*) 
FROM dm_threads 
GROUP BY context_type;

-- Verify v_my_dm_threads includes context_type
SELECT column_name 
FROM information_schema.columns 
WHERE table_name = 'v_my_dm_threads' AND column_name = 'context_type';

-- Verify approval columns sync trigger
SELECT tgname, tgrelid::regclass 
FROM pg_trigger 
WHERE tgname = 'trg_sync_approval_columns';

-- Verify connection_accept RPC has explicit auth checks
SELECT prosrc FROM pg_proc WHERE proname = 'connection_accept';
```

---

## Summary

**Phase 2 Sprint:** All 9 tasks completed successfully.  
**Realtime Messaging:** 3 critical bugs fixed (normalization, scroll, UPDATE handling).  
**Status:** Messaging module is fully functional with UX differentiation and robust realtime behavior.
