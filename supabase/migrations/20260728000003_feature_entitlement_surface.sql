-- Feature entitlement surface: make can_access_feature callable from the frontend,
-- add get_feature_flags() and get_entitled_features() RPCs, and lock down grants.

-- can_access_feature is called by the frontend without a tenant_id (it only passes
-- p_feature_key and p_action). Default p_tenant_id to the user's current default
-- tenant. If no permission requirements are configured for the feature+action, allow
-- any user whose tenant has the entitlement.
DROP FUNCTION IF EXISTS public.can_access_feature(uuid, text, text);
CREATE OR REPLACE FUNCTION public.can_access_feature(
    p_feature_key text,
    p_action text DEFAULT 'access'::text,
    p_tenant_id uuid DEFAULT public.current_tenant_id()
) RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_feature_id uuid;
    v_has_entitlement boolean;
    v_has_permission boolean;
    v_permission_count int;
BEGIN
    IF p_tenant_id IS NULL THEN
        RETURN false;
    END IF;

    -- 1. Feature must exist and be active
    SELECT id INTO v_feature_id
    FROM public.feature_catalog
    WHERE feature_key = p_feature_key AND is_active = true;

    IF v_feature_id IS NULL THEN
        RETURN false;
    END IF;

    -- 2. Tenant must have an active entitlement (via package) for this feature
    SELECT EXISTS (
        SELECT 1
        FROM public.tenant_entitlements te
        JOIN public.package_features pf ON pf.package_id = te.package_id
        WHERE te.tenant_id = p_tenant_id
          AND pf.feature_id = v_feature_id
          AND te.is_active = true
          AND (te.expires_at IS NULL OR te.expires_at > now())
    ) INTO v_has_entitlement;

    IF NOT v_has_entitlement THEN
        RETURN false;
    END IF;

    -- 3. Permission check. If no requirements are defined for this feature/action,
    --    allow access (entitlement is the only gate). Otherwise, the user must hold
    --    one of the required permissions through a tenant or platform role.
    SELECT COUNT(*) INTO v_permission_count
    FROM public.feature_permission_requirements
    WHERE feature_id = v_feature_id AND action = p_action;

    IF v_permission_count = 0 THEN
        RETURN true;
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM public.feature_permission_requirements fpr
        JOIN public.tenant_memberships tm
            ON tm.tenant_id = p_tenant_id
            AND tm.user_id = auth.uid()
            AND tm.is_active = true
        JOIN public.role_permissions rp
            ON rp.role_id = (SELECT rc.id FROM public.role_catalog rc WHERE rc.name = tm.tenant_role::text)
        WHERE fpr.feature_id = v_feature_id
          AND fpr.action = p_action
          AND rp.permission_id = fpr.permission_id
    ) INTO v_has_permission;

    IF NOT v_has_permission THEN
        SELECT EXISTS (
            SELECT 1
            FROM public.feature_permission_requirements fpr
            JOIN public.platform_memberships pm
                ON pm.user_id = auth.uid()
                AND pm.is_active = true
            JOIN public.role_permissions rp
                ON rp.role_id = (SELECT rc.id FROM public.role_catalog rc WHERE rc.name = pm.platform_role::text)
            WHERE fpr.feature_id = v_feature_id
              AND fpr.action = p_action
              AND rp.permission_id = fpr.permission_id
        ) INTO v_has_permission;
    END IF;

    RETURN v_has_permission;
END;
$$;

REVOKE ALL ON FUNCTION public.can_access_feature(text, text, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.can_access_feature(text, text, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_access_feature(text, text, uuid) TO service_role;


-- Returns the tenant's feature flag overrides as a JSONB map { key: enabled }.
-- SECURITY DEFINER so the RLS on feature_flags does not need to grant SELECT.
CREATE OR REPLACE FUNCTION public.get_feature_flags() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_tenant_id uuid := public.current_tenant_id();
    v_result jsonb;
BEGIN
    SELECT COALESCE(jsonb_object_agg(key, enabled), '{}'::jsonb)
    INTO v_result
    FROM public.feature_flags
    WHERE tenant_id = v_tenant_id;

    RETURN COALESCE(v_result, '{}'::jsonb);
END;
$$;

REVOKE ALL ON FUNCTION public.get_feature_flags() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_feature_flags() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_feature_flags() TO service_role;


-- Returns the merged entitlement map for the current tenant:
--   1. Every feature in the tenant's active package entitlements is enabled.
--   2. Tenant-specific feature_flags override those values.
-- The frontend uses this via useEntitledFeatures().
CREATE OR REPLACE FUNCTION public.get_entitled_features() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_tenant_id uuid := public.current_tenant_id();
    v_result jsonb;
BEGIN
    SELECT COALESCE(jsonb_object_agg(feature_key, true), '{}'::jsonb)
    INTO v_result
    FROM (
        SELECT DISTINCT fc.feature_key
        FROM public.tenant_entitlements te
        JOIN public.package_features pf ON pf.package_id = te.package_id
        JOIN public.feature_catalog fc ON fc.id = pf.feature_id
        WHERE te.tenant_id = v_tenant_id
          AND te.is_active = true
          AND (te.expires_at IS NULL OR te.expires_at > now())
          AND fc.is_active = true
    ) entitled;

    IF v_result IS NULL THEN
        v_result := '{}'::jsonb;
    END IF;

    -- Tenant flag overrides win
    SELECT v_result || COALESCE(jsonb_object_agg(key, enabled), '{}'::jsonb)
    INTO v_result
    FROM public.feature_flags
    WHERE tenant_id = v_tenant_id;

    RETURN COALESCE(v_result, '{}'::jsonb);
END;
$$;

REVOKE ALL ON FUNCTION public.get_entitled_features() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_entitled_features() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_entitled_features() TO service_role;
