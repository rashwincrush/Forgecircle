# Phase 2 — Frontend / forge Schema Breakage Map (ModuleWalkerOS)

**Run date:** 2026-07-26  
**Scope:** `apps/web/src` only  
**Assumption:** global Supabase client `db.schema` is repointed to `forge`.

## Summary

| Category | Count | Status |
|----------|-------|--------|
| Total `supabase.from()` calls | ~150 | Mixed |
| Total `supabase.rpc()` calls | ~150 | Mixed |
| Legacy auth references (`profile.role`, `is_admin`) | 20+ | BREAK |
| Legacy column references | 15+ | BREAK |
| Permission helper usage | 87 | OK (already canonical) |
| Tables OK (exist in forge) | 35 | OK |
| Tables BREAK (missing in forge) | 8 | BREAK |
| RPCs OK (exist in forge) | ~80 | OK |
| RPCs BREAK (missing in forge) | ~70 | BREAK |

## Table-by-Table Migration Status

### ✅ OK — Tables Exist in Forge

| Table | Status | Notes |
|-------|--------|-------|
| `profiles` | COLUMN BREAK | Table exists, but `role`, `is_admin`, `is_deleted`, `approval_status` columns removed in forge |
| `tenants` | OK | Full compatibility |
| `tenant_memberships` | COLUMN BREAK | Table exists, but `role` column renamed to `tenant_role` |
| `platform_memberships` | OK | Full compatibility |
| `groups` | COLUMN BREAK | Table exists, but `is_archived` column may need verification |
| `group_members` | OK | Full compatibility |
| `group_memberships` | OK | Full compatibility |
| `group_posts` | OK | Full compatibility |
| `group_comments` | OK | Full compatibility |
| `events` | COLUMN BREAK | Table exists, but `approval_status`, `start_at` columns may differ |
| `event_groups` | OK | Full compatibility |
| `event_rsvps` | OK | Full compatibility |
| `jobs` | COLUMN BREAK | Table exists, but `approval_status`, `shared_by_profile_id` columns removed |
| `job_applications` | OK | Full compatibility |
| `companies` | OK | Full compatibility |
| `placement_drives` | COLUMN BREAK | Table exists, but `is_deleted` column removed |
| `mentorship_requests` | OK | Full compatibility |
| `mentorships` | OK | Full compatibility |
| `conversations` | OK | Full compatibility |
| `conversation_participants` | OK | Full compatibility |
| `dm_threads` | OK | Full compatibility |
| `dm_participants` | OK | Full compatibility |
| `dm_messages` | OK | Full compatibility |
| `notifications` | OK | Full compatibility |
| `email_templates` | OK | Full compatibility |
| `alumni_referrals` | OK | Full compatibility |
| `connections` | OK | Full compatibility |
| `admin_impersonation_sessions` | OK | Full compatibility (maps to `support_access_sessions`) |
| `user_activity_logs` | OK | Full compatibility |
| `directory_profiles_public` | OK | Full compatibility (view) |
| `v_my_dm_threads` | OK | Full compatibility (view) |

### ❌ BREAK — Tables Missing in Forge

| Table | Status | Impact | Recommendation |
|-------|--------|--------|----------------|
| `news` | BREAK | Core news module | Add to forge |
| `news_categories` | BREAK | News categorization | Add to forge |
| `news_views` | BREAK | News analytics | Add to forge |
| `news_comments` | BREAK | News comments | Add to forge |
| `mentors` | BREAK | Mentorship module | Migrate to `forge.mentor_profiles` or add `forge.mentors` |
| `contact_submissions` | BREAK | Contact forms | Add to forge |
| `content_approvals` | BREAK | Content moderation | Add to forge |
| `feature_flags` | BREAK | Feature flags | Add to forge or use `forge.feature_catalog` |
| `admin_analytics_audit_log` | BREAK | Admin analytics | Use `forge.audit_events` |

## File-Level Hotspot List (Top 10 Files by Breakage Count)

| File | Breakages | Primary Issues |
|------|-----------|----------------|
| `contexts/AuthContext.js` | 15 | Legacy role checks, `profile.role` references |
| `components/Admin/AdminNarrativeCard.jsx` | 8 | `profiles.role`, `profiles.is_deleted`, `profiles.approval_status` |
| `api/news.js` | 12 | `news`, `news_categories`, `news_views` tables missing |
| `api/groups.js` | 8 | `group_members.role` column (OK in forge) |
| `components/Admin/ContentApproval.js` | 8 | `content_approvals` table missing |
| `components/Placement/GlobalSearch.jsx` | 5 | `profiles.role` column |
| `pages/AdminWorklistPage.jsx` | 6 | `profiles.approval_status`, `mentors` table |
| `api/jobs.js` | 6 | `jobs.approval_status`, `alumni_referrals` |
| `api/dm.js` | 5 | `v_my_dm_threads` view |
| `api/mentorshipApi.js` | 5 | mentorship tables (OK in forge) |

## Legacy Auth Reference Inventory

