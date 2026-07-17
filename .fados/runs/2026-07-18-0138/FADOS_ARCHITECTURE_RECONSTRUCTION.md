# FADOS Architecture Reconstruction — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0138  
**Scope:** Reconstruct the actual architecture of the Gate 3 CSV importer from source artifacts (code, schema, migrations, config, tests, CI).  
**Method:** Source-only reverse engineering. No live DB queries. No source edits.  
**Verifier persona council:** `@SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer`  

---

## ClaimSafety Checkpoint

- **Proven boundaries:** The `/admin/csv` route is gated through four layers (`admin_console_enabled` feature flag, `ProtectedRoute`, `AdminGate`, in-component `isAdmin`), and the storage/DB access paths are documented in source.
- **Proven absence:** There is no Edge Function, cron job, trigger, or RPC in `supabase/` that consumes `csv_import_history` or `storage.csv_files` to write target tables.
- **Inferred boundaries:** The "Import Processor" box below is shown with a dashed border because it does not exist in source. All other boxes are solid.
- **Unverified runtime state:** Whether `csv_files` bucket and policies are currently valid in the live Supabase project, and whether the `20260720` migration has been applied.

---

## 1. High-Level Architecture (Textual)

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                              Browser (React SPA)                             │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  CSVImportExport.js  (apps/web/src/components/Admin/CSVImportExport.js) │  │
│  │  - File picker, naive CSV preview, column mapping, option selectors    │  │
│  │  - Uploads to Supabase Storage                                         │  │
│  │  - Inserts csv_import_history row                                      │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
│                                      │                                       │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  CSVExport.js  (apps/web/src/components/Admin/CSVExport.js)            │  │
│  │  - select('*') from table                                            │  │
│  │  - Builds CSV with BOM and download                                  │  │
│  │  - Logs export to csv_import_history                                 │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────┬───────────────────────────────────────────────────────────┘
                   │
                   │ 1. AuthN/AuthZ through AuthContext, ProtectedRoute, AdminGate
                   │ 2. Feature-flag gate via useFeatureFlagChecker
                   │
┌──────────────────▼───────────────────────────────────────────────────────────┐
│                            Supabase Project                                  │
│                                                                              │
│  ┌──────────────────────┐    ┌──────────────────────┐    ┌───────────────┐  │
│  │  storage.csv_files   │◄───┤  public.csv_import   │    │  public.get_  │  │
│  │  (private bucket,    │    │  _history            │    │  table_columns│  │
│  │   10 MB, CSV +       │    │  (audit/log table,   │    │  (SECURITY    │  │
│  │   Excel MIMEs)       │    │   RLS creator-only)  │    │   DEFINER)    │  │
│  └──────────────────────┘    └──────────────────────┘    └───────────────┘  │
│                                                                              │
│  ┌──────────────────────────────────────────────────────────────────────┐    │
│  │                    TARGET TABLES / VIEWS                              │    │
│  │  public.profiles  │  public.events  │  public.companies  │           │    │
│  │  public.jobs      │  public.job_postings (VIEW, not table)            │    │
│  └──────────────────────────────────────────────────────────────────────┘    │
│                                                                              │
│  ┌──────────────────────────────────────────────────────────────────────┐    │
│  │         MISSING: Import Processor (Edge Function / RPC)              │    │
│  │  Dashed box — no source artifact found.                              │    │
│  └──────────────────────────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Component Responsibilities

### 2.1 Frontend

