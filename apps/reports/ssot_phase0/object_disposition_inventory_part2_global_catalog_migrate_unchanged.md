# Object Disposition Inventory — Part 2: Global Catalog Migrate Unchanged

Auto-generated from `supabase/scripts/object_disposition_inventory_generator.sql`.


| object_name | object_type | kind | rls_enabled | has_tenant_id | has_id | column_count | proposed_disposition | validation_rule |
|-------------|-------------|------|-------------|---------------|--------|--------------|----------------------|-----------------|
| api_versions | table | ordinary table | True | False | True | 8 | global_catalog_migrate_unchanged |  |
| auth_config | table | ordinary table | True | False | True | 5 | global_catalog_migrate_unchanged |  |
| consent_versions | table | ordinary table | True | False | True | 8 | global_catalog_migrate_unchanged |  |
| feature_catalog | table | ordinary table | True | False | True | 13 | global_catalog_migrate_unchanged |  |
| feature_permission_requirements | table | ordinary table | True | False | True | 4 | global_catalog_migrate_unchanged |  |
| package_features | table | ordinary table | True | False | True | 6 | global_catalog_migrate_unchanged |  |
| packages | table | ordinary table | True | False | True | 13 | global_catalog_migrate_unchanged |  |
| permission_catalog | table | ordinary table | True | False | True | 10 | global_catalog_migrate_unchanged |  |
| platform_permission_bundles | table | ordinary table | True | True | True | 11 | global_catalog_migrate_unchanged | tenant_id NOT NULL FK to tenants |
| role_catalog | table | ordinary table | True | False | True | 11 | global_catalog_migrate_unchanged |  |
| role_permissions | table | ordinary table | True | False | False | 3 | global_catalog_migrate_unchanged |  |