# FADOS Inferred System Spec — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0138  
**Scope:** Infer the functional, security, and data specifications of the Gate 3 importer purely from source code, schema, migrations, config, and tests. Compare inferred spec to the work-order requirements.  
**Method:** Source-only reverse engineering. No live DB queries.  
**Verifier persona council:** `@ProductManager + @SaaSArchitect + @DatabaseRLS + @QAEngineer`  

---

## ClaimSafety Checkpoint

- **Inferred spec:** All sections below labeled "Inferred" are deductions from source code and are not guaranteed to match product intent.
- **Proven spec:** Sections labeled "Proven" are direct quotations or close paraphrases of source code with line citations.
- **Missing spec:** Sections labeled "Missing" describe work-order requirements that have no corresponding implementation in source.
- **Unverified:** Runtime feature-flag values, live migration state, and production storage bucket state were not verified.

---

## 1. Functional Specification (Inferred from Source)

### 1.1 Actors and Entry Points

| Actor | Access Path | Authorization | Evidence |
|-------|-------------|---------------|----------|
| Admin | `/admin/csv` | `admin_console_enabled` flag + `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"` + `AdminGate` + in-component `isAdmin` | `AdminRoutes.jsx:87`, `:95`; `ProtectedRoute.js:67-69`, `:87-91`; `AdminGate.js:11-16`; `CSVImportExport.js:347-355` |
| Super Admin | `/admin/csv` | Same as admin | Same as admin |
| Placement Officer | `/admin/csv` | **Denied** by `AdminGate` (explicitly excluded per `AdminGate.js:7-9` and `roles.js:30`) | `AdminGate.js:11-16` |
| Alumni / Student / Employer | `/admin/csv` | **Denied** by `ProtectedRoute` | `ProtectedRoute.js:71-83` |

### 1.2 Supported Import Targets (Proven)

The UI hardcodes four target options:

```javascript
const SUPPORTED_TABLES = [
  { value: 'profiles', label: 'User Profiles' },
  { value: 'events', label: 'Events' },
  { value: 'companies', label: 'Companies' },
  { value: 'job_postings', label: 'Job Postings' }
];
```
*Source:* `CSVImportExport.js:42-47`

However, `job_postings` is a `CREATE OR REPLACE VIEW` over `public.jobs` (`baseline_schema.sql:43384-43415`), so direct insert is not possible. The actual import must target `public.jobs` for job postings.

### 1.3 File Format and Size Constraints (Proven)

- **Extension:** `.csv` only. `CSVImportExport.js:116-119` checks `file.name.toLowerCase().endsWith('.csv')`.
- **Size:** ≤ 5 MB (`MAX_FILE_SIZE_MB = 5`, `CSVImportExport.js:49` and `:122-125`).
- **MIME / content validation:** None. `fileValidation.js` supports only image/PDF magic-byte checks and is not used by the importer (`fileValidation.js:1-94`, `CSVImportExport.js` does not import it).
- **Encoding / parsing:** `FileReader.readAsText(file)` (`CSVImportExport.js:137-181`). Split on `\n`, then split each line on `,`, trim whitespace, strip leading/trailing double quotes. No BOM stripping, no quoted-comma handling, no escaped-quote handling, no CRLF normalization.

### 1.4 Preview Behavior (Proven)

- The first **5 data rows** (lines 1..`Math.min(lines.length, 6)`) are parsed and stored in `previewData.dataRows` (`CSVImportExport.js:150-156`).
- The header row is line 0, split on commas and trimmed (`CSVImportExport.js:146-147`).
- Preview cells are rendered raw, including potential PII (`CSVImportExport.js:559-585`).

### 1.5 Field Mapping (Proven)

- For the selected target table, the UI calls `get_table_columns(table_name)` (`CSVImportExport.js:190`).
- The function returns `column_name`, `data_type`, `is_nullable`, `column_default` for all public columns (`baseline_schema.sql:20316-20335`).
- The UI filters out `id`, `created_at`, `updated_at` (`CSVImportExport.js:195-197`).
- Each CSV header column is mapped to at most one DB column. Unmapped columns are stored as empty string in `columnMapping` (`CSVImportExport.js:160-165`).

### 1.6 Validation and Duplicate Options (Proven)

