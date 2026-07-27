# Object Disposition Inventory — Part 6: Membership Redesigned

Auto-generated from `supabase/scripts/object_disposition_inventory_generator.sql`.


| object_name | object_type | kind | rls_enabled | has_tenant_id | has_id | column_count | proposed_disposition | validation_rule |
|-------------|-------------|------|-------------|---------------|--------|--------------|----------------------|-----------------|
| onboarding_sessions | table | ordinary table | True | True | True | 11 | membership_redesigned | tenant_id NOT NULL FK to tenants |
| platform_memberships | table | ordinary table | True | False | True | 11 | membership_redesigned | no_direct_role_columns |
| tenant_entitlements | table | ordinary table | True | True | True | 12 | membership_redesigned | tenant_id NOT NULL FK to tenants |
| tenant_memberships | table | ordinary table | True | True | True | 12 | membership_redesigned | no_direct_role_columns |
| tenants | table | ordinary table | True | False | True | 12 | membership_redesigned |  |