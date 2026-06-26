# Placement RLS P1 Fix Batch 3 — Fix Summary

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d9b89d9177a1a9c3a0c79694b603044623bd6c2` (pre-fix)

## Changed files

- `supabase/migrations/20260626_000000_p1_placement_student_drive_visibility.sql` — new forward-only migration.

## Migration details

- **Name:** `20260626_000000_p1_placement_student_drive_visibility.sql`
- **Operation:** Creates a `SELECT` RLS policy on `public.placement_drives`.
- **Policy name:** `placement_drives_student_select`

## What the policy allows

Approved `student` and `alumni` roles can now SELECT from `public.placement_drives` only when:

- the drive is not deleted (`is_deleted = false`),
- the drive status is `open` (published/active),
- the user's profile is approved, not deleted, and has role `student` or `alumni`.

## What remains denied

- Draft, cancelled, or deleted drives.
- INSERT, UPDATE, DELETE on `placement_drives` for student/alumni.
- Direct access to placement officer/admin-only data.
- Access to `job_applications`, interview schedules, offers, and other downstream admin tables remains controlled by their own RLS policies.

## Why this is safe

- It is `SELECT` only.
- It is scoped to the exact rows the student UI needs (`status = 'open'`).
- It requires an approved, non-deleted student/alumni profile.
- It does not relax access to any other table or any admin/PO operations.
- It preserves the existing `placement_drives_admin_all` policy for admin/super_admin/placement_officer.

## Frontend / test changes

- No frontend changes were required.
- No test changes were required.
