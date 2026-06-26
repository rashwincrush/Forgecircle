# Placement RLS P1 Fix Batch 3 — Root Cause Analysis

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d9b89d9177a1a9c3a0c79694b603044623bd6c2`

## Evidence

- `frontend/tests/e2e/placement-lifecycle-closure.spec.ts` fails at the student drive visibility step: the student cannot find the published drive card on `/placement/drives`.
- `frontend/src/components/Placement/StudentPlacementDrivesSection.jsx` calls `fetchOpenPlacementDrives()` from `frontend/src/api/placementApi.js`.
- `fetchOpenPlacementDrives()` queries `public.placement_drives` directly:
  ```js
  .from('placement_drives')
  .select('id, title, description, academic_year, season, drive_type, status, open_at, close_at, companies(id, name)')
  .eq('status', 'open')
  .eq('is_deleted', false)
  .order('created_at', { ascending: false });
  ```
- The latest migration that touches placement RLS is `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql`. It adds an admin/placement_officer-only policy (`placement_drives_admin_all`) but does not add a student/alumni SELECT policy.
- The baseline schema dump `supabase/migrations/20241207_000000_baseline_schema.sql` contains a `placement_drives_select_active` policy that would allow any authenticated user to read open/closed drives, but the currently active local/remote DB does not expose that policy (or it was never applied to the active test DB). The effective policy set in the runtime DB therefore blocks the student role.

## Root cause

The effective row-level security policy on `public.placement_drives` does not allow approved `student` or `alumni` roles to SELECT published/open drives. The frontend query is correct and minimal, but the backend denies it.

The downstream failure in the placement officer review test is a consequence: the student cannot apply to a drive they cannot see, so no applicant appears in the officer review list.

## Files and line references

- `frontend/src/api/placementApi.js` lines 98-106 — `fetchOpenPlacementDrives` query.
- `frontend/src/components/Placement/StudentPlacementDrivesSection.jsx` line 26 — calls the API and renders the empty list.
- `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql` lines 98-119 — admin/placement_officer policy that currently dominates the effective policy set.
- `supabase/migrations/20241207_000000_baseline_schema.sql` lines 62045-62069 — baseline policies that are not effective in the runtime DB.

## Safest minimal fix

Add a narrow, forward-only migration that creates a `SELECT` policy on `public.placement_drives` for approved `student` and `alumni` roles. The policy should only allow rows where:

- `is_deleted = false`
- `status = 'open'` (published/active)
- the current user is an approved student or alumni

This is the minimum visibility required for the student UI. It does not grant access to:
- admin/placement_officer-only operations,
- applicant lists,
- interview/offer data,
- draft/cancelled drives,
- deleted drives.

## Why an RLS policy (not a new RPC) is safest here

- The frontend already queries the table directly with a minimal, non-leaky column list.
- A narrow RLS policy is the least invasive source-of-truth change and matches the existing pattern for `placement_drives_select_active`.
- Adding an RPC would require the frontend to switch APIs, increasing scope and risk.

## Blast radius

- Only `public.placement_drives` SELECT access is affected.
- Only `student` and `alumni` roles gain additional access.
- Admin/super_admin/placement_officer access is unchanged.
- No write access is granted.

## Forbidden alternatives

- `access:all` or public/anonymous access.
- Allowing students to read `draft` or `cancelled` drives.
- Allowing students to read placement officer/admin-only tables.
- Broad policy rewrite that relaxes access to `jobs`, `companies`, or `job_applications`.

## Migration required

Yes. A forward-only migration file is required to create the missing policy.
