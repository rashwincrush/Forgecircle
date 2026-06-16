# Gap Registry — ForgeCircle Alumni Platform
**Audit Date:** 2026-06-04  
**Auditor:** Cascade (autonomous)  
**Project:** Alumni Standalone — Supabase `sjksibkuxvduuuvakwqx`

---

## Summary

| Severity | Count | Fixed |
|----------|-------|-------|
| 🔴 CRITICAL | 2 | 2 ✅ |
| 🟠 HIGH | 4 | 4 ✅ |
| 🟡 MEDIUM | 4 | 4 ✅ |
| ℹ️ INFO (intentional) | 3 | n/a |

---

## 🔴 CRITICAL

### GAP-001 — `companies` table: RLS enabled with zero policies
- **File/Location:** Supabase DB `public.companies`
- **Root Cause:** RLS was enabled (`relrowsecurity=true`) on the table but no policies were ever created. PostgreSQL's default-deny means every `from('companies')` call from an authenticated user silently returns empty or errors.
- **Impact:** Company profile, employer job posting form, public company pages, admin data tools all broken for all users.
- **Fix:** Migration `fix_companies_rls_policies` — added 7 policies: SELECT (public/own/admin), INSERT (own + approval gate), UPDATE (own/admin), DELETE (admin).
- **Status:** ✅ Fixed

### GAP-002 — `is_site_admin()` checks `profiles.is_admin` boolean only, not `profiles.role`
- **File/Location:** `public.is_site_admin()` DB function
- **Root Cause:** Function reads only `profiles.is_admin` (a boolean legacy column) but the canonical source of truth for admin status is `profiles.role IN ('admin','super_admin')`. If an admin is created by updating `role` without also setting `is_admin=true`, all RLS policies using `is_site_admin()` — including `activity_log`, `activity_logs`, `admin_actions`, `system_alerts`, `calendar_consent_audit`, `mentorship_schedule_audit` — would deny them access.
- **Impact:** Future admin users created via role change alone would lose access to all admin audit tables.
- **Fix:** Migration `fix_is_site_admin_role_consistency` — updated `is_site_admin()` to check BOTH `is_admin = true OR role IN ('admin','super_admin')`. Added `trg_sync_is_admin_from_role` trigger to keep `is_admin` boolean in sync with `role` column.
- **Status:** ✅ Fixed

---

## 🟠 HIGH

### GAP-003 — `_is_admin(uid)` callable by `anon` role (SECURITY DEFINER)
- **File/Location:** `public._is_admin(uuid)` DB function
- **Root Cause:** Function was granted EXECUTE to `anon` role. An unauthenticated user could probe `_is_admin(<uuid>)` via `/rest/v1/rpc/_is_admin` to determine whether any UUID belongs to an admin user.
- **Impact:** Information leakage — admin account enumeration possible without authentication.
- **Fix:** Migration `fix_anon_callable_security_definer_functions` — `REVOKE EXECUTE ON FUNCTION public._is_admin(uuid) FROM anon`.
- **Status:** ✅ Fixed

### GAP-004 — Security question functions callable by `anon`
- **File/Location:** `public._check_sq_rate_limit`, `public._record_sq_attempt`
- **Root Cause:** Both SECURITY DEFINER functions were callable by unauthenticated users. `_check_sq_rate_limit` could be used to probe rate-limit state; `_record_sq_attempt` could be used to poison attempt logs.
- **Impact:** Rate limit bypass risk, DoS against security question flow.
- **Fix:** Migration `fix_anon_callable_security_definer_functions` — REVOKE EXECUTE from anon on both.
- **Status:** ✅ Fixed

### GAP-005 — `ActionRow.jsx`, `GroupDetail.js`, `GroupsList.js`: `window.location.href` for in-app navigation
- **File/Location:** `frontend/src/components/Directory/ActionRow.jsx:49`, `GroupDetail.js` (6 occurrences), `GroupsList.js:418`
- **Root Cause:** Hard browser redirects used for React Router in-app routes. Causes full page reload, destroys all React state, resets AuthContext, triggers auth re-init, loses scroll position.
- **Impact:** UX degradation — every "Message" click in directory or group join/leave triggers a full reload. Users see loading flashes and lose context.
- **Fix:** Added `useNavigate` hook to all three components. Auth redirects use `navigate('/login', { state: { from: path } })` so `ProtectedRoute` can redirect back post-login.
- **Status:** ✅ Fixed

