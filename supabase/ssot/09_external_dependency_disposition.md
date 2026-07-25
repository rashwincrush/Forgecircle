# Phase 0B — External Dependency Disposition Inventory

**Generated:** 2026-07-26 (live DB + code audit)
**Purpose:** Per-object dispositions for auth triggers, storage policies, realtime publications, cron jobs, and Edge Functions

## 1. Auth trigger (1 — must rebuild AND rebind in target)

**Correction per Ashwin's audit:** PostgreSQL triggers store the target function by **object identity/OID**, not by name resolution. The existing trigger `auth.users.on_auth_user_created` is bound to function OID 18438 (`public.ensure_profile_for_new_user`). After the schema rename, this OID will still point to the OLD function in what is now `public_legacy`. The trigger will NOT automatically rebind to the new function.

| # | Trigger | Table | Event | Function | Function OID | Function SD | search_path | Disposition |
|---|---|---|---|---|---|---|---|---|
| 1 | `on_auth_user_created` | `auth.users` | AFTER INSERT | `ensure_profile_for_new_user()` | 18438 | Yes | `public, pg_temp` | **REBUILD + REBIND** |

**Cutover sequence (corrected):**
1. Build `ensure_profile_for_new_user()` in `forgecircle_ssot` during Phase B with `search_path = forgecircle_ssot, pg_temp`
2. At cutover, promote `forgecircle_ssot` to `public` (the old `public` becomes `public_legacy`)
3. **Explicitly rebind the trigger** to the new function:
```sql
-- In the cutover transaction, AFTER the schema rename:
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.ensure_profile_for_new_user();
```
4. Verify the trigger is bound to the NEW function OID:
```sql
SELECT t.tgname, t.tgfoid, p.proname, n.nspname AS func_schema
FROM pg_trigger t
JOIN pg_proc p ON t.tgfoid = p.oid
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE t.tgname = 'on_auth_user_created';
-- Expected: func_schema = 'public' (the promoted schema, NOT public_legacy)
```
5. Create a test auth user and verify the profile/membership creation path works

**Rollback sequence (corrected):**
1. Rebind the trigger back to the old function:
```sql
-- In the rollback transaction, AFTER restoring public_legacy as public:
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.ensure_profile_for_new_user();
```
2. Verify the trigger is bound to the restored function
3. Verify new user signup works

## 2. Storage policies (73 total, 1 must rewrite)

| # | Bucket/Table | Policy | Legacy check | Disposition |
|---|---|---|---|---|
| 1 | `storage.buckets` | `buckets_admin_write` | `profiles.role IN ('admin','super_admin')` | **REWRITE** → `is_platform_admin(auth.uid())` |
| 2-73 | (72 other storage policies) | Various | No legacy auth | **M-ASIS** |

**Action:** Rewrite `buckets_admin_write` policy in Phase B. The remaining 72 storage policies migrate as-is.

## 3. Realtime publication (14 tables — must recreate at cutover)

| # | Table | Disposition |
|---|---|---|
| 1 | `connections` | M — recreate in publication after promotion |
| 2 | `dm_messages` | M — recreate |
| 3 | `dm_participants` | M — recreate |
| 4 | `dm_threads` | M — recreate |
| 5 | `event_attendees` | M — recreate |
| 6 | `event_rsvps` | M — recreate |
| 7 | `events` | M — recreate |
| 8 | `group_comments` | M — recreate |
| 9 | `group_members` | M — recreate |
| 10 | `job_bookmarks` | M — recreate |
| 11 | `jobs` | M — recreate |
| 12 | `mentorship_messages` | M — recreate |
| 13 | `notifications` | M — recreate |
| 14 | `profiles` | M — recreate |

**Action:** Capture exact publication membership during Phase C rehearsal. Recreate at cutover using the rehearsal-generated manifest (per corrected runbook Section 7b).

## 4. Cron jobs (26 active — 20 reference public.* functions, 6 call Edge Functions)

### Cron jobs referencing `public.*` functions (20 — verify after cutover)

