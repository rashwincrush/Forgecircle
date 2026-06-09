-- Payment Foundation Phase 1 — Row-Level Security Policies
-- Branch: feature/payment-foundation-manual-mock
-- Corrections applied:
--   1. event_payment_settings SELECT is restricted (not globally readable).
--      Only event organizer, admin, or users with an existing payment record can read.
--      Eligible users who have not yet started payment will use RPC get_event_payment_info().
--   2. event_payment_records UPDATE restricted to proof fields only via RPC.
--   3. campaign_contributions follows same pattern.

BEGIN;

-- ============================================
-- event_payment_settings
-- ============================================

-- SELECT: restricted to organizer, admin, or users who already have a payment record
-- for this event. New users get payment info via the get_event_payment_info RPC.
CREATE POLICY "eps_select_eligible"
  ON public.event_payment_settings
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.events e
      WHERE e.id = event_payment_settings.event_id
        AND e.organizer_id = auth.uid()
    )
    OR public.app_is_admin_of(auth.uid())
    OR EXISTS (
      SELECT 1 FROM public.event_payment_records epr
      WHERE epr.event_id = event_payment_settings.event_id
        AND epr.user_id = auth.uid()
    )
  );

-- INSERT/UPDATE/DELETE: event organizer or admin
CREATE POLICY "eps_write_organizer_or_admin"
  ON public.event_payment_settings
  FOR ALL TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.events e
      WHERE e.id = event_payment_settings.event_id
        AND (e.organizer_id = auth.uid() OR public.app_is_admin_of(auth.uid()))
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.events e
      WHERE e.id = event_payment_settings.event_id
        AND (e.organizer_id = auth.uid() OR public.app_is_admin_of(auth.uid()))
    )
  );

-- ============================================
-- event_payment_records
-- ============================================

-- SELECT own records
CREATE POLICY "epr_select_own"
  ON public.event_payment_records
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

-- SELECT as event organizer
CREATE POLICY "epr_select_organizer"
  ON public.event_payment_records
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.events e
      WHERE e.id = event_payment_records.event_id
        AND e.organizer_id = auth.uid()
    )
  );

-- SELECT as admin
CREATE POLICY "epr_select_admin"
  ON public.event_payment_records
  FOR SELECT TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

-- INSERT own record
CREATE POLICY "epr_insert_own"
  ON public.event_payment_records
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid());

-- NOTE: No user UPDATE policy on event_payment_records.
-- Users cannot directly UPDATE payment records. All updates (including proof fields)
-- must go through RPC functions (submit_event_payment, verify_event_payment, etc.).
-- This prevents frontend from bypassing status transition validation.

-- ============================================
-- group_campaigns
-- ============================================

-- SELECT: active/rejected/completed campaigns visible to authenticated users;
-- drafts visible to creator, group admin, or platform admin.
CREATE POLICY "gc_select"
  ON public.group_campaigns
  FOR SELECT TO authenticated
  USING (
    status IN ('active','completed','rejected','cancelled')
    OR (created_by = auth.uid() AND status = 'draft')
    OR public.is_group_admin(group_id, auth.uid())
    OR public.app_is_admin_of(auth.uid())
  );

-- INSERT: group admin or platform admin
CREATE POLICY "gc_insert_group_admin"
  ON public.group_campaigns
  FOR INSERT TO authenticated
  WITH CHECK (
    public.is_group_admin(group_id, auth.uid())
    OR public.app_is_admin_of(auth.uid())
  );

-- UPDATE: creator (own draft), group admin, or platform admin
CREATE POLICY "gc_update_group_admin_or_admin"
  ON public.group_campaigns
  FOR UPDATE TO authenticated
  USING (
    (created_by = auth.uid() AND status = 'draft')
    OR public.is_group_admin(group_id, auth.uid())
    OR public.app_is_admin_of(auth.uid())
  )
  WITH CHECK (
    (created_by = auth.uid() AND status = 'draft')
    OR public.is_group_admin(group_id, auth.uid())
    OR public.app_is_admin_of(auth.uid())
  );

-- ============================================
-- campaign_contributions
-- ============================================

-- SELECT own contributions
CREATE POLICY "cc_select_own"
  ON public.campaign_contributions
  FOR SELECT TO authenticated
  USING (contributor_id = auth.uid());

-- SELECT as campaign creator or group admin
CREATE POLICY "cc_select_campaign_admin"
  ON public.campaign_contributions
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.group_campaigns gc
      WHERE gc.id = campaign_contributions.campaign_id
        AND (
          gc.created_by = auth.uid()
          OR public.is_group_admin(gc.group_id, auth.uid())
        )
    )
  );

-- SELECT as platform admin
CREATE POLICY "cc_select_admin"
  ON public.campaign_contributions
  FOR SELECT TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

-- INSERT own contribution
CREATE POLICY "cc_insert_own"
  ON public.campaign_contributions
  FOR INSERT TO authenticated
  WITH CHECK (contributor_id = auth.uid());

-- NOTE: No user UPDATE policy on campaign_contributions.
-- Users cannot directly UPDATE contribution records. All updates must go through
-- RPC functions (submit_campaign_contribution, verify_campaign_contribution, etc.).

-- ============================================
-- payment_settings
-- ============================================

-- SELECT: any authenticated user (disclaimer text, currency, etc. are safe)
CREATE POLICY "ps_select_any"
  ON public.payment_settings
  FOR SELECT TO authenticated
  USING (true);

-- WRITE: admin only
CREATE POLICY "ps_write_admin"
  ON public.payment_settings
  FOR ALL TO authenticated
  USING (public.app_is_admin_of(auth.uid()))
  WITH CHECK (public.app_is_admin_of(auth.uid()));

COMMIT;