```javascript
const VALIDATION_MODES = [
  { value: 'strict', label: 'Strict - Reject all invalid rows' },
  { value: 'lenient', label: 'Lenient - Skip invalid rows, import valid ones' },
  { value: 'preview', label: 'Preview Only - Validate without importing' },
];

const DUPLICATE_STRATEGIES = [
  { value: 'skip', label: 'Skip - Ignore duplicate records' },
  { value: 'update', label: 'Update - Overwrite existing records' },
  { value: 'error', label: 'Error - Fail on duplicates' },
];
```
*Source:* `CSVImportExport.js:52-63`

These values are persisted in `csv_import_history.validation_mode` and `csv_import_history.duplicate_strategy`. The DB `CHECK` constraints only accept `strict/skip_invalid` and `skip/update/insert_anyway` (`baseline_schema.sql:42003-42004`), so non-default UI values will fail the insert.

### 1.7 Submission / Upload (Proven)

1. Generate filename `${Date.now()}_${Math.random().toString(36).substring(2, 15)}.${ext}` (`CSVImportExport.js:232-234`).
2. Upload to `storage.from('csv_files').upload(filePath, selectedFile, { cacheControl: '3600', upsert: false })` (`CSVImportExport.js:236-242`).
3. Insert one row into `public.csv_import_history` with `status` = `preview` if validationMode is `preview`, otherwise `pending` (`CSVImportExport.js:247-258`).
4. The `record_count` stored is the preview row count (max 5), not the total file row count (`CSVImportExport.js:252`).
5. **No further processing occurs.** There is no processor that reads the stored file and writes target-table rows.

### 1.8 Export Behavior (Proven)

`CSVExport.js:23-114` defines six exportable tables/views: `profiles`, `events`, `companies`, `job_postings`, `mentorship_requests`, `group_posts`.

For export:
1. `supabase.from(tableName).select('*')` (`CSVExport.js:134-137`).
2. Build header with friendly labels and data rows with quote escaping and JSON serialization for objects (`CSVExport.js:146-178`).
3. Prepend UTF-8 BOM and trigger browser download (`CSVExport.js:189-199`).
4. Insert `csv_import_history` row with `action_type: 'export'`, `status: 'success'` (`CSVExport.js:206-214`).

### 1.9 Audit History (Proven)

- `csv_import_history` is the only audit/log table used (`baseline_schema.sql:41988-42005`).
- Columns: `id`, `created_at`, `updated_at`, `user_id`, `filename`, `record_count`, `status`, `target_table`, `error_details`, `mapping_config` (jsonb), `action_type`, `validation_mode`, `duplicate_strategy`, `validation_summary` (jsonb default `{}`).
- RLS enabled with creator-only `SELECT` and `INSERT` policies (`baseline_schema.sql:57697-57906`).
- `validation_summary` and `error_details` are **not populated** during normal upload; `error_details` is only used when `handleSubmit` throws (`CSVImportExport.js:265-267`), and `validation_summary` remains default `{}`.

---

## 2. Data Model (Inferred from Schema)

### 2.1 Import/audit tables

| Table | Purpose | Key Constraints | RLS |
|-------|---------|-----------------|-----|
| `public.csv_import_history` | One row per upload/export attempt | PK on `id`, `chk_validation_mode`, `chk_duplicate_strategy`, no FK on `user_id`, no `tenant_id` | Enabled, creator-only `SELECT`/`INSERT` (`baseline_schema.sql:57697-57906`, `:59416`) |

### 2.2 Batch/row tracking tables (Missing)

| Required Table | Why Required | Status |
|----------------|--------------|--------|
| `import_batches` | Link `csv_import_history` to a batch of rows for status/rollback | **Missing** — not in baseline schema |
| `import_batch_rows` | Per-row outcome (inserted/updated/errored/skipped) | **Missing** — not in baseline schema |
| `import_errors` | Row-level validation/duplicate/import error log | **Missing** — not in baseline schema |

### 2.3 Target data tables (Proven)

