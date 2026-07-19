# V2 Founder Mapping Decisions

**Date:** 2026-07-19  
**Scope:** Stages 7–16 tenant reconstruction  
**Councils:** DatabaseDataCouncil, BackendAPICouncil, FrontendCouncil, ParallelAuditCouncil  
**Personas:** AuditOrchestrator, DatabaseRLS, MigrationPlanner, ERPDataMigrationEngineer, FounderCEO, FounderCTO  

---

## Evidence Base

All decisions below are based on a direct comparison of:

- **Source:** `forgecircle_live` on `127.0.0.1:54322`
- **Target:** `postgres` (V2 blueprint) on `127.0.0.1:54322`
- **V2 blueprints:** `supabase/schema_blueprints/forgecircle_v2/*.sql`
- **Migration stubs:** `supabase/schema_blueprints/forgecircle_v2/migration_stubs/*.sql`

Key finding up front: `forgecircle_live` is **not a populated production dump**. Core tables (`profiles`, `companies`, `tenants`, `tenant_memberships`, `events`, `jobs`, `group_posts`, `notifications`, `conversations`, `messages`, etc.) contain **0 rows**. Only a handful of satellite/audit tables have any rows, and most of those are orphans. This means the migration is currently a **schema-alignment and code-alignment exercise** with no meaningful data to move. Any future populated dump must be re-audited against this decision log.

---

## 1. Events Source

| Item | Finding |
|------|---------|
| Live source table | `events` — **does not exist** in `forgecircle_live` |
| Live child tables | `event_attendees` (0 rows), `event_rsvps` (0 rows), `event_payment_records` (0 rows), `event_payment_settings` (0 rows), `event_stats` (1 row) |
| V2 target table | `events` exists with columns: `id`, `tenant_id`, `title`, `description`, `starts_at`, `ends_at`, `created_by`, `created_at`, `updated_at`, `visibility` |
| V2 child tables | `event_attendees`, `event_rsvps`, `event_payment_records`, `event_payment_settings`, `event_feedback`, `event_groups` |
| Row counts live/V2 | `events`: live missing / V2 2 seed rows; children all 0 except `event_stats` 1 live orphan |

**Decision:**
- There is **no live parent source** for events.
- V2 `events` seed rows (2) are the starting source of truth.
- The 1 live `event_stats` row references a non-existent `event_id`. It is an **orphan** and must be quarantined in `migration_failed_rows` (or equivalent) with reason `missing parent events table`.
- If a future dump contains an `events` table, re-run this comparison and migrate live `events` -> V2 `events` by matching `id`.
- `event_attendees` and `event_rsvps` are both child tables; live has both. V2 has both. Decision: migrate `event_attendees` -> `event_attendees`, `event_rsvps` -> `event_rsvps`. Live `event_rsvps` columns (`attendance_status`, `wants_to_volunteer`) map to V2 `event_rsvps`. Live `event_attendees` columns (`attendee_id`, `is_waitlisted`, reminder flags) map to V2 `event_attendees`.

**Open question:** Should `event_stats` (1 orphan row) be dropped or retained in an archive? Decision: archive.

---

## 2. Jobs / Job Applications Source

| Item | Finding |
|------|---------|
| Live source table | `jobs` — **does not exist** in `forgecircle_live` |
| Live child tables | `job_alert_matches` (0), `job_application_audit` (0), `job_bookmarks` (0), `job_offer_responses` (0), `offer_letters` (0) |
| V2 target table | `jobs` exists with columns including `tenant_id`, `company_id`, `title`, `status`, `created_by`, `description`, `location`, `job_type`, `salary_min/max`, `currency`, `placement_drive_id`, `opens_at`, `closes_at`, `published_at` |
| V2 child tables | `job_applications`, `job_offer_responses`, `job_bookmarks`, `job_alert_matches` |
| Row counts | `jobs`: live missing / V2 2 seed rows; children all 0 |

**Decision:**
- No live `jobs` parent table. V2 `jobs` seed rows are the starting source of truth.
- `offer_letters` exists only in live; V2 does **not** have `offer_letters`. Decision: **archive** live `offer_letters` (0 rows) and map its columns into `job_offer_responses` if a future dump requires it, or create a new V2 `offer_letters` table if product needs it. For now: archive.
- `job_application_audit` (live) has no V2 equivalent. V2 has `job_applications` but no audit-only table. Decision: append audit rows as `audit_events` (module `jobs`, event type `application_status_changed`) with `old_status`/`new_status` in `metadata`.
- `job_offer_responses` maps 1:1 to V2 `job_offer_responses`.
- `job_bookmarks` and `job_alert_matches` map 1:1.

