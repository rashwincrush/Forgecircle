# MIGRATION SEMANTIC PORTABILITY AUDIT

**Date:** 2026-06-09
**Mode:** Discovery Only

---

## Executive Summary

| Source | Total Migrations | Directly Portable | Needs Rewrite | Reject |
|--------|---------------|-------------------|---------------|--------|
| Standalone (already in canonical) | 54 | 52 (96%) | 2 (4%) | 0 |
| Tenant | 35 | 1 (3%) | 0 | 34 (97%) |

**Verdict:** The canonical repo already contains virtually all standalone-safe migrations. The tenant repo's migrations are deeply coupled to `institution_id` multi-tenancy and would require substantial rewrite to port. **No migration porting is required before PR.**

---

## Standalone Migrations (Already in Canonical)

All standalone migrations are already present in the canonical repo. They are:
- **NO tenant_id/workspace_id**
- **NO AMET project refs**
- **User-scoped RLS** (auth.uid() checks)
- **Directly production-ready**

Notable standalone migrations confirming canonical completeness:

| Migration | Purpose | In Canonical? |
|-----------|---------|---------------|
| `xxxxxx_harden_job_approval_flow.sql` | Job approval security hardening | YES |
| `xxxxxx_jobs_notifications.sql` | Job application notification triggers | YES |
| `xxxxxx_events_notifications.sql` | Event RSVP/reminder triggers | YES |
| `xxxxxx_fix_directory_company_preference.sql` | Directory company filter fix | YES |
| `20241209_groups_clean_slate_rls.sql` | Group RLS consolidation (28 policies) | YES |
| `20241210_notifications_consolidation.sql` | Notification system consolidation | YES |
| `20241211_groups_rate_limits_and_rpcs.sql` | Group rate limiting (5/day) | YES |
| `20250429_pg_cron_job_alerts_and_digest.sql` | Cron: weekly digest + job alerts | YES |
| `20260503_setup_event_reminders_cron.sql` | Cron: event reminders | YES |
| `20260603_fix_offer_letter_critical_gaps.sql` | Offer letter flow fixes | YES |
| `20260603_fix_offer_letter_notification_types.sql` | Offer letter notifications | YES |
| `20260603_add_offer_withdrawal_and_expiration.sql` | Offer withdrawal + expiration | YES |
| `20260607_revoke_anon_from_security_definer_functions.sql` | Security: revoke anon from admin functions | YES |
| `20260607_sec001_batch_1b_revoke_anon_admin_security_functions.sql` | Security: batch anon revoke | YES |
| `20260610_add_foreign_key_indexes.sql` | Performance: FK indexes + activity log | YES |

---

## Tenant Migrations (Reviewed for Portability)

| Migration | Tables | Tenant_ID? | Standalone-Safe? | Port Risk |
|-----------|--------|------------|-------------------|-----------|
| `20260413290000_offer_letter_flow.sql` | job_applications, notifications | YES (institution_id) | **NO** | HIGH — Canonical already has offer letter flow |
| `20260413210000_group_membership_notification_triggers.sql` | group_members, notifications | YES (institution_id) | **NO** | HIGH — Canonical already has group notifications |
| `20260413220000_message_notification_rpc.sql` | messages, notifications | YES (institution_id) | **NO** | HIGH — Canonical already has message notifications |
| `202604141600_notification_batching_system.sql` | notification_batches, notifications | YES (institution_id) | **NO** | HIGH — Would need substantial rewrite |
| `202604141500_pg_cron_automated_tasks.sql` | rate_limit_logs, notifications, jobs | YES (institution_id) | **NO** | HIGH — Canonical already has pg_cron tasks |
| `20260105_rate_limiting_system.sql` | rate_limit_tracker, rate_limit_configs | YES (institution_id) | **NO** | HIGH — Canonical already has rate limiting |
| `20260105_audit_logging_enhancement.sql` | admin_audit_log, institutions | YES (institution_id) | **NO** | HIGH — Canonical already has activity_logs |
| `20260105_storage_rls_complete.sql` | storage.buckets, storage.objects | YES (institution_id in metadata) | **NO** | HIGH — Would need rewrite |
| `20251227_security_hardening.sql` | storage.buckets, admin_audit_log | YES (institution_id) | **NO** | HIGH — Canonical has equivalent security |
| `20260105_complete_rls_policies.sql` | 50+ tables | YES (institution_id) | **NO** | HIGH — 50+ institution-scoped policies |
| `20260105_function_security_hardening.sql` | profiles, auth.users | YES (institution_id) | **NO** | HIGH — All functions check my_institution_id() |
| `20260410160000_enable_rls_messages_complete.sql` | messages, conversations | YES (institution_id) | **NO** | HIGH — Institution-scoped RLS |
| `202604140001_rate_limit_error_code_fix.sql` | rate_limit_logs | NO (but institution context) | MAYBE | MEDIUM — Minor rewrite needed |
| `20260413240000_health_check_alerting.sql` | system_health_checks | YES (institution_id) | **NO** | HIGH — Would need rewrite |

---

## Canonical Already Has These "Missing" Features

Feature gaps identified in the first audit were actually **already present** in canonical:

| "Gap" | Canonical Evidence |
|-------|-------------------|
| Offer letter / hiring lifecycle | `ApplicationTracking.js` with offered/hired statuses, `offer_letters` table, `get_offer_letter_for_applicant` RPC |
| Job approval hardening | `xxxxxx_harden_job_approval_flow.sql` in canonical |
| Job notifications | `xxxxxx_jobs_notifications.sql` + `send-job-notification` edge function |
| Event notifications | `xxxxxx_events_notifications.sql` + `send-event-reminders` edge function |
| Group notification triggers | `20251214_fix_group_notifications_step1.sql`, `step2.sql` |
| Notification batching | `20250429_pg_cron_job_alerts_and_digest.sql` (weekly digest) |
| pg_cron automated tasks | `20250429_pg_cron_job_alerts_and_digest.sql`, `20260503_setup_event_reminders_cron.sql` |
| Rate limiting | `20241211_groups_rate_limits_and_rpcs.sql`, `20260607000001_enable_rls_on_registration_rate_limits.sql` |
| Audit logging | `activity_logs` table, 18 migrations with audit inserts |
| Storage RLS | Multiple migrations with storage.bucket RLS policies |
| Security hardening | `20260607_revoke_anon_from_security_definer_functions.sql`, `20260607_sec001_batch_1b...` |

---

## True Gaps (Confirmed Missing from All Sources)

| Gap | Tenant Has? | Portable? | Effort | Priority |
|-----|-------------|-----------|--------|----------|
| Notification batching/deduplication (60s window) | YES | Needs rewrite | HIGH | LOW |
| Advanced rate limiting (IP-based, multi-action) | YES | Needs rewrite | HIGH | LOW |
| Feature flags / entitlements system | YES | Needs rewrite | MEDIUM | LOW |
| Health check monitoring dashboard | YES | Needs rewrite | HIGH | LOW |
| Cross-tenant features (N/A for standalone) | YES | N/A | N/A | REJECT |

---

## Recommendation

**No migration porting is required before PR.** The canonical repo contains all standalone-safe migrations. Any tenant-only features that might add value require substantial rewrite to remove `institution_id` scoping and are **backlog items, not blockers.**

---

**MIGRATION AUDIT COMPLETE.**