| Table / View | Relevant Columns for Import | Notes |
|--------------|-----------------------------|-------|
| `public.profiles` | `email`, `first_name`, `last_name`, `full_name`, `phone`, `student_id`, `graduation_year`, `batch`, `batch_year`, `degree`, `degree_program`, `department`, `company_name`, `current_job_title`, `industry`, `location`, `bio`, `linkedin_url`, `skills`, `interests`, `social_links`, `role`, `approval_status`, `is_employer`, `is_admin`, etc. | Single table for all personas via `app_role_enum` (`baseline_schema.sql:201-208`, `:2615-2794`) |
| `public.events` | `title`, `description`, `start_date`, `end_date`, `venue`, `is_virtual`, `virtual_link`, `organizer_id`, `featured_image_url`, `is_featured`, `category`, `max_attendees`, `is_published`, `tags`, `slug`, `agenda`, `cost`, `sponsors`, `registration_url`, `registration_deadline` | `organizer_id` defaults to `auth.uid()` (`baseline_schema.sql:32754-32779`) |
| `public.companies` | `name`, `logo_url`, `created_by`, `is_deleted`, `is_public`, `industry`, `website`, `linkedin_url`, `location`, `verification_status`, `relationship_status`, `placement_owner_id`, `notes` | `name` is `UNIQUE` (`baseline_schema.sql:47213-47217`) |
| `public.company_team_members` | `company_id`, `user_id`, `role`, `permissions`, `invited_by`, `is_active` | Unique on `(company_id, user_id)` (`baseline_schema.sql:47229-47233`) |
| `public.jobs` | `title`, `company_name`, `location`, `job_type`, `description`, `requirements`, `salary_range`, `application_url`, `contact_email`, `expires_at`, `posted_by`, `is_active`, `education_required`, `required_skills`, `deadline`, `experience_required`, `education_level`, `external_url`, `industry`, `application_instructions`, `user_id`, `is_approved` | Actual target for job imports (`baseline_schema.sql:11018-11043`) |
| `public.job_postings` | View over `public.jobs` (`security_invoker=on`) | Listed as import target in UI but not insertable (`baseline_schema.sql:43384-43415`) |
| `public.student_placement_profiles` | CGPA, backlogs, certifications etc. | Supplemental table for students (`baseline_schema.sql:45457-45468`) |
| `public.mentee_profiles` | Mentee-specific attributes | Supplemental table (`baseline_schema.sql:43424-43436`) |
| `public.mentor_profiles` | Mentor-specific attributes | Supplemental table (`baseline_schema.sql:43622-43635`) |

### 2.4 Helper functions (Proven)

| Function | Signature | Purpose | Exposure |
|----------|-----------|---------|----------|
| `public.get_table_columns(text)` | Returns TABLE(column_name, data_type, is_nullable, column_default) | Enumerate public table columns | `SECURITY DEFINER`, granted `ALL` to `authenticated` (`baseline_schema.sql:20316-20335`, `:67171-67173`) |
| `public.is_site_admin()` | Zero-arg, returns boolean | Admin check for many DB objects | `SECURITY DEFINER` (`baseline_schema.sql:22586-22597`) |
| `public.is_admin(uuid)` | One-arg (default `auth.uid()`), returns boolean | Admin check | `STABLE` (`baseline_schema.sql:22000-22005`) |
| `public.is_admin_like(uuid)` | One-arg (default `auth.uid()`), returns boolean | Admin-like check | `STABLE` (`baseline_schema.sql:22030-22039`) |

---

## 3. Security Specification (Inferred from Source)

| Layer | Requirement | Implementation | Gap |
|-------|-------------|----------------|-----|
| Route access | Admin/super_admin only | `admin_console_enabled` flag + `ProtectedRoute` + `AdminGate` | OK |
| Component access | Admin/super_admin only | In-component `isAdmin` check | OK (redundant) |
| Storage upload | Admin only | `csv_files_upload_admin` policy `WITH CHECK (bucket_id = 'csv_files' AND public.is_site_admin(auth.uid()))` | **Potential invalid expression** (`is_site_admin` is zero-arg in source) |
| Storage read/delete | Admin only | `csv_files_read_admin` / `csv_files_delete_admin` `USING (bucket_id = 'csv_files' AND public.is_site_admin(auth.uid()))` | Same as above |
| History table read | Creator only | `Import history visible to creator` `USING (auth.uid() = user_id)` | No admin audit view |
| History table insert | Creator only | `User can insert import history` `WITH CHECK (auth.uid() = user_id)` | OK for UI, but no service-role path for processor status updates |
| History table update/delete | Denied by default | No UPDATE/DELETE policies, but `20260720:78` grants `UPDATE`/`DELETE` to `authenticated` | Grants vs policies mismatch; immutability trigger not attached to `csv_import_history` |
| Schema enumeration | Restricted | `get_table_columns` granted to `authenticated` | **Over-permissive** — any authenticated user can enumerate public tables |
| PII handling | Mask/redact raw CSV preview | No masking; preview cells rendered raw | **Missing** |
| File content validation | Validate CSV/Excel content | Only extension check; `fileValidation.js` not used | **Missing** |

