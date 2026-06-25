# Phase 5 — MCP Production Placement DB Discovery

**Date:** 2026-06-25  
**Project:** Alumni-Standalone (`sjksibkuxvduuuvakwqx`)  
**Branch:** `local-source-of-truth-2026-06-25`

---

## 1. `app_role_enum` includes `placement_officer`

```sql
SELECT enumlabel FROM pg_enum WHERE enumtypid = (SELECT oid FROM pg_type WHERE typname = 'app_role_enum');
```

Result: `alumni`, `employer`, `admin`, `super_admin`, `student`, `mentor`, `placement_officer`

**Verdict:** ✅ PROVEN_OK

---

## 2. Profile constraints allow `placement_officer`

```sql
SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conrelid = 'public.profiles'::regclass AND contype = 'c';
```

Result includes:
- `CHECK (((role)::text = ANY (ARRAY['student', 'alumni', 'employer', 'admin', 'super_admin', 'mentor', 'placement_officer'])))`
- `CHECK (((role)::text = ANY (ARRAY['student', 'alumni', 'employer', 'admin', 'super_admin', 'placement_officer'])))`

**Verdict:** ✅ PROVEN_OK

---

## 3. Placement officer test account exists

Checked `auth.users` and `public.profiles` for `placement.officer@forgecircle.in`:

| Table | Result |
|-------|--------|
| `auth.users` | ❌ Not found |
| `public.profiles` | ❌ Not found |

**Verdict:** ❌ MISSING — The canonical placement officer test account is not present in the MCP project. The canonical seed was never applied because it targeted the local Supabase endpoint.

---

## 4. Student test account/profile exists

Checked `auth.users` and `public.profiles` for known student accounts:

| Email | Role | Status |
|-------|------|--------|
| `forgeashtech@gmail.com` | `student` | ✅ Exists in both `auth.users` and `profiles` |
| `student1@example.com` | — | ❌ Not found |
| `student@example.com` | — | ❌ Not found |

**Verdict:** ⚠️ PARTIAL — One student test account exists (`forgeashtech@gmail.com`), but the canonical `student1@example.com` is missing. The existing account may be a legacy smoke-test account that should be rotated later.

---

## 5. Placement feature flags exist

```sql
SELECT * FROM feature_flags WHERE key LIKE 'placement%' OR key = 'placements_enabled';
```

| Key | Enabled |
|-----|---------|
| `placement_module_enabled` | `false` |
| `placements_enabled` | `true` |

**Verdict:** ✅ PROVEN_OK

---

## 6. `placements_enabled` value

- `placements_enabled` = `true`
- `placement_module_enabled` = `false` (unclear if used by code; may be a separate UI flag)

**Verdict:** ✅ PROVEN_OK

---

## 7. `placement_drives` RLS policies

```sql
SELECT tablename, cmd, roles, qual, with_check FROM pg_policies WHERE tablename = 'placement_drives';
```

| Cmd | Roles | Includes `placement_officer` |
|-----|-------|------------------------------|
| ALL | authenticated | ✅ Yes |
| SELECT | authenticated | ✅ Yes (public open/closed drives) |
| UPDATE | authenticated | ✅ Yes (own draft) |

**Verdict:** ✅ PROVEN_OK

---

## 8. `placement_eligibility_rules` RLS policies

| Cmd | Roles | Includes `placement_officer` |
|-----|-------|------------------------------|
| ALL | authenticated | ✅ Yes |

**Verdict:** ✅ PROVEN_OK

---

## 9. `placement_eligibility_overrides` RLS policies

| Cmd | Roles | Includes `placement_officer` |
|-----|-------|------------------------------|
| ALL | authenticated | ✅ Yes |

**Verdict:** ✅ PROVEN_OK

---

## 10. `notifications` RLS policies

| Cmd | Roles | Includes `placement_officer` |
|-----|-------|------------------------------|
| DELETE | public | ❌ Only `fc_is_admin()` or `fc_is_super_admin()` |
| INSERT | authenticated | ❌ Only recipient/profile_id match or service_role |
| SELECT | public | ❌ Only own recipient, admin, or super_admin |
| UPDATE | public | ❌ Only own recipient, admin, or super_admin |

