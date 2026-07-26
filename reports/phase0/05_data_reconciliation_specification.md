# Phase 0.5 — Data Reconciliation Specification

## Version

- Date: 2026-07-26
- Project: PROJ-FORGECIRCLE
- Scope: dry-run migration `public` → `forge` for identity, membership, messaging, notifications, mentorship, global catalogs, imports, audit/support.
- Status: rehearsal specification; production migration will be derived from this after Phase 0 sign-off.

## 1. Scope and Exclusions

### In scope for this rehearsal

| Domain | Source tables | Target forge tables | Migration script |
|---|---|---|---|
| Core identity | `public.tenants`, `public.profiles`, `public.tenant_memberships` | `forge.tenants`, `forge.profiles`, `forge.tenant_memberships`, `forge.platform_memberships` | `supabase/scripts/rehearsal_public_to_forge_core.sql` |
| Messaging | `public.conversations`, `public.conversation_participants`, `public.dm_threads`, `public.dm_participants` | `forge.conversations`, `forge.conversation_participants`, `forge.dm_threads`, `forge.dm_participants` | `supabase/scripts/rehearsal_public_to_forge_modules_006_012.sql` |
| Notifications | `public.notifications` | `forge.notifications` | `supabase/scripts/rehearsal_public_to_forge_modules_006_012.sql` |
| Mentorship | `public.mentorship_requests`, `public.mentorship_relationships` | `forge.programs`, `forge.mentorship_programs`, `forge.mentorship_requests`, `forge.mentorships`, `forge.mentorship_relationships` | `supabase/scripts/rehearsal_public_to_forge_modules_006_012.sql` |
| Global catalogs | `public.degree_programs` | `forge.degrees`, `forge.degree_programs` | `supabase/scripts/rehearsal_public_to_forge_modules_006_012.sql` |

### Out of scope / no data in this rehearsal

| Domain | Source tables | Reason |
|---|---|---|
| Imports | `public.import_batches`, `public.import_batch_rows`, `public.csv_import_history` | 0 rows in local snapshot |
| Audit / support | `public.support_tickets`, `public.support_ticket_messages`, `public.admin_actions` | 0 rows in local snapshot |
| Groups / events / jobs | `public.groups`, `public.events`, `public.jobs`, etc. | Forge modules 003–005 incomplete; cannot migrate safely until base tables exist |

## 2. Reconciliation invariants

For every migrated table:

1. **Row count invariant**: `source_count - skipped_count = target_count` after migration, where `skipped_count` is documented.
2. **Primary-key coverage invariant**: every source row that is migrated is identifiable by its source `id` in the target.
3. **FK integrity invariant**: every migrated row's foreign-key values resolve to existing rows in `forge`.
4. **Tenant-scope invariant**: every migrated tenant-scoped row belongs to a `forge.tenants` row.
5. **Role-mapping invariant**: legacy `profiles.role` and `tenant_memberships.role` values map only to approved canonical roles; ambiguous values are routed to an exception queue.

## 3. Column transformation rules

### Core identity

| Source table | Source column | Target table | Target column | Transformation |
|---|---|---|---|---|
| `public.tenants` | `id` | `forge.tenants` | `id` | copy |
| `public.tenants` | `slug` | `forge.tenants` | `slug` | copy |
| `public.tenants` | `name` | `forge.tenants` | `legal_name`, `display_name` | copy to both |
| `public.tenants` | `is_active` | `forge.tenants` | `status` | `'active'` if true, `'suspended'` if false, cast to `forge.tenant_status_enum` |
| `public.tenants` | `domain` | `forge.tenants` | `primary_domain` | copy |
| `public.tenants` | `created_at`, `updated_at` | `forge.tenants` | `created_at`, `updated_at` | copy |
| `public.profiles` | `id` | `forge.profiles` | `id` | copy only if `id` exists in `auth.users` |
| `public.profiles` | `tenant_id` | `forge.profiles` | `tenant_id` | copy; missing tenants recovered as placeholder rows |
| `public.profiles` | `email`, `first_name`, `last_name`, `full_name`, `avatar_url`, etc. | `forge.profiles` | same | copy common columns |
| `public.profiles` | `role`, `is_admin` | — | — | **do not migrate**; authority moves to membership tables |
| `public.profiles` | `is_active`, `is_deleted`, `approval_status` | `forge.profiles` | `lifecycle_status` | `deleted` if `is_deleted`, `inactive` if not `is_active`, `pending`/`rejected` per `approval_status`, else `active` |
| `public.profiles` | `tenant_id` (default) | `forge.profiles` | `default_tenant_id` | prefer `public.tenant_memberships.is_default = true` tenant, else `profiles.tenant_id` |
| `public.tenant_memberships` | `tenant_id`, `user_id`, `role`, `is_active`, `is_default`, `created_at` | `forge.tenant_memberships` | `tenant_id`, `user_id`, `tenant_role`, `is_active`, `is_default`, `granted_at` | role mapped via `_role_map`; cast to `forge.tenant_role_enum` |
| `public.profiles` | `role = 'super_admin'` or `is_admin = true` | `forge.platform_memberships` | `user_id`, `platform_role` | insert `platform_admin` for each such profile with matching `auth.users` |

### Messaging

| Source table | Source column | Target table | Target column | Transformation |
|---|---|---|---|---|
| `public.conversations` | `id`, `tenant_id`, `created_at` | `forge.conversations` | same | copy; `type` default `'group'`; `title` generated from `Conversation <short id>`; `is_public` default `false`; `created_by` = `participant_1` if valid in `forge.profiles` |
| `public.conversation_participants` | `conversation_id`, `user_id`, `joined_at` | `forge.conversation_participants` | `conversation_id`, `user_id`, `created_at`, `updated_at` | `id` generated; `is_muted` default `false`; `last_read_at` null |
| `public.dm_threads` | `id`, `tenant_id`, `user_a`, `user_b`, `created_at` | `forge.dm_threads` | `id`, `tenant_id`, `created_by`, `created_at`, `updated_at` | `created_by` = `user_a` if valid in `forge.profiles` |
| `public.dm_participants` | `thread_id`, `user_id`, `joined_at` | `forge.dm_participants` | `dm_thread_id`, `user_id`, `created_at` | `id` generated |

### Notifications

| Source table | Source column | Target table | Target column | Transformation |
|---|---|---|---|---|
| `public.notifications` | `id`, `tenant_id`, `title`, `is_read`, `read_at`, `created_at`, `updated_at` | `forge.notifications` | same | copy |
| `public.notifications` | `recipient_id` | `forge.notifications` | `user_id` | use `recipient_id`; `user_id` in source is null in snapshot |
| `public.notifications` | `type` | `forge.notifications` | `notification_type` | copy text value |
| `public.notifications` | `message` | `forge.notifications` | `body` | `body` is null in source; use `message` |
| `public.notifications` | `metadata` | `forge.notifications` | `payload` | copy jsonb |
| `public.notifications` | `is_read` | `forge.notifications` | `status` | `'read'` if true, `'sent'` if false, cast to `forge.notification_status_enum` |
| `public.notifications` | — | `forge.notifications` | `channel` | default `'in_app'` |

### Mentorship

| Source table | Source column | Target table | Target column | Transformation |
|---|---|---|---|---|
| n/a | n/a | `forge.programs` | all | placeholder row per tenant generated on the fly |
| n/a | n/a | `forge.mentorship_programs` | all | placeholder row per tenant linked to placeholder `forge.programs` |
| `public.mentorship_requests` | `id`, `status`, `message`, `created_at`, `updated_at` | `forge.mentorship_requests` | same | copy |
| `public.mentorship_requests` | `mentee_id` | `forge.mentorship_requests` | `requester_id` | assume legacy requester is mentee |
| `public.mentorship_requests` | `mentor_id` | `forge.mentorship_requests` | `requested_user_id` | assume legacy requested is mentor |
| `public.mentorship_requests` | n/a | `forge.mentorship_requests` | `requester_role` | `'mentee'` |
| `public.mentorship_requests` | n/a | `forge.mentorship_requests` | `mentorship_program_id` | placeholder per inferred tenant |
| `public.mentorship_relationships` | `id`, `mentor_id`, `mentee_id`, `status`, `start_date`, `end_date`, `created_at`, `updated_at` | `forge.mentorships` | same | `id` reused; `mentorship_program_id` placeholder per tenant; dates cast to `date` |
| `public.mentorship_relationships` | `id`, `status`, `goals` | `forge.mentorship_relationships` | `mentorship_id`, `status`, `relationship_type`, `notes` | `mentorship_id` = source `id`; `relationship_type` = `'mentor_mentee'`; `notes` = `goals::text` |

### Global catalogs

| Source table | Source column | Target table | Target column | Transformation |
|---|---|---|---|---|
| n/a | n/a | `forge.degrees` | `code`, `name`, `is_active` | placeholder `code='legacy-default'`, `name='Legacy Default Degree'` created if missing |
| `public.degree_programs` | `code` | `forge.degree_programs` | `code` | copy |
| `public.degree_programs` | `label` | `forge.degree_programs` | `name` | copy |
| `public.degree_programs` | n/a | `forge.degree_programs` | `degree_id` | link to placeholder `forge.degrees` |

## 4. Role mapping matrix

| Legacy value | Canonical tenant role | Canonical platform role | Persona/label | Disposition |
|---|---|---|---|---|
| `alumni` | `alumni` | — | Alumni | MAPPED |
| `student` | `student` | — | Student | MAPPED |
| `employer` | `employer` | — | Employer | MAPPED |
| `admin` | `admin` | — | Admin | MAPPED |
| `placement_officer` | `placement_officer` | — | Placement Officer | MAPPED |
| `super_admin` | `tenant_admin` | `platform_admin` | Super Admin | **AMBIGUOUS — requires Ashwin decision** |
| `_deprecated_mentor` | `mentor` | — | Mentor | MAPPED |
| `member` (from `tenant_memberships.role`) | `viewer` | — | Member | MAPPED (naming TBD: `viewer` vs `member`) |

## 5. Orphan and exception handling

| Exception type | Detection rule | Handling | Current rehearsal result |
|---|---|---|---|
| Profile without `auth.users` row | `public.profiles.id` not in `auth.users` | Skip profile and all dependent memberships/messages/notifications | 1 profile skipped (`alumni.dual@forgecircle.in`) |
| Tenant referenced by profile/membership but no `public.tenants` row | `tenant_id` not in `public.tenants` | Create recovered placeholder tenant in `forge.tenants` | 1 placeholder created for tenant `000...002` |
| Membership for profile not in `forge.profiles` | `user_id` not migrated to `forge.profiles` | Skip membership | applied via `EXISTS` filters |
| Notification recipient not in `forge.profiles` | `recipient_id` not in `forge.profiles` | Skip notification | 2 notifications skipped |
| Mentorship request without resolvable program | `mentee_id`/`mentor_id` not in `forge.profiles` | Skip request | none in rehearsal |
| `degree_programs` without parent degree | `forge.degrees` empty | Create placeholder degree | 1 placeholder created |

## 6. Count reconciliation queries

Run after migration to verify each in-scope domain:

```sql
-- Core identity
SELECT 'public.profiles' as source, count(*) FROM public.profiles
UNION ALL SELECT 'forge.profiles', count(*) FROM forge.profiles
UNION ALL SELECT 'public.tenant_memberships', count(*) FROM public.tenant_memberships
UNION ALL SELECT 'forge.tenant_memberships', count(*) FROM forge.tenant_memberships
UNION ALL SELECT 'forge.platform_memberships', count(*) FROM forge.platform_memberships
UNION ALL SELECT 'public.tenants', count(*) FROM public.tenants
UNION ALL SELECT 'forge.tenants', count(*) FROM forge.tenants;

-- Messaging
SELECT 'public.conversations', count(*) FROM public.conversations
UNION ALL SELECT 'forge.conversations', count(*) FROM forge.conversations
UNION ALL SELECT 'public.conversation_participants', count(*) FROM public.conversation_participants
UNION ALL SELECT 'forge.conversation_participants', count(*) FROM forge.conversation_participants
UNION ALL SELECT 'public.dm_threads', count(*) FROM public.dm_threads
UNION ALL SELECT 'forge.dm_threads', count(*) FROM forge.dm_threads
UNION ALL SELECT 'public.dm_participants', count(*) FROM public.dm_participants
UNION ALL SELECT 'forge.dm_participants', count(*) FROM forge.dm_participants;

-- Notifications
SELECT 'public.notifications', count(*) FROM public.notifications
UNION ALL SELECT 'forge.notifications', count(*) FROM forge.notifications;

-- Mentorship
SELECT 'public.mentorship_requests', count(*) FROM public.mentorship_requests
UNION ALL SELECT 'forge.mentorship_requests', count(*) FROM forge.mentorship_requests
UNION ALL SELECT 'public.mentorship_relationships', count(*) FROM public.mentorship_relationships
UNION ALL SELECT 'forge.mentorships', count(*) FROM forge.mentorships
UNION ALL SELECT 'forge.mentorship_relationships', count(*) FROM forge.mentorship_relationships;

-- Global catalogs
SELECT 'public.degree_programs', count(*) FROM public.degree_programs
UNION ALL SELECT 'forge.degree_programs', count(*) FROM forge.degree_programs
UNION ALL SELECT 'forge.degrees', count(*) FROM forge.degrees;
```

## 7. Authorization context verification queries

```sql
-- Verify get_app_context returns canonical permissions for a super_admin
BEGIN;
SELECT set_config('request.jwt.claims', json_build_object('sub', (SELECT id FROM forge.profiles WHERE email = 'ashwinproject2024@gmail.com')::text)::text, true);
SELECT jsonb_pretty(forge.get_app_context()::jsonb);
COMMIT;

-- Verify a student can apply for jobs
BEGIN;
SELECT set_config('request.jwt.claims', json_build_object('sub', (SELECT id FROM forge.profiles WHERE email = 'acme.student@forgecircle.test')::text)::text, true);
SELECT forge.has_tenant_permission(forge.current_tenant_id(), 'jobs.apply') AS can_apply;
COMMIT;
```

## 8. Rollback procedure (rehearsal only)

For this isolated rehearsal, rollback is accomplished by deleting migrated `forge` rows in reverse dependency order:

```sql
BEGIN;
DELETE FROM forge.mentorship_relationships;
DELETE FROM forge.mentorships;
DELETE FROM forge.mentorship_requests;
DELETE FROM forge.mentorship_programs;
DELETE FROM forge.programs;
DELETE FROM forge.degree_programs;
DELETE FROM forge.degrees WHERE code = 'legacy-default';
DELETE FROM forge.notifications;
DELETE FROM forge.dm_participants;
DELETE FROM forge.dm_threads;
DELETE FROM forge.conversation_participants;
DELETE FROM forge.conversations;
DELETE FROM forge.platform_memberships;
DELETE FROM forge.tenant_memberships;
DELETE FROM forge.profiles;
DELETE FROM forge.tenants WHERE slug LIKE 'tenant-%' OR slug = 'default';
COMMIT;
```

**Production rollback:** the production cutover plan will use `ALTER SCHEMA public RENAME TO public_legacy; ALTER SCHEMA forge RENAME TO public;` and is documented separately in the SSOT decision record.

## 9. Known gaps and blockers

1. Modules 001–005 in `schema_blueprints/forge/` were incomplete at the time of this specification; base tables for groups, events, and jobs were not successfully created. Their data cannot be reconciled until the schema is completed.
2. Role enum reconciliation between V2 (`tenant_owner`, `member`, `placement_admin`, `alumni_admin`, `content_moderator`) and current forge (`institute_owner`, `viewer`, `admin`, `moderator`, `staff`, `faculty`, `recruiter`) is unresolved and requires product/security decision.
3. `AuthContext.js` still falls back to `profile.role` and `profile.is_admin`; until removed, the frontend is not fully canonical.
4. `main_schema.sql` and `applied_migrations_log.sql` contain many legacy authorization helpers (`is_admin_like`, `fc_is_*`, `is_tenant_admin`) that must be retired or rewritten before the final `public` schema promotion.
