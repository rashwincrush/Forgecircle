# Phase 6 — MCP Production Placement Fix Plan

**Date:** 2026-06-25  
**Project:** Alumni-Standalone (`sjksibkuxvduuuvakwqx`)  
**Branch:** `local-source-of-truth-2026-06-25`

---

## Rule Applied

- Allowed without separate approval (non-destructive and required): create/update test accounts, add restrictive RLS policy, insert/update feature flags, add seed data for E2E.
- Requires Ashwin approval: access-control changes to RPCs, mass updates, destructive changes, or anything that broadens existing production permissions.

This plan stops at documentation. No writes have been performed yet.

---

## Fix 1 — Create Placement Officer Test Account

### Before Evidence
- `placement.officer@forgecircle.in` does not exist in `auth.users` or `public.profiles` (MCP discovery query returned zero rows).
- The E2E test `placement-officer-role-closure.spec.ts` expects this account to log in.

### Intended Operation
Create a test auth user and matching `public.profiles` row for:
- Email: `placement.officer@forgecircle.in`
- Role: `placement_officer`
- Approval status: `approved`
- Password: stored in gitignored `frontend/.env.e2e.local` under `CANONICAL_TEST_PASSWORD`

### Non-Destructive?
✅ Yes. This is a net-new test account. No existing rows are modified or deleted.

### Validation Query
```sql
SELECT id, email FROM auth.users WHERE email = 'placement.officer@forgecircle.in';
SELECT id, email, role, approval_status FROM public.profiles WHERE email = 'placement.officer@forgecircle.in';
SELECT public.app_is_placement_officer_of(id) FROM public.profiles WHERE email = 'placement.officer@forgecircle.in';
```

### Rollback Note
Delete the auth user and profile row if the test account is no longer needed.

### Risk Level
🟢 Low — net-new test account only.

### Why Required
The placement officer E2E test cannot pass login without this account present in the MCP project.

### Ashwin Approval Needed?
❌ No — falls under "create/update placement officer test auth/profile account" permitted action.

### Execution Method Options
1. Run the repo's `seed-local-canonical-accounts.js` against the MCP project URL (set `REACT_APP_SUPABASE_URL` to the MCP URL and use the service-role key from gitignored env).
2. Use Supabase Dashboard Auth UI to create the user, then insert the profile row via MCP `execute_sql`.
3. Use Supabase Auth Admin API with the service-role key.

---

## Fix 2 — Create Student Test Account (`student1@example.com`)

### Before Evidence
- `student1@example.com` and `student@example.com` do not exist in `auth.users` or `public.profiles`.
- `forgeashtech@gmail.com` exists as a student but is a legacy smoke-test account in a real-looking domain.

### Intended Operation
Create a test auth user and matching `public.profiles` row for:
- Email: `student1@example.com`
- Role: `student`
- Approval status: `approved`

### Non-Destructive?
✅ Yes. Net-new test account.

### Validation Query
```sql
SELECT id, email FROM auth.users WHERE email = 'student1@example.com';
SELECT id, email, role, approval_status FROM public.profiles WHERE email = 'student1@example.com';
```

### Rollback Note
Delete the auth user and profile row if the test account is no longer needed.

### Risk Level
🟢 Low — net-new test account only.

### Why Required
Student placement E2E tests expect a canonical student account. Rotating away from `forgeashtech@gmail.com` reduces risk of using a real-looking domain in tests.

### Ashwin Approval Needed?
❌ No — falls under "create/update student test auth/profile account" permitted action.

### Execution Method Options
Same as Fix 1. Prefer running the canonical seed script once so both Fix 1 and Fix 2 are handled together.

---

## Fix 3 — Rotate Legacy Smoke-Test Student Account

### Before Evidence
- `forgeashtech@gmail.com` exists in `auth.users` and `public.profiles` with role `student`.
- This is a real-looking Gmail address, not a clearly test-only domain.

### Intended Operation
After Fix 2 is verified, delete `forgeashtech@gmail.com` from both `auth.users` and `public.profiles` (or mark as deleted) and replace all E2E references with `student1@example.com`.

### Non-Destructive?
❌ No — this deletes an existing auth user and profile. It is destructive to test data only, but still requires explicit approval.

### Validation Query
```sql
SELECT count(*) FROM auth.users WHERE email = 'forgeashtech@gmail.com';
SELECT count(*) FROM public.profiles WHERE email = 'forgeashtech@gmail.com';
```

### Rollback Note
The account can be recreated from the canonical seed if needed, but any associations (applications, offers, etc.) would be lost.

### Risk Level
🟡 Medium — test-data deletion.

### Why Required
Reduces risk of test notifications or offers going to a real-looking domain.

