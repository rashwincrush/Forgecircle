-- ============================================================================
-- FC-P15: Fix missing USING clause on 7 *_admin_write RLS policies
--
-- Finding: security advisor WARN (rls_policy_always_true) — admin_actions_admin_write,
-- admin_audit_log_admin_write, admin_impersonation_admin_write, content_moderation_admin_write,
-- email_suppression_admin_write, event_groups_admin_write, and resources_admin_write are
-- FOR ALL policies with a correct admin-role check in WITH CHECK, but NO USING clause.
--
-- Per Postgres semantics, a FOR ALL policy with WITH CHECK but no USING leaves USING
-- unrestricted (effectively true) for SELECT/DELETE/the-existing-row side of UPDATE.
-- INSERT and the new-row side of UPDATE are still correctly gated by WITH CHECK.
--
-- Live impact verified: any authenticated (non-admin) user could SELECT and DELETE rows
-- in these 7 tables — including admin audit trails (admin_actions, admin_analytics_audit_log),
-- impersonation session records, content moderation flags, and the email suppression/
-- opt-out list (compliance-relevant: deleting a suppression entry could cause unwanted
-- email to a user who opted out).
--
-- Fix: mirror the existing WITH CHECK admin-role expression into USING, matching the
-- pattern already used correctly elsewhere in this codebase (e.g. tenant_feature_flags_write_admin).
-- ============================================================================

DROP POLICY IF EXISTS admin_actions_admin_write ON public.admin_actions;
CREATE POLICY admin_actions_admin_write ON public.admin_actions FOR ALL TO authenticated
  USING ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])))
  WITH CHECK ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])));

DROP POLICY IF EXISTS admin_audit_log_admin_write ON public.admin_analytics_audit_log;
CREATE POLICY admin_audit_log_admin_write ON public.admin_analytics_audit_log FOR ALL TO authenticated
  USING ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])))
  WITH CHECK ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])));

DROP POLICY IF EXISTS admin_impersonation_admin_write ON public.admin_impersonation_sessions;
CREATE POLICY admin_impersonation_admin_write ON public.admin_impersonation_sessions FOR ALL TO authenticated
  USING ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])))
  WITH CHECK ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])));

DROP POLICY IF EXISTS content_moderation_admin_write ON public.content_moderation;
CREATE POLICY content_moderation_admin_write ON public.content_moderation FOR ALL TO authenticated
  USING ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])))
  WITH CHECK ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])));

DROP POLICY IF EXISTS email_suppression_admin_write ON public.email_suppression;
CREATE POLICY email_suppression_admin_write ON public.email_suppression FOR ALL TO authenticated
  USING ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])))
  WITH CHECK ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])));

DROP POLICY IF EXISTS event_groups_admin_write ON public.event_groups;
CREATE POLICY event_groups_admin_write ON public.event_groups FOR ALL TO authenticated
  USING ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])))
  WITH CHECK ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])));

DROP POLICY IF EXISTS resources_admin_write ON public.resources;
CREATE POLICY resources_admin_write ON public.resources FOR ALL TO authenticated
  USING ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])))
  WITH CHECK ((SELECT auth.uid()) IN (SELECT profiles.id FROM profiles WHERE profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])));
