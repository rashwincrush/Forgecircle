# B2F Uncalled Backend Surface — Dependency Audit

Date: 2026-07-29

## Method
Static dependency check against the live database:
- Function is in `legacy_uncalled_surface` (not called by the frontend per B2F call trace).
- Function is **not referenced** in the body of any other non-aggregate `public` function.
- Function is **not** a trigger or referenced in trigger definitions.
- Function is **not** referenced in any `public` view or materialized view definition.
- Table is in `legacy_uncalled_surface` and is **not referenced** by any public view/materialized view and has **no foreign-key** relationships.

> **Caveat:** This is a static, in-database audit. Functions/tables may still be invoked by edge functions, external scripts, CI, or future features. Removal should be reviewed manually before execution.

## Results

### Functions
- **Total uncalled functions in `legacy_uncalled_surface`:** 702
- **Statically unreferenced function occurrences:** 295
- **Sample (first 50):**
  1. `_http_request_compat`
  2. `accept_group_invitation`
  3. `accept_job_offer`
  4. `add_creator_to_group_members`
  5. `admin_approve_user_with_notification`
  6. `admin_delete_group_post`
  7. `admin_delete_user_fallback`
  8. `admin_moderate_group`
  9. `admin_pending_feed`
  10. `admin_set_group_approval`
  11. `admin_toggle_job_verification`
  12. `admin_total_profiles`
  13. `admin_unblock_user`
  14. `admin_update_profile_approval_temp`
  15. `advance_onboarding_step`
  16. `app_profile_is_approved`
  17. `apply_default_link_to_upcoming_sessions`
  18. `apply_job_ratelimited`
  19. `approve_export_request`
  20. `assert_no_bypass_rls_grants_anon`
  21. `auto_close_expired_drives`
  22. `auto_confirm_email`
  23. `auto_expire_offer_letters`
  24. `auto_expire_offers`
  25. `backfill_profile_emails`
  26. `can_comment_group`
  27. `can_comment_on_post`
  28. `can_post_group`
  29. `can_read_post`
  30. `check_dashboard_rate_limit`
  31. `check_dpdp_grievance_sla`
  32. `check_job_alert_rate_limit`
  33. `check_job_deadlines`
  34. `check_message_attachment_size`
  35. `check_rate_limit_db`
  36. `check_reunion_reminders`
  37. `claim_role`
  38. `cleanup_expired_data_exports`
  39. `cleanup_expired_impersonation_sessions`
  40. `cleanup_expired_reset_data`
  41. `cleanup_expired_revoked_sessions`
  42. `cleanup_expired_telegram_tokens`
  43. `cleanup_ip_rate_limits`
  44. `cleanup_old_digests`
  45. `cleanup_old_notifications`
  46. `cleanup_old_rate_limit_buckets`
  47. `cleanup_payment_rate_limits`
  48. `convert_trial_to_paid`
  49. `count_matching_job_alerts`
  50. `create_controlled_notification`

### Tables
- **Total uncalled tables/views in `legacy_uncalled_surface`:** 177
- **Statically unreferenced tables:** 24
- **List:**
  1. `_migration_staging`
  2. `_phase_d_cutover_manifest`
  3. `activity_log`
  4. `admin_invalid_degree_programs_audit`
  5. `ai_rate_limit_windows`
  6. `api_versions`
  7. `auth_config`
  8. `cron_execution_log`
  9. `email_rate_limits`
  10. `email_webhook_events`
  11. `environment_marker`
  12. `feature_access_audit`
  13. `ip_rate_limits`
  14. `job_portal_audit_log`
  15. `job_portal_config`
  16. `notification_audit`
  17. `programs`
  18. `registration_rate_limits`
  19. `security_question_attempts`
  20. `sso_provider_configs`
  21. `storage_backup_log`
  22. `storage_backup_summaries`
  23. `system_analytics`
  24. `table_disposition_map`

## Recommended next step
1. Review the 295 unreferenced functions and 24 unreferenced tables for business relevance.
2. Check edge functions, migrations, and external callers before removing.
3. After review, generate a drop migration for the confirmed-dead items and re-run the B2F traceability validation.
