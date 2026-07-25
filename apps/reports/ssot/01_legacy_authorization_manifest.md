# Legacy Authorization Reference Manifest

**Generated:** 2026-07-26 (live DB verification)
**Purpose:** Every object that reads `profiles.role`, `profiles.is_admin`, `tenant_memberships.role`, or hardcoded role arrays — the complete set of legacy authorization references that must be eliminated for SSOT Invariant #7.

## Summary counts (verified live)

| Category | Count |
|---|---|
| Functions referencing `super_admin` | **178** |
| Functions referencing `placement_officer` | **31** |
| Functions reading `profiles.role` directly | **8** |
| Functions reading `profiles.is_admin` directly | **0** |
| Functions reading `tenant_memberships.role` (text column) directly | **0** |
| **Total functions with any legacy auth reference** | **183** |
| RLS policies reading `profiles.role` in `qual` | **14** |
| RLS policies reading `profiles.is_admin` in `qual` | **2** |
| RLS policies reading `tenant_memberships.role` in `qual` | **1** |
| **Total RLS policies with direct legacy role check** | **17** |
| RLS policies referencing `super_admin` (any field) | **69** |
| RLS policies referencing `placement_officer` (any field) | **6** |
| RLS policies using `is_admin_like()` (V2 helper) | **15** |
| RLS policies using `is_platform_admin()` (V2 helper) | **453** |
| RLS policies using `is_tenant_admin()` (V2 helper) | **7** |
| **Total RLS policies** | **998** |
| Triggers with legacy auth references | **0** |
| Storage policies referencing `profiles.role` | **1** |
| Auth triggers (total) | **1** |
| Auth triggers calling `public.*` functions (unqualified) | **1** |
| Cron jobs referencing `public.*` functions | **20 of 26** |
| Edge Functions (total in repo) | **31** |
| SECURITY DEFINER functions | **886** |
| Functions with `search_path = public, pg_temp` | **895** |

## 1. RLS policies with direct legacy role checks (17 — must be rewritten)

These are the policies that directly evaluate `profiles.role`, `profiles.is_admin`, or `tenant_memberships.role` instead of using canonical helpers. Each must be rewritten to use `is_admin_like()`, `is_platform_admin()`, `is_tenant_admin()`, or `has_tenant_permission()`.

| # | Table | Policy | Cmd | Legacy check | Replacement |
|---|---|---|---|---|---|
| 1 | `blocked_user_actions_log` | `admin_read_blocked_actions` | SELECT | `profiles.is_admin = true` | `is_admin_like(auth.uid())` |
| 2 | `email_rate_limits` | `email_rate_limits_admin_all` | ALL | `profiles.role IN ('admin','super_admin')` | `is_admin_like(auth.uid())` |
| 3 | `email_suppression` | `email_suppression_admin_write` | ALL | `profiles.role IN ('admin','super_admin')` | `is_admin_like(auth.uid())` |
| 4 | `email_suppression` | `email_suppression_self_read` | SELECT | `profiles.role IN ('admin','super_admin')` | `is_admin_like(auth.uid())` |
| 5 | `environment_marker` | `environment_marker_admin_all` | ALL | `profiles.role IN ('admin','super_admin')` | `is_platform_admin(auth.uid())` |
| 6 | `event_feedback` | `Admins can delete any feedback` | DELETE | `profiles.is_admin = true` | `is_admin_like(auth.uid())` |
| 7 | `event_groups` | `event_groups_admin_write` | ALL | `profiles.role IN ('admin','super_admin')` | `is_admin_like(auth.uid())` |
| 8 | `notification_provider_configs` | `notif_provider_admin_all` | ALL | `profiles.role IN ('admin','super_admin')` | `is_platform_admin(auth.uid())` |
| 9 | `placement_eligibility_overrides` | `placement_overrides_admin_all` | ALL | `profiles.role IN ('admin','super_admin','placement_officer')` | `is_admin_like(auth.uid())` |
| 10 | `placement_eligibility_rules` | `placement_rules_admin_all` | ALL | `profiles.role IN ('admin','super_admin','placement_officer')` | `is_admin_like(auth.uid())` |
| 11 | `sessions_history` | `sessions_history_self_read` | SELECT | `profiles.role IN ('admin','super_admin')` | `is_admin_like(auth.uid())` |
| 12 | `sessions_history` | `sessions_history_self_write` | ALL | `profiles.role IN ('admin','super_admin')` | `is_admin_like(auth.uid())` |
| 13 | `smtp_settings` | `smtp_settings_admin_all` | ALL | `profiles.role IN ('admin','super_admin')` | `is_platform_admin(auth.uid())` |
| 14 | `sso_provider_configs` | `sso_provider_admin_all` | ALL | `profiles.role IN ('admin','super_admin')` | `is_platform_admin(auth.uid())` |
| 15 | `template_approvals` | `template_approvals_admin_all` | ALL | `profiles.role IN ('admin','super_admin')` | `is_admin_like(auth.uid())` |
| 16 | `tenant_seat_pools` | `tenant_seat_pools_admin_update` | UPDATE | `tenant_memberships.role IN ('admin','super_admin')` | `is_tenant_admin(auth.uid())` |
| 17 | `user_activity_logs` | `ual_select_admin` | SELECT | `profiles.role IN ('admin','super_admin')` | `is_admin_like(auth.uid())` |

