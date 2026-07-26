-- 021b_email_action_token_policy.sql
-- Replace restrictive/broken email_action_tokens policy with service_role access.

SET search_path = forge, public;

DROP POLICY IF EXISTS service_role_can_manage_tokens ON forge.email_action_tokens;

CREATE POLICY service_role_can_manage_tokens ON forge.email_action_tokens
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);