---

## 3. Group Posts Source

| Item | Finding |
|------|---------|
| Live source table | `group_posts` — **does not exist** in `forgecircle_live` |
| Live related tables | `group_comments` (0), `group_polls` (0), `group_poll_options` (0), `group_poll_votes` (0), `group_post_reactions` (0), `group_documents` (0), `group_resources` (0), `group_invitations` (0), `group_members` (0), `groups` — also **does not exist** |
| V2 target tables | `groups`, `group_posts`, `group_comments`, `group_polls`, `group_poll_options`, `group_poll_votes`, `group_post_reactions`, `group_documents`, `group_resources`, `group_invitations`, `group_members` |
| Row counts | All group/post tables: live 0 (or missing) / V2 0 |

**Decision:**
- No live `groups` or `group_posts` parent tables. V2 `groups`/`group_posts` are empty and will be populated by the app after cutover.
- All live group child tables are empty; nothing to migrate.
- If future dump contains `groups`, map `group_id` -> V2 `groups.id` and `group_posts` -> V2 `group_posts`.
- Note: live `networking_groups`/`networking_group_members` exist. V2 has `groups`/`group_memberships`. Decision: merge `networking_groups` -> `groups` (if data appears) and `networking_group_members` -> `group_memberships`.

---

## 4. Notifications Source

| Item | Finding |
|------|---------|
| Live source table | `notifications` — **does not exist** in `forgecircle_live` |
| Live related tables | `notification_events` (0), `notification_digests` (0), `notification_digest_queue` (0), `notification_delivery_log` (0), `notification_preferences` (0), `notification_provider_configs` (0) |
| V2 target table | `notifications` exists with `channel` (`notification_channel_enum`: `in_app`, `email`, `sms`, `push`) and `status` (`notification_status_enum`) |
| Row counts | `notifications`: live missing / V2 2 seed rows; children all 0 |

**Decision:**
- No live `notifications` parent table. V2 `notifications` seed rows are source of truth.
- `notification_events` (live) maps to V2 `notification_events` if it appears. The live `event_type`/`module` columns are enums; V2 `notification_events` has `event_type` and `module` as `USER-DEFINED` enums. Need cast using expanded V2 enum if data appears.
- `notification_preferences` (live) maps to V2 `notification_preferences` (live has `email_enabled`, `push_enabled`, etc., V2 has similar structure). Note: live `tenant_id` nullable; V2 requires `tenant_id` not null. Add default tenant for nulls.
- `notification_digest_queue` (live) has `severity` enum; V2 `notification_digest_queue` has `severity` text? Check and align. If mismatch, cast or alter V2 type.

---

## 5. Messaging / Conversations Source

| Item | Finding |
|------|---------|
| Live tables | `conversations` (0), `messages` (0), `conversation_participants`? not present? `dm_threads` (0), `dm_messages` (0), `dm_participants` (0) |
| V2 tables | `conversations`, `messages`, `conversation_participants`, `dm_threads`, `dm_messages`, `dm_participants` |
| Migration stub | `messaging_notifications_imports.sql` maps `dm_threads` -> `conversations`, `dm_messages` -> `messages`, `dm_participants` -> `conversation_participants` |

**Decision:**
- Since all source tables are empty, the canonical source for V2 is the **V2 seed data** and the stub's mapping is accepted as the future mapping.
- V2 intentionally has both `conversations`/`messages` (unified public API) and `dm_threads`/`dm_messages` (legacy names). The migration stub renames `dm_*` to the new canonical tables.
- Live `conversations` has `participant_1`, `participant_2`, `mentorship_relationship_id`; V2 `conversations` has `created_by`, `title`, `type`. If live `conversations` ever has data, the mentorship-specific rows should migrate to a future `mentorship_conversations` table or be normalized into `conversation_participants`; do **not** blindly map `participant_1` to `created_by`.
- `conversation_participants` should be rebuilt from `dm_participants` (or live equivalent) with `gen_random_uuid()` and `ON CONFLICT (conversation_id, user_id)`.

