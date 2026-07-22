-- ============================================================================
-- Chunk 15: User profile and activity tables tenant isolation
-- Date: 2026-07-22
-- Tables: user_activity_logs, profile_approval_log, profile_bookmarks,
--         profile_approval_audit, user_roles, security_questions,
--         revoked_sessions, telegram_verification_tokens, dashboard_preferences,
--         profile_views, user_resumes, achievements, account_deletion_requests,
--         blocked_user_actions_log, clarification_requests, avatar_upload_log,
--         education_history
-- ============================================================================

-- Part 1: Add tenant_id columns, backfill, set NOT NULL + default + indexes
-- (Applied in 3 sub-parts via MCP due to profile_approval_audit immutability trigger)

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 17 tables

-- Part 3: Make 5 SECURITY DEFINER functions tenant-aware:
--   log_profile_view: set tenant_id on INSERT, filter by tenant on EXISTS check
--   toggle_profile_bookmark: set tenant_id on INSERT, filter by tenant on lookup
--   request_account_deletion: set tenant_id on INSERT, filter by tenant on pending check
--   set_my_security_question: set tenant_id on INSERT/UPSERT
--   assign_user_role: set tenant_id on INSERT
