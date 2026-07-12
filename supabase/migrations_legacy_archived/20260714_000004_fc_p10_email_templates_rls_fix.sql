-- ============================================================================
-- FC-P10: Fix mislabeled PUBLIC-scoped RLS policy on email_templates
--
-- Finding: security advisor WARN (rls_policy_always_true) — email_templates_service_role_all
-- is named as service_role-only but polroles=[0] (PUBLIC), with USING(true)/WITH CHECK(true)
-- for ALL commands. Combined with anon/authenticated having table-level INSERT/UPDATE/DELETE
-- grants, this allowed ANY client (including unauthenticated anon) to write/delete email
-- templates directly via REST/JS SDK, bypassing the app's admin-gated RPC path entirely.
--
-- Verified safe to fix: grep confirms zero frontend routes call the vulnerable direct-table
-- path (emailService.js's getEmailTemplates/updateEmailTemplate are dead code — the actual
-- admin UI in EmailTemplateManager.jsx / EmailTemplateEditor.jsx uses the RPC-based
-- get_email_templates / update_email_template / create_email_template / delete_email_template
-- functions from api/emailTemplates.js instead).
-- ============================================================================

DROP POLICY IF EXISTS email_templates_service_role_all ON public.email_templates;
CREATE POLICY email_templates_service_role_all
  ON public.email_templates
  FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- Revoke anon entirely (no legitimate consumer; RPCs are SECURITY DEFINER and don't need it)
REVOKE ALL ON public.email_templates FROM anon;

-- authenticated keeps SELECT (email_templates_select_authenticated policy), loses direct writes
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.email_templates FROM authenticated;

COMMENT ON TABLE public.email_templates IS
  'Email template definitions. RLS: authenticated can read active templates; only service_role can write directly. Admin writes go through update_email_template/create_email_template/delete_email_template RPCs. FC-P10.';
