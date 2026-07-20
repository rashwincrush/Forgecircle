# CIRCLE-28 Support Module — Discovery Note

**Date:** 2026-07-21  
**Repo:** /Users/ashwin/Desktop/AI Projects/ForgeCircle  
**Local DB:** postgresql://postgres:postgres@127.0.0.1:54322/postgres  
**Canonical source:** supabase/main_schema.sql  

## 1. Manifest / bindings

- `apps/web/src/features/support/manifest.json` declares `support_assistant_enabled` with:
  - Tables: `support_tickets`, `support_ticket_messages`, `support_ticket_status_history`, `support_articles`, `support_search_logs`, `support_article_feedback`
  - RPCs: `create_support_ticket`, `list_my_support_tickets`, `get_support_ticket_detail`, `add_support_ticket_message`, `search_support_articles`, `record_support_search`, `admin_list_support_tickets`, `admin_update_support_ticket_status`, `admin_assign_support_ticket`
- `support_assistant_enabled` is `enabled = true` in `public.feature_flags`.

## 2. Frontend routes / components

- `/support/new` (`SupportRoutes.jsx` line 55) — `SupportTicketForm` (`apps/web/src/components/support/SupportTicketForm.js`) gated by `support_assistant_enabled` + `access:profile_settings`.
- `/admin/support` and `/admin/support/:ticketId` (`AdminRoutes.jsx` lines 147-148) gated by `support_assistant_enabled` + `super_admin` + `access:all`.
- `apps/web/src/api/support.js` calls all 9 RPCs with the exact canonical parameter names and allowed value lists (e.g. `ticket_type`, `severity`, `status` values match canonical).
- `AdminSupportQueue` expects fields: `ticket_number`, `status`, `severity`, `module`, `subject`, `id`.
- `AdminSupportTicketDetail` expects `ticket.*` to expose `user_id`, `ticket_type`, `severity`, `status`, `subject`, `description`, `page`, `module`, `diagnostics`, `screenshot_path`, `created_at`, `updated_at`, `assigned_to`, `resolution_reason`, `admin_notes` and a `messages` array with `sender_role`, `is_internal`, `body`, `created_at`, `attachment_paths`.

## 3. Local schema (V2) vs canonical

### `public.support_tickets`

| Local column | Canonical equivalent | Notes |
|---|---|---|
| `requester_id` | `user_id` | uuid, FK to `profiles` |
| `assignee_id` | `assigned_to` | uuid, FK to `profiles` |
| `status` (`support_ticket_status_enum`) | `status` text | Local enum = `{open,pending,resolved,closed}`; canonical allows `{open,in_progress,waiting_user,resolved,closed,spam}` |
| `priority` (`support_ticket_priority_enum`) | `severity` text | Local enum = `{low,medium,high,critical}`; canonical text same values |
| `category` | `ticket_type` | Local value `'general'` exists and is not in canonical allowed list |
| `source` | — | Local default `'app'`; canonical adds separate `module` |
| — | `page` | Missing locally |
| — | `ticket_number` | Missing locally |
| — | `role_at_creation` | Missing locally |
| — | `screenshot_path` | Missing locally |
| — | `diagnostics` (`jsonb`) | Missing locally |
| — | `admin_notes` | Missing locally |
| — | `resolution_reason` | Missing locally |
| `resolved_at` | `resolved_at` | Present |
| `closed_at` | — | V2 extra |
| `tenant_id` | `tenant_id` | Present; canonical default tenantA uuid |

- Existing rows: 34 tickets, `category` in `('question','general')`, `status='open'`, `priority='medium'`.

### `public.support_ticket_messages`

| Local column | Canonical equivalent |
|---|---|
| `support_ticket_id` | `ticket_id` |
| `author_id` | `sender_id` |
| — | `sender_role` (`user`/`admin`/`system`) |
| `body` | `body` |
| `is_internal` | `is_internal` |
| — | `attachment_paths` (`text[]`) |
| `created_at` | `created_at` |
| `updated_at` | — (V2 extra) |

- Existing rows: 0.

## 4. Missing objects

- Tables missing locally: `support_ticket_status_history`, `support_articles`, `support_search_logs`, `support_article_feedback`.
- RPCs missing locally: `list_my_support_tickets`, `get_support_ticket_detail`, `add_support_ticket_message`, `search_support_articles`, `record_support_search`, `admin_update_support_ticket_status`, `admin_assign_support_ticket`.
- RPCs present but with wrong signatures / V2-only inserts: `create_support_ticket`, `admin_list_support_tickets`.

## 5. Canonical defects found in `supabase/main_schema.sql`

- `admin_list_support_tickets` filters `t.category = p_module` and `t.priority::text = p_severity` and `t.assignee_id = p_assigned_to` (V2 names) instead of canonical `module` / `severity` / `assigned_to`.
- `admin_update_support_ticket_status` sets `resolution_notes` which does not exist in the canonical table (should be `resolution_reason`).
- `admin_assign_support_ticket` updates `assigned_to` directly, but if the table stores assignment in `assignee_id` locally a trigger/bridge is needed.
- Canonical table definitions for new tables omit explicit `PRIMARY KEY` constraints; `db_health_check.sql` will fail `no_primary_key` unless added.

## 6. Local security helpers

- `is_platform_admin()` checks `public.platform_memberships` for `platform_owner`/`platform_admin`.
- `app_is_admin()` / `app_is_admin_of()` check `profiles.role IN ('admin','super_admin')`.
- `fc_is_fully_approved()` checks `approval_status='approved' OR is_approved=true`.
- `app_profile_is_deleted_or_inactive()` and `app_profile_is_rejected()` from the canonical `create_support_ticket` do **not** exist locally; must be inlined.
- Existing RLS policies on `support_tickets`/`support_ticket_messages` use V2 column names and `(SELECT auth.uid() AS uid)` safe pattern → `auth_rls_initplan` health check is satisfied.

## 7. Test accounts

- `acme.student@forgecircle.test` — role `student`, approved, default tenant `tenantA`.
- `platform.admin@forgecircle.test` — role `super_admin`, `platform_memberships.role = platform_admin`, approved, default tenant `tenantA`.
- E2E password loaded from `apps/web/.env.e2e.local` (`CANONICAL_TEST_PASSWORD`).

## 8. Health-check considerations

- Must add PKs/unique indexes to new tables to keep `no_primary_key` at 0.
- Must avoid creating multiple permissive policies for the same command on the same new table to keep `multiple_permissive <= 73`.
- New functions must `REVOKE ALL ... FROM PUBLIC, anon` and `GRANT ALL ... TO authenticated, service_role` to keep `anon_executable_*` at 0.
- `for_all_missing_using` requires any `FOR ALL` policy to have both `USING` and `WITH CHECK`.

## 9. P2/P3 gaps flagged

- Existing `support_tickets.status` includes legacy value `'pending'` not in canonical status set; UI label map has no `pending`.
- Existing `support_tickets.category='general'` is not in canonical `ticket_type` allowed list; needs migration to `'other'` for canonical compliance.
- `support_ticket_messages` has V2 `updated_at` column not present in canonical; harmless extra.
- `support_tickets.closed_at` is a V2 extra column; harmless.
- `support_access_sessions` table exists locally but is not in the CIRCLE-28 canonical scope; left untouched.
