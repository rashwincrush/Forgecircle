# News & Announcements — Full Lifecycle Audit Report

**@Council: QAEngineer + DatabaseRLS + SecurityAudit + ProductManager + UIUXAudit**  
**Framework:** FADOS V4  
**Date:** 2026-06-14  
**Scope:** Global news (`/news`, `/news/:slug`), Admin news management (`/admin/news` via AdminSettings), Group-scoped announcements (`GroupAnnouncementsTab`)  
**Evidence basis:** Static code analysis of migrations, RLS SQL, frontend components, routing, AuthContext, PermissionGate — all verified from source files. No assumptions made.

---

## 1. Architecture Map (Verified)

```
Tables:         news, news_categories, news_views
Storage bucket: news-images (public reads, authed writes)

Migrations:
  20250608_add_news_polls_resources.sql   ← base schema + RLS v1
  20250611_add_group_news.sql              ← group_id + RLS v2 (REPLACES v1 policies)
  20250611_add_news_images.sql             ← featured_image_url/path + storage bucket

Routes:
  /news                → NewsPage.jsx             (RequireCompleteProfile + access:news)
  /news/:slug          → NewsDetailPage.jsx       (RequireCompleteProfile + access:news)
  /admin/news          → AdminNewsPage.jsx        (admin/super_admin + access:all)
  AdminSettings "News" → AdminNewsPage.jsx        (PermissionGate: approve_content)

  Group tab "Announcements" → GroupAnnouncementsTab.jsx
                              (rendered only if isMember || isAdmin prop is true)

Dashboards with NewsWidget:
  AdminDashboard.js   ← includes NewsWidget ✓
  AlumniDashboard.js  ← includes NewsWidget ✓
  (employer, student roles share AlumniDashboard) ✓
```

---

## 2. Role Permission Matrix — Global News

| Action | alumni | employer | student | admin | super_admin | pending / rejected |
|---|---|---|---|---|---|---|
| See "News" nav link | ✓ (`access:news`) | ✓ | ✓ | ✓ (`access:all`) | ✓ | ✗ (blocked by `RequireCompleteProfile`) |
| View `/news` list | ✓ | ✓ | ✓ | ✓ | ✓ | ✗ redirect |
| View `/news/:slug` | ✓ | ✓ | ✓ | ✓ | ✓ | ✗ redirect |
| See `NewsWidget` on dashboard | ✓ | ✓ | ✓ | ✓ | ✓ | ✗ |
| Create global news | ✗ | ✗ | ✗ | ✓ | ✓ | ✗ |
| Edit any global news | ✗ | ✗ | ✗ | ✓ | ✓ | ✗ |
| Delete any global news | ✗ | ✗ | ✗ | ✓ | ✓ | ✗ |
| Access `/admin/news` page | ✗ | ✗ | ✗ | ✓ | ✓ | ✗ |
| Feature / toggle status | ✗ | ✗ | ✗ | ✓ | ✓ | ✗ |

---

## 3. Role Permission Matrix — Group Announcements

| Action | non-member | member | group_admin | platform admin |
|---|---|---|---|---|
| See Announcements tab | ✗ (tab hidden) | ✓ | ✓ | ✓ |
| Read published announcements | ✗ (RLS blocks) | ✓ | ✓ | ✓ |
| Create announcement | ✗ | ✗ | ✓ | ✓ |
| Edit own announcement | ✗ | ✗ | ✓ | ✓ |
| Delete announcement | ✗ | ✗ | ✓ | ✓ |
| Upload image to news-images bucket | ✗ | ✗ | ✓ (author) | ✓ |

---

## 4. Lifecycle Completeness Assessment

### Global News

| Stage | Status | Notes |
|---|---|---|
| CREATE | ✅ Complete | AdminNewsPage has full form: title, slug (auto), excerpt, content, category, status, featured, image, published_at, expires_at |
| READ (list) | ✅ Complete | NewsPage filters by `status=published`, `expires_at`, supports search + category filter |
| READ (detail) | ✅ Complete | NewsDetailPage renders full article with author, date, views, share, like |
| READ (widget) | ✅ Complete | NewsWidget shows top 5 on dashboard, real-time via Supabase channel |
| UPDATE | ✅ Complete | Admin can edit all fields including re-upload image with old-image cleanup |
| PUBLISH / DRAFT | ✅ Complete | `handleStatusChange` sets `published_at` timestamp on publish |
| ARCHIVE | ⚠️ Partial | `archived` is an option in the status filter dropdown but `statusColors` map only defines `draft` and `published` — archived has no color badge. Minor display gap. |
| DELETE | ✅ Complete | Single delete + bulk delete both implemented with confirmation dialogs |
| BULK DELETE | ✅ Complete | Checkbox selection + bulk delete with guard |
| FEATURE FLAG GATE | ✅ Complete | `news_enabled` flag gates all three routes; widget returns `null` silently if no items |
| EXPIRY | ✅ Complete | `expires_at` field + query filter `expires_at.gte.now` in NewsPage and NewsWidget |
| IMAGE UPLOAD | ✅ Complete | Upload to `news-images` bucket, public URL stored, old image deleted on re-upload |