### Ashwin Approval Needed?
✅ Yes — falls under "delete auth users" and "delete production data" forbidden actions, even though it is test data.

---

## Fix 4 — Add `placement_officer` to `notifications` RLS

### Before Evidence
- `notifications` RLS policies only allow admin/super_admin or the recipient. `placement_officer` is not listed.

### Intended Operation
Add a permissive RLS policy (or extend existing ones) so that `placement_officer` can SELECT and UPDATE notifications relevant to placement workflows, with the same approval-status/is_deleted checks used elsewhere.

Example pattern (exact policy to be reviewed):
```sql
CREATE POLICY "placement_officer_notifications_select"
ON public.notifications FOR SELECT
TO authenticated
USING (
  fc_is_placement_officer()
  AND EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
  )
);
```

### Non-Destructive?
✅ Yes — adding a restrictive policy does not modify existing data and does not grant anonymous access.

### Validation Query
```sql
SELECT tablename, cmd, roles, qual FROM pg_policies WHERE tablename = 'notifications';
```

### Rollback Note
Drop the newly added policy if it causes issues.

### Risk Level
🟡 Medium — changes access control; must be scoped to placement officers only.

### Why Required
If placement officers receive or send placement notifications, they need RLS access to read them.

### Ashwin Approval Needed?
✅ Yes — adding a new permissive policy is an access-control change. Even though it is restrictive, it is not listed in the pre-approved actions because it broadens read access to a new role.

---

## Fix 5 — Update Reporting RPCs to Include `placement_officer` and Enforce `placements_enabled`

### Before Evidence
- `get_batch_placement_report` and `get_department_placement_report` currently only allow `admin`/`super_admin` and do not call `require_feature_flag('placements_enabled')`.
- Other placement RPCs (`create_placement_offer`, `withdraw_placement_offer`, `get_placement_drive_summary`) already include `placement_officer` via `fc_is_placement_admin()` and enforce the feature flag.

### Intended Operation
Replace both RPCs with versions that:
1. Call `PERFORM public.require_feature_flag('placements_enabled');` at the start.
2. Allow `admin`, `super_admin`, **and** `placement_officer` in the role check, using `fc_is_placement_admin()` or an equivalent approved check.

### Non-Destructive?
🟡 No — this changes access control on existing RPCs, broadening who can invoke them.

### Validation Query
```sql
SELECT pg_get_functiondef(oid) FROM pg_proc WHERE proname IN ('get_batch_placement_report', 'get_department_placement_report');
```

### Rollback Note
Keep the old definitions in the fix report so the RPCs can be reverted if needed.

### Risk Level
🟡 Medium — expands access but aligns with the rest of the placement workflow.

### Why Required
Inconsistent access control breaks the placement officer UX for batch/department reports. Without feature-flag enforcement, reports can run even if the placement module is disabled.

### Ashwin Approval Needed?
✅ Yes — this is a create-or-replace with changed access control, not the same intended behavior as the current code.

---

## Fix 6 — Review `placement_module_enabled` vs `placements_enabled`

### Before Evidence
- `placements_enabled` = `true`
- `placement_module_enabled` = `false`

### Intended Operation
Determine which flag the frontend and RPCs actually read. If `placement_module_enabled` is obsolete, remove references from code. If it is used, set it to `true`.

### Non-Destructive?
✅ Yes — if the fix is just updating a boolean feature flag.

### Validation Query
```sql
SELECT key, enabled FROM feature_flags WHERE key IN ('placements_enabled', 'placement_module_enabled');
```

### Rollback Note
Toggle the flag back if needed.

### Risk Level
🟢 Low — boolean flag change.

### Why Required
A disabled `placement_module_enabled` flag may hide the placement UI even though `placements_enabled` is true.

### Ashwin Approval Needed?
❌ No — updating a feature flag row is a permitted non-destructive action. (If changing code logic, that is a separate code change, not a DB write.)

---

## Execution Order Recommendation

1. **Fix 1 + Fix 2** (can be done together via canonical seed script) — create test accounts.
2. **Fix 6** — confirm/toggle the correct feature flag.
3. **Fix 4** — add `placement_officer` notification RLS (requires approval).
4. **Fix 5** — update reporting RPCs (requires approval).
5. **Fix 3** — rotate legacy smoke-test account (requires approval, after Fix 2 is verified).

## Stop Condition

All proposed fixes are documented. This session does not execute any writes. Proceed only after Ashwin reviews and approves the fixes marked "Requires Approval." The non-destructive account-creation fixes (Fix 1 and Fix 2) are pre-approved per the operating rules, but this session still stops here to keep the decision boundary clean.

---

*End of Phase 6 fix plan.*
