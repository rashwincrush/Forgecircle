-- Migration: Restrict event creation to admin/super_admin only
-- Created: 2026-06-14
-- Purpose: Align Events insert RLS with frontend route guard (admin/super_admin only).
--          Removes employer and alumni insert permissions that were present in legacy
--          policies but never exposed in the UI.
-- Status: PREPARED LOCALLY — DO NOT APPLY TO REMOTE DB WITHOUT EXPLICIT APPROVAL.
--         This migration is provided for review and manual application if desired.

-- Step 1: Drop legacy permissive insert policies that allowed employer/alumni
DROP POLICY IF EXISTS "events_insert_by_role" ON public.events;
DROP POLICY IF EXISTS "events_insert_employer_admin" ON public.events;

-- Step 2: Create restrictive admin-only insert policy
CREATE POLICY "events_insert_admin_only"
  ON public.events
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_user_admin(auth.uid())
    OR public.get_user_role(auth.uid()) = 'super_admin'
  );

-- Step 3: Ensure blocked/rejected users are still blocked (existing restrictive policy remains)
-- The existing "block_rejected_on_events" RESTRICTIVE policy already handles this.

COMMENT ON POLICY "events_insert_admin_only" ON public.events IS
  'Event creation restricted to admin and super_admin. Aligns with frontend route guards.';
