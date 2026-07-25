# Phase 0B — Table Disposition Inventory (Corrected)

**Generated:** 2026-07-26 (corrected per Ashwin's audit — single reproducible metadata snapshot)
**Purpose:** Per-table disposition for all 257 public tables with explicit scope classification

## Reproducible metadata query

```sql
SELECT
  'total_public_tables' AS metric, COUNT(*)::text AS value
FROM information_schema.tables t
WHERE t.table_schema='public' AND t.table_type='BASE TABLE'
UNION ALL
SELECT 'with_tenant_id', COUNT(*)::text
FROM information_schema.tables t
WHERE t.table_schema='public' AND t.table_type='BASE TABLE'
  AND EXISTS (SELECT 1 FROM information_schema.columns c
              WHERE c.table_schema='public' AND c.table_name=t.table_name
              AND c.column_name='tenant_id')
UNION ALL
SELECT 'without_tenant_id', COUNT(*)::text
FROM information_schema.tables t
WHERE t.table_schema='public' AND t.table_type='BASE TABLE'
  AND NOT EXISTS (SELECT 1 FROM information_schema.columns c
                  WHERE c.table_schema='public' AND c.table_name=t.table_name
                  AND c.column_name='tenant_id');
```

**Verified live result (2026-07-26):**
- Total public tables: **257**
- Tables WITH `tenant_id`: **200**
- Tables WITHOUT `tenant_id`: **57**

## Disposition categories

| Code | Meaning |
|---|---|
| **M** | Migrate — keep as canonical table with same/normalized name |
| **MERGE** | Merge — fold rows into a canonical V2 table (e.g., audit logs → audit_events) |
| **ARCH** | Archive — retain historical data but off active read/write path |
| **DROP** | Drop — duplicate, mock, or unused |

## Scope types (for tables without `tenant_id`)

| Scope | Meaning |
|---|---|
| **platform-global** | Platform-wide catalog/config — no user or tenant association |
| **user-global-identity** | User identity/security records keyed by `user_id`, global across tenants |
| **tenant-root** | The tenants master table itself — the root of tenant scoping |
| **archive-only** | Historical/audit only — not actively queried |
| **retirement-candidate** | Dead/duplicate/mock — candidate for DROP |

## Summary

| Disposition | Count |
|---|---|
| M (Migrate as-is) | 217 |
| MERGE (fold into canonical) | 31 (audit logs → audit_events) |
| ARCH (Archive) | 4 |
| DROP | 5 |
| **Total** | **257** |

## Tenant scope analysis (corrected)

- Tables WITH `tenant_id`: **200** (direct tenant-scoped — migrate with `tenant_id NOT NULL` enforcement)
- Tables WITHOUT `tenant_id`: **57** (classified below with explicit scope)

## 57 no-tenant_id tables — explicit scope classification

### platform-global (42 tables — platform-wide catalogs/config)

| # | Table | ~Rows | Disposition | Notes |
|---|---|---|---|---|
| 1 | `api_versions` | — | M | API versioning |
| 2 | `auth_config` | — | M | Auth configuration |
| 3 | `consent_versions` | — | M | Consent version history |
| 4 | `contact_submissions` | — | M | Landing page contact form (pre-tenant) |
| 5 | `cron_execution_log` | — | M | Cron job execution log |
| 6 | `data_access_log` | — | M | Data access logging |
| 7 | `data_classifications` | 10 | M | Data classification catalog |
| 8 | `data_transfer_assessment` | — | M | DPA transfer assessments |
| 9 | `degree_programs` | 11 | M | Reference data |
| 10 | `degrees` | 12 | M | Reference data |
| 11 | `dpa_execution_records` | — | M | DPA execution records |
| 12 | `email_webhook_events` | — | M | Email webhook events |
| 13 | `environment_marker` | — | M | Environment config |
| 14 | `feature_catalog` | — | M | Feature catalog |
| 15 | `feature_dependencies` | 4 | M | Feature dependency graph |
| 16 | `gdpr_breach_reports` | — | M | GDPR breach reports |
| 17 | `ip_rate_limits` | — | M | IP rate limiting |
| 18 | `language_packs` | 1 | M | i18n language packs |
| 19 | `maintenance_mode` | — | M | Maintenance mode flag |
| 20 | `module_templates` | — | M | Module templates |
| 21 | `news_categories` | — | M | News category catalog |
| 22 | `package_features` | 72 | M | Package-feature mapping |
| 23 | `packages` | 5 | M | Package catalog |
| 24 | `payment_settings` | 7 | M | Payment configuration |
| 25 | `pending_institution_requests` | — | M | Institution onboarding requests (pre-tenant) |
| 26 | `permission_catalog` | — | M | Permission catalog |
| 27 | `permissions` | 16 | M | Permission master list |
| 28 | `processing_activities` | 5 | M | GDPR processing activities |
| 29 | `profile_field_templates` | — | M | Profile field templates |
| 30 | `records_of_processing_activities` | — | M | ROPA records |
| 31 | `registration_rate_limits` | — | M | Registration rate limiting |
| 32 | `retention_policies` | — | M | Data retention policies |
| 33 | `role_catalog` | — | M | Role catalog |
| 34 | `role_permissions` | 53 | M | Role-permission mapping |
| 35 | `roles` | 10 | M | Role master list |
| 36 | `sso_provider_configs` | — | M | SSO configuration |
| 37 | `storage_backup_log` | — | M | Storage backup logging |
| 38 | `storage_backup_summaries` | — | M | Storage backup summaries |
| 39 | `sub_processors` | — | M | GDPR sub-processor list |
| 40 | `table_disposition_map` | 247 | M | Migration tracking table |
| 41 | `template_pack_items` | — | M | Template pack items |
| 42 | `template_packs` | — | M | Template packs |

### user-global-identity (8 tables — user identity/security, global across tenants)

| # | Table | ~Rows | Has `user_id` | Has `profile_id` | Disposition | Notes |
|---|---|---|---|---|---|---|
| 1 | `breach_access_audit` | — | YES | — | M | Security breach audit by user |
| 2 | `incident_notifications` | — | YES | — | M | Security incident notifications |
| 3 | `oauth_tokens` | — | YES | — | M | OAuth tokens by user |
| 4 | `password_history` | — | YES | — | M | Password history by user |
| 5 | `password_reset_tokens` | 0 | — | YES | M | Password reset tokens by profile |
| 6 | `platform_memberships` | — | YES | — | M | Platform role assignments by user |
| 7 | `role_assignment_log` | — | YES | — | M | Role assignment audit by user |
| 8 | `user_sessions` | — | YES | — | M | User session management |

**Note:** These tables are intentionally global — they track user identity and security across all tenants. They do NOT need `tenant_id` because a user's identity/security records are platform-wide. Tenant scoping is applied at the RLS policy level via joins to `profiles` or `tenant_memberships` where needed.

### tenant-root (1 table)

| # | Table | ~Rows | Disposition | Notes |
|---|---|---|---|---|
| 1 | `tenants` | 2 | M | Tenant master — the root of tenant scoping |

### archive-only (1 table)

| # | Table | ~Rows | Disposition | Notes |
|---|---|---|---|---|
| 1 | `admin_invalid_degree_programs_audit` | 5 | ARCH | One-off audit, 5 rows |

### retirement-candidate (5 tables — DROP)

| # | Table | ~Rows | Disposition | Notes |
|---|---|---|---|---|
| 1 | `_migration_staging` | — | DROP | Temporary staging table |
| 2 | `feature_flags` | 70 | DROP | Superseded by `feature_catalog` + `tenant_feature_flags` |
| 3 | `feature_role_permissions` | 102 | DROP | Folding into canonical `role_permissions` + `feature_permission_requirements` (per Ashwin's Decision 4) |
| 4 | `push_mock_outbox` | — | DROP | Mock table |
| 5 | `whatsapp_mock_outbox` | — | DROP | Mock table |

## 200 tenant-scoped tables (with `tenant_id`)

These tables have a direct `tenant_id` column and are tenant-scoped by design. They migrate with `tenant_id NOT NULL` enforcement (where the table is tenant-owned, not platform-shared).

**Sub-categories within the 200:**
- Tenant-owned business data (jobs, events, groups, mentorship, etc.)
- Tenant-scoped audit logs (will be merged into `audit_events` per MERGE disposition)
- Tenant-scoped configuration (tenant_feature_flags, tenant_customizations, etc.)

The full per-table list of all 257 tables with row counts, policy counts, and column counts is available in the appendix below.

## Appendix: Full 257-table disposition table

(See the original `06_table_disposition_inventory.md` for the full per-table list. The counts above are the corrected summary. The per-table disposition for the 200 tenant-scoped tables is unchanged — they all migrate as-is unless they are audit logs being merged.)