**Verdict:** ❌ MISCONFIGURED — `placement_officer` is not included in any notification RLS policy. If the placement workflow creates notifications, the placement officer will not be able to read/update them unless they are the recipient or an admin/super_admin.

---

## 11. Placement RPCs exist

```sql
SELECT n.nspname, p.proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE p.proname LIKE 'placement_%' OR p.proname LIKE '%placement%' ORDER BY n.nspname, p.proname;
```

| RPC | Status |
|-----|--------|
| `app_is_placement_officer_of` | ✅ Present |
| `create_placement_offer` | ✅ Present |
| `fc_is_placement_admin` | ✅ Present (0-arg + 1-arg overloads) |
| `fc_is_placement_officer` | ✅ Present (0-arg + 1-arg overloads) |
| `fc_is_placement_staff` | ✅ Present (0-arg + 1-arg overloads) |
| `get_batch_placement_report` | ✅ Present |
| `get_department_placement_report` | ✅ Present |
| `get_placement_drive_summary` | ✅ Present |
| `respond_to_placement_offer` | ✅ Present |
| `withdraw_placement_offer` | ✅ Present |

**Verdict:** ✅ PROVEN_OK

---

## 12. Placement RPCs enforce `placements_enabled`

| RPC | Enforces `require_feature_flag('placements_enabled')` |
|-----|----------------------------------------------------------|
| `create_placement_offer` | ✅ Yes |
| `respond_to_placement_offer` | ✅ Yes |
| `withdraw_placement_offer` | ✅ Yes |
| `get_placement_drive_summary` | ✅ Yes |
| `get_batch_placement_report` | ❌ No enforcement |
| `get_department_placement_report` | ❌ No enforcement |

**Verdict:** ⚠️ MISCONFIGURED — Two reporting RPCs do not enforce the `placements_enabled` feature flag. They also do not include `placement_officer` in their role checks.

---

## 13. Placement RPCs allow `placement_officer` only where intended

| RPC | Role Check | Includes `placement_officer` |
|-----|------------|------------------------------|
| `create_placement_offer` | `fc_is_placement_admin(v_user_id)` | ✅ Yes (via helper) |
| `withdraw_placement_offer` | `fc_is_placement_admin(v_user_id)` | ✅ Yes (via helper) |
| `get_placement_drive_summary` | `fc_is_placement_admin()` | ✅ Yes (via helper) |
| `get_batch_placement_report` | Direct check only `admin`/`super_admin` | ❌ No |
| `get_department_placement_report` | Direct check only `admin`/`super_admin` | ❌ No |
| `respond_to_placement_offer` | Applicant-only (`applicant_id = v_user_id`) | ✅ Yes (intended for applicants) |
| `fc_is_placement_admin` | `fc_is_admin() OR fc_is_super_admin() OR fc_is_placement_officer()` | ✅ Yes |
| `fc_is_placement_staff` | `fc_is_admin() OR fc_is_super_admin() OR fc_is_placement_officer()` | ✅ Yes |
| `fc_is_placement_officer` | `app_is_placement_officer_of(...)` | ✅ Yes (exactly placement_officer) |
| `app_is_placement_officer_of` | `profiles.role = 'placement_officer'` | ✅ Yes (exactly placement_officer) |

**Verdict:** ⚠️ MISCONFIGURED — The two reporting RPCs (`get_batch_placement_report`, `get_department_placement_report`) are restricted to `admin`/`super_admin` only, excluding `placement_officer`. This appears inconsistent with the placement-officer workflow.

---

## 14. Placement officer does not have `access:all`

No `access:all` field or permissions table was found. The placement officer checks rely exclusively on `profiles.role = 'placement_officer'` and do not escalate to admin/super_admin.

**Verdict:** ✅ PROVEN_OK

---

## 15. Offer letter / placement offer policies exist

`offer_letters` RLS policies include:
- SELECT for authenticated users: applicant/employer/admin/super_admin
- SELECT for public: `offer_source = 'placement_admin' AND fc_is_placement_admin()` → includes placement_officer via helper
- INSERT/UPDATE/DELETE for authenticated users: employer/admin/super_admin
- UPDATE for applicants: own offer

