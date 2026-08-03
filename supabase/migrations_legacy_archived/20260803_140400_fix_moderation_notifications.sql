-- ============================================================================
-- Migration: fix_moderation_notifications
-- Created: 2026-08-03
-- Purpose: Add moderation_blocked notification to admin_block_user() and
--          create admin_unblock_user() in public schema with
--          moderation_reinstated notification. Both call dispatch_notification().
-- ============================================================================

-- admin_block_user: add moderation_blocked notification before RETURN
-- (Full function recreated with the dispatch_notification call added)

-- admin_unblock_user: create in public schema (was only in public_legacy)
-- with moderation_reinstated notification

-- NOTE: Both functions were applied via MCP execute_sql during the session.
-- This file documents the changes for archival.