---

## 6. Old `admin` / `super_admin` Role Mapping

| Item | Finding |
|------|---------|
| Live `profiles` columns | `role` (USER-DEFINED), `account_type` (text), `primary_role` (text) |
| Live `profiles.role` distinct values | **0 rows** in `forgecircle_live` |
| V2 role model | `tenant_memberships.role` (`tenant_role_enum`), `platform_memberships.role` (`platform_role_enum`) |
| V2 platform roles | `platform_owner`, `platform_admin`, `implementation_admin`, `support_admin`, `billing_admin`, `auditor` |
| V2 tenant roles | `tenant_owner`, `tenant_admin`, `placement_admin`, `placement_officer`, `alumni_admin`, `content_moderator`, `employer`, `mentor`, `alumni`, `student`, `member` |

**Decision:**
- V2 role model is the source of truth. Live `profiles.role`/`account_type`/`primary_role` are deprecated.
- Mapping table for live `profiles.role` -> V2:

| Live `role` | V2 mapping |
|-------------|------------|
| `super_admin` | `platform_memberships.role = 'platform_owner'` (or `platform_admin` if not the sole owner) |
| `admin` | `platform_memberships.role = 'platform_admin'` if platform-wide; otherwise `tenant_memberships.role = 'tenant_admin'` |
| `placement_officer` | `tenant_memberships.role = 'placement_officer'` |
| `alumni` | `tenant_memberships.role = 'alumni'` |
| `student` | `tenant_memberships.role = 'student'` |
| `member` | `tenant_memberships.role = 'member'` |
| `mentor` | `tenant_memberships.role = 'mentor'` |
| `employer` | `tenant_memberships.role = 'employer'` |

- A user can hold one platform role and one tenant role per tenant. If live has multiple roles, create one `platform_memberships` row and one `tenant_memberships` row per tenant.
- Live `tenant_memberships` (0 rows) has `role text` not an enum; if it ever has data, cast/map to `tenant_role_enum`.

---

## 7. Module Defaults Per Tenant

| Item | Finding |
|------|---------|
| Live module tables | `feature_catalog` (0), `tenant_entitlements` (0), `tenant_feature_flags` (0), `feature_role_permissions` (0) |
| V2 module model | `module_catalog` (9 seeded modules), `tenant_module_entitlements` (18 rows, 2 tenants × 9 modules), `feature_catalog` (0), `feature_role_permissions` (0) |
| V2 module keys | `alumni_directory`, `groups`, `events`, `jobs`, `mentorship`, `messaging`, `notifications`, `imports`, `audit_support` |
| V2 `tenant_module_entitlements` seed | Tenant A: all modules enabled. Tenant B: `alumni_directory`, `groups`, `events`, `jobs`, `notifications`, `audit_support` enabled; `mentorship`, `messaging`, `imports` disabled. |

**Decision:**
- V2 `module_catalog` and `tenant_module_entitlements` are the source of truth.
- Live `feature_catalog`/`tenant_feature_flags` are legacy and empty. If populated later, map `feature_catalog.feature_key` -> `module_catalog.module_key` and `tenant_feature_flags.enabled` -> `tenant_module_entitlements.is_enabled`.
- Default entitlement for new tenants in V2: enable `alumni_directory`, `groups`, `events`, `jobs`, `notifications`, `audit_support`; disable `mentorship`, `messaging`, `imports` until explicitly configured (same as Tenant B seed).
- `feature_role_permissions` should be rebuilt on top of V2 `feature_role_permissions` using `tenant_role_enum` and `platform_role_enum` once the feature matrix is defined.

---

## 8. Drop / Archive / Merge List

### Live tables with no V2 equivalent (to archive)

| Live table | Reason | Action |
|------------|--------|--------|
| `offer_letters` | No V2 `offer_letters` table; fields could belong to `job_offer_responses` or a new table | Archive |
| `job_application_audit` | V2 uses `audit_events` for audit trail | Migrate rows to `audit_events` if data exists |
| `job_portal_audit_log` | V2 uses `audit_events` | Migrate rows to `audit_events` if data exists |
| `group_rate_limits` | V2 uses `rate_limit_buckets` / `user_rate_limits` generic tables | Archive |
| `notification_provider_configs` | V2 may not need per-provider configs; if needed, migrate to `tenant_customizations` | Review in Stage 12 |
| `event_stats` (1 orphan row) | Parent `events` missing | Quarantine |
| Archive schema tables (`backup_bad_conversations_*`, `bookmarked_jobs_legacy_do_not_use`) | Explicitly legacy | Retain in archive schema, do not migrate |

