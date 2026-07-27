-- Migration: drop_dead_functions_with_missing_public_refs
-- Date: 2026-07-27
-- Purpose: Drop forgecircle_ssot functions that still reference public.<name>
--   objects that do not exist in the target schema. These functions are already
--   broken at runtime; removing them completes the public-reference cleanup and
--   prevents broken cutover code from being restored.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DROP FUNCTION IF EXISTS forgecircle_ssot.admin_bulk_resolve_message_reports(uuid[], text, text);
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_delete_event(uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_delete_job(uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_export_message_reports(text, text);
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_message_report_stats();
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_message_reports_paginated(text, text, integer, integer);
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_resolve_message_report(uuid, text, text);
DROP FUNCTION IF EXISTS forgecircle_ssot.approve_super_admin_change(uuid, text);
DROP FUNCTION IF EXISTS forgecircle_ssot.assign_tenant_package(uuid, uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.auto_create_incidents_from_anomalies();
DROP FUNCTION IF EXISTS forgecircle_ssot.check_bookmarked_jobs_limit();
DROP FUNCTION IF EXISTS forgecircle_ssot.create_news_comment_rate_limited(uuid, text, uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.dm_export_user_data(uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.enforce_data_retention();
DROP FUNCTION IF EXISTS forgecircle_ssot.execute_account_deletion(uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.expire_permission_bundles();
DROP FUNCTION IF EXISTS forgecircle_ssot.expire_stale_mentorship_requests();
DROP FUNCTION IF EXISTS forgecircle_ssot.expire_support_sessions();
DROP FUNCTION IF EXISTS forgecircle_ssot.export_table_data(text, integer);
DROP FUNCTION IF EXISTS forgecircle_ssot.get_eligible_students_for_drive(uuid, uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.get_unread_message_count(uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.hard_delete_profile(uuid);
DROP FUNCTION IF EXISTS forgecircle_ssot.report_group_post_rate_limited(uuid, text);
DROP FUNCTION IF EXISTS forgecircle_ssot.request_job_delete(uuid, text);
DROP FUNCTION IF EXISTS forgecircle_ssot.request_my_data_export();
DROP FUNCTION IF EXISTS forgecircle_ssot.should_send_notification(uuid, text);
DROP FUNCTION IF EXISTS forgecircle_ssot.submit_alumni_giving_contribution(uuid, numeric, text, boolean, text, text);
DROP FUNCTION IF EXISTS forgecircle_ssot.user_block(uuid, text);