| Component | File | Responsibility | Key Lines |
|-----------|------|----------------|-----------|
| `AdminRoutes` | `apps/web/src/routes/AdminRoutes.jsx` | Registers `/admin/csv` and gates the whole admin console behind `admin_console_enabled` via `useFeatureFlagChecker`. | `:82`, `:87`, `:95` |
| `ProtectedRoute` | `apps/web/src/components/Auth/ProtectedRoute.js` | Enforces authentication, `requireAdmin`, `allowRoles`, `requiredPermission`, `isSuperAdminOnly`, email verification, approval, onboarding. | `:10-91` |
| `AdminGate` | `apps/web/src/components/Admin/AdminGate.js` | Final role gate for admin console routes; only `admin`/`super_admin` (not `placement_officer`). | `:11-16` |
| `AuthContext` | `apps/web/src/contexts/AuthContext.js` | Provides `user`, `profile`, `isAdmin`, `userRole`, `getUserRole`, `hasPermission`. | `:962-998` |
| `useFeatureFlag` / `useFeatureFlagChecker` | `apps/web/src/hooks/useFeatureFlag.js` | Resolves feature flags from DB + entitlements; `can_access_feature` RPC fallback. | `:27-111`, `:124-212` |
| `CSVImportExport` | `apps/web/src/components/Admin/CSVImportExport.js` | Import UI: file validation, preview, column mapping, validation/duplicate options, upload, history panel. | `:42-712` |
| `CSVExport` | `apps/web/src/components/Admin/CSVExport.js` | Export UI: `select('*')`, CSV generation + BOM, download, log export. | `:23-320` |
| `csv.js` | `apps/web/src/utils/csv.js` | Generic client CSV download helper used by other parts of the app; not used by the importer. | `:1-15` |
| `fileValidation.js` | `apps/web/src/utils/fileValidation.js` | Magic-byte validator for images/PDF; no CSV support. | `:1-94` |
| `logger.js` | `apps/web/src/utils/logger.js` | Dev-only logger; no-op in production. | `:1-176` |

### 2.2 Backend / Data Layer

| Object | File | Responsibility | Key Lines |
|--------|------|----------------|-----------|
| `public.csv_import_history` | `supabase/migrations/20241207_000000_baseline_schema.sql` | One-row-per-attempt log; stores upload/export metadata, mapping, options, status, summary, error text. | `:41988-42005` |
| `public.get_table_columns(text)` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Returns `information_schema.columns` for any caller-supplied public table; `SECURITY DEFINER`, granted to `authenticated`. | `:20316-20335`, `:67171-67173` |
| `public.is_site_admin()` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Zero-arg helper that checks `profiles.is_admin` or `role IN ('admin','super_admin')` for `auth.uid()`. | `:22586-22597` |
| `public.is_admin(uuid)` | `supabase/migrations/20241207_000000_baseline_schema.sql` | One-arg helper combining `is_user_admin` and `fc_is_admin`. | `:22000-22005` |
| `public.app_is_admin_of(uuid)` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Checks `user_roles`/`roles` and `profiles.role`; disables RLS internally. | `:4637-4673` |
| `storage.csv_files` bucket/policies | `supabase/migrations/20260720_003000_fc039_040_p0_batch_fix.sql` | Private bucket with admin-only upload/read/delete policies. | `:31-70` |
| `prevent_audit_modification()` | `supabase/migrations/20260720_003000_fc039_040_p0_batch_fix.sql` | Reusable immutability guard; applied to four audit tables, **not** `csv_import_history`. | `:86-100` |
| `public.profiles` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Unified user table with `role` enum (`student`/`alumni`/`employer`/`admin`/`super_admin`/`mentor`). | `:2615-2794` |
| `public.events` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Event table. | `:32754-32779` |
| `public.companies` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Company table; `name` is `UNIQUE` (`companies_name_key`). | `:41799-41818`, `:47213-47217` |
| `public.company_team_members` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Links `user_id` to `company_id`; unique on `(company_id, user_id)`. | `:41827-41840`, `:47229-47233` |
| `public.jobs` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Job postings table. | `:11018-11043` |
| `public.job_postings` view | `supabase/migrations/20241207_000000_baseline_schema.sql` | View over `public.jobs` with `security_invoker=on`; not insertable. | `:43384-43415` |
| `public.student_placement_profiles` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Student placement extras. | `:45457-45468` |
| `public.mentee_profiles` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Mentee extras. | `:43424-43436` |
| `public.mentor_profiles` | `supabase/migrations/20241207_000000_baseline_schema.sql` | Mentor extras. | `:43622-43635` |

### 2.3 CI / Test Layer

| Artifact | File | Responsibility | Key Lines |
|----------|------|----------------|-----------|
| CI workflow | `.github/workflows/ci.yml` | Lint, build, unit tests, cross-module E2E smoke, security scan, DB health check. The E2E list does **not** include CSV import. | `:184-197` |
| Archived E2E spec | `tests_archive/apps/web/tests/e2e/admin-impersonation-csv-import.spec.ts` | UI access-control tests; explicitly skips real upload/import. | `:300-303` |

---

## 3. Data Flow Reconstruction

### 3.1 Import flow (as implemented)

