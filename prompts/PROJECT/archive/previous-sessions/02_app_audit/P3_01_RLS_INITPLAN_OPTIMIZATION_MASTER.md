# P3 01 — RLS InitPlan Optimization Master

**Date:** 2026-06-07
**Phase:** 1 — RLS InitPlan Optimization
**Status:** IN PROGRESS — Batch 1 ready

---

## Scope

Total policies with unwrapped auth function calls: **84**
Unique tables affected: **~40+**

---

## Module Groups

| Module | Tables | Policy Count | Risk |
|--------|--------|-------------|------|
| Admin/System | admin_analytics_audit_log, admin_impersonation_sessions, admin_narratives, email_*, blocked_user_actions_log, feature_flags | ~20 | **Low** |
| AI/Other | ai_usage_logs, application_insights, alert_transition_suggestions, calendar_consent_audit | ~8 | Low |
| Companies/Team | companies, company_team_members | ~8 | Medium |
| Messages/DM | dm_messages, dm_threads, conversations, connections | ~8 | Medium |
| Jobs/Offers | job_offer_responses, jobs, job_applications, job_alerts, job_bookmarks | ~12 | Medium |
| Groups/Polls | groups, group_polls, group_comments, group_documents, group_posts, group_post_reports, group_rate_limits | ~15 | Medium |
| Profiles/Directory | profiles | ~5 | Medium |
| Mentorship | mentorship_plans, mentorship_sessions, mentorship_requests | ~6 | Medium |
| Events | events, event_attendees, event_rsvps, event_feedback | ~8 | Medium |
| Notifications | notifications, notification_preferences | ~4 | Low |
| Storage-adjacent | resumes, documents | ~2 | Low |
| User exports/privacy | user_exports, privacy_settings, profile_views, profile_analytics | ~5 | Low |

---

## Batch Plan

| Batch | Tables | Policies | Module | Risk |
|-------|--------|----------|--------|------|
| Batch 1 | admin_analytics_audit_log, admin_impersonation_sessions, admin_narratives, email_consent_audit, email_logs, email_preferences, email_queue, email_rate_limits, email_suppression | 13 | Admin/System | **Low** |
| Batch 2 | ai_usage_logs, application_insights, alert_transition_suggestions, calendar_consent_audit, blocked_user_actions_log, feature_flags | TBD | Admin/System+AI | Low |
| Batch 3 | companies, company_team_members | TBD | Companies | Medium |
| Batch 4 | dm_messages, dm_threads, conversations | TBD | Messages | Medium |
| Batch 5 | jobs, job_applications, job_offer_responses | TBD | Jobs | Medium |
| Batch 6 | groups, group_polls, group_comments, group_documents | TBD | Groups | Medium |
| Batch 7 | profiles | TBD | Profiles | Medium |
| Batch 8 | events, event_attendees, event_rsvps, event_feedback | TBD | Events | Medium |
| Batch 9 | notifications, notification_preferences | TBD | Notifications | Low |
| Batch 10 | Remaining tables | TBD | Various | Low-Medium |

---

## Rules

1. Replace `auth.uid()` with `(select auth.uid())` where semantically identical.
2. Replace `auth.role()` with `(select auth.role())` where semantically identical.
3. Do not alter role logic, ownership logic, policy command type, or table access scope.
4. Do not convert restrictive policies into permissive policies.
5. Every batch gets a migration and a rollback.
6. Every batch gets before/after advisor proof.
7. Stop if anon SECURITY DEFINER count changes from 21.
8. Stop if build fails.
9. Stop if access tests fail.

---

## Next Step

Start **Batch 1** — Admin/system tables (lowest risk).
