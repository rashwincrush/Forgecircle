# FADOS Missing Layers Report — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0130  
**Scope:** Spreadsheet-based importer for alumni, students, and employers. Covers field mapping, dry-run validation, error preview, duplicate handling, import batches, rollback, and audit history.  
**Module boundaries:** `apps/web/src/components/Admin/CSVImportExport.js`, `apps/web/src/components/Admin/CSVExport.js`, `public.csv_import_history`, `storage.csv_files`, related RLS/auth/CI.  
**Method:** Forge OS Library Discovery Mode — source-only audit. No source files edited. Evidence drawn from repository code, migrations, types, tests, CI, and applied-migration log.

---

## Context Used
- Thread/project context: task asks for a FADOS Missing Layers discovery on the Gate 3 importer module only, producing three reports in `.fados/runs/2026-07-18-0130/`.
- Repository evidence: `CSVImportExport.js`, `CSVExport.js`, `AdminRoutes.jsx`, `AuthContext.js`, `roles.js`, `ProtectedRoute.js`, `AdminGate.js`, `fileValidation.js`, `logger.js`, Supabase baseline schema, migration `20260720_003000_fc039_040_p0_batch_fix.sql`, `config.toml`, `database.types.ts`, CI workflow, archived E2E spec, internal gap reports.
- Live/tool evidence: not used. This is a static source audit; no DB state, deployment, or runtime verification was performed.
- Assumptions unresolved: whether `20260720_003000_fc039_040_p0_batch_fix.sql` has actually been applied to the live Supabase project, and whether the `csv_files` bucket/policies are currently valid.

---

## Executive Summary
The importer UI shell exists (`CSVImportExport.js`), but the **actual data-import engine is missing**. The component uploads a CSV to Supabase Storage, writes a history row, and stops; there is no Edge Function, cron, trigger, or RPC that reads the file and inserts/updates the target table. A number of DB/UI constraints are also misaligned, which would cause even the history-row insert to fail for some UI options. These findings make the importer unready for alumni/student/employer bulk loads.

---

## Layer 1 — Security / RLS / Auth

| Finding | Evidence | Risk |
|---------|----------|------|
| Route is protected by `allowRoles=['admin','super_admin']`, `requiredPermission="access:all"`, `AdminGate`, and an in-component `isAdmin` check. | `AdminRoutes.jsx:95`, `ProtectedRoute.js:87-91`, `AdminGate.js:11-16`, `CSVImportExport.js:66,347-355` | Acceptable for admin-only UI. |
| `public.csv_import_history` has RLS enabled and only `SELECT` + `INSERT` policies, both creator-scoped (`auth.uid() = user_id`). There are no `UPDATE`/`DELETE` policies; the `UPDATE`/`DELETE` grants added in `20260720` are therefore effectively unusable for `authenticated`. | `baseline_schema.sql:59416`, `baseline_schema.sql:57700`, `baseline_schema.sql:57906`, `baseline_schema.sql:71525-71527`, `20260720_003000_fc039_040_p0_batch_fix.sql:76-79` | **P1**: History status cannot be updated by a backend running as `authenticated`; only `service_role` can. This forces future processors to bypass RLS, which complicates audit controls. |
| `csv_files` storage policies call `public.is_site_admin(auth.uid())`, but the only registered `is_site_admin()` in the codebase takes **no** arguments (`baseline_schema.sql:22586`). The function that accepts a `uuid` is `public.is_admin(uuid)` (`baseline_schema.sql:22000`). The remediation log describes the guard as `is_admin(auth.uid())`, contradicting the migration source. | `20260720_003000_fc039_040_p0_batch_fix.sql:43-70`, `baseline_schema.sql:22586`, `baseline_schema.sql:22000`, `applied_migrations_log.sql:1111-1117` | **P1**: As written, the storage policies contain an invalid function invocation. This must be reconciled and verified against the live DB before the upload path can be trusted. |
| `public.get_table_columns(text)` is `SECURITY DEFINER`, granted `ALL` to `authenticated`, and performs no admin check. Any authenticated caller can enumerate public table schemas. | `baseline_schema.sql:20316`, `baseline_schema.sql:67171-67173`, `CSVImportExport.js:190` | **P2**: Information disclosure; should be `admin`/`service_role` only or wrapped by an admin RPC. |
| `csv_import_history` is not included in the `prevent_audit_modification()` immutability triggers added by the 2026-07-20 remediation. | `20260720_003000_fc039_040_p0_batch_fix.sql:85-127` | **P2**: Import audit rows remain mutable. |
| File path is generated with `Math.random()` and `Date.now()`; no user/org prefix. Collision probability is low but not cryptographically guaranteed. | `CSVImportExport.js:233-234` | **P3** |

