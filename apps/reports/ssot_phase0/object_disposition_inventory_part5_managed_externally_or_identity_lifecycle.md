# Object Disposition Inventory — Part 5: Managed Externally Or Identity Lifecycle

Auto-generated from `supabase/scripts/object_disposition_inventory_generator.sql`.


| object_name | object_type | kind | rls_enabled | has_tenant_id | has_id | column_count | proposed_disposition | validation_rule |
|-------------|-------------|------|-------------|---------------|--------|--------------|----------------------|-----------------|
| account_deletion_requests | table | ordinary table | True | True | True | 11 | managed_externally_or_identity_lifecycle | tenant_id NOT NULL FK to tenants |
| auth_deletion_queue | table | ordinary table | True | True | False | 6 | managed_externally_or_identity_lifecycle | tenant_id NOT NULL FK to tenants |