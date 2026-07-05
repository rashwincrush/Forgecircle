# Single-Migration Apply Package — Review

**Date:** 2026-06-26  
**Migration:** `supabase/migrations/20260626_000000_p1_placement_student_drive_visibility.sql`

## What the migration does

Creates a `SELECT` RLS policy on `public.placement_drives` so approved `student` and `alumni` roles can read open, non-deleted drives.

## Idempotency

Yes. It starts with `DROP POLICY IF EXISTS` before `CREATE POLICY`, so re-running the SQL is safe.

## Existing policy handling

- Drops any existing policy named `placement_drives_student_select` on `public.placement_drives`.
- Creates the new policy with the same name.
- Does not touch other policies (`placement_drives_admin_all`, `placement_drives_select_active`, `placement_drives_owner_update`).

## Exact table affected

- `public.placement_drives`

## Exact policy name

- `placement_drives_student_select`

## Exact roles affected

- Approved `student` and `alumni` profiles only.

## Exact rows students/alumni can read after apply

Rows where:
- `is_deleted = false`
- `status = 'open'`
- the requesting user's profile has role `student` or `alumni`, is approved, and is not deleted.

## Exact rows/actions still denied

- Draft, cancelled, or deleted drives.
- `INSERT`, `UPDATE`, `DELETE` on `placement_drives`.
- Rows where the user is not an approved student/alumni.
- Data in related tables (`job_applications`, `interviews`, `offers`, `companies`) remains governed by those tables' own policies.

## Blast radius

- Only one table and one policy.
- Only two roles gain `SELECT` access.
- No table data is modified.
- No schema changes other than the policy.

## Unsafe broad access

No. The policy is narrow and uses explicit role and status predicates.

## Secrets

No. The SQL file contains no credentials, URLs, or tokens.

## Safe for staging/test manual apply

Yes.