---

## Layer 2 — Privacy / PII Handling

| Finding | Evidence | Risk |
|---------|----------|------|
| Imported CSVs may contain PII (names, emails, phone, addresses), but the preview displays raw cell values with no masking. | `CSVImportExport.js:132-182`, `CSVImportExport.js:559-585` | **P2**: On-screen PII preview in admin sessions. |
| Uploaded files are stored in a private `csv_files` bucket, but there is no retention policy, automatic deletion, or lifecycle. | `20260720_003000_fc039_040_p0_batch_fix.sql:31-39` | **P2**: Long-term storage of raw PII files. |
| `supabase/functions/_shared/pii.ts` redaction helpers exist but are not used by the importer or exporter. | `_shared/pii.ts`, `CSVImportExport.js` (no import of redaction helpers) | **P2**: Shared PII tooling is not wired into the import flow. |
| No import-specific consent or DPDP/GDPR notice is surfaced. `PrivacyCenter.jsx` exists but is not linked to import. | `PrivacyCenter.jsx` exists; no import references found | **P2** |
| No encryption at rest beyond Supabase defaults; no tokenization or field-level redaction before storage. | Source review | **P2** |

---

## Layer 3 — Data Integrity / Invariants

| Finding | Evidence | Risk |
|---------|----------|------|
| **No actual import engine.** `CSVImportExport.js` uploads the file and inserts a `csv_import_history` row, then stops. No Edge Function, cron, trigger, or RPC was found that processes the file, validates rows, or writes to `profiles`/`companies`/`events`/`job_postings`. | `CSVImportExport.js:225-271`; grep for `process_csv`, `csv_import_history` in `supabase/functions` returned no matches; no `cron` directory. | **P0**: The module cannot perform its primary function. |
| `validation_mode` UI values are `strict`, `lenient`, `preview`, but the DB `CHECK` constraint only allows `strict`, `skip_invalid`. The `preview` and `lenient` options will violate the constraint on insert. | `CSVImportExport.js:52-56`, `baseline_schema.sql:42004` | **P1**: Preview/lenient modes are broken at the DB layer. |
| `duplicate_strategy` UI values are `skip`, `update`, `error`, but the DB `CHECK` constraint only allows `skip`, `update`, `insert_anyway`. The `error` option will violate the constraint on insert. | `CSVImportExport.js:59-63`, `baseline_schema.sql:42003` | **P1**: Duplicate-handling "Error" mode is broken at the DB layer. |
| `record_count` is set to `previewData.dataRows.length`, which is capped at 5 rows, not the actual file row count. | `CSVImportExport.js:252`, `CSVImportExport.js:150-156` | **P2**: History record counts will be wrong for all files >5 data rows. |
| CSV parsing is naive: `split('\n')` then `split(',')` with simple quote stripping. Does not handle commas inside quoted fields, escaped quotes, CRLF line endings, or BOM. | `CSVImportExport.js:140`, `CSVImportExport.js:147`, `CSVImportExport.js:153` | **P1**: Will corrupt real-world CSV/Excel exports. |
| `CSVExport.js` emits a UTF-8 BOM, but `CSVImportExport.js` does not strip BOM, so re-importing an exported file would mis-map the first column. | `CSVExport.js:190-191`, `CSVImportExport.js:147` | **P2** |
| `target_table` is a free `text` column with no FK or `CHECK` constraint. UI hardcodes a list, but the history table accepts arbitrary strings. | `baseline_schema.sql:41988-42005` | **P2** |
| `csv_import_history.user_id` has no FK to `profiles.id`. | `baseline_schema.sql:41988-42005` | **P2** |
| No idempotency key, file checksum, or batch UUID. | Source review | **P2** |

