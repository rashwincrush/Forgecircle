-- Drop legacy role functions that violate SSOT invariants.
-- These functions reference or imply profiles.role / is_admin authorization.
-- No active callers exist in triggers, defaults, or other functions per dependency scan.

DROP FUNCTION IF EXISTS public.derive_legacy_role(uuid);
DROP FUNCTION IF EXISTS public.admin_set_user_role_legacy(uuid, text, boolean);