## 2. Storage policies with legacy role checks (1 — must be rewritten)

| # | Schema | Table | Policy | Cmd | Legacy check | Replacement |
|---|---|---|---|---|---|---|
| 1 | `storage` | `buckets` | `buckets_admin_write` | ALL | `profiles.role IN ('admin','super_admin')` | `is_platform_admin(auth.uid())` |

## 2b. Auth trigger dependency (1 — must be rebuilt in target schema)

**Correction (per Ashwin's audit):** The original report claimed "0 auth triggers referencing `public.*`". That count only checked for text-qualified `public.*` references in the trigger definition. The trigger actually calls `ensure_profile_for_new_user()` **unqualified**, which resolves to `public.ensure_profile_for_new_user()` via the function's `search_path = public, pg_temp`.

| # | Trigger | Table | Event | Function called | Function schema | Function SD | Function search_path | Action |
|---|---|---|---|---|---|---|---|---|
| 1 | `on_auth_user_created` | `auth.users` | AFTER INSERT | `ensure_profile_for_new_user()` | `public` (unqualified call) | Yes | `public, pg_temp` | Rebuild in `forgecircle_ssot` with `search_path = forgecircle_ssot, pg_temp`; update at cutover to `public, pg_temp` |

**Why this matters:** This trigger fires on every new user signup. If it breaks at cutover, new users cannot register. It must be:
1. Rebuilt in `forgecircle_ssot` with the correct search_path
2. The trigger definition on `auth.users` must be updated to call the function in the new schema (or rely on search_path resolution)
3. Verified post-cutover that new user signup creates a profile correctly

## 3. Functions reading `profiles.role` directly (8 — must be rewritten)

These are the functions that directly read `profiles.role` for authorization decisions. The full list of 183 functions with any legacy auth reference is in the overflow file; these 8 are the ones with direct `profiles.role` reads.

| # | Function | Security Definer | search_path | Notes |
|---|---|---|---|---|
| 1 | `get_admin_dashboard_metrics()` | Yes | `public, pg_temp` | Hardcodes `role IN ('admin','super_admin')` — excludes `placement_officer` and `institute_owner`. **Confirmed broken.** |
| 2 | `add_tenant_member(p_tenant_id, p_user_id, p_role)` | Yes | `public, pg_temp` | Requires `profiles.role = 'super_admin'` — should allow `is_platform_admin() OR is_tenant_admin()` |
| 3 | `request_super_admin_change(...)` | Yes | `public, pg_temp` | Two-person approval for super_admin role — should include `institute_owner` |
| 4 | `approve_super_admin_change(...)` | Yes | `public, pg_temp` | Same as above |
| 5-8 | (4 more — see overflow file for complete list) | | | |

**Full list of 183 functions:** See `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/reports/ssot/legacy_auth_functions_full_list.md` (generated from live DB query).

## 4. Cron jobs referencing `public.*` functions (20 of 26)

These cron jobs call `public.*` functions. After cutover, the `public` schema will be the promoted target, so the function references will resolve correctly — BUT the functions themselves must be rebuilt in `forgecircle_ssot` with `search_path = forgecircle_ssot, pg_temp` (then updated to `public, pg_temp` at cutover).

| # | Job ID | Schedule | Command |
|---|---|---|---|
| 1 | 17 | `0 2 * * *` | `SELECT public.cleanup_payment_rate_limits(7);` |
| 2 | 18 | `0 2 * * *` | `SELECT public.delete_expired_archived_groups();` |
| 3 | 19 | `0 8 * * *` | `SELECT public.send_archive_expiry_warnings();` |
| 4 | 21 | `0 3 * * *` | `SELECT public.purge_old_logs(7)` |
| 5 | 23 | `0 0 * * 0` | `SELECT public.purge_expired_job_data_monitored()` |
| 6 | 25 | `0 2 * * *` | `SELECT public.cleanup_old_digests()` |
| 7 | 28 | `*/5 * * * *` | `SELECT public.process_notification_digests(100)` |
| 8 | 29 | `*/15 * * * *` | `SELECT public.process_notification_digests(100)` |
| 9 | 33 | `0 * * * *` | `SELECT public.auto_close_expired_drives()` |
| 10 | 34 | `0 * * * *` | `SELECT public.auto_expire_offers()` |
| 11 | 35 | `0 3 * * 0` | `SELECT public.expire_stale_event_payments(7);` |
| 12 | 40 | `30 3 * * *` | `SELECT public.check_job_deadlines();` |
| 13 | 42 | `0 4 * * 1` | `SELECT public.check_reunion_reminders();` |
| 14 | 43 | `0 2 * * *` | `SELECT * FROM public.enforce_retention_policies()` |
| 15 | 44 | `0 3 * * *` | `SELECT public.cleanup_expired_revoked_sessions()` |
| 16 | 45 | `*/5 * * * *` | `SELECT 1 FROM public.detect_security_anomalies()` |
| 17 | 47 | `0 4 * * *` | `SELECT public.enforce_retention_policies()` |
| 18 | 48 | `0 3 * * *` | `SELECT public.cleanup_expired_revoked_sessions(); SELECT public.cleanup_expired_data_exports();` |
| 19 | 49 | `*/15 * * * *` | `SELECT public.auto_create_incidents_from_anomalies();` |
| 20 | 50 | `0 9 * * *` | `SELECT public.check_dpdp_grievance_sla();` |
| 21 | 51 | `0 3 * * *` | `SELECT public.enforce_data_retention();` |

**Note:** 6 additional cron jobs (12, 14, 15, 16, 46) call Edge Functions via `net.http_post` — these don't reference `public.*` directly but the Edge Functions they call may reference `public.*` internally.

## 5. Supabase Realtime publication members (14 tables)

These tables are in the `supabase_realtime` publication. After cutover, the publication must be recreated with the promoted table names.

| # | Table |
|---|---|
| 1 | `connections` |
| 2 | `dm_messages` |
| 3 | `dm_participants` |
| 4 | `dm_threads` |
| 5 | `event_attendees` |
| 6 | `event_rsvps` |
| 7 | `events` |
| 8 | `group_comments` |
| 9 | `group_members` |
| 10 | `job_bookmarks` |
| 11 | `jobs` |
| 12 | `mentorship_messages` |
| 13 | `notifications` |
| 14 | `profiles` |

## 6. Edge Functions (31 in repo)

All Edge Functions in `supabase/functions/` must be audited for `public.*` schema references and `profile.role` / `is_admin` authorization patterns.

| # | Function | Auth pattern (to audit) |
|---|---|---|
| 1 | `_shared` | Shared utilities — likely imported by all others |
| 2 | `admin-invite-user` | Likely checks admin role |
| 3 | `admin-narrative` | Likely checks admin role |
| 4 | `ai-job-post-assistant` | May check employer/admin role |
| 5 | `check-job-fit` | May read profile data |
| 6 | `configure-smtp` | Likely checks super_admin |
| 7 | `deno.json` | Config, not a function |
| 8 | `deno.lock` | Lock file, not a function |
| 9 | `email-unsubscribe` | Public, token-based |
| 10 | `email-webhook` | Webhook, service role |
| 11 | `email-worker` | Service role, processes queue |
| 12 | `find-mentor-match` | May read profile data |
| 13 | `founder-roleplay-swap` | Likely checks super_admin |
| 14 | `generate-alert-suggestions` | Service role |
| 15 | `generate-profile` | May read/write profile |
| 16 | `google-calendar-integration` | OAuth, per-user |
| 17 | `graduation-transition-agent` | Service role |
| 18 | `import-processor` | Likely checks admin role |
| 19 | `process-email-action` | Token-based |
| 20 | `security-alert` | Service role |
| 21 | `send-event-broadcast` | Service role |
| 22 | `send-event-reminders` | Service role |
| 23 | `send-external-notification` | Service role |
| 24 | `send-job-notification` | Service role |
| 25 | `send-mentorship-notification` | Service role |
| 26 | `send-resend-email` | Service role |
| 27 | `send-templated-email` | Service role |
| 28 | `send-weekly-digest` | Service role |
| 29 | `send-whatsapp-notification` | Service role |
| 30 | `set-role` | **Critical** — likely sets `profiles.role` directly |
| 31 | `smart-digest-summary` | Service role |
| 32 | `storage-backup` | Service role |
| 33 | `tone-rewrite` | May check user role |
| 34 | `whatsapp-webhook` | Webhook |

**Priority audit targets:** `set-role`, `admin-invite-user`, `admin-narrative`, `configure-smtp`, `founder-roleplay-swap`, `import-processor` — these are most likely to contain legacy authorization logic.

## 7. Frontend legacy authorization references (90 files, 395 references to `super_admin`)

See `apps/reports/ssot/frontend_legacy_auth_manifest.md` for the complete file-by-file breakdown.

Key files:
- `contexts/AuthContext.js` — reads `profiles.role` only, never calls `get_app_context()` or `get_my_permissions()`
- `utils/roles.js` — `isAdminLike`, `isAdmin`, `isPlacementStaff` all check `super_admin` string
- `utils/authUtils.js` — `BASE_PERMISSIONS` hardcoded for 6 V1 roles
- `components/Admin/SuperAdminPanel.js` — 21 references, two-person approval workflow
- `routes/AdminRoutes.jsx` — 37 references, route gating
- `components/Founder/FounderCockpit.jsx` — hard-gated to `super_admin` only

## 8. Verification queries (for Invariant #7 zero-count gates)

```sql
-- Gate 1: 0 active public objects contain profiles.role
SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
WHERE n.nspname='public' AND p.prokind='f' AND p.prosrc ~ 'profiles\.role';
-- Expected: 0

-- Gate 2: 0 active public objects contain tenant_memberships.role
SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
WHERE n.nspname='public' AND p.prokind='f' AND p.prosrc ~ 'tenant_memberships\.role';
-- Expected: 0

-- Gate 3: 0 RLS policies contain a direct legacy role check
SELECT COUNT(*) FROM pg_policies WHERE schemaname='public'
AND (qual ~ 'profiles\.role|profiles\.is_admin|tenant_memberships\.role'
  OR with_check ~ 'profiles\.role|profiles\.is_admin|tenant_memberships\.role');
-- Expected: 0

-- Gate 4: 0 active protected functions contain a direct legacy role check
SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
WHERE n.nspname='public' AND p.prokind='f' AND p.prosecdef=true
AND (p.prosrc ~ 'profiles\.role|profiles\.is_admin|tenant_memberships\.role');
-- Expected: 0
```

Gates 5-7 (Edge Functions, frontend, route grants) require code-level grep verification.
