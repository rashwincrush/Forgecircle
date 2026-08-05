-- ═══════════════════════════════════════════════════════════════
-- GAP 1: Insert template configs into tenant_landing_pages
-- Maps each tenant to their story + industry + visual_style
-- ═══════════════════════════════════════════════════════════════
-- Applied via Supabase MCP apply_migration on 2026-08-10
-- Migration name: connect_landing_page_templates_to_tenants

-- 6 rows inserted into tenant_landing_pages (one per tenant)
-- 3 rows inserted into tenant_entitlements (missing entitlements for BIT Bangalore, Chennai Alumni, Mumbai University)
-- 6 rows updated in tenants (landing_page_variant + settings.discipline)
-- 3 rows inserted into tenant_landing_page_upload_links (designer upload tokens for real tenants)

-- This file is the archived record of the MCP-applied migration.
-- The actual SQL was applied directly via the Supabase MCP apply_migration tool.
