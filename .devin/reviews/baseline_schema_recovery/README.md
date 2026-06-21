# Baseline Schema Recovery — Read-Only Capture

**Source:** Linked Supabase project `sjksibkuxvduuuvakwqx` (ap-south-1, ACTIVE_HEALTHY).  
**Method:** Read-only MCP `execute_sql` + `list_tables` queries.  
**Production data touched:** None.  
**Secrets exposed:** None.  
**Date:** 2026-06-21

---

## 1. Why This Capture Exists

The local `supabase db reset` migration chain fails because these core tables are referenced by early migrations but never created in `supabase/migrations/`:

- `public.profiles`
- `public.groups`
- `public.group_members`
- `public.events`
- `public.admin_actions`

This capture pulls the canonical definitions of those tables (and the full remote schema) from the linked project so a proper baseline migration can be authored.

---

## 2. Files in This Folder

| File | Contents | Size |
|------|----------|------|
| `remote_all_tables_verbose.json` | Full `list_tables(verbose=true)` output for `public` schema | 399 KB |
| `missing_tables_columns.json` | Column definitions for the 5 missing tables | 58 KB |
| `missing_tables_indexes.json` | Indexes for the 5 missing tables | 25 KB |
| `missing_tables_rls_policies.json` | RLS policies for the 5 missing tables | 16 KB |
| `missing_tables_foreign_keys.json` | Foreign keys referencing or from the 5 missing tables | 45 KB |
| `missing_tables_functions.json` | Function definitions for helper functions used in early migrations | 10 KB |

---

## 3. Key Findings

### 3.1 Missing tables exist on the remote

All five tables are present and have data:

| Table | Rows (at capture time) | RLS enabled |
|-------|------------------------|-------------|
| `profiles` | 20 | yes |
| `groups` | unknown | yes |
| `group_members` | unknown | yes |
| `events` | unknown | yes |
| `admin_actions` | unknown | yes |

### 3.2 Remote function definitions differ from local migration files

The captured `admin_delete_event` allows both `admin` and `super_admin`; the local `20241208` file only allows `super_admin`. The remote `current_role_text` is also simpler than the local `20241209` version.

This means the local migration files are **not the source of truth** for the current schema. The remote schema should be used when authoring the baseline.

### 3.3 `supabase db pull` is blocked by migration-history mismatch

The remote `supabase_migrations.schema_migrations` table does not match the local `supabase/migrations/` directory. `supabase db pull --linked` refused to run and suggested `supabase migration repair`. Repairing remote migration history is **not recommended** without explicit approval.

---

## 4. Recommended Recovery Plan

1. **Revert the fake `profiles` bootstrap guard** in `20241208_admin_delete_event.sql` (already done in this session).
2. **Keep the function-ordering fix** in `20241209_fix_helper_functions_security_definer.sql` (it fixes a real compile-time dependency bug).
3. **Do not use `supabase migration repair`** on the remote project.
4. **Author a proper baseline migration** from the captured schema dump, or use one of the safe options below.

### 4.1 Safe baseline options (in order of preference)

| Option | Description | Approval needed |
|--------|-------------|-----------------|
| **A. Staging branch + `supabase db pull`** | Create a fresh branch from the linked project, pull the schema into a baseline migration, then test `db reset` on the branch. | Yes (branch creation may incur cost) |
| **B. Schema-only dump via `pg_dump`** | Use the project connection string with a read-only password to run `pg_dump -s`. Convert the dump to a migration. | Yes (needs DB password) |
| **C. Manual reconstruction from this capture** | Use the JSON files in this folder to write a `20241207_000000_baseline_schema.sql` migration. This is labor-intensive and error-prone. | No (no remote access needed) |

### 4.2 What the baseline migration must include

At minimum, before `20241208` runs:

- `public.profiles` with all columns, defaults, checks, PK, FK to `auth.users(id)`
- `public.events` with all columns, indexes, RLS policies
- `public.admin_actions` with all columns, indexes, RLS policies
- `public.groups` with all columns, indexes, RLS policies
- `public.group_members` with all columns, indexes, RLS policies
- Helper functions: `current_role_text`, `is_platform_admin`, `app_role_of`, `is_employer`, `is_group_admin`, `is_member_of_group`, `fc_is_fully_approved`, `can_read_group`, `can_view_group`, `can_post_group`, `can_comment_group`
- Other functions referenced by RLS policies: `is_user_admin`, `is_user_blocked`, `app_profile_is_rejected`, `app_profile_is_deleted_or_inactive`, `get_user_role`, `is_site_admin`, `is_admin_like`
- Types: `app_role_enum`, `approval_status`, `profile_approval_status`

---

## 5. Commands Used

```bash
# Project already linked; ref read from supabase/.temp/project-ref
# MCP get_project(sjksibkuxvduuuvakwqx)
# MCP list_tables(project_id=sjksibkuxvduuuvakwqx, schemas=[public], verbose=true)
# MCP execute_sql for columns, indexes, RLS policies, foreign keys, and function definitions
```

No remote DDL or DML was executed.

---

## 6. Risks

- The remote schema may contain changes that were never captured as migrations. The baseline migration may be incomplete.
- The local migration files may be newer or different than the remote schema. The baseline must be reconciled against them.
- `supabase db pull` is currently blocked by migration history divergence, so the full automated schema pull is not available without repairing the remote history.

---

## 7. Rollback

- Delete the `.devin/reviews/baseline_schema_recovery/` folder.
- The two modified migration files can be reverted with:
  ```bash
  git checkout -- supabase/migrations/20241208_admin_delete_event.sql \
                 supabase/migrations/20241209_fix_helper_functions_security_definer.sql
  ```

---

## 8. Next Action

Choose one of the three safe options above and approve it. The recommended next prompt is:

> "Approve Option A: create a staging branch from the linked project, run `supabase db pull` on the branch, and use the generated migration as the baseline schema."

Do not proceed until approved.
