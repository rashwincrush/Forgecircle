# CIRCLE-23 Notifications Module Verification Report

**Project:** ForgeCircle  
**Module:** Notifications (`apps/web/src/features/notifications/manifest.json`)  
**Local DB:** `postgresql://postgres:postgres@127.0.0.1:54322/postgres`  
**Status:** `complete`  

---

## 1. RPC Verification

Queried `pg_proc` for the 6 expected RPCs:

| RPC | Initial state | Final state |
|---|---|---|
| `get_notifications_paginated` | Present | Present |
| `mark_notification_read` | Present | Present |
| `mark_notification_unread` | Present | Present |
| `mark_all_notifications_read` | Present | Present |
| `get_unread_notification_count` | Present | Present |
| `get_admin_unread_count` | **Present but stubbed** (`SELECT 0::bigint`) | Replaced with working implementation |

Initial `pg_proc` listing (before fix):

```
get_admin_unread_count        | f
get_notifications_paginated   | f
get_unread_notification_count | f
mark_all_notifications_read   | f
mark_notification_read        | f
mark_notification_unread      | f
```

`get_admin_unread_count` existed only as a compatibility stub. It has been replaced.

---

## 2. Table / Column / RLS Verification

| Table | Initial state | Columns present | RLS enabled | Policies |
|---|---|---|---|---|
| `notifications` | Present | `id`, `tenant_id`, `user_id`, `channel`, `notification_type`, `title`, `body`, `payload`, `status`, `is_read`, `read_at`, `scheduled_at`, `sent_at`, `created_at`, `updated_at` | Yes | Present |
| `notification_preferences` | Present | `id`, `user_id`, `tenant_id`, `channel`, `notification_type`, `is_enabled`, `quiet_hours_start`, `quiet_hours_end`, `created_at`, `updated_at` | Yes | Present |
| `profiles` | Present | `id`, `tenant_id`, `email`, `full_name`, `role`, `is_active`, `is_approved`, ... (87 columns) | Yes | Present |
| `admin_notifications` | **Missing** | n/a | n/a | n/a |

After fix `admin_notifications` exists with:

- `id` (uuid PK)
- `created_at`, `updated_at`
- `recipient_id` (uuid, indexed by `idx_admin_notifications_recipient_id`)
- `notification_type`, `entity_type`, `entity_id`, `message`, `created_by`
- `is_read`, `tenant_id`
- RLS enabled with 4 policies (`SELECT`, `INSERT`, `UPDATE`, `DELETE`) allowing admin/super_admin access.

`admin_bell_notifications` view (missing before) was also created to expose admin-audience rows from `public.notifications` (`payload ->> 'audience' = 'admin'`) for the current admin user.

---

## 3. Changes Made

Applied SQL fix script:

- **File:** `supabase/scripts/local_fix_circle23_notifications.sql`
- **Applied via:** `psql ... -1 -f supabase/scripts/local_fix_circle23_notifications.sql`

Summary of changes:

1. Inserted `smart_digest_enabled = true` into `feature_flags` (was missing); ensured `notifications_enabled = true`.
2. Created `public.admin_notifications` table with `recipient_id`, primary key, and `idx_admin_notifications_recipient_id`.
3. Enabled RLS on `admin_notifications` and created 4 admin-only policies using `get_user_role((SELECT auth.uid() AS uid))` to satisfy the `auth_rls_initplan` health check.
4. Created `public.admin_bell_notifications` view (`security_invoker = on`) mapping `notifications` columns to the bell shape (`recipient_id`, `type`, `message`, `metadata`, `severity`, `entity_type`, `entity_id`, `action_required`) and filtering to admin-audience notifications for the current admin user.
5. Replaced the stub `get_admin_unread_count()` with a `SECURITY DEFINER` PL/pgSQL function that:
   - Validates `auth.uid()` is an admin/super_admin via `get_user_role`.
   - Counts unread rows from `admin_bell_notifications` for the current user.
   - Uses `search_path = 'public', 'pg_temp'`.
   - Revokes from `PUBLIC` and `anon`, grants `EXECUTE` to `authenticated` and `service_role`.
6. Granted `SELECT` on `admin_bell_notifications` to `authenticated` and `service_role`.
7. Granted `SELECT/INSERT/UPDATE/DELETE` on `admin_notifications` to `authenticated` and `service_role`.

Verification after apply:

- `SELECT public.get_admin_unread_count()` returns `1` when an admin has an unread admin-audience notification.
- Same call returns `0` for a non-admin user or when no unread admin notifications exist.
- `SELECT * FROM public.admin_bell_notifications` works under `SET ROLE authenticated` for an admin user.

---
## 4. Health Check Results

Ran `supabase/scripts/db_health_check.sql` via psql after applying the fix:

```
             check_name             | expected | actual | status
------------------------------------+----------+--------+--------
 anon_executable_non_sd             |        0 |      0 | PASS
 anon_executable_sd                 |        0 |      0 | PASS
 auth_rls_initplan                  |        0 |      0 | PASS
 duplicate_index                    |        0 |      0 | PASS
 for_all_missing_using              |        0 |      0 | PASS
 multiple_permissive                |       73 |      8 | PASS
 no_primary_key                     |        0 |      0 | PASS
 placement_officer_in_is_admin_like |        1 |      1 | PASS
 rls_enabled_no_policy              |        0 |      0 | PASS
 unindexed_fk                       |        0 |      0 | PASS
```

All 10 health-check gates pass.

---

## 5. Missing Items

None of the CIRCLE-23 manifest requirements are missing after this fix.

- All 6 expected RPCs exist and `get_admin_unread_count` is functional.
- All 4 expected tables exist (`notifications`, `notification_preferences`, `admin_notifications`, `profiles`).
- `admin_notifications` has the required `recipient_id` column and index.
- RLS is enabled and policies exist for the notification/admin-notification tables.
- Feature flags `notifications_enabled` (true) and `smart_digest_enabled` (true) exist.

---

## 6. Observations / Follow-ups

- The `notifications` table uses `user_id` / `body` / `payload` instead of the `recipient_id` / `message` / `metadata` / `link` shape assumed by `supabase/main_schema.sql`. The existing RPCs (`get_notifications_paginated`, `mark_*`, `get_unread_notification_count`) correctly alias/map these columns, so the read/write paths function. However, the realtime subscriptions in `apps/web/src/api/notifications.ts` filter on `recipient_id=eq.${userId}` on the `notifications` table; `recipient_id` is not a physical column, so those subscriptions may not work. This was not in scope of the CIRCLE-23 manifest/fix list and was left unchanged.
- A legacy/broken 6-argument `notify_user` overload exists in the database that references non-existent `recipient_id`, `type`, `message`, `link`, `metadata` columns. It is separate from the working 5-argument `notify_user` used by current code and was not modified.

---
