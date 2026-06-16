# P3 01 Batch 2 — RLS InitPlan Optimization Plan

**Date:** 2026-06-07
**Batch:** 2 — AI/Email Templates/Insights Tables
**Tables:** ai_usage_logs, alert_transition_suggestions, application_insights, calendar_consent_audit, email_templates, email_template_versions
**Policies:** 10
**Risk:** Low

---

## Policy Detail Table

| # | Table | Policy | Command | Roles | Auth Call |
|---|-------|--------|---------|-------|-----------|
| 1 | ai_usage_logs | Users see own AI logs | SELECT | public | `auth.uid()` |
| 2 | ai_usage_logs | ai_usage_logs_own_insert | INSERT | public | `auth.uid()` |
| 3 | ai_usage_logs | ai_usage_logs_own_select | SELECT | public | `auth.uid()` |
| 4 | alert_transition_suggestions | Users can update own pending suggestions | UPDATE | authenticated | `auth.uid()` |
| 5 | alert_transition_suggestions | Users can view own transition suggestions | SELECT | authenticated | `auth.uid()` |
| 6 | application_insights | Users can view own application insights | SELECT | authenticated | `auth.uid()` |
| 7 | calendar_consent_audit | users_can_view_own_consent_audit | SELECT | authenticated | `auth.uid()` |
| 8 | email_templates | Admins can manage email templates | ALL | public | `auth.uid()` |
| 9 | email_template_versions | Admins can view template versions | SELECT | public | `auth.uid()` |
| 10 | email_template_versions | admins_read_email_template_versions | SELECT | public | `auth.uid()` |

---

## Transformation Plan

All transformations: `auth.uid()` → `(select auth.uid())`

Every policy keeps:
- Same name
- Same permissive/restrictive nature
- Same roles
- Same command
- Same logical expression structure

---

## Risk Assessment

| Risk | Level | Mitigation |
|------|-------|------------|
| Access semantics change | None | Only wrapper added |
| Performance regression | None | Optimizer will evaluate once per query |
| User lockout | None | Own-data policies; user still matches own ID |
| Admin lockout | None | Admin policies use same role check pattern |