---

## Layer 4 — Permissions / Role-Based Access

| Finding | Evidence | Risk |
|---------|----------|------|
| Route and component are correctly restricted to `admin`/`super_admin`. `placement_officer` is excluded from `AdminGate`, consistent with `AdminGate.js` comments. | `AdminRoutes.jsx:95`, `AdminGate.js:11-16`, `roles.js:30` | Acceptable. |
| `csv_import_history` rows are visible only to their creator. There is no `super_admin` or admin-wide audit view. | `baseline_schema.sql:57700` | **P2**: An admin cannot review another admin's import history. |
| `requiredPermission="access:all"` resolves to admin/super_admin base permissions. No separate `manage:imports` permission exists. | `authUtils.js:71-115`, `lib/permissions.js:1-28` | **P2**: Coarse-grained; cannot grant import separately. |

---

## Layer 5 — Performance / Large-File Handling

| Finding | Evidence | Risk |
|---------|----------|------|
| `FileReader.readAsText()` loads the entire file into memory; `csv.split('\n')` tokenizes the whole file even though only the first 5 rows are previewed. | `CSVImportExport.js:137-140`, `CSVImportExport.js:150-156` | **P1**: 10 MB CSVs (bucket limit) will allocate large strings in the browser. |
| UI file-size limit is 5 MB; bucket limit is 10 MB. UI rejects 5-10 MB files. | `CSVImportExport.js:49`, `CSVImportExport.js:122-126`, `20260720_003000_fc039_040_p0_batch_fix.sql:36` | **P3**: Inconsistent but safe. |
| No server-side streaming, chunked parsing, or batch insert. No pagination for import history. | Source review | **P1** |
| No row-count or column-count limits. | Source review | **P2** |

---

## Layer 6 — Observability / Logging / Audit

| Finding | Evidence | Risk |
|---------|----------|------|
| `logger.js` is a dev-only console wrapper; it is silent in production and has no Sentry/LogRocket integration. | `logger.js:20-152` | **P2**: Production import failures will not be captured centrally. |
| `csv_import_history` is the only audit artifact. No `activity_log`/`admin_actions`/`feature_access_audit` entry is written on upload, export, or processing. | `CSVImportExport.js`, `CSVExport.js` | **P2**: Import actions are not part of the broader admin audit trail. |
| No metrics for file size, row count, error rate, processing duration, or duplicate count. | Source review | **P2** |
| Status transitions are not logged; `error_details` and `validation_summary` are never populated by the current UI. | `CSVImportExport.js:247-258`, `baseline_schema.sql:41997-42002` | **P1**: The history table records incomplete state. |

---

## Layer 7 — Resilience / Retries / Error Boundaries

| Finding | Evidence | Risk |
|---------|----------|------|
| Generic `ErrorBoundary` wraps the route, but no import-specific retry, exponential backoff, or circuit breaker. | `AdminRoutes.jsx:95` | **P2** |
| Storage upload and history insert are sequential with no compensation. If the history insert fails after storage upload, an orphan file remains in `csv_files`. | `CSVImportExport.js:236-260` | **P2** |
| No idempotency key; repeated clicks may create duplicate storage objects and history rows. | `CSVImportExport.js:225-271` | **P2** |
| No timeout wrapper; `supabaseWithTimeout.js` exists but is not used for uploads. | `supabaseWithTimeout.js` exists; not imported by `CSVImportExport.js` | **P2** |

---

## Layer 8 — Release Safety / Feature Flags

