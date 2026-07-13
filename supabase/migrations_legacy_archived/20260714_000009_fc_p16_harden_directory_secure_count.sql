-- ============================================================================
-- FC-P16: Revoke anon EXECUTE on get_directory_profiles_secure_count (defense-in-depth)
--
-- Finding: this function still carries anon:EXECUTE despite a recent commit
-- claiming to fix it (that commit revoked from PUBLIC, but anon has its own
-- separate grant that survived). The function is SECURITY INVOKER querying
-- directory_profiles_public, which FC-P8 already locked down (security_invoker=true,
-- anon grants revoked) — verified empirically that anon calls currently fail with
-- "permission denied for view directory_profiles_public".
--
-- Not currently exploitable, but relying solely on the view's grants to protect
-- this function is fragile: if the view's anon grant is ever restored for an
-- unrelated reason, this function silently becomes an anonymous directory-count
-- enumeration vector again with zero other protection. Closing both layers.
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.get_directory_profiles_secure_count(text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_directory_profiles_secure_count(text) FROM PUBLIC;