```
User selects CSV + target table
       │
       ▼
CSVImportExport.js:108-130  validate extension / size
       │
       ▼
CSVImportExport.js:132-182  read full file, preview rows 1..5
       │
       ▼
CSVImportExport.js:184-206  fetchTableColumns via get_table_columns RPC
       │
       ▼
CSVImportExport.js:218-223  user maps CSV columns → table columns
       │
       ▼
CSVImportExport.js:621-663  select validation_mode & duplicate_strategy
       │
       ▼
CSVImportExport.js:236-242  upload to storage.csv_files
       │
       ▼
CSVImportExport.js:247-258  insert public.csv_import_history row
       │
       ▼
     [END]  ← no processor reads the file or writes target tables
```

### 3.2 Export flow (as implemented)

```
User clicks Export on CSVExport.js:244-261
       │
       ▼
CSVExport.js:134-137  supabase.from(tableName).select('*')
       │
       ▼
CSVExport.js:146-178  build CSV header + rows with quote escaping
       │
       ▼
CSVExport.js:189-199  prepend UTF-8 BOM, create blob, trigger download
       │
       ▼
CSVExport.js:206-214  insert csv_import_history with action_type='export'
```

### 3.3 History visibility flow

```
CSVImportExport.js:89-106  fetchImportHistory()
       │
       ▼
supabase.from('csv_import_history').select('*').order('created_at', { ascending: false })
       │
       ▼
RLS policy "Import history visible to creator" (baseline_schema.sql:57697-57700)
       │
       ▼
Returns only rows where auth.uid() = user_id
```

---

## 4. Security Boundaries

| Boundary | Enforcement | Evidence | Gap |
|----------|-------------|----------|-----|
| Feature flag | `admin_console_enabled` must be `true` | `AdminRoutes.jsx:87` | No dedicated `csv_import_enabled` flag. |
| Route role | `allowRoles=['admin','super_admin']` | `AdminRoutes.jsx:95` | OK. |
| Permission | `requiredPermission="access:all"` | `AdminRoutes.jsx:95`, `AuthContext.js:1012-1055` | Coarse-grained; no `manage:imports` permission. |
| Component gate | `if (!isAdmin) return warning` | `CSVImportExport.js:347-355` | Redundant but OK. |
| Storage policy | `public.is_site_admin(auth.uid())` | `20260720:49,59,69` | **Expression may not match any function signature** (`is_site_admin` is zero-arg). |
| Table RLS | `csv_import_history` `SELECT`/`INSERT` creator-only | `baseline_schema.sql:57697-57906` | No `UPDATE`/`DELETE` policies for a processor/service role; no admin audit view. |
| Schema enumeration | `get_table_columns` granted to `authenticated` | `baseline_schema.sql:67171-67173` | No admin check; information disclosure. |

---

## 5. Missing Architectural Elements

The following elements are required by the Gate 3 work order but are **not present** in source:

| Required Element | Why It Is Missing | Evidence of Absence |
|------------------|-------------------|---------------------|
| Import processor (Edge Function / RPC / cron) | No artifact reads `csv_files` and writes target tables. | `supabase/functions` grep returned no matches for `process_csv`, `import_batch`, `execute_import`, `dry_run_import`, `rollback_import`. |
| `import_batches` table | Not declared in baseline schema. | grep for `CREATE TABLE.*import_batch` returned no matches. |
| `import_batch_rows` table | Not declared in baseline schema. | grep for `import_batch_rows` returned no matches. |
| `import_errors` table | Not declared in baseline schema. | grep for `import_errors` returned no matches. |
| Dry-run RPC (`dry_run_import`) | Not declared. | grep across `supabase/` returned no matches. |
| Execute-import RPC (`execute_import`) | Not declared. | grep across `supabase/` returned no matches. |
| Rollback RPC (`rollback_import_batch`) | Not declared. | grep across `supabase/` returned no matches. |
| Spreadsheet templates for alumni/student/employer | UI uses generic `get_table_columns` and hardcoded `SUPPORTED_TABLES`. | `CSVImportExport.js:42-47` |
| PII-safe preview | Preview cells are rendered raw. | `CSVImportExport.js:559-585` |
| CSV robust parser | Naive `split` parser. | `CSVImportExport.js:140-153` |

---

## 6. ClaimSafety Sign-Off

This reconstruction is based entirely on static source inspection. The sequence diagrams and component tables cite exact file paths and line numbers. The "missing" boxes are supported by negative searches across `supabase/` and `apps/web/src`. Live DB state, feature-flag values, and migration-applied status were not verified and are marked as unverified.
