# P3 01 Batch 1 — RLS InitPlan Optimization Plan

**Date:** 2026-06-07
**Batch:** 1 — Admin/System Tables
**Tables:** admin_analytics_audit_log, admin_impersonation_sessions, admin_narratives, email_consent_audit, email_logs, email_preferences, email_queue, email_rate_limits, email_suppression
**Policies:** 13
**Risk:** Low

---

## Policy Detail Table

| # | Table | Policy | Command | Roles | Current USING | Current WITH CHECK | Auth Call |
|---|-------|--------|---------|-------|---------------|-------------------|-----------|
| 1 | admin_analytics_audit_log | Admin can insert analytics logs | INSERT | authenticated | — | `EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() AND profiles.role = ANY(...))` | `auth.uid()` |
| 2 | admin_impersonation_sessions | admin_impersonation_sessions_insert_admin | INSERT | authenticated | — | `(admin_id = auth.uid()) AND EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = ANY(...))` | `auth.uid()` |
| 3 | admin_impersonation_sessions | admin_impersonation_sessions_select_own | SELECT | authenticated | `(admin_id = auth.uid()) AND EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = ANY(...))` | — | `auth.uid()` |
| 4 | admin_impersonation_sessions | admin_impersonation_sessions_update_own | UPDATE | authenticated | `(admin_id = auth.uid()) AND EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = ANY(...))` | — | `auth.uid()` |
| 5 | admin_narratives | Admins see college narratives | SELECT | public | `EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() AND profiles.role = ANY(...))` | — | `auth.uid()` |
| 6 | admin_narratives | admin_narratives_admin_select | SELECT | public | `_is_admin(auth.uid())` | — | `auth.uid()` |
| 7 | email_consent_audit | Admins can view consent audit | SELECT | public | `EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() AND profiles.role = ANY(...))` | — | `auth.uid()` |
| 8 | email_logs | Admins can view email logs | SELECT | public | `EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() AND profiles.role = ANY(...))` | — | `auth.uid()` |
| 9 | email_preferences | Users can read own preferences | SELECT | public | `(user_id = auth.uid())` | — | `auth.uid()` |
| 10 | email_preferences | Users can update own preferences | UPDATE | public | `(user_id = auth.uid())` | — | `auth.uid()` |
| 11 | email_queue | users_can_read_own_email_queue | SELECT | authenticated | `(recipient_user_id = auth.uid())` | — | `auth.uid()` |
| 12 | email_rate_limits | service_role_can_manage_rate_limits | ALL | public | `(auth.role() = 'service_role'::text)` | — | `auth.role()` |
| 13 | email_suppression | Admins can manage suppression | ALL | public | `EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() AND profiles.role = ANY(...))` | — | `auth.uid()` |

---

## Transformation Plan

All transformations are simple wrapper replacements:

| Before | After |
|--------|-------|
| `auth.uid()` | `(select auth.uid())` |
| `auth.role()` | `(select auth.role())` |

Every policy keeps:
- Same name
- Same permissive/restrictive nature
- Same roles
- Same command (SELECT/INSERT/UPDATE/ALL)
- Same logical expression structure

---

## Risk Assessment

| Risk | Level | Mitigation |
|------|-------|------------|
| Access semantics change | None | Only wrapper added, no logic change |
| Performance regression | None | Optimizer will evaluate once per query |
| Admin lockout | Low | All admin policies use same pattern; test with admin user |
| Service role impact | None | email_rate_limits only; service_role unaffected |

---

## Test Plan

After migration:
1. Re-run security advisor (anon count must remain 21)
2. Re-run performance advisor (auth_rls_initplan warnings for these tables should disappear)
3. Build must pass
4. No access regression for admin users
