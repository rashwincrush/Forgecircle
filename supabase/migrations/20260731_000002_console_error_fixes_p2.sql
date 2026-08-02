-- ═══════════════════════════════════════════════════════════════════
-- Console Error Fix Migration Part 2 — 2026-07-31
-- Fixes remaining RPC/schema mismatches found in second capture run
-- ═══════════════════════════════════════════════════════════════════

BEGIN;

-- ─────────────────────────────────────────────────────────────────
-- 1. Create v_feature_dependencies view — maps parent_feature_id/child_feature_id
--    to the feature_key/depends_on_feature_key/dependency_type/notes columns
--    that the frontend expects
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW public.v_feature_dependencies WITH (security_invoker = true) AS
SELECT
    parent.feature_key AS feature_key,
    child.feature_key AS depends_on_feature_key,
    CASE WHEN fd.is_required = true THEN 'requires' ELSE 'recommends' END AS dependency_type,
    NULL::text AS notes
FROM public.feature_dependencies fd
JOIN public.feature_catalog parent ON parent.id = fd.parent_feature_id
JOIN public.feature_catalog child ON child.id = fd.child_feature_id;

-- Grant access
GRANT SELECT ON public.v_feature_dependencies TO authenticated;

-- ─────────────────────────────────────────────────────────────────
-- 2. Add p_search parameter to admin_list_profiles_for_approval
--    Frontend passes p_search but function doesn't accept it → PGRST202
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.admin_list_profiles_for_approval(
    p_status text DEFAULT NULL::text,
    p_role text DEFAULT NULL::text,
    p_limit integer DEFAULT 50,
    p_offset integer DEFAULT 0,
    p_search text DEFAULT NULL::text
)
RETURNS SETOF profiles
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
    -- Check admin permission
    IF get_user_role(auth.uid()) NOT IN ('admin', 'super_admin') THEN
        RAISE EXCEPTION 'Access denied: Admin role required';
    END IF;

    RETURN QUERY
    SELECT *
    FROM public.profiles
    WHERE
        (p_status IS NULL OR approval_status = p_status)
        AND (p_role IS NULL OR role = p_role::public.app_role_enum)
        AND (
            p_search IS NULL OR
            full_name ILIKE '%' || p_search || '%' OR
            email ILIKE '%' || p_search || '%' OR
            first_name ILIKE '%' || p_search || '%' OR
            last_name ILIKE '%' || p_search || '%'
        )
        AND COALESCE(is_deleted, false) = false
    ORDER BY created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$function$;

-- Revoke anon access (security)
REVOKE EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(text, text, integer, integer, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(text, text, integer, integer, text) TO authenticated;

COMMIT;

-- Notify PostgREST to reload schema cache
NOTIFY pgrst, 'reload schema';