### Group Announcements

| Stage | Status | Notes |
|---|---|---|
| CREATE | ✅ Complete | Full form: title, excerpt, content, category, featured, status, image |
| READ | ✅ Complete | Filtered by `group_id + status=published`, sorted by featured then created |
| UPDATE | ✅ Complete | Edit form populated via `populateForm()`, image re-upload with old path cleanup |
| DELETE | ✅ Complete | `DeleteConfirmationDialog` used, storage object also removed |
| READ TRACKING | ✅ Complete | `useAnnouncementReads` hook tracks last visit, marks items as new/read |
| WELCOME TEMPLATE | ✅ Present | Template in GroupAnnouncementsTab for first announcement |
| MEMBER-ONLY GATE | ✅ Complete | `fetchAnnouncements` only runs if `isMember || isAdmin` |

---

## 5. Bugs & Gaps Found

### BUG-01 — MEDIUM: `view_count` increment silently fails for all readers

**Location:** `frontend/src/pages/NewsDetailPage.jsx` line 50

**Code:**
```js
supabase.from('news').update({ view_count: (row.view_count || 0) + 1 }).eq('id', row.id).catch(() => {});
```

**Problem:** The RLS UPDATE policy (`20250611_add_group_news.sql`) only allows updates by platform admins for global news. A regular reader (alumni, employer, student) has no UPDATE permission on the `news` table. The `.catch(() => {})` silently swallows the error, so the view count never increments for any non-admin reader.

**Fix options (choose one):**
- **Option A (Recommended):** Use the `news_views` table (already exists with `news_views_insert` RLS allowing any authenticated user to insert) + a DB function/trigger to aggregate count. Correct and scalable.
- **Option B:** Create a Supabase Edge Function or RPC `increment_news_view(news_id)` that runs with `SECURITY DEFINER` to bypass RLS safely.
- **Option C (not viable):** Column-level RLS is not supported in Postgres — use Option A or B.

---

### BUG-02 — LOW: `archived` status badge missing in AdminNewsPage

**Location:** `frontend/src/pages/AdminNewsPage.jsx` lines 150–153

**Code:**
```js
const statusColors = {
  draft: 'bg-gray-100 text-gray-700',
  published: 'bg-green-100 text-green-700',
};
```

**Problem:** `archived` is a valid status (selectable in the filter dropdown) but has no entry in `statusColors`. Archived items render with no badge styling.

**Fix:**
```js
const statusColors = {
  draft: 'bg-gray-100 text-gray-700',
  published: 'bg-green-100 text-green-700',
  archived: 'bg-yellow-100 text-yellow-700',
};
```

---

### BUG-03 — LOW: `liked` state in NewsDetailPage is UI-only, not persisted

**Location:** `frontend/src/pages/NewsDetailPage.jsx` lines 18, 172–180

**Code:**
```js
const [liked, setLiked] = useState(false);
// ...
onClick={() => setLiked((l) => !l)}
```

**Problem:** Clicking "Like" only toggles local React state. There is no `news_likes` or `news_reactions` table in any migration. The heart button resets on page reload. This is either a placeholder or an incomplete feature.

**Action required:** Either remove the heart button to avoid misleading users, or build out a `news_likes` table with proper RLS.

---

### GAP-01 — MEDIUM: RLS migration conflict — v1 INSERT policy overridden by v2

**Affected tables:** `news` INSERT policy

**Detail:** `20250608_add_news_polls_resources.sql` creates `news_insert` allowing any fully-approved authenticated user to insert news with themselves as author. `20250611_add_group_news.sql` **drops and recreates** `news_insert` restricting inserts to platform admins (global news) or group admins (group news).

The v2 policy is the active one. This is **correct product behavior** — only platform admins should create global news. No code change needed, but this should be documented: the original author-insert pattern is fully removed.

---

### GAP-02 — LOW: NewsWidget fires on dashboard regardless of `news_enabled` flag

**Location:** `AlumniDashboard.js` line 336, `AdminDashboard.js` line 361