---

## 4. Non-Functional Specification (Inferred)

| Concern | Inferred Spec | Evidence |
|---------|---------------|----------|
| Max upload size | 5 MB (client), 10 MB (storage bucket) | `CSVImportExport.js:49,122-125`; `20260720:36` |
| File parsing | Client-side, entire file loaded into memory | `CSVImportExport.js:137-140` |
| Preview limit | 5 data rows | `CSVImportExport.js:150-156` |
| Supported formats | UI: CSV only; Storage: CSV + Excel | `CSVImportExport.js:116-119,488`; `20260720:37` |
| Idempotency | None — random filename, no checksum | `CSVImportExport.js:232-234` |
| Retention | None — raw files kept indefinitely | `20260720:31-39` (no lifecycle) |
| Production logging | None — `logger.js` is no-op in production | `logger.js:100-120` |
| CI coverage | No CSV import E2E or unit tests | `.github/workflows/ci.yml:188-197`; `tests_archive/.../admin-impersonation-csv-import.spec.ts:300-303` |
| Local reset parity | `csv_files` bucket not in `config.toml` | `config.toml:103-106` |
| Migration chain | `20260720` migration not in `README_ACTIVE_CHAIN` | `README_ACTIVE_CHAIN.md:13-35` |

---

## 5. Gaps vs. Gate 3 Work Order Requirements

| Work-Order Requirement | Status in Source | Evidence of Gap |
|------------------------|------------------|-----------------|
| Spreadsheet templates for alumni/students/employers | **Missing** | No template registry or persona-specific column templates. UI uses generic `get_table_columns` for any selected table. |
| Field mapping | **Partial** | UI supports mapping CSV columns to DB columns (`CSVImportExport.js:184-223,559-585`), but no saved templates or validation of mapping correctness. |
| Dry-run validation | **Missing** | No `dry_run_import` RPC/Edge Function. `validation_mode` options are not enforced. |
| Error preview | **Partial** | Only first 5 rows shown; no per-row validation errors; `validation_summary` and `error_details` are not populated. |
| Duplicate handling | **Missing** | UI offers `skip/update/error` but no duplicate-detection/resolution logic exists. DB `CHECK` rejects `error`. |
| Import batches | **Missing** | No `import_batches`, `import_batch_rows`, or `import_errors` tables. No batch UUID. |
| Rollback | **Missing** | No `rollback_import_batch` RPC or undo UI. |
| Audit history | **Partial** | `csv_import_history` records upload/export attempts but lacks immutability, admin-wide view, row-level outcomes, and per-row errors. |

---

## 6. Recommended Minimal Spec to Satisfy Gate 3

Based on the inferred spec and work-order requirements, the following would be needed:

1. **Backend processor** (Edge Function or `SECURITY DEFINER` RPC) that reads `storage.csv_files`, parses CSV robustly, applies `mapping_config`, validates rows, resolves duplicates, and inserts/updates target tables in idempotent batches.
2. **Batch schema** (`import_batches`, `import_batch_rows`, `import_errors`) linked to `csv_import_history` by `batch_id`.
3. **Dry-run RPC** (`dry_run_import(batch_id)`) returning per-row validation and duplicate reports before target-table mutation.
4. **Constraint alignment** between UI `validation_mode`/`duplicate_strategy` values and DB `CHECK` constraints.
5. **Robust CSV/Excel parser** with BOM stripping, quoted-comma, escaped-quote, and CRLF support.
6. **PII-safe preview** with field-level masking.
7. **Rollback RPC** (`rollback_import_batch(batch_id)`) and undo UI action.
8. **Admin/super_admin audit view** for `csv_import_history`.
9. **Immutability trigger** on `csv_import_history` or separate append-only audit table.
10. **`csv_files` bucket** added to `supabase/config.toml` and `README_ACTIVE_CHAIN.md`.
11. **Storage policy signature fix** from `is_site_admin(auth.uid())` to a valid one-argument admin helper (`is_admin(auth.uid())` or `is_admin_like(auth.uid())`).

---

## 7. ClaimSafety Sign-Off

This inferred spec is derived solely from source files in the repository. It does not assume product intent beyond what is visible in code. All "Missing" items are evidenced by negative searches or direct absence of implementation. Live DB state and feature-flag values remain unverified.
