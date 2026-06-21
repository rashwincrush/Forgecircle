-- ============================================================================
-- P0A: Alumni Giving Hub — Row-Level Security Policies
-- Branch: feature/alumni-giving-hub-p0a
-- Date: 2026-06-12
-- Scope: RLS for alumni_giving_* tables.
-- Rules:
--   - Approved alumni can view active eligible items.
--   - Pending, rejected, blocked users cannot view or contribute.
--   - Audit events are admin-read-only; no user direct writes.
--   - All mutation business logic enforced in RPCs.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. alumni_giving_items
-- ============================================================================

-- SELECT: active/completed/rejected/cancelled visible to approved alumni;
-- drafts visible to creator or admin.
CREATE POLICY "agi_select_eligible"
  ON public.alumni_giving_items
  FOR SELECT TO authenticated
  USING (
    status IN ('active', 'completed', 'rejected', 'cancelled')
      AND EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = 'alumni'::public.app_role_enum
          AND p.approval_status = 'approved'
          AND p.is_active = true
      )
    OR (created_by = auth.uid() AND status = 'draft')
    OR public.app_is_admin_of(auth.uid())
  );

-- INSERT: creator or admin
CREATE POLICY "agi_insert_creator_or_admin"
  ON public.alumni_giving_items
  FOR INSERT TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    OR public.app_is_admin_of(auth.uid())
  );

-- UPDATE: creator (own draft) or admin
CREATE POLICY "agi_update_creator_or_admin"
  ON public.alumni_giving_items
  FOR UPDATE TO authenticated
  USING (
    (created_by = auth.uid() AND status = 'draft')
    OR public.app_is_admin_of(auth.uid())
  )
  WITH CHECK (
    (created_by = auth.uid() AND status = 'draft')
    OR public.app_is_admin_of(auth.uid())
  );

-- ============================================================================
-- 2. alumni_giving_item_links
-- ============================================================================

-- SELECT: any authenticated user (links are public metadata for widgets)
CREATE POLICY "agil_select_any"
  ON public.alumni_giving_item_links
  FOR SELECT TO authenticated
  USING (true);

-- INSERT/UPDATE/DELETE: item creator or admin
CREATE POLICY "agil_write_creator_or_admin"
  ON public.alumni_giving_item_links
  FOR ALL TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.alumni_giving_items agi
      WHERE agi.id = alumni_giving_item_links.giving_item_id
        AND (agi.created_by = auth.uid() OR public.app_is_admin_of(auth.uid()))
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.alumni_giving_items agi
      WHERE agi.id = alumni_giving_item_links.giving_item_id
        AND (agi.created_by = auth.uid() OR public.app_is_admin_of(auth.uid()))
    )
  );

-- ============================================================================
-- 3. alumni_giving_contributions
-- ============================================================================

-- SELECT own contributions
CREATE POLICY "agc_select_own"
  ON public.alumni_giving_contributions
  FOR SELECT TO authenticated
  USING (contributor_id = auth.uid());

-- SELECT as item creator or admin
CREATE POLICY "agc_select_item_admin"
  ON public.alumni_giving_contributions
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.alumni_giving_items agi
      WHERE agi.id = alumni_giving_contributions.giving_item_id
        AND (agi.created_by = auth.uid() OR public.app_is_admin_of(auth.uid()))
    )
  );

-- SELECT as platform admin
CREATE POLICY "agc_select_platform_admin"
  ON public.alumni_giving_contributions
  FOR SELECT TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

-- INSERT own contribution (RPC enforces eligibility rules)
CREATE POLICY "agc_insert_own"
  ON public.alumni_giving_contributions
  FOR INSERT TO authenticated
  WITH CHECK (contributor_id = auth.uid());

-- NOTE: No user UPDATE policy on alumni_giving_contributions.
-- All updates must go through RPC functions to enforce status transitions.

-- ============================================================================
-- 4. alumni_giving_audit_events
-- ============================================================================

-- SELECT: admin only
CREATE POLICY "agae_select_admin"
  ON public.alumni_giving_audit_events
  FOR SELECT TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

-- No INSERT/UPDATE/DELETE policies.
-- Audit rows are written by SECURITY DEFINER RPCs only.

COMMIT;
