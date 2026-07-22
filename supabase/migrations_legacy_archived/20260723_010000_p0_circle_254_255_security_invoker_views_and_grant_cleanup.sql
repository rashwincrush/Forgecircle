-- CIRCLE-254: Convert directory_profiles_public and v_jobs_feed_inr to SECURITY INVOKER
-- This ensures RLS policies on underlying tables (profiles, jobs, companies) also apply
-- when queried through the view, providing defense-in-depth on top of current_tenant_id() filtering.

-- 1. directory_profiles_public: SECURITY INVOKER
ALTER VIEW public.directory_profiles_public SET (security_invoker = true);

-- 2. v_jobs_feed_inr: SECURITY INVOKER
ALTER VIEW public.v_jobs_feed_inr SET (security_invoker = true);

-- 3. directory_profiles_base: SECURITY INVOKER (internal composition view, already noted in comment)
ALTER VIEW public.directory_profiles_base SET (security_invoker = true);

-- CIRCLE-254 + CIRCLE-255: Revoke unnecessary DML/TRIGGER/TRUNCATE grants on views
-- Views should only have SELECT for anon/authenticated. DML on views is dangerous and unnecessary.
-- postgres retains all rights implicitly (superuser). service_role gets SELECT only.

-- 4. Revoke DML from authenticated on directory_profiles_base (was: ALL privileges)
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.directory_profiles_base FROM authenticated;
GRANT SELECT ON public.directory_profiles_base TO authenticated;

-- 5. Revoke DML from service_role on all three views (keep SELECT only)
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.directory_profiles_public FROM service_role;
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.v_jobs_feed_inr FROM service_role;
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.directory_profiles_base FROM service_role;

-- CIRCLE-255: placement_funnel_mv is already restricted to postgres/service_role only (no anon/authenticated)
-- Just clean up unnecessary DML grants from service_role (keep SELECT only for reads)
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.placement_funnel_mv FROM service_role;
GRANT SELECT ON public.placement_funnel_mv TO service_role;

-- 6. Ensure placement_funnel_mv has NO anon or authenticated access (defense-in-depth)
REVOKE SELECT ON public.placement_funnel_mv FROM anon;
REVOKE SELECT ON public.placement_funnel_mv FROM authenticated;

-- 7. Add comments documenting the security changes
COMMENT ON VIEW public.directory_profiles_public IS 'SECURITY INVOKER view. Tenant-filtered via current_tenant_id(). RLS on underlying profiles table also applies. CIRCLE-254 fix.';
COMMENT ON VIEW public.v_jobs_feed_inr IS 'SECURITY INVOKER view. Tenant-filtered via current_tenant_id(). RLS on underlying jobs table also applies. CIRCLE-254 fix.';
COMMENT ON VIEW public.placement_funnel_mv IS 'Admin/service_role only materialized view. No anon/authenticated access. CIRCLE-255 fix.';
