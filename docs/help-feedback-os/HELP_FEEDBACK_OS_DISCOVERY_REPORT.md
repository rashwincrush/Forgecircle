# Help & Feedback OS — Discovery Report

**Repository:** AMET / ForgeCircle React + Supabase App  
**Branch:** `chore/local-founder-uat-clone-reset`  
**Date:** 2026-06-13  
**Mode:** FADOS V4 Discovery Mode Only (no edits, no migrations, no refactoring)  
**Scope:** Convert the existing global FeedbackWidget into a production-grade, non-AI, database-powered, role-aware, route-aware Help & Feedback OS (internal: Support Assistant OS; engine: deterministic Support Command Engine)

**Personas Activated:**  
@ProductManager | @FounderCTO | @FounderCOO | @SaaSArchitect | @DatabaseRLS | @SecurityAudit | @QAEngineer | @DebugDeep | @UIUXAudit | @AccessibilityReviewer | @SupportOps | @AnalyticsEngineer | @DocumentationOS | @HandoverOS | @ReleaseManager

---

## 1. Executive Verdict

The existing FeedbackWidget is a lightweight feedback capture surface with basic admin review. It works for small-scale collection but lacks enterprise-grade ticket lifecycle, role-aware support commands, search, quick actions, audit trails, and hardened RLS/storage policies.

**Critical finding:** The `user_feedback` table has a **hardcoded UUID** in its SELECT RLS policy (`user_feedback_select_privileged`) and grants `ALL` to the `anon` role. This is a P0 security risk. The INSERT policy is too permissive (any authenticated user, including rejected/blocked accounts, can insert). The frontend admin status update in `FeedbackReport.js` is a direct write that should be an RPC.

**Decision:** The system is safe to build upon **after** P0 risks are resolved in Batch 1. No production-ready claim can be made until the P0 RLS issues are patched, all frontend direct-writes are replaced with RPCs, and E2E role suites pass.

**Final Verdict (see Section 20):** `DISCOVERY_COMPLETE_READY_FOR_BATCH_1` — with mandatory P0 preconditions.

---

## 2. Current System Map

