-- ============================================================================
-- P0 FIX: Align is_admin_like() with frontend + fix email_templates RLS
-- ============================================================================
--
-- Addresses 3 critical findings from the API layer audit:
--   P0-1: is_admin_like() DB excludes placement_officer; frontend includes it
--   P0-2: Multiple overlapping admin-check functions with divergent semantics
--   P0-3: email_templates RLS has conflicting permissive policies
--
-- Safe to run on: local development, non-production staging.
-- Do NOT run against production without explicit approval.
--
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- P0-1 + P0-2: Update is_admin_like() to include placement_officer
--
-- The frontend (utils/roles.js isAdminLike) includes placement_officer as
-- admin-like. The DB function must match to prevent RLS from denying
-- placement_officer access to admin-protected event tables.
--
-- Note: is_admin_like() is used by RLS policies on:
--   event_attendees, event_feedback, event_rsvps, events
-- Placement officers manage placement events and need read access to these.
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.is_admin_like()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT COALESCE(
    (SELECT p.role IN ('admin', 'super_admin', 'placement_officer')
     FROM public.profiles p
     WHERE p.id = auth.uid()),
    false
  )
$$;

CREATE OR REPLACE FUNCTION public.is_admin_like(p_user_id UUID DEFAULT auth.uid())
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SET search_path = public, pg_temp
AS $$
  SELECT COALESCE(
    (SELECT (p.role IN ('admin', 'super_admin', 'placement_officer'))
              OR COALESCE(p.is_admin, false)
     FROM public.profiles p
     WHERE p.id = p_user_id),
    false
  )
$$;

-- ----------------------------------------------------------------------------
-- P0-3: Fix email_templates RLS — remove overly broad permissive SELECT policy
--
-- The "email_templates_select_authenticated" policy allowed ANY authenticated
-- user to SELECT active email templates. This conflicts with the "Admins can
-- manage email templates" policy (admin + super_admin only).
--
-- Fix: Replace the broad authenticated SELECT with an admin-only SELECT.
-- The service_role policy remains unchanged (service_role needs full access
-- for server-side email rendering).
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "email_templates_select_authenticated" ON public.email_templates;

-- Admin-only SELECT for email templates (replaces the overly broad policy)
CREATE POLICY "email_templates_select_admin"
  ON public.email_templates
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role IN ('admin'::public.app_role_enum, 'super_admin'::public.app_role_enum)
    )
  );

-- ----------------------------------------------------------------------------
-- Verification (informational — does not modify data)
-- ----------------------------------------------------------------------------

-- Verify is_admin_like now includes placement_officer
-- SELECT proname, prosrc FROM pg_proc WHERE proname = 'is_admin_like';

-- Verify email_templates policies
-- SELECT polname, polcmd, polqual::text, polwithcheck::text
-- FROM pg_policy WHERE polrelid = 'public.email_templates'::regclass;

COMMIT;

-- ============================================================================
-- ROLLBACK
-- ============================================================================
--
-- To revert this migration:
--
-- BEGIN;
-- -- Revert is_admin_like to exclude placement_officer
-- CREATE OR REPLACE FUNCTION public.is_admin_like()
-- RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER
-- SET search_path = public, pg_temp
-- AS $$
--   SELECT COALESCE(
--     (SELECT role IN ('admin','super_admin')
--      FROM public.profiles WHERE id = auth.uid()),
--     false
--   )
-- $$;
--
-- CREATE OR REPLACE FUNCTION public.is_admin_like(p_user_id UUID DEFAULT auth.uid())
-- RETURNS BOOLEAN LANGUAGE sql STABLE
-- SET search_path = public, pg_temp
-- AS $$
--   SELECT COALESCE(
--     (SELECT (p.role IN ('admin','super_admin')) OR COALESCE(p.is_admin,false)
--      FROM public.profiles p WHERE p.id = p_user_id),
--     false
--   )
-- $$;
--
-- -- Restore broad SELECT policy
-- DROP POLICY IF EXISTS "email_templates_select_admin" ON public.email_templates;
-- CREATE POLICY "email_templates_select_authenticated"
--   ON public.email_templates
--   FOR SELECT USING ("is_active" = true);
-- COMMIT;
--
-- ============================================================================
