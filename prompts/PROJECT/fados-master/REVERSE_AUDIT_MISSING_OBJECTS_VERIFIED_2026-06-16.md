# Reverse Audit: Verified Status of "Missing" Objects

**Method:** Live DB queries (MCP) + Migration file inspection + Frontend code inspection  
**Database:** `sjksibkuxvduuuvakwqx` (production)  
**Date:** 2026-06-16

---

## Object 1: `news_comments`

### DB Evidence
```sql
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public' AND table_name LIKE '%news%'
ORDER BY table_name;
```
**Result:** Only `news`, `news_categories`, `news_views` returned. **No `news_comments`.**

### Migration Evidence
File: `20260615_news_10plus_final.sql` line 142
```sql
CREATE TABLE IF NOT EXISTS public.news_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  news_id UUID REFERENCES public.news(id) ON DELETE CASCADE,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  parent_id UUID REFERENCES public.news_comments(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);
```
**Conclusion:** Migration was written but **NOT applied** to production.

### Frontend Evidence
**File:** `frontend/src/api/news.js` (lines 430–478)
```javascript
export async function fetchNewsComments(newsId) {
  const { data, error } = await supabase
    .from('news_comments')        // <-- direct table query
    .select(`id, content, created_at, updated_at, parent_id, user:user_id(...)`)
    .eq('news_id', newsId);
}

export async function createNewsComment({ newsId, userId, content, parentId }) {
  const { data, error } = await supabase
    .from('news_comments')
    .insert({ news_id: newsId, user_id: userId, content: sanitized, parent_id });
}
```

**File:** `frontend/src/pages/AdminNewsPage.jsx` (lines 186–226)
```javascript
const fetchComments = useCallback(async () => {
  const { data, error } = await supabase
    .from('news_comments')
    .select(`id, content, created_at, updated_at, user:user_id(...), news:news_id(...)`);
}, []);

const handleDeleteComment = async (commentId) => {
  const { error } = await supabase.from('news_comments').delete().eq('id', commentId);
};
```

**Also:** `check_news_comment_rate_limit` RPC is called in `api/news.js` line 448.
DB query for this RPC:
```sql
SELECT routine_name FROM information_schema.routines
WHERE routine_name LIKE '%news_comment%';
```
**Result:** `[]` (empty) — **RPC also missing.**

### Verdict
| Aspect | Status |
|--------|--------|
| Table exists in DB | **NO** |
| Migration exists in repo | YES |
| Frontend references table | YES (6 direct `.from('news_comments')` calls) |
| Frontend uses fallback | Partial — rate limit RPC has error catch, but main CRUD does not |
| **Will break at runtime?** | **YES** — Any user trying to view/post/edit/delete news comments will get a "relation does not exist" error |

---

## Object 2: `news_audit_log`

### DB Evidence
```sql
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public' AND table_name LIKE '%news%';
```
**Result:** `news`, `news_categories`, `news_views` only. **No `news_audit_log`.**

### Migration Evidence
File: `20260615_news_gaps_fix.sql` line 51
```sql
CREATE TABLE IF NOT EXISTS public.news_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  entity_id UUID NOT NULL,
  entity_type TEXT NOT NULL DEFAULT 'news',
  action TEXT NOT NULL,
  admin_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  details JSONB,
  created_at TIMESTAMPTZ DEFAULT now()
);
```
**Conclusion:** Migration was written but **NOT applied** to production.

### Frontend Evidence
```bash
grep -r "news_audit_log" frontend/src/
```
**Result:** No matches. **Zero frontend references.**

### Verdict
| Aspect | Status |
|--------|--------|
| Table exists in DB | **NO** |
| Migration exists in repo | YES |
| Frontend references table | **NO** |
| **Will break at runtime?** | **NO** — Nothing in the frontend queries this table. It is a backend audit-only table. Safe to leave unapplied until needed. |

---

## Object 3: `user_subscriptions`

### DB Evidence
```sql
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public' AND table_name LIKE '%subscription%';
```
**Result:** No matching tables. **No `user_subscriptions`.**

### Migration Evidence
File: `20260615_alumni_giving_enterprise_readiness.sql` line 34
```sql
CREATE TABLE IF NOT EXISTS public.user_subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  plan TEXT NOT NULL DEFAULT 'free',
  status TEXT NOT NULL DEFAULT 'active',
  starts_at TIMESTAMPTZ DEFAULT now(),
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);
```
**Conclusion:** Migration was written but **NOT applied** to production.

### Frontend Evidence
```bash
grep -r "user_subscriptions" frontend/src/
```
**Result:** No matches. **Zero frontend references.**

Also checked: No `.from('user_subscriptions')` or `.rpc('require_plan_tier')` calls in the frontend (the `require_plan_tier` RPC exists in the DB but is not called from the frontend code we searched).

### Verdict
| Aspect | Status |
|--------|--------|
| Table exists in DB | **NO** |
| Migration exists in repo | YES |
| Frontend references table | **NO** |
| **Will break at runtime?** | **NO** — No frontend code uses this. It is infrastructure for future tiered pricing/plans. Safe to leave unapplied until the feature is wired up. |

---

## Object 4: `dm_message_reports`

### DB Evidence
```sql
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public' AND table_name LIKE '%message%report%';
```
**Result:** No `dm_message_reports`.

**However:** `reported_messages` DOES exist:
```sql
SELECT column_name, data_type FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'reported_messages'
ORDER BY ordinal_position;
```
**Result:**
| column_name | data_type |
|-------------|-----------|
| id | uuid |
| reporter_id | uuid |
| message_id | uuid |
| thread_id | uuid |
| reason | text |
| details | text |
| status | text |
| resolved_by | uuid |
| resolution_notes | text |
| created_at | timestamp with time zone |
| updated_at | timestamp with time zone |
| resolved_at | timestamp with time zone |

This is **functionally identical** to a DM message reports table. It has:
- `message_id` + `thread_id` → references DM messages/threads
- `reporter_id` → who reported
- `status` → report status (open/under_review/resolved/dismissed)
- `resolved_by` + `resolution_notes` + `resolved_at` → admin resolution

### Migration Evidence
Searched all migration files for `dm_message_reports` — **no CREATE TABLE found.**
The migration that creates `reported_messages` is likely an older migration that predates the naming convention.

### Frontend Evidence
**File:** `frontend/src/api/adminModeration.js` (lines 1–160)
```javascript
export async function adminListMessageReports({ status, search, limit, offset }) {
  const { data, error } = await supabase.rpc('admin_message_reports_paginated', {
    p_status: safeStatus,
    p_search: safeSearch,
    p_limit: safeLimit,
    p_offset: safeOffset,
  });
}
```
**Key finding:** The frontend **never** calls `.from('dm_message_reports')` or `.from('reported_messages')`. It exclusively uses **RPCs**:
- `admin_message_reports_paginated`
- `admin_message_report_stats`
- `admin_resolve_message_report`
- `admin_bulk_resolve_message_reports`
- `admin_export_message_reports`
- `admin_delete_message_report`

All these RPCs exist in the DB (confirmed in earlier function query).

### Verdict
| Aspect | Status |
|--------|--------|
| Table `dm_message_reports` exists in DB | **NO** |
| Table `reported_messages` exists in DB | **YES** (functionally equivalent) |
| Frontend references `dm_message_reports` directly | **NO** |
| Frontend uses RPCs exclusively | **YES** |
| **Will break at runtime?** | **NO** — The feature works via RPCs. The table name difference is irrelevant to the frontend. |

---

## Summary Table

| Object | In DB? | In Migrations? | Frontend Uses? | Will Break? | Action Needed |
|--------|--------|----------------|----------------|-------------|---------------|
| `news_comments` | **NO** | YES | **YES** (direct `.from()`) | **YES** | Apply migration `20260615_news_10plus_final.sql` |
| `news_audit_log` | **NO** | YES | **NO** | NO | Optional — apply when audit feature needed |
| `user_subscriptions` | **NO** | YES | **NO** | NO | Optional — apply when tiered plans feature launched |
| `dm_message_reports` | **NO** | NO (under different name) | **NO** (uses RPCs) | NO | None — `reported_messages` serves same purpose |

---

## Recommended Next Steps

1. **Apply `20260615_news_10plus_final.sql`** (or just the `news_comments` section) if your users need news commenting. This is the only confirmed runtime-breaking gap.

2. **Apply `check_news_comment_rate_limit` RPC** if you want rate limiting on comments. The frontend already has fallback code (catches "function does not exist"), so it's safe to add later.

3. **Ignore `news_audit_log` and `user_subscriptions`** until the features that need them are built/activated. No frontend impact.

4. **No action needed for `dm_message_reports`** — `reported_messages` is the correct table and admin moderation works fine via RPC.
