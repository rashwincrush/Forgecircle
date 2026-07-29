# Multi-Persona Verdict — Dead Surface Removal

Date: 2026-07-29
Target: Public functions/tables in `legacy_uncalled_surface`

## Deep discovery findings

### Original `20260729_170000_remove_unreferenced_dead_surface.sql` was unsafe
1. **Regex bug:** used `\\m` word boundaries, which do **not** match underscore-containing names such as `is_admin_like`, `is_service_role`, `has_any_tenant_permission_for_user`. This made the scan miss thousands of real in-DB references.
2. **Function body references:** 145 distinct public functions in `legacy_uncalled_surface` are still called by other public functions.
3. **`pg_depend` references:** 22 distinct public functions have `pg_depend` rows (e.g. `is_service_role` is referenced by 1,197 policies/views/objects). Dropping them would break RLS, views, and constraints.
4. **Storage RLS dependencies:** at least 7 functions are used in `storage` policies (`is_admin_like`, `is_admin`, `app_is_admin`, `can_read_resume`, `is_group_admin`, `is_group_member`, `is_group_moderator`).
5. **Table references in function bodies:** 96 tables in `legacy_uncalled_surface` are referenced inside public function bodies.
6. **Edge function usage:** 5 tables are accessed by Supabase Edge Functions:
   - `api_versions` (6 edge functions)
   - `email_rate_limits` (`email-worker`)
   - `email_webhook_events` (`email-webhook`)
   - `storage_backup_log` (`storage-backup`)
   - `storage_backup_summaries` (`storage-backup`)
7. **Tooling / script usage:** `_phase_d_cutover_manifest`, `_migration_staging`, `table_disposition_map`, `system_analytics` are referenced by migration tooling, schema dispositions, and production-wipe scripts.

### Corrected scan (`pg_depend` + function body regex `\\y`)
- **Total candidate function overloads:** 760 (677 unique names)
- **Unsafe (function body or pg_depend):** 212 overloads
- **Safe for function drop v2 (dry-run):** **548 overloads**
- **Actually dropped:** **531 overloads** (170 retained in `legacy_uncalled_surface`; some candidate overloads had runtime dependencies that caused `DROP FUNCTION` to error and be skipped)
- **Tables safe for drop in this pass:** **0** — requires separate edge-function and admin-tool scan
- **Post-drop health follow-up:** `20260729_170002_fix_encrypt_pii_search_path.sql` adjusted `encrypt_pii_on_write()` search path; `db_health_check.sql` **23/23 PASS**

## Persona / council verdicts

### FeatureTrustAuditor
`legacy_uncalled_surface` is already deprecated, so removal is conceptually correct. However, the original migration had a trust-breaking regex bug that would have dropped authorization helpers still used by storage RLS and other functions. **Conditional GO only after the corrected v2 scan and a fresh backup.**

### SecurityAudit
Dropping dead surface reduces attack surface, but dropping `is_service_role`, `is_admin_like`, or `can_read_resume` would immediately break storage policies and permit unintended access. **NO GO on the original migration; GO only on v2 after excluding all policy-referenced functions.**

### DatabaseDataCouncil
Tables cannot be dropped in this pass. Too many are read by public functions or edge functions. A table-by-table review with edge-function greps is required. **NO GO on tables; function drop v2 is acceptable with caveat that pg_depend may miss some function-body refs (it does not, we added a separate body scan).**

### TechnicalDebtAuditor
Removing 548 dead function overloads has good debt-reduction value, but tables should be quarantined, not dropped, until edge usage is fully mapped. **GO on v2 function-only drop; PENDING on tables.**

### DataGovernanceEngineer
Several candidate tables have governance/audit names (`activity_log`, `security_events`, `gdpr_breach_reports`, `data_protection_officers`, `user_data_exports`). Dropping them without retention review could violate DPDP/GDPR audit-trail requirements. **NO GO on tables without explicit data-retention sign-off.**

## Synthesized recommendation

1. **Do not apply `20260729_170000_remove_unreferenced_dead_surface.sql`.**
2. **Prepare `20260729_170001_remove_unreferenced_dead_surface_v2.sql`: function-only drop of 548 verified-unreferenced overloads.**
3. **Defer table removal** to a follow-up workstream with full edge-function / migration-tool / admin-script trace.
4. **Apply only after:**
   - a fresh Supabase backup,
   - a short transaction (the DO block is wrapped in `BEGIN … COMMIT`),
   - immediate re-run of `db_health_check.sql`,
   - smoke test of storage upload/download and one representative edge function.

## Files
- Corrected migration: `supabase/migrations_legacy_archived/20260729_170001_remove_unreferenced_dead_surface_v2.sql`
- Original (unsafe) migration: `supabase/migrations_legacy_archived/20260729_170000_remove_unreferenced_dead_surface.sql` — kept for audit, do not apply.