| # | Job ID | Schedule | Command | Disposition |
|---|---|---|---|---|
| 1 | 17 | `0 2 * * *` | `SELECT public.cleanup_payment_rate_limits(7);` | M-ASIS (function rebuilt in target, search_path updated) |
| 2 | 18 | `0 2 * * *` | `SELECT public.delete_expired_archived_groups();` | M-ASIS |
| 3 | 19 | `0 8 * * *` | `SELECT public.send_archive_expiry_warnings();` | M-ASIS |
| 4 | 21 | `0 3 * * *` | `SELECT public.purge_old_logs(7)` | M-ASIS |
| 5 | 23 | `0 0 * * 0` | `SELECT public.purge_expired_job_data_monitored()` | M-ASIS |
| 6 | 25 | `0 2 * * *` | `SELECT public.cleanup_old_digests()` | M-ASIS |
| 7 | 28 | `*/5 * * * *` | `SELECT public.process_notification_digests(100)` | M-ASIS |
| 8 | 29 | `*/15 * * * *` | `SELECT public.process_notification_digests(100)` | M-ASIS |
| 9 | 33 | `0 * * * *` | `SELECT public.auto_close_expired_drives()` | M-ASIS |
| 10 | 34 | `0 * * * *` | `SELECT public.auto_expire_offers()` | M-ASIS |
| 11 | 35 | `0 3 * * 0` | `SELECT public.expire_stale_event_payments(7);` | M-ASIS |
| 12 | 40 | `30 3 * * *` | `SELECT public.check_job_deadlines();` | M-ASIS |
| 13 | 42 | `0 4 * * 1` | `SELECT public.check_reunion_reminders();` | M-ASIS |
| 14 | 43 | `0 2 * * *` | `SELECT * FROM public.enforce_retention_policies()` | M-ASIS |
| 15 | 44 | `0 3 * * *` | `SELECT public.cleanup_expired_revoked_sessions()` | M-ASIS |
| 16 | 45 | `*/5 * * * *` | `SELECT 1 FROM public.detect_security_anomalies()` | M-ASIS |
| 17 | 47 | `0 4 * * *` | `SELECT public.enforce_retention_policies()` | M-ASIS |
| 18 | 48 | `0 3 * * *` | `SELECT public.cleanup_expired_revoked_sessions(); SELECT public.cleanup_expired_data_exports();` | M-ASIS |
| 19 | 49 | `*/15 * * * *` | `SELECT public.auto_create_incidents_from_anomalies();` | M-ASIS |
| 20 | 50 | `0 9 * * *` | `SELECT public.check_dpdp_grievance_sla();` | M-ASIS |
| 21 | 51 | `0 3 * * *` | `SELECT public.enforce_data_retention();` | M-ASIS |

**Action:** These cron jobs use schema-qualified `public.*` calls. After promotion, `public` is the new schema, so the calls resolve correctly. The functions themselves must be rebuilt in `forgecircle_ssot` with correct search_path, then updated at cutover. No cron job changes needed.

### Cron jobs calling Edge Functions via HTTP (6 — no schema reference)

| # | Job ID | Schedule | Edge Function | Disposition |
|---|---|---|---|---|
| 1 | 12 | `0 3 * * *` | `graduation-transition-agent` | M-ASIS (no schema reference) |
| 2 | 14 | `30 3 * * 0` | `send-weekly-digest` | M-ASIS |
| 3 | 15 | `0 * * * *` | `send-event-reminders` | M-ASIS |
| 4 | 16 | `*/2 * * * *` | `email-worker` | M-ASIS |
| 5 | 46 | `0 2 * * *` | `storage-backup` | M-ASIS |

**Action:** No changes needed. These call Edge Functions via HTTP, not DB schema.

## 5. Edge Functions (31 in repo — 15 have legacy auth references)

### Edge Functions with legacy auth (15 — must rewrite)

