-- ============================================================================
-- Chunk 18: Email/notification system tables tenant isolation
-- Date: 2026-07-22
-- Tables: email_rate_limits, notification_digest_queue, email_templates,
--         email_suppression, email_consent_audit, notification_delivery_log,
--         notification_provider_configs, smtp_settings, email_action_tokens,
--         email_template_versions, email_preferences
-- ============================================================================

-- Part 1: Add tenant_id columns, backfill, set NOT NULL + default + indexes
-- Backfill: recipient_id -> profiles.tenant_id (notification_digest_queue, notification_delivery_log)
--           user_id -> profiles.tenant_id (email_suppression, email_consent_audit, email_preferences)
--           created_by -> profiles.tenant_id (email_action_tokens)
--           template_id -> email_templates.tenant_id (email_template_versions)
--           Config tables (email_rate_limits, email_templates, notification_provider_configs,
--           smtp_settings) backfilled to default tenant (platform-level config)

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 11 tables

-- Part 3: Make 3 SECURITY DEFINER functions tenant-aware:
--   create_email_action_token: set tenant_id on INSERT
--   create_email_template: set tenant_id on INSERT for both email_templates and email_template_versions
--   accumulate_notification_digest: set tenant_id on INSERT, filter by tenant on lookup