| Finding | Evidence | Risk |
|---------|----------|------|
| The importer is gated only by the global `admin_console_enabled` flag. There is no dedicated `csv_import_enabled`, `bulk_import_enabled`, or per-tenant kill switch. | `AdminRoutes.jsx:87`, `useFeatureFlag.js`, `sidebarNav.js:267` | **P2**: Cannot disable just the importer if it fails in production. |
| The work-order catalog lists the self-serve Excel importer as P0 with a dedicated feature set (`import_jobs`, `import_mappings`, etc.), but none of those objects exist in the active schema. | `apps/reports/2026-07-16_pvos_workorder_catalog/02_new_modules.md:166-186` | **P1**: Planned feature infrastructure is absent. |

---

## Layer 9 — Documentation Truth

| Finding | Evidence | Risk |
|---------|----------|------|
| The 2026-07-20 remediation log describes the `csv_files` guard as `is_admin(auth.uid())`, but the migration source uses `is_site_admin(auth.uid())`. | `applied_migrations_log.sql:1111-1117`, `20260720_003000_fc039_040_p0_batch_fix.sql:47-70` | **P1**: Documentation and code disagree; live state is uncertain. |
| Internal strategy report states the self-serve Excel importer is "15% built" with no import wizard, column mapping, saved mappings, or dry-run. The current `CSVImportExport.js` UI actually provides upload, column mapping, and validation-mode selection, but no backend processing. This contradicts the report's "no import wizard UI, no column mapping" claim. | `apps/reports/2026-07-16_india_hei_positioning_research/05_built_app_vs_strategy_comparison.md:117` | **P2**: Internal gap report is partially stale. |
| No user-facing docs, runbook, or API spec for the importer. | `docs/` directory search returned no importer matches | **P2** |

---

## Layer 10 — Rollback / Undo

| Finding | Evidence | Risk |
|---------|----------|------|
| **No per-import rollback.** No transaction, compensation, or undo workflow. No UI to delete/revert an import batch. | `CSVImportExport.js`, no rollback RPC found | **P0**: A bad import cannot be undone without manual DB surgery. |
| `rollback.yml` only rolls back Vercel deployments; it does not touch data or storage. | `.github/workflows/rollback.yml` | **P2** |
| `csv_import_history` rows are not immutable; if a processor existed, it could overwrite status without an audit trail. | `20260720_003000_fc039_040_p0_batch_fix.sql:85-127` (immutability applied to other tables only) | **P2** |

---

## Layer 11 — CI/CD Verification

| Finding | Evidence | Risk |
|---------|----------|------|
| CI runs lint, build, unit tests, E2E smoke, security scan, DB health check, and a11y scan, but the E2E smoke suite does not include any import test. | `.github/workflows/ci.yml:188-197` | **P2** |
| The only archived import E2E spec explicitly skips real uploads and imports. | `tests_archive/apps/web/tests/e2e/admin-impersonation-csv-import.spec.ts:300-303` | **P1**: No automated test verifies the actual upload or processing path. |
| `db_health_check.sql` does not contain importer-specific invariants (e.g., `csv_files` bucket exists, `csv_import_history` CHECK constraints match UI values, storage policy signatures are valid). | `supabase/scripts/db_health_check.sql` | **P2** |

---

## Layer 12 — Environment Parity

| Finding | Evidence | Risk |
|---------|----------|------|
| `supabase/config.toml` only declares the `images` storage bucket. The `csv_files` bucket is created by a SQL migration, not by the CLI config, so a fresh local reset will miss it unless that migration is copied/applied. | `supabase/config.toml:103-106` | **P1**: Local/staging parity gap. |
| `README_ACTIVE_CHAIN.md` (updated 2026-07-17) does not list migration `20260720_003000_fc039_040_p0_batch_fix.sql` in its active-chain table. | `supabase/migrations/README_ACTIVE_CHAIN.md` | **P1**: Migration may not be part of the documented fresh-reset chain. |
| UI uses `REACT_APP_SUPABASE_*` secrets; CI uses placeholders when secrets are absent. No importer-specific env keys. | `.github/workflows/ci.yml:84-85` | Acceptable. |