### Live tables to merge into V2 equivalents

| Live table | V2 target | Notes |
|------------|-----------|-------|
| `dm_threads` | `conversations` | Stub already maps; prefer `dm_threads` over `conversations` as canonical source |
| `dm_messages` | `messages` | Stub already maps |
| `dm_participants` | `conversation_participants` | Stub maps with `gen_random_uuid()` |
| `networking_groups` | `groups` | If data appears |
| `networking_group_members` | `group_memberships` | If data appears |

### Live tables missing in V2 (orphan children, no parent)

| Live table | Issue | Action |
|------------|-------|--------|
| `event_attendees` / `event_rsvps` | Parent `events` missing | Quarantine any future rows until parent available |
| `event_payment_records` / `event_payment_settings` | Parent `events` missing | Quarantine |
| `group_comments` / `group_post_reactions` / `group_poll*` / `group_documents` / `group_resources` | Parent `group_posts` and `groups` missing | Quarantine if data appears |
| `job_alert_matches` / `job_bookmarks` / `job_offer_responses` / `job_application_audit` | Parent `jobs` missing | Quarantine if data appears |
| `notification_delivery_log` / `notification_digests` / `notification_digest_queue` / `notification_events` / `notification_preferences` | Parent `notifications` missing | Quarantine if data appears |

---

## 9. Open Decisions / Owner Sign-Off Required

| # | Question | Proposed Default | Needs Owner? |
|---|----------|------------------|--------------|
| 1 | What to do with `offer_letters` table? | Archive; create V2 `offer_letters` later if needed | Yes — Ashwin |
| 2 | Should `event_stats` orphan row be retained? | Archive as `migration_failed_rows` | Yes — Ashwin |
| 3 | Should `notification_provider_configs` migrate or be dropped? | Drop; provider config goes in `tenant_customizations` | Yes — Ashwin |
| 4 | Default module entitlements for new tenants | Match Tenant B seed (disable mentorship/messaging/imports by default) | No — V2 seed is source of truth |
| 5 | Live `conversations` vs `dm_threads` if both have data in future? | Use `dm_threads` as canonical; reconcile `conversations` via `conversation_participants` | Yes — Ashwin |

---

## 10. Anti-Hallucination / Evidence Check

| Claim | Evidence |
|-------|----------|
| `events`, `jobs`, `group_posts`, `notifications` missing in live | `information_schema.tables` query in `forgecircle_live` returned 0 matches for these names across all schemas |
| Core live tables are empty | `SELECT COUNT(*)` queries returned 0 for `profiles`, `companies`, `events`, `jobs`, `group_posts`, `notifications`, `conversations`, `messages`, `dm_threads`, etc. |
| V2 has seed data for tenants/modules | `module_catalog` has 9 rows, `tenant_module_entitlements` has 18 rows, `tenants` has 2 rows |
| V2 role enums are defined | `pg_type` query shows `tenant_role_enum` and `platform_role_enum` with full label lists |
| `feature_catalog` is empty in V2 | `SELECT COUNT(*) FROM feature_catalog` returned 0 |
| Live `profiles.role` is empty | `SELECT DISTINCT role FROM profiles` returned 0 rows |

---

## 11. Scope-Creep Gate

| Boundary | Ruling |
|----------|--------|
| Rebuild the legacy `offer_letters` feature in V2 now | Out of scope for tenant reconstruction; can be added post-pilot |
| Migrate historical `job_application_audit` rows into `audit_events` | In scope only if non-zero rows appear in Stage 9 rehearsal |
| Rename `module_catalog` to `feature_catalog` | Out of scope; V2 naming is source of truth |
| Add new modules beyond the 9 seeded | Out of scope unless required for pilot launch |

---

## 12. Next Step

Proceed to **Stage 8 — Final Migration SQL Pack**. Use this decision log to remove all `TODO`/`guess` comments from migration stubs, add explicit `CASE` casts and row-count checks, and implement the failed-row quarantine and orphan-row report.
