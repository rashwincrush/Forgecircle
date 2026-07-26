-- 019b_revoke_anon_mentorship_trigger.sql

SET search_path = forge, public;

REVOKE ALL ON FUNCTION forge.set_mentorship_request_compat_fields() FROM PUBLIC, anon;