### GAP-006 — Group invitation RPCs (`accept_group_invitation`, `accept_group_invite`) callable by `anon`
- **File/Location:** `public.accept_group_invitation(uuid)`, `public.accept_group_invite(uuid, uuid)`
- **Root Cause:** SECURITY DEFINER functions callable by unauthenticated users. Auth check inside function returns early if `auth.uid()` is NULL, but the function still executes as the function owner — potential for crafted requests to probe group state.
- **Fix:** REVOKE EXECUTE from anon on both overloads.
- **Status:** ✅ Fixed

---

## 🟡 MEDIUM

### GAP-007 — `EventCard.js`: `window.location.href` for feedback navigation
- **File/Location:** `frontend/src/components/Events/EventCard.js:332`
- **Root Cause:** Feedback button used hard navigation instead of React Router.
- **Fix:** Added `useNavigate` hook; replaced `window.location.href` with `navigate()`.
- **Status:** ✅ Fixed

### GAP-008 — `notifications` table: 5 SELECT + 3 INSERT + 4 UPDATE duplicate RLS policies
- **File/Location:** Supabase DB `public.notifications`
- **Root Cause:** Multiple migration iterations each added new policies without dropping the old ones. Policies with identical semantics across different names (e.g. `"Users can view their own notifications"`, `"Users read own notifications"`, `notifications_select_own`, `users_view_own_notifications` all doing `recipient_id = auth.uid()`).
- **Impact:** Query planner must evaluate all permissive policies via OR union, adding overhead to every notification SELECT/INSERT/UPDATE. Also makes the policy set unmaintainable.
- **Fix:** Migration `consolidate_notifications_rls_policies` — kept canonical superset per command, dropped 7 redundant policies.
- **Status:** ✅ Fixed

### GAP-009 — `connections` table: 9 SELECT + 9 UPDATE duplicate RLS policies
- **File/Location:** Supabase DB `public.connections`
- **Root Cause:** Same migration-accumulation pattern. 9 SELECT policies all expressing `requester_id OR recipient_id = auth.uid()` with different names.
- **Impact:** Same as GAP-008 — planner overhead, unmaintainability.
- **Fix:** Migration `consolidate_connections_rls_policies` — reduced to 2 SELECT (participants + realtime), 2 UPDATE (participants + block guard), 1 DELETE. Retained all security-relevant block guards.
- **Status:** ✅ Fixed

### GAP-010 — `v_my_dm_threads` view missing `last_message_excerpt`; no conversation preview
- **File/Location:** DB view `public.v_my_dm_threads`; `frontend/src/components/Messages/ConversationList.js`
- **Root Cause:** View definition did not include `t.last_message_excerpt` despite `dm_threads` having this column (kept in sync by `dm_threads_touch_after_message` trigger). `ConversationList.js` had a comment `{/* timestamp unavailable in view */}`.
- **Impact:** Conversation list shows no message preview and no timestamp, making it impossible for users to tell what their last conversation was about.
- **Fix:** Migration `fix_v_my_dm_threads_add_last_message_excerpt` — DROP + CREATE view with `last_message_excerpt` added. Updated `ConversationList.js` to render preview text and relative timestamp (`formatDistanceToNow`).
- **Status:** ✅ Fixed

---

## ℹ️ INFO — Intentional / Accepted

### INFO-001 — Many SECURITY DEFINER RPCs callable by `authenticated`
Supabase advisor flags all SECURITY DEFINER RPCs callable by authenticated users. These are intentional — they are user-facing RPCs that must run with elevated privileges to bypass RLS for cross-user operations (e.g. `send_dm_message`, `mentorship_request_respond_v2`, `ensure_dm_thread_with`). No action needed.

### INFO-002 — `window.location.href` in auth lifecycle components
`Login.js`, `LoginOtp.js`, `PendingApprovalPage.js`, `Header.js` (end impersonation), `UserDetailsModal.js` (start impersonation) — all use hard redirects intentionally to force Supabase auth session re-initialization from browser storage. React Router `navigate()` cannot trigger this. No action needed.

### INFO-003 — `avatars` and `logos` storage buckets allow directory listing
Broad SELECT policy on storage.objects for public buckets. These buckets contain public avatar/logo images — directory listing is low risk. Restricting would require signed URL infrastructure changes. Flagged for future hardening.

---

## Remaining Known Gaps (Not Fixed — Scope/Risk)

| Gap | Reason deferred |
|-----|----------------|
| `directory_profiles_base` view still SECURITY DEFINER | This is pre-existing by design; changing it requires testing directory query performance. Lower risk as it only exposes profile data already visible to authenticated users. |
| `auth_leaked_password_protection` disabled | Requires Supabase Dashboard Auth settings change — not a code change. Recommend enabling via dashboard. |