### 2.1 FeedbackWidget (User-Facing)
- **Canonical mount:** `frontend/src/components/common/FeedbackWidget.js` mounted globally in `App.js` at line 548 inside the router.
- **Placement:** Fixed `bottom-4 right-4 z-50`.
- **Gating:** `if (!user || !isApproved) return null;` — only fully approved, authenticated users see it.
- **Capabilities:**
  - Select feedback type (`bug`, `feature`, `improvement`, `other`).
  - Description textarea.
  - Optional screenshot upload (image/*).
  - Captures current `window.location.pathname` as `page`.
  - Inserts into `user_feedback` via `supabase.from('user_feedback').insert(...)`.
- **Dead/legacy twin:** `frontend/src/components/Feedback/FeedbackWidget.js` (bottom-left, same logic, not mounted in App.js). Barrel file `frontend/src/components/Feedback/index.js` exports it but nothing consumes it.

### 2.2 FeedbackReport (Admin-Facing)
- **File:** `frontend/src/components/Admin/FeedbackReport.js`.
- **Route:** `/admin/feedback` — `ProtectedRoute allowRoles={['super_admin']} requiredPermission="view:feedback_reports"`.
- **UI Framework:** MUI (`Box`, `Table`, `Dialog`, `Chip`, `Pagination`).
- **Capabilities:**
  - Paginated list of all feedback.
  - Filters: type, status, date range, text search on `description`.
  - View dialog with screenshot via signed URL (`createSignedUrl`, 10 min expiry).
  - **Direct status update:** `supabase.from('user_feedback').update({ status }).eq('id', feedbackId)` — frontend direct write.
- **Auth guard:** Component-level `isAuthorized = userRole === 'super_admin' || isAdmin`. Route guard in App.js already limits to `super_admin`, so the extra permissiveness for `isAdmin` is dead code in practice.

### 2.3 HelpCenter / ContactUs (Support Surface)
- **HelpCenter:** `frontend/src/pages/HelpCenter.js` — static FAQs with `<details>` elements. No database linkage.
- **ContactUs:** `frontend/src/pages/ContactUs.js` — form that opens WhatsApp with pre-filled message. No database storage, no ticket linkage.

### 2.4 App.js Integration
- Import: `import FeedbackWidget from './components/common/FeedbackWidget';` (line 21).
- Mount: `<FeedbackWidget />` at line 548 inside `<Router>` but outside `<Routes>`, so it renders on every route.
- No feature flag controls the widget.

---

## 3. Files Inspected

| File | Purpose | Status |
|------|---------|--------|
| `frontend/src/components/common/FeedbackWidget.js` | Canonical widget | Active |
| `frontend/src/components/Feedback/FeedbackWidget.js` | Legacy widget | Dead code |
| `frontend/src/components/Feedback/index.js` | Barrel export | Dead code |
| `frontend/src/components/Admin/FeedbackReport.js` | Super admin feedback review | Active |
| `frontend/src/App.js` | Global mount + routes | Active |
| `frontend/src/contexts/AuthContext.js` | Auth, role, approval, permissions | Active |
| `frontend/src/components/Auth/ProtectedRoute.js` | Route guards | Active |
| `frontend/src/components/Admin/AdminSettings.js` | Admin settings (feedback link) | Active |
| `frontend/src/components/Admin/AdminGate.js` | Admin role gate | Active |
| `frontend/src/pages/HelpCenter.js` | Static help page | Active |
| `frontend/src/pages/ContactUs.js` | WhatsApp contact form | Active |
| `schema.sql` | Full schema dump | Reference |
| `frontend/database.types.ts` | Frontend generated types | Reference |
| `supabase/types/database.types.ts` | Backend generated types | Reference |

---

## 4. Tables / Buckets / RLS Inspected

### 4.1 user_feedback Table
```sql
CREATE TABLE IF NOT EXISTS "public"."user_feedback" (
    "id" "uuid" DEFAULT "extensions"."uuid_generate_v4"() NOT NULL,
    "user_id" "uuid",
    "page" "text" NOT NULL,
    "feedback_type" "text" NOT NULL,
    "description" "text" NOT NULL,
    "screenshot_url" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "status" "text" DEFAULT 'pending'::"text" NOT NULL
);
```
- **Primary key:** `id` (uuid).
- **Foreign key:** `user_id` → `profiles(id)`.
- **Index:** `idx_user_feedback_user_id` (btree on `user_id`).
- **ERS:** Enabled.

### 4.2 user_feedback RLS Policies
| Policy | Operation | Target | Condition |
|--------|-----------|--------|-----------|
| `Allow insert for all users` | INSERT | authenticated | `auth.uid() IS NOT NULL` |
| `user_feedback_select_privileged` | SELECT | authenticated | `auth.uid() = '5371e2d5-0697-46c0-bf5b-aab2e4d88b58'::uuid OR is_super_admin()` |
| `user_feedback_update_super_only` | UPDATE | authenticated | `is_super_admin()` |

**Grants:** `ALL` to `anon`, `authenticated`, `service_role`.

### 4.3 feedback_screenshots Storage Bucket
- No explicit `CREATE BUCKET` statement found in schema.sql dump. Bucket likely created via Supabase dashboard or CLI.
- **INSERT policy:** `Allow authenticated users to upload screenshots` — `bucket_id = 'feedback_screenshots' AND foldername(name)[1] = auth.uid()::text`.
- **SELECT policy:** `feedback_screenshots_read_owner_or_admin` — `bucket_id = 'feedback_screenshots' AND (owner = auth.uid() OR app_is_admin())`.
- **No UPDATE / DELETE policies.**

### 4.4 user_activity_logs (existing analytics)
- Table: `id`, `user_id`, `action`, `route`, `meta`, `ip_address`, `user_agent`, `ua`, `created_at`.
- ERS enabled.
- Policies: `ual_insert_own` (insert own), `ual_select_admins` (select for admin/super_admin roles).
- Could be extended for support analytics rather than creating a new table immediately.

---

## 5. Current Lifecycle Map

```
User (approved, authenticated)
  → sees FeedbackWidget (bottom-right)
  → selects type, enters description, optionally uploads screenshot
  → frontend inserts into user_feedback (page, feedback_type, description, screenshot_url, user_id)
  → RLS INSERT allows any authenticated uid
  → status defaults to 'pending'

Super Admin
  → navigates to /admin/feedback
  → FeedbackReport loads with filters
  → views list, opens dialog, sees screenshot via signed URL
  → updates status (pending → in_progress → completed) via direct frontend update
  → RLS UPDATE checks is_super_admin()
```

**Missing lifecycle stages:**
- No ticket number / auto-numbering.
- No severity / impact classification.
- No module assignment (e.g., jobs, events, mentorship).
- No role capture at submission time.
- No assigned_to (support owner).
- No admin_notes (internal only).
- No status history / audit trail.
- No ticket messages / threading.
- No user notification on status change.
- No closure reason or user confirmation.

---

## 6. Role Matrix

| Role | Widget Visibility | Can Submit | Can View Own Tickets | Can View All | Can Update Status | Can Assign | Can Add Admin Notes |
|------|-------------------|------------|----------------------|--------------|-------------------|------------|---------------------|
| super_admin | Yes | Yes | Yes | Yes | Yes | Yes | Yes |
| admin | Yes | Yes | Yes | No (route blocked) | No (RLS blocked) | No | No |
| alumni | Yes (if approved) | Yes | Yes (no UI) | No | No | No | No |
| student | Yes (if approved) | Yes | Yes (no UI) | No | No | No | No |
| employer | Yes (if approved) | Yes | Yes (no UI) | No | No | No | No |
| pending | Yes (widget gates on isApproved, so No) | No (widget hidden) | No | No | No | No | No |
| rejected | No (redirected to /rejection) | No | No | No | No | No | No |
| blocked (is_active=false) | No (permissions stripped to dashboard only) | No | No | No | No | No | No |

**Observation:** The widget's `isApproved` gate is client-side only. The RLS INSERT policy does not enforce `isApproved`, meaning a technically savvy rejected/blocked user could still call the insert directly via Supabase client if they possess a valid token. This is a P1 gap.

---

## 7. Direct-Write Findings

| Location | Operation | Table/Storage | Classification | Risk |
|----------|-----------|---------------|----------------|------|
| `common/FeedbackWidget.js:96` | `insert` | `user_feedback` | Safe create (user-scoped) | Low (but RLS too permissive) |
| `Feedback/FeedbackWidget.js:93` | `insert` | `user_feedback` | Legacy/dead | — |
| `common/FeedbackWidget.js:49` | `storage.upload` | `feedback_screenshots` | Safe create (user folder) | Low |
| `Feedback/FeedbackWidget.js:46` | `storage.upload` | `feedback_screenshots` | Legacy/dead | — |
| `Admin/FeedbackReport.js:119` | `select` | `user_feedback` | Admin read | Low (RLS guards it) |
| `Admin/FeedbackReport.js:228` | `update` | `user_feedback` | **Unsafe admin status write** | **P1** — should be RPC |
| `Admin/FeedbackReport.js:87` | `storage.createSignedUrl` | `feedback_screenshots` | Safe read | Low |

**Verdict:** There are 2 active frontend direct-writes to `user_feedback`: one safe user insert, one unsafe admin status update. The admin update is additionally protected by RLS (`is_super_admin()`), but relying on RLS as the sole defense for admin lifecycle mutations is not consistent with the Mentorship module's RPC-first pattern.

---

## 8. Legacy Route / Component Findings

| Finding | Evidence | Status |
|---------|----------|--------|
| Duplicate FeedbackWidget component | `components/Feedback/FeedbackWidget.js` vs `components/common/FeedbackWidget.js` | Dead code (Feedback/ folder) |
| Barrel export unused | `components/Feedback/index.js` | Dead code |
| Admin route singular | `/admin/feedback` only | Clean |
| No duplicate admin path | No `/admin/support` or `/admin/user-feedback` | Clean |
| No navigation link to feedback in nav bar | Navigation.js does not reference feedback/help/support | Widget is floating only |
| EventFeedback is separate | `EventFeedbackReport`, `EventFeedbackPage`, `EventFeedbackForm` | Out of scope (event-specific) |
| MUI usage in FeedbackReport | `FeedbackReport.js` uses `@mui/material` | Legacy within a largely Tailwind app |

---

## 9. Security Risk Matrix

| Risk | Severity | Evidence | Mitigation Required |
|------|----------|----------|---------------------|
| **Hardcoded UUID in RLS SELECT policy** | **P0** | `schema.sql:34171` — hardcodes `5371e2d5-0697-46c0-bf5b-aab2e4d88b58` | Replace with `is_super_admin()` or role-based check |
| **GRANT ALL on user_feedback to anon** | **P0** | `schema.sql:38693` | Revoke anon grants; defense-in-depth demands least privilege |
| **INSERT policy does not check approval status** | **P1** | `schema.sql:32247` — only checks `auth.uid() IS NOT NULL` | Add `isApproved` / `is_active` checks or use approved-only function |
| **Frontend direct admin status update** | **P1** | `FeedbackReport.js:228` | Replace with RPC (e.g., `admin_update_ticket_status`) |
| **No rate limiting on feedback insert** | **P1** | No RPC or trigger throttling | Add rate-limit RPC or trigger per-user window |
| **Screenshot path leaks user_id** | **P2** | `filePath = \`${user.id}/${fileName}\`` | Acceptable if bucket is private; consider opaque path prefix |
| **Screenshot filename uses Math.random()** | **P3** | `Math.random().toString(36).substring(2, 15)` | Use `crypto.randomUUID()` or nanoid |
| **Widget placement may overlap CTAs** | **P2** | `bottom-4 right-4 z-50` | Add draggable/minimize or reposition based on route |
| **No PII in analytics (current)** | Good | user_activity_logs does not store raw feedback text | Maintain this |
| **No cross-user ticket visibility** | Good | SELECT policy restricted | Maintain this |
| **No admin note leakage** | Good | No admin_notes column exists | Maintain this in future design |

---

## 10. UX / Accessibility Findings

| Finding | Severity | Evidence | Recommended Fix |
|---------|----------|----------|-----------------|
| **No focus trap when widget open** | P1 | No `focus-trap-react` or manual tab loop | Implement focus trap or modal dialog pattern |
| **No Esc key handler** | P1 | No `keydown` listener for Escape | Add `useEffect` keydown listener |
| **Toggle button lacks aria-label/aria-expanded** | P1 | No ARIA attributes on trigger | Add `aria-label="Open help and feedback"`, `aria-expanded={isOpen}` |
| **No live region for success/error** | P1 | Toast used, but no `aria-live` region in widget | Add `role="status"` or `aria-live="polite"` |
| **Fixed width 320px may overflow on mobile** | P2 | `w-80` (20rem) | Use `max-w-[90vw]` or responsive width |
| **Widget may overlap primary CTAs** | P2 | `bottom-4 right-4` | Add minimize / collapse to icon; or route-aware offset |
| **No route-aware suggestions** | P2 | Only captures `page` path | Add contextual help snippets based on route |
| **No role-aware suggestions** | P2 | Same form for all roles | Show role-specific quick actions |
| **No search within help** | P2 | HelpCenter is static HTML | Add deterministic keyword search over articles |
| **No "talk to human" escalation in widget** | P2 | Only ContactUs page exists | Add "Contact Support" button that links to ticket form |
| **Color-only type selection** | P2 | `bg-red-500`, `bg-blue-500` etc. | Add text labels + icons always visible; ensure contrast |
| **MUI in FeedbackReport inconsistent with Tailwind app** | P2 | Entire admin UI is mixed | Migrate FeedbackReport to Tailwind + Headless UI |

---

## 11. Missing Enterprise Capabilities

### 11.1 Ticket Model
- Ticket number / human-readable ID (e.g., `SUP-2026-0001`).
- Severity (`low`, `medium`, `high`, `critical`).
- Impact / scope (`single_user`, `module`, `platform`).
- Module / feature area (`jobs`, `events`, `mentorship`, `directory`, `payments`, `auth`, `general`).
- Route path at submission (exists as `page`, but should be normalized).
- Role at submission time (snapshot of user's role when ticket created).
- Assigned_to (admin/super_admin user_id).
- Admin notes (internal, never visible to users).
- Resolution / closure reason.
- Reopen capability.

### 11.2 Messaging / Threading
- Ticket messages table (user + admin replies).
- Internal vs public message flag.
- Attachment support per message.
- Read receipts for user.

### 11.3 Audit / History
- Status history table (`ticket_status_history`).
- Who changed status, when, from/to what.
- Automatic on INSERT/UPDATE trigger or RPC audit.

### 11.4 Help Content / Search
- `support_articles` table (title, slug, content, module, tags, order, is_published).
- Deterministic keyword search (no vector/RAG) using `ILIKE` or `tsvector`.
- Failed search log (`support_search_logs`) to identify content gaps.
- Route-to-article mapping (`support_route_articles`).

### 11.5 Quick Actions
- Deterministic command registry (e.g., `/report-bug`, `/request-feature`, `/contact-support`).
- Role-aware quick action list.
- Quick action analytics.

### 11.6 Notifications
- User notification when ticket status changes.
- User notification when admin replies.
- Admin notification when new ticket created (optional, configurable).

### 11.7 Spam / Abuse Prevention
- Rate limit: max N tickets per user per hour.
- Rate limit: max N messages per user per 10 min.
- Duplicate detection (same user, same page, similar description within window).

### 11.8 Diagnostics
- Optional browser/device diagnostics (user agent, viewport, referrer).
- Must be opt-in or clearly disclosed.
- No PII in diagnostics (strip IP, exact location).

---

## 12. Proposed Help & Feedback OS Architecture

### 12.1 Naming Convention
- **User-facing:** Help & Feedback
- **Internal system:** Support Assistant OS
- **Engine:** deterministic Support Command Engine
- **No AI branding anywhere.**

### 12.2 Component Hierarchy
```
<SupportAssistantProvider>   (context: tickets, articles, commands, unread count)
  <SupportCommandPalette />  (global trigger: Cmd+K or floating button)
  <SupportWidget />          (replaces FeedbackWidget; floating, route-aware)
    <SupportQuickActions />  (role-aware buttons)
    <SupportSearch />        (deterministic article search)
    <SupportTicketForm />    (create ticket with type, severity, module, description, screenshot)
    <SupportTicketList />    (my tickets + status + messages)
    <SupportTicketThread />  (read + reply + attachments)
  <SupportAdminWorkbench />  (replaces FeedbackReport)
    <TicketQueue />          (filters, bulk actions, assign, status)
    <TicketDetail />         (thread, admin notes, diagnostics, audit trail)
    <ArticleManager />       (CRUD for support_articles)
    <AnalyticsDashboard />   (ticket volume, resolution time, search gaps)
```

### 12.3 Hooks / API Structure
- `useSupportTickets()` — fetch/create/update user's tickets.
- `useSupportArticles()` — fetch/search published articles.
- `useSupportCommands()` — register and execute deterministic commands.
- `useSupportAdmin()` — admin-only: queue, assignments, analytics.
- All mutations go through **RPCs**, not direct `supabase.from().update()`.

### 12.4 Command / Intent Registry (Deterministic)
```typescript
interface SupportCommand {
  id: string;           // e.g., 'report-bug'
  label: string;        // e.g., 'Report a Bug'
  icon: string;
  shortcut?: string;  // e.g., 'Ctrl+Shift+B'
  roles: AppRole[];     // which roles see this
  routes?: string[];    // contextual: only show on these routes
  action: 'open_form' | 'open_article' | 'open_contact' | 'run_quick_action';
  payload?: Record<string, unknown>;
}
```
- Registry stored in frontend code (no dynamic execution from DB).
- Commands are filtered by `roles` and `routes` at render time.

---

## 13. Proposed Database / RLS / RPC / Storage Design

### 13.1 Tables

#### `support_tickets` (extends/replaces `user_feedback`)
```sql
CREATE TABLE public.support_tickets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_number text NOT NULL UNIQUE, -- e.g., SUP-2026-0001
  user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE SET NULL,
  role_at_creation text NOT NULL, -- snapshot of role
  page text NOT NULL,
  module text, -- 'jobs', 'events', 'mentorship', 'general', etc.
  ticket_type text NOT NULL CHECK (ticket_type IN ('bug','feature','improvement','question','other')),
  severity text NOT NULL DEFAULT 'medium' CHECK (severity IN ('low','medium','high','critical')),
  subject text NOT NULL,
  description text NOT NULL,
  screenshot_path text, -- storage path only
  diagnostics jsonb, -- {user_agent, viewport, referrer} opt-in
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','in_progress','waiting_user','resolved','closed','spam')),
  assigned_to uuid REFERENCES profiles(id) ON DELETE SET NULL,
  admin_notes text, -- internal only
  resolution_reason text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  resolved_at timestamptz
);
```

#### `support_ticket_messages`
```sql
CREATE TABLE public.support_ticket_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id uuid NOT NULL REFERENCES support_tickets(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES profiles(id) ON DELETE SET NULL,
  sender_role text NOT NULL, -- 'user', 'admin', 'system'
  body text NOT NULL,
  is_internal boolean NOT NULL DEFAULT false,
  attachment_paths text[], -- storage paths
  created_at timestamptz DEFAULT now()
);
```

#### `support_ticket_status_history`
```sql
CREATE TABLE public.support_ticket_status_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id uuid NOT NULL REFERENCES support_tickets(id) ON DELETE CASCADE,
  changed_by uuid NOT NULL REFERENCES profiles(id) ON DELETE SET NULL,
  old_status text NOT NULL,
  new_status text NOT NULL,
  reason text,
  created_at timestamptz DEFAULT now()
);
```

#### `support_articles`
```sql
CREATE TABLE public.support_articles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE,
  title text NOT NULL,
  content text NOT NULL,
  module text,
  tags text[],
  search_vector tsvector, -- deterministic full-text, no vector DB
  sort_order int DEFAULT 0,
  is_published boolean NOT NULL DEFAULT false,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);
```

#### `support_search_logs`
```sql
CREATE TABLE public.support_search_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES profiles(id) ON DELETE SET NULL,
  query text NOT NULL,
  results_count int NOT NULL DEFAULT 0,
  clicked_article_id uuid,
  created_at timestamptz DEFAULT now()
);
```

### 13.2 RLS Policies

#### `support_tickets`
- **INSERT:** `auth.uid() IS NOT NULL AND public.fc_is_fully_approved()` — only fully approved users.
- **SELECT (user):** `user_id = auth.uid()` — users see only their own.
- **SELECT (admin):** `public.app_is_admin()` — admins see all.
- **UPDATE (user):** `user_id = auth.uid() AND status IN ('open','waiting_user')` — users can only add info to open tickets, not change status.
- **UPDATE (admin):** `public.app_is_admin()` — admin full update (status, assigned_to, admin_notes).
- **DELETE:** `public.is_super_admin()` — super admin only (soft-delete preferred).

#### `support_ticket_messages`
- **INSERT (user):** `sender_id = auth.uid() AND EXISTS (SELECT 1 FROM support_tickets WHERE id = ticket_id AND user_id = auth.uid())`.
- **INSERT (admin):** `public.app_is_admin()`.
- **SELECT (user):** `EXISTS (SELECT 1 FROM support_tickets WHERE id = ticket_id AND user_id = auth.uid()) AND is_internal = false`.
- **SELECT (admin):** `public.app_is_admin()` — admins see internal messages too.

#### `support_ticket_status_history`
- **INSERT:** Deny all direct inserts; only RPC/trigger writes.
- **SELECT (user):** `EXISTS (SELECT 1 FROM support_tickets WHERE id = ticket_id AND user_id = auth.uid())`.
- **SELECT (admin):** `public.app_is_admin()`.

#### `support_articles`
- **SELECT:** `is_published = true OR public.app_is_admin()`.
- **INSERT/UPDATE/DELETE:** `public.app_is_admin()`.

#### `support_search_logs`
- **INSERT:** `auth.uid() IS NOT NULL`.
- **SELECT:** `public.app_is_admin()`.

### 13.3 RPCs (Security-Definer)

| RPC | Purpose | Caller |
|-----|---------|--------|
| `create_support_ticket(...)` | Create ticket + generate ticket_number + insert initial message | Any approved user |
| `add_ticket_message(p_ticket_id, p_body, p_attachment_paths[], p_is_internal)` | Add message; updates ticket updated_at | Ticket owner or admin |
| `update_ticket_status(p_ticket_id, p_new_status, p_reason)` | Change status + audit history | Admin only |
| `assign_ticket(p_ticket_id, p_assigned_to)` | Assign/unassign | Admin only |
| `list_my_tickets(p_status, p_limit, p_offset)` | User's own tickets | Ticket owner |
| `list_all_tickets(p_status, p_assigned_to, p_module, p_severity, p_search, p_limit, p_offset)` | Admin queue | Admin only |
| `get_ticket_detail(p_ticket_id)` | Full ticket + messages + history (respects is_internal) | Owner or admin |
| `search_support_articles(p_query, p_module, p_limit)` | Deterministic FTS | Any authenticated |
| `record_support_search(p_query, p_results_count)` | Log search | Any authenticated |
| `get_support_analytics(p_period_days)` | Aggregates | Admin only |

### 13.4 Storage Design
- **Bucket rename:** `feedback_screenshots` → `support_attachments` (or keep name for migration safety, but tighten policies).
- **Path pattern:** `tickets/{ticket_id}/{message_id}/{random_filename}` — opaque, no user_id leakage.
- **Policies:**
  - INSERT: `authenticated` + `bucket_id = 'support_attachments'` + path starts with `tickets/` + user is ticket owner or admin (via RPC pre-check; storage RLS can verify via helper function).
  - SELECT: `authenticated` + `bucket_id = 'support_attachments'` + user is ticket owner or admin.
- **No public bucket.**
- **Signed URLs** for viewing (10-minute expiry).

---

## 14. Proposed Frontend Design

### 14.1 SupportWidget (Replaces FeedbackWidget)
- **Framework:** Tailwind CSS + Headless UI (consistent with app).
- **Position:** Fixed bottom-right, but collapsible to a small icon pill.
- **Route-aware offset:** If route has a primary CTA at bottom-right, widget shifts to bottom-left or adds a `mb-16` offset.
- **States:**
  - **Collapsed:** Circular button with badge (unread ticket count).
  - **Expanded:** Tabbed interface — Search / Quick Actions / My Tickets / New Ticket.
- **Keyboard:** `Esc` collapses. `Cmd+K` opens command palette.
- **Accessibility:** Focus trap when expanded, `aria-expanded`, `aria-label`, live region for status changes.

### 14.2 SupportCommandPalette
- Global modal triggered by `Cmd+K` or widget button.
- Deterministic search across:
  - Support articles (keyword match).
  - Quick actions (commands filtered by role/route).
  - Recent tickets (for owner).
- No AI, no generated text.

### 14.3 SupportTicketForm
- Fields: subject, ticket type, severity (auto-suggested based on type), module (auto-detected from route), description, screenshot (optional), diagnostics opt-in checkbox.
- Submit calls `create_support_ticket` RPC.
- Rate limit handled by RPC (returns error if throttled).

### 14.4 SupportTicketList / Thread
- List view with status badges, last activity, unread indicator.
- Thread view mimics chat UI but is ticket-scoped.
- User can reply; replies call `add_ticket_message`.
- Admin replies are styled differently; user never sees `is_internal` messages.

---

## 15. Proposed Admin Workbench Design

### 15.1 SupportAdminWorkbench (Replaces FeedbackReport)
- **Route:** `/admin/support` (canonical). Legacy `/admin/feedback` redirects to `/admin/support`.
- **Framework:** Tailwind CSS + Headless UI (deprecate MUI for this page).
- **Layout:**
  - Left sidebar: Queue filters (status, module, severity, assigned, date).
  - Main: Ticket table with sortable columns (ticket_number, subject, user, type, severity, status, assigned, last activity).
  - Right drawer: Ticket detail (thread, admin notes, diagnostics, audit history).
- **Actions:**
  - Bulk status update (select multiple → mark as `in_progress`, `resolved`, `spam`).
  - Assign to self or other admin.
  - Add admin note (internal, not visible to user).
  - Reply publicly (user sees it) or internally (admin only).
  - View screenshot attachments via signed URLs.

### 15.2 Article Manager
- CRUD for `support_articles`.
- Preview mode.
- Publish/unpublish toggle.
- Route-to-article linking.

---

## 16. Proposed Analytics Design

### 16.1 Tables / Views
- Extend `user_activity_logs` with new actions: `support_widget_open`, `support_search`, `support_ticket_created`, `support_ticket_replied`, `support_article_viewed`.
- New `support_analytics` materialized view (refreshed periodically):
  - `tickets_created_today / week / month`
  - `tickets_by_module`
  - `tickets_by_status`
  - `average_resolution_time`
  - `search_queries_with_zero_results`
  - `most_viewed_articles`

### 16.2 Privacy
- No raw ticket descriptions in analytics.
- No PII in aggregated views.
- Search logs anonymized after 90 days (configurable).

---

## 17. Batch-by-Batch Implementation Roadmap

### Batch 1: Foundation & Security (P0 Must-Have)
- [ ] **Database:** Create `support_tickets`, `support_ticket_messages`, `support_ticket_status_history`, `support_articles`, `support_search_logs`.
- [ ] **RLS:** Harden all policies (no hardcoded UUIDs, no anon grants, approval-gated inserts).
- [ ] **RPCs:** Implement `create_support_ticket`, `update_ticket_status`, `assign_ticket`, `add_ticket_message`, `list_my_tickets`, `list_all_tickets`, `get_ticket_detail`.
- [ ] **Storage:** Tighten `feedback_screenshots` policies (or migrate to `support_attachments`).
- [ ] **Migration:** Backfill existing `user_feedback` rows into `support_tickets` (ticket_number, default severity/module).
- [ ] **Cleanup:** Remove hardcoded UUID from `user_feedback_select_privileged`; revoke anon grants.
- [ ] **Deprecate direct writes:** Replace FeedbackReport direct `update` with `update_ticket_status` RPC.

### Batch 2: Frontend Widget & Command Engine
- [ ] **SupportWidget:** Replace FeedbackWidget in App.js mount. Add command palette trigger, quick actions, search.
- [ ] **Deterministic search:** `search_support_articles` integration.
- [ ] **Ticket form:** Subject, type, severity, module, description, screenshot, diagnostics opt-in.
- [ ] **My tickets list:** User can view own tickets and statuses.
- [ ] **Accessibility:** Focus trap, Esc handler, ARIA labels, live region.

### Batch 3: Ticket Threading & Notifications
- [ ] **Ticket thread:** `support_ticket_messages` UI in widget + admin workbench.
- [ ] **User replies:** Add `add_ticket_message` frontend integration.
- [ ] **Admin replies:** Public vs internal distinction.
- [ ] **Notifications:** Trigger on status change, new reply, new ticket (admin opt-in).
- [ ] **Audit trail:** Display status history in admin workbench.

### Batch 4: Admin Workbench Redesign
- [ ] **Tailwind migration:** Replace MUI FeedbackReport with Tailwind SupportAdminWorkbench.
- [ ] **Queue management:** Filters, sorting, bulk actions, assignment.
- [ ] **Ticket detail drawer:** Thread, admin notes, diagnostics, history.
- [ ] **Article manager:** CRUD for support_articles.
- [ ] **Route redirect:** `/admin/feedback` → `/admin/support`.

### Batch 5: Analytics & E2E Proof
- [ ] **Analytics view:** Support analytics dashboard in admin workbench.
- [ ] **Search gap analysis:** Queries with zero results report.
- [ ] **E2E role suite:** Playwright tests for all roles (student, alumni, employer, admin, super_admin, pending, rejected, blocked).
- [ ] **Negative permission suite:** Verify RLS blocks cross-user access, admin note leakage, unauthorized status updates.
- [ ] **Security grep suite:** Verify no direct writes remain, no hardcoded UUIDs.
- [ ] **Accessibility suite:** Axe-core tests on widget + admin workbench.
- [ ] **Final green gate:** All tests pass, build green, lint green.

---

## 18. Test Plan

### 18.1 Unit Tests
- `useSupportTickets` hook mutations.
- Command registry filtering by role and route.
- RPC parameter validation.

### 18.2 Integration Tests
- RPC end-to-end (create ticket → update status → add message).
- RLS policy enforcement (user can't see others' tickets; admin can see all).
- Storage upload/download with signed URLs.

### 18.3 RLS Tests (Supabase Test Helpers)
- `test('user can insert ticket when approved')`
- `test('user cannot insert ticket when pending')`
- `test('user cannot insert ticket when blocked')`
- `test('user can see own tickets only')`
- `test('admin can see all tickets')`
- `test('user cannot update ticket status')`
- `test('admin can update ticket status')`
- `test('user cannot see internal messages')`
- `test('admin can see internal messages')`

### 18.4 Storage Tests
- Upload to ticket folder by ticket owner.
- Upload to ticket folder by admin.
- Deny upload by non-owner.
- Deny read by non-owner.

### 18.5 Playwright Role Suite
- **Student:** Can submit ticket, can see own tickets, cannot access admin workbench.
- **Alumni:** Same as student.
- **Employer:** Same as student.
- **Admin:** Can access admin workbench, can view all tickets, cannot update status (RLS blocks unless super_admin).
- **Super Admin:** Full admin access, can update status, assign, add admin notes.
- **Pending:** Widget hidden, cannot submit (widget gate). RLS should also block.
- **Rejected:** Widget hidden, cannot submit.
- **Blocked:** Widget hidden, cannot submit.

### 18.6 Admin Workbench Suite
- Queue filters work (status, module, severity, assigned).
- Bulk status update works.
- Assignment works.
- Admin note adds correctly (internal-only).
- Public reply visible to user.
- Internal reply not visible to user.
- Screenshot signed URL loads.

### 18.7 Negative Permission Suite
- User A cannot view User B's tickets via direct DB query.
- User A cannot update own ticket status via direct DB query.
- Admin cannot update ticket status unless super_admin (RLS blocks).
- Non-admin cannot access admin workbench route.
- Anon cannot insert tickets.

### 18.8 Accessibility Suite (Axe-Core)
- Widget toggle has aria-label and aria-expanded.
- Widget has focus trap when open.
- Esc key closes widget.
- Success/error announcements in live region.
- Color contrast meets WCAG AA.
- Keyboard navigation works throughout.

### 18.9 Security Grep Suite
- No `supabase.from('support_*').update()` in frontend (except via RPC wrapper).
- No hardcoded UUIDs in migration files.
- No `GRANT ALL TO anon` on support tables.
- No direct role checks bypassing RLS in frontend.

---

## 19. P0 / P1 / P2 / P3 Backlog

### P0 (Must Fix Before Batch 1)
- [ ] Remove hardcoded UUID from `user_feedback_select_privileged` RLS policy.
- [ ] Revoke `GRANT ALL ON user_feedback TO anon`.
- [ ] Add approval check to INSERT policy (only fully approved users).
- [ ] Replace frontend direct status update with RPC.

### P1 (Should Fix in Batch 1-2)
- [ ] Implement rate limiting on ticket creation (max N per hour per user).
- [ ] Implement rate limiting on ticket messages (max N per 10 min per user).
- [ ] Add duplicate detection (same user, same page, similar description within window).
- [ ] Add ticket_number generation (auto-increment per year).
- [ ] Add severity field with default based on type.
- [ ] Add module field with auto-detection from route.
- [ ] Add role_at_creation snapshot.
- [ ] Add admin_notes field (internal-only).
- [ ] Add support_ticket_status_history table.
- [ ] Add support_ticket_messages table.
- [ ] Add support_articles table.
- [ ] Add support_search_logs table.

### P2 (Fix in Batch 2-4)
- [ ] Add focus trap to widget.
- [ ] Add Esc key handler to widget.
- [ ] Add aria-label and aria-expanded to widget toggle.
- [ ] Add live region for success/error announcements.
- [ ] Fix widget overflow on mobile (responsive width).
- [ ] Add route-aware offset to avoid CTA overlap.
- [ ] Add route-aware help suggestions.
- [ ] Add role-aware quick actions.
- [ ] Add deterministic article search.
- [ ] Add "Contact Support" escalation in widget.
- [ ] Add text labels + icons to type selection (remove color-only).
- [ ] Migrate FeedbackReport from MUI to Tailwind.

### P3 (Nice to Have)
- [ ] Use `crypto.randomUUID()` or nanoid for screenshot filenames.
- [ ] Add draggable widget position.
- [ ] Add widget minimize animation.
- [ ] Add keyboard shortcut hints in UI.
- [ ] Add dark mode support for widget.

---

## 20. Final Verdict

**DISCOVERY_COMPLETE_READY_FOR_BATCH_1**

**Mandatory P0 Preconditions:**
1. Remove hardcoded UUID `5371e2d5-0697-46c0-bf5b-aab2e4d88b58` from `user_feedback_select_privileged` RLS policy and replace with `is_super_admin()`.
2. Revoke `GRANT ALL ON user_feedback TO anon`.
3. Add `public.fc_is_fully_approved()` check to INSERT policy (or create an approved-only function).
4. Replace `FeedbackReport.js:228` direct `supabase.from('user_feedback').update()` with an RPC (e.g., `admin_update_ticket_status`).

**After P0 Preconditions are Met:**
- Proceed with Batch 1 (foundation tables, RLS, RPCs, storage tightening, migration, cleanup).
- Follow Batches 2-5 sequentially with E2E proof at each gate.
- Do not claim production-ready until Batch 5 final green gate passes (all tests, build, lint, security suite, accessibility suite).

**No AI. No LLM. No RAG. No vector database. No institutional policy answers. No arbitrary SQL. No arbitrary rpc_name execution from frontend. No frontend direct writes for sensitive lifecycle/status/admin-note actions. No public screenshot bucket. No cross-user ticket visibility. No admin notes visible to users. No full raw chat history storage in Phase 1. No PII in analytics logs. No feature expansion outside Help/Search/Feedback/Ticketing/Quick Actions.**

---

**Discovery Report Complete**

*Generated: 2026-06-13*  
*Mode: FADOS V4 Discovery Mode Only*  
*Evidence-Backed. No Claims Without Verification.*
