-- ============================================================================
-- MIGRATION: Drop legacy news_select_published policy
-- Date: 2026-06-14
-- Reason:
--   news_select_published (created in 20250608_add_news_polls_resources.sql)
--   lacks a group membership check. As a PERMISSIVE SELECT policy it was OR'd
--   with news_select, allowing any fc_is_fully_approved user to read ALL
--   published news including group-private announcements.
--   The consolidated news_select policy in 20260614_news_enterprise_read_tracking.sql
--   correctly enforces group membership. This migration removes the unsafe legacy policy.
--
-- Safe to re-run: DROP POLICY IF EXISTS is idempotent.
-- Applied live via MCP on 2026-06-14. This file ensures local/staging parity.
-- ============================================================================

DROP POLICY IF EXISTS news_select_published ON public.news;