**Verdict:** ✅ PROVEN_OK — Placement officers can read placement-admin offers via `fc_is_placement_admin()`, but they cannot create/update/delete offer letters (only admin/super_admin/employer can). This is consistent with a coordinator role.

---

## 16. Edge functions required by placement/email workflows

MCP listed edge functions. Relevant functions for email/notification workflows:

| Function | Relevance |
|----------|-----------|
| `send-resend-email` | ✅ General email sending |
| `send-templated-email` | ✅ Templated emails |
| `email-worker` | ✅ Background email processing |
| `email-webhook` | ✅ Webhook handling |
| `email-unsubscribe` | ✅ Unsubscribe handling |
| `send-job-notification` | ✅ Job notifications (may be placement-related) |
| `send-event-broadcast` | ✅ Event broadcasts |
| `send-weekly-digest` | ✅ Digest emails |
| `send-mentorship-notification` | ✅ Mentorship notifications |
| `google-calendar-integration` | Calendar integration |
| `graduation-transition-agent` | Lifecycle transitions |
| `process-job-alerts-ai` | AI job alerts |
| `verify_jwt`-avatar bucket functions | Storage setup (not placement) |

**Verdict:** ✅ PROVEN_OK — Email/notification edge functions are deployed and active. Specific placement notification delivery paths would need to be traced in code (not in this MCP discovery).

---

## 17. Old exposed smoke/test account rotation

| Account | Role | Risk |
|---------|------|------|
| `forgeashtech@gmail.com` | `student` | ⚠️ RISK — This is a smoke-test account. It has a real-looking email address. It should be rotated to a clearly test-only domain (e.g., `student1@example.com`) before broader use. |

**Verdict:** ⚠️ RISK — Recommend rotating legacy smoke-test accounts to test-only domains.

---

## Summary Table

| # | Item | Verdict | Notes |
|---|------|---------|-------|
| 1 | `app_role_enum` includes `placement_officer` | ✅ PROVEN_OK | |
| 2 | Profile constraints allow `placement_officer` | ✅ PROVEN_OK | |
| 3 | Placement officer test account exists | ❌ MISSING | `placement.officer@forgecircle.in` not in auth/profiles |
| 4 | Student test account exists | ⚠️ PARTIAL | `forgeashtech@gmail.com` exists; canonical `student1@example.com` missing |
| 5 | Placement feature flags exist | ✅ PROVEN_OK | |
| 6 | `placements_enabled` value | ✅ PROVEN_OK | `true` |
| 7 | `placement_drives` RLS | ✅ PROVEN_OK | placement_officer included |
| 8 | `placement_eligibility_rules` RLS | ✅ PROVEN_OK | placement_officer included |
| 9 | `placement_eligibility_overrides` RLS | ✅ PROVEN_OK | placement_officer included |
| 10 | `notifications` RLS | ❌ MISCONFIGURED | placement_officer not included |
| 11 | Placement RPCs exist | ✅ PROVEN_OK | |
| 12 | RPCs enforce `placements_enabled` | ⚠️ MISCONFIGURED | 2 report RPCs missing enforcement |
| 13 | RPCs allow `placement_officer` where intended | ⚠️ MISCONFIGURED | 2 report RPCs exclude placement_officer |
| 14 | Placement officer has no `access:all` | ✅ PROVEN_OK | |
| 15 | Offer letter / placement offer policies | ✅ PROVEN_OK | placement_officer can read placement-admin offers |
| 16 | Edge functions for email/notification | ✅ PROVEN_OK | |
| 17 | Test account rotation | ⚠️ RISK | `forgeashtech@gmail.com` should be rotated |

---

## Critical Gaps for Fix Plan

1. **Missing placement officer test account** — blocks `placement-officer-role-closure.spec.ts` E2E login.
2. **Missing canonical student test account** — may block student-placement E2E tests.
3. **`notifications` RLS excludes `placement_officer`** — may block placement notification workflows.
4. **`get_batch_placement_report` and `get_department_placement_report` exclude `placement_officer` and skip feature-flag enforcement** — inconsistent with the intended placement officer capabilities.
5. **Legacy smoke-test account `forgeashtech@gmail.com`** — should be rotated later.

---

**Gate:** ⚠️ Phase 5 complete — gaps identified. Do not proceed to writes until Phase 6 fix plan is documented and approved.
