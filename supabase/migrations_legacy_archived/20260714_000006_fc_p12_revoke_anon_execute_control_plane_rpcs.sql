-- ============================================================================
-- FC-P12: Revoke anon EXECUTE on control-plane / admin SECURITY DEFINER functions
--
-- Finding: security advisor WARN (anon_security_definer_function_executable) —
-- 23 functions grant EXECUTE to anon with no legitimate anon use case. All were
-- verified to have internal auth.uid()/role guards (RAISE EXCEPTION for
-- unauthenticated/unauthorized callers), so this is defense-in-depth hardening,
-- not a fix for an active leak (unlike FC-P11's directory RPCs, which had no
-- internal guard at all).
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.add_tenant_member(uuid, uuid, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.admin_create_invitation(text, app_role_enum, text, text, uuid, jsonb, integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.admin_list_invitations(text, text, integer, integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.assign_tenant_entitlement(uuid, text, text, boolean, timestamptz, timestamptz) FROM anon;
REVOKE EXECUTE ON FUNCTION public.auto_provision_starter_entitlement() FROM anon;
REVOKE EXECUTE ON FUNCTION public.create_tenant(text, text, text, text, text, text, jsonb) FROM anon;
REVOKE EXECUTE ON FUNCTION public.manual_eligibility_override(uuid, boolean, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.notify_referral_conversion() FROM anon;
REVOKE EXECUTE ON FUNCTION public.remove_package_feature_mapping(text, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.remove_tenant_member(uuid, uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.require_super_admin() FROM anon;
REVOKE EXECUTE ON FUNCTION public.revoke_tenant_entitlement(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.send_drive_bulk_message(uuid, text, text, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.update_package_feature_mapping(text, text, boolean, boolean) FROM anon;
REVOKE EXECUTE ON FUNCTION public.update_tenant(uuid, text, text, text, text, text, boolean, jsonb) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_applications_for_job_v2(uuid, integer, integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_entitled_features() FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_outcome_leadership_summary() FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_placement_outcome_summary(text, text, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_tenant_customization(text, text, jsonb) FROM anon;
REVOKE EXECUTE ON FUNCTION public.is_tenant_admin() FROM anon;
REVOKE EXECUTE ON FUNCTION public.current_tenant_id() FROM anon;
REVOKE EXECUTE ON FUNCTION public.can_access_feature(text, text) FROM anon;
