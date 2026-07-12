-- ============================================================================
-- FC-P9: Lock search_path on Phase 2/3 updated_at trigger functions
--
-- Finding: security advisor WARN — trg_feature_catalog_updated_at, trg_packages_updated_at,
-- trg_tenant_entitlements_updated_at, trg_tenant_customizations_updated_at have mutable
-- search_path, allowing a role with schema-creation privileges to shadow unqualified
-- references (e.g. now()) via a crafted search_path. Follows fc_p0_function_search_path_lock
-- precedent applied to older functions.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_feature_catalog_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.trg_packages_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$function$;

CREATE OR REPLACE FUNCTION public.trg_tenant_entitlements_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$function$;

CREATE OR REPLACE FUNCTION public.trg_tenant_customizations_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$function$;
