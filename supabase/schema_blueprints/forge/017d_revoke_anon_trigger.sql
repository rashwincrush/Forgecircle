-- 017d_revoke_anon_trigger.sql
-- Trigger functions must not be directly executable by anon.

SET search_path = forge, public;

REVOKE ALL ON FUNCTION forge.set_news_child_tenant_id() FROM PUBLIC, anon;