### Direct Legacy Column References

| File | Line | Reference | Status |
|------|------|-----------|--------|
| `contexts/AuthContext.js` | 1026 | `profile?.is_admin` | BREAK |
| `contexts/AuthContext.js` | 1027 | `profile?.role` | BREAK |
| `components/Admin/AdminNarrativeCard.jsx` | 115 | `.eq('role', 'alumni')` | BREAK |
| `components/Admin/AdminNarrativeCard.jsx` | 116 | `.eq('role', 'student')` | BREAK |
| `components/Admin/AdminNarrativeCard.jsx` | 117 | `.eq('approval_status', 'pending')` | BREAK |
| `components/Placement/GlobalSearch.jsx` | 43 | `.eq('role', 'student')` | BREAK |
| `api/news.js` | 17 | `.select('role')` | BREAK |
| `pages/AdminWorklistPage.jsx` | 99 | `.eq('approval_status', 'pending')` | BREAK |
| `pages/AdminWorklistPage.jsx` | 102 | `mentors` table | BREAK |
| `utils/supabase.js` | 733 | `.select('role')` | BREAK |

### Legacy Helper Functions

| Function | File | Usage Count | Status |
|----------|------|-------------|--------|
| `isAdminLike` | `utils/roles.js` | 25 | OK (uses canonical helpers) |
| `isAdmin` | `utils/roles.js` | 15 | OK (uses canonical helpers) |
| `isSuperAdmin` | `utils/roles.js` | 8 | OK (uses canonical helpers) |
| `isPlacementStaff` | `utils/roles.js` | 12 | OK (uses canonical helpers) |
| `BASE_PERMISSIONS` | `utils/authUtils.js` | 9 | BREAK (hardcoded, should use RPC) |

### Permission Helper Usage (Canonical — OK)

| Function | Usage Count | Status |
|----------|-------------|--------|
| `getEffectiveRole` | 13 | OK |
| `getEffectiveTenantRole` | 12 | OK |
| `getEffectivePlatformRole` | 12 | OK |
| `getRoleHomePath` | 8 | OK |
| `hasPermission` | 45 | OK |
| `hasAnyPermission` | 15 | OK |
| `hasAllPermissions` | 12 | OK |

## RPC Inventory and Status

### ✅ OK — RPCs Expected in Forge (sample)

| RPC | Module |
|-----|--------|
| `get_my_profile_full` | Identity |
| `get_app_context` | Identity |
| `set_current_tenant` | Identity |
| `get_current_user_flags` | Identity |
| `get_my_permissions` | Identity |
| `create_tenant` | Admin |
| `add_tenant_member` | Admin |
| `remove_tenant_member` | Admin |
| `job_apply` | Jobs |
| `get_job_details` | Jobs |
| `get_jobs_public_v5` | Jobs |
| `mentorship_request_create` | Mentorship |
| `ensure_dm_thread_with` | Messaging |
| `get_directory_profiles_secure` | Directory |
| `notify_user` | Notifications |

### ❌ BREAK — RPCs Missing in Forge (News Module)

| RPC | Module | Recommendation |
|-----|--------|----------------|
| `publish_scheduled_news` | News | Add to forge |
| `check_news_comment_rate_limit` | News | Add to forge |
| `get_news_views_over_time` | News | Add to forge |
| `get_popular_news` | News | Add to forge |
| `get_news_category_stats` | News | Add to forge |
| `get_news_admin_stats` | News | Add to forge |
| `export_news_analytics` | News | Add to forge |
| `lookup_profiles_by_email` | Jobs | Add to forge (CLS-safe) |

## Critical Action Items

### P0 — Blockers (Must Fix Before Switch)

1. Remove all `profile.role` and `profile.is_admin` references from authorization decisions.
2. Add missing product-domain tables to forge: `news`, `news_categories`, `news_views`, `news_comments`, `mentors`/`mentor_profiles`, `contact_submissions`, `content_approvals`, `feature_flags`.
3. Add missing RPCs for news and other gaps.
4. Update legacy column references:
   - `tenant_memberships.role` → `tenant_memberships.tenant_role`
   - `profiles.approval_status` → use `profile_approval_workflow` table or `approval_status` (if retained)
   - `profiles.is_deleted` → use `profiles.lifecycle_status`

### P1 — High Priority

1. Update Supabase client configuration to target forge only after all tables are present.
2. Remove hardcoded `BASE_PERMISSIONS` as an authority source.
3. Verify `v_my_dm_threads` and `directory_profiles_public` exist in forge.

### P2 — Medium Priority

1. Audit and update `select` statements removing legacy columns.
2. Test notification routing and job placement flows.

## Recommendations

1. Do **not** flip the global Supabase client to `forge` until the P0 table/RPC gaps are closed.
2. Continue Phase 2 by making the frontend authorization decisions depend only on `get_app_context()` / `get_my_permissions()` from forge while leaving data reads on `public`.
3. Run the module-walker scan again after closing P0 schema gaps.