| # | Function | Legacy auth pattern | Disposition |
|---|---|---|---|
| 1 | `admin-invite-user` | `callerProfile.role !== 'admin' && callerProfile.role !== 'super_admin'` (9 refs) + `tenant_memberships.role` check | **REWRITE** — use `is_platform_admin()` or `is_tenant_admin()` RPC |
| 2 | `founder-roleplay-swap` | `callerProfile.role !== 'super_admin'` (9 refs) | **REWRITE** — use `is_platform_admin()` RPC |
| 3 | `configure-smtp` | `ALLOWED_ROLES = ['admin', 'super_admin']` (2 refs) | **REWRITE** — use `is_platform_admin()` RPC |
| 4 | `send-resend-email` | `ALLOWED_ROLES = ['admin', 'super_admin']` (2 refs) | **REWRITE** — use `is_platform_admin()` RPC |
| 5 | `security-alert` | `['admin', 'super_admin'].includes(profile.role)` (2 refs) | **REWRITE** — use `is_admin_like()` RPC |
| 6 | `send-whatsapp-notification` | `['admin', 'super_admin'].includes(senderRole)` (3 refs) | **REWRITE** — use `is_admin_like()` RPC |
| 7 | `ai-job-post-assistant` | `allowedRoles = ['employer', 'admin', 'super_admin']` + `profile.is_admin` (2 refs) | **REWRITE** — use `has_tenant_permission()` RPC |
| 8 | `send-templated-email` | `callerProfile.role !== 'admin' && callerProfile.role !== 'super_admin'` (1 ref) | **REWRITE** — use `is_platform_admin()` RPC |
| 9 | `admin-narrative` | `profile.role !== 'admin' && profile.role !== 'super_admin'` (1 ref) | **REWRITE** — use `is_admin_like()` RPC |
| 10 | `storage-backup` | `['admin', 'super_admin'].includes(profile.role)` (1 ref) | **REWRITE** — use `is_platform_admin()` RPC |
| 11 | `google-calendar-integration` | `callerProfile?.role === 'admin' || callerProfile?.role === 'super_admin'` (1 ref) | **REWRITE** — use `is_admin_like()` RPC |
| 12 | `send-job-notification` | `callerProfile?.role === 'admin' || callerProfile?.role === 'super_admin'` (1 ref) | **REWRITE** — use `is_admin_like()` RPC |
| 13 | `send-mentorship-notification` | `callerProfile?.role === 'admin' || callerProfile?.role === 'super_admin'` (1 ref) | **REWRITE** — use `is_admin_like()` RPC |
| 14 | `send-event-broadcast` | `profile?.role === 'admin' || profile?.role === 'super_admin'` (1 ref) | **REWRITE** — use `is_admin_like()` RPC |
| 15 | `send-external-notification` | `callerRole === 'admin' || callerRole === 'super_admin'` (1 ref) | **REWRITE** — use `is_admin_like()` RPC |

### Edge Functions without legacy auth (16 — migrate as-is)

| # | Function | Auth pattern | Disposition |
|---|---|---|---|
| 1 | `email-unsubscribe` | Token-based (no role check) | M-ASIS |
| 2 | `email-webhook` | Webhook signature (service role) | M-ASIS |
| 3 | `email-worker` | Service role (processes queue) | M-ASIS |
| 4 | `find-mentor-match` | Service role | M-ASIS |
| 5 | `generate-alert-suggestions` | Service role | M-ASIS |
| 6 | `generate-profile` | Service role / user-scoped | M-ASIS |
| 7 | `graduation-transition-agent` | Service role | M-ASIS |
| 8 | `import-processor` | Service role | M-ASIS |
| 9 | `process-email-action` | Token-based | M-ASIS |
| 10 | `send-event-reminders` | Service role | M-ASIS |
| 11 | `smart-digest-summary` | Service role | M-ASIS |
| 12 | `tone-rewrite` | User-scoped (no role check) | M-ASIS |
| 13 | `whatsapp-webhook` | Webhook signature | M-ASIS |
| 14 | `set-role` | Calls `set_own_role()` RPC (which writes `profiles.role`) — only allows `alumni`/`student`/`employer` | **REWRITE** — `set_own_role()` must be rewritten to set `tenant_memberships.tenant_role` instead of `profiles.role` |
| 15 | `_shared` | Shared utilities (imported by others) | M-ASIS |
| 16 | `deno.json` / `deno.lock` | Config files (not functions) | N/A |

**Priority audit target:** `set-role` Edge Function — not caught by the grep (may use different auth pattern). Must be reviewed manually to determine if it writes to `profiles.role` directly.

## Summary

| External dependency | Total | Must rewrite | Migrate as-is |
|---|---|---|---|
| Auth triggers | 1 | 1 (rebuild in target) | 0 |
| Storage policies | 73 | 1 | 72 |
| Realtime publication members | 14 | 0 (recreate at cutover) | 14 |
| Cron jobs | 26 | 0 (functions rebuilt, cron unchanged) | 26 |
| Edge Functions | 31 | 16 | 15 |
| **Total** | **145** | **18** | **127** |

**Note:** The Edge Function count is reconciled in `13_edge_function_reconciliation.md`. The 16 rewrite-required Edge Functions include `set-role` which calls `set_own_role()` (a database function that writes `profiles.role`). See the reconciliation document for the authoritative list.