---

## Layer 13 — Integration Risk

| Finding | Evidence | Risk |
|---------|----------|------|
| File upload goes directly from the browser to Supabase Storage. There is no Edge Function, webhook, or virus scan between upload and storage. | `CSVImportExport.js:236-242` | **P1**: Malicious files can be stored as long as they pass the extension/MIME checks. |
| No backend processor is triggered after storage upload. The history row is created with `status='pending'` and is never advanced. | `CSVImportExport.js:247-258`; no cron/edge function references | **P0**: End-to-end import flow is incomplete. |
| No email/notification on import completion or failure. | Source review | **P2** |
| `get_table_columns` is called client-side; if it fails, the mapping step cannot proceed. | `CSVImportExport.js:190` | **P2** |

---

## Layer 14 — Cost / Rate Limits

| Finding | Evidence | Risk |
|---------|----------|------|
| No client-side debounce or rate limit on file upload. Admin-only access reduces risk. | `CSVImportExport.js:108-130` | **P2** |
| No per-tenant or per-user import quotas. | Source review | **P2** |
| Storage egress not a concern for private bucket unless signed URLs are generated. | `20260720_003000_fc039_040_p0_batch_fix.sql:31-39` | Acceptable if policies are valid. |
| No cost budget or alert for large imports. | Source review | **P3** |

---

## Layer 15 — Accessibility (UI import screens)

| Finding | Evidence | Risk |
|---------|----------|------|
| The dropzone `Box` is clickable with a mouse but has no `tabIndex`, `role`, or keyboard `onKeyDown` handler. The file input is `display: none`. | `CSVImportExport.js:474-492` | **P2**: Keyboard-only users may struggle to reach the file input. |
| `Select` components have `InputLabel` and `labelId`; MUI will wire `aria-labelledby`. | `CSVImportExport.js:506-524`, `CSVImportExport.js:625-663` | Acceptable. |
| Error/success alerts use MUI `Alert`, which adds `role="alert"`. | `CSVImportExport.js:403-404` | Acceptable. |
| The "View Details" icon button has a tooltip but no `onClick`; it is inert. | `CSVImportExport.js:437-441` | **P2**: Non-functional control, screen-reader dead end. |

---

## Layer 16 — AI / Prompt Regression

| Finding | Evidence | Risk |
|---------|----------|------|
| The importer has no AI-assisted mapping, validation, or auto-match features. No LLM prompts or Edge Functions are invoked. | `CSVImportExport.js`, `supabase/functions` search for `csv_import_history` returned no matches | N/A — no AI surface to regress. |

---

## ClaimSafety Checkpoint

Reviewed by `@ClaimSafety` principles (`prompts/FADOS_V4/15_FADOS_50_OS_COMPLETE.md:248-251`):

1. **No unqualified superlatives.** This report does not claim the importer is "secure", "complete", "enterprise-grade", "production-ready", or "tested".  
2. **Evidence before confidence.** Every finding cites a file path and line number or a clear source-review conclusion.  
3. **Contradictions flagged.** The `is_site_admin(auth.uid())` storage-policy call contradicts the registered function signature and the remediation log description; this is called out as requiring live verification.  
4. **No secrets or PII disclosed.** No tokens, credentials, UUIDs of real users, or sample PII are included.  
5. **Assumptions labeled.** Static audit only; runtime DB state was not verified.

---

## Top 5 Blockers for Gate 3
1. **No import engine** — file upload never results in data being written to target tables.  
2. **DB/UI validation-mode mismatch** — `preview` and `lenient` modes violate `chk_validation_mode`.  
3. **DB/UI duplicate-strategy mismatch** — `error` mode violates `chk_duplicate_strategy`.  
4. **`csv_files` storage policy signature mismatch** — `public.is_site_admin(auth.uid())` does not match the registered zero-argument function.  
5. **No rollback/undo** — a bad import cannot be reversed.