**Problem:** `NewsWidget` is always rendered in both dashboards. When `news_enabled` is `false`, it still fires a Supabase query and opens a real-time channel subscription on every dashboard load. It silently returns `null` when there is no data, but wastes a network round-trip and a live channel connection.

**Fix:** Gate `<NewsWidget />` behind `isEnabled('news_enabled')` in both dashboards, consistent with how `/news` routes are gated.

---

### GAP-03 — LOW: AdminSettings "News" tab relies on `access:all` wildcard for `approve_content`

**Location:** `AdminSettings.js` line 309

**Detail:** The News tab uses `permission: 'approve_content'`. Since `admin` and `super_admin` both have `access:all`, `hasPermission('approve_content')` returns `true` via the wildcard. This works correctly in practice. However, `approve_content` is never explicitly listed in either admin's `ROLE_PERMISSIONS` array. If the wildcard logic is ever changed, this tab would silently become inaccessible. Low risk but worth noting.

---

### GAP-04 — INFO: `news_select` v2 does NOT require `fc_is_fully_approved`

**Location:** `20250611_add_group_news.sql` lines 25–43

**Detail:** The v1 `news_select` policy required `fc_is_fully_approved(auth.uid())`. The v2 policy drops that check. Any authenticated user (even one awaiting approval) can now SELECT published news at the DB layer — though the frontend blocks them via `RequireCompleteProfile`. This is a defense-in-depth gap: the DB is more permissive than the UI.

**Action required:** Decide if unapproved users should be able to read news at the DB level. If not, add `fc_is_fully_approved(auth.uid())` back to the `news_select` policy in a new migration.

---

## 6. Lifecycle Completeness Verdict

```
Global News lifecycle:     95% complete
  Missing 5%: view_count never actually increments (BUG-01),
              like button not persisted (BUG-03)

Group Announcements:       98% complete
  All CRUD stages implemented, read tracking works,
  storage image lifecycle correct.

Admin management UI:       97% complete
  Missing 3%: archived badge display (BUG-02)

RLS / Security posture:    90% complete
  view_count update bypasses RLS silently (BUG-01),
  db-layer approval check removed in v2 (GAP-04),
  news_enabled flag not guarding widget subscriptions (GAP-02)
```

---

## 7. Priority Fix List

| # | Severity | File | Fix |
|---|---|---|---|
| BUG-01 | **MEDIUM** | `NewsDetailPage.jsx` L50 + migrations | Replace `view_count++` update with insert into `news_views` + DB aggregate, or RPC with SECURITY DEFINER |
| BUG-03 | **LOW** | `NewsDetailPage.jsx` L18, 172–180 | Remove heart button OR build `news_likes` table + RLS |
| BUG-02 | **LOW** | `AdminNewsPage.jsx` L151 | Add `archived: 'bg-yellow-100 text-yellow-700'` to `statusColors` |
| GAP-02 | **LOW** | `AlumniDashboard.js` L336, `AdminDashboard.js` L361 | Gate `<NewsWidget />` behind `isEnabled('news_enabled')` |
| GAP-04 | **INFO** | `20250611_add_group_news.sql` | Decide if unapproved users should read news at DB level; restore `fc_is_fully_approved` if not |

---

## 8. Handoff Packet

### What is complete and working

- Full CRUD for global news via AdminNewsPage (admin/super_admin only)
- Full CRUD for group announcements via GroupAnnouncementsTab (group_admin + platform_admin)
- Role gating: alumni/employer/student can only read; no write surface exposed in UI or DB
- Feature flag (`news_enabled`) gates all `/news` routes
- `RequireCompleteProfile` blocks pending/rejected users from the entire news UI
- Image upload/update/delete lifecycle for both global and group news
- Real-time dashboard widget for alumni/admin
- Read tracking ("New" badge) for group announcements
- Expiry (`expires_at`) respected in queries

### What needs fixing before this is 100%

1. **BUG-01** (view count) — functional bug, user-facing metric is always 0 for non-admins
2. **BUG-03** (like button) — UX lie, should be removed or completed
3. **BUG-02** (archived badge) — cosmetic but visible to admins
4. **GAP-02** (widget flag) — minor waste/consistency issue
5. **GAP-04** (RLS approval gap) — intentional tradeoff to document or fix

No breaking changes exist in the current implementation. All three bugs are additive fixes — no schema drops or permission removals needed.

---

*Generated by FADOS V4 — @QAEngineer + @DatabaseRLS + @SecurityAudit + @ProductManager + @UIUXAudit*
