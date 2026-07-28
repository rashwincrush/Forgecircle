-- B2F Traceability Phase 3 / Fix Mode — Layer 1 (Database/RLS)
-- Migration: create missing public.profiles_with_roles view
-- P0 gap: view was called from 11+ frontend components/helpers but had no SQL definition.
--
-- Effective role is derived from the user's default active tenant membership,
-- falling back to the legacy profiles.role column.  security_invoker=true so
-- the invoker's RLS policies on profiles and tenant_memberships continue to
-- enforce row-level access when the view is queried.

CREATE OR REPLACE VIEW "public"."profiles_with_roles" WITH ("security_invoker"='on') AS
SELECT
  p."id",
  p."email",
  p."first_name",
  p."last_name",
  p."full_name",
  p."avatar_url",
  p."graduation_year",
  p."degree_program",
  p."department",
  p."company_name",
  p."current_job_title",
  p."current_position",
  p."is_active",
  p."approval_status",
  p."is_deleted",
  p."created_at",
  p."updated_at",
  p."is_profile_complete",
  p."role",
  COALESCE(tm."role", p."role"::text) AS "effective_role"
FROM "public"."profiles" p
LEFT JOIN LATERAL (
  SELECT "role"
  FROM "public"."tenant_memberships"
  WHERE "user_id" = p."id"
    AND "is_active" = true
  ORDER BY "is_default" DESC, "created_at" DESC
  LIMIT 1
) tm ON true;


ALTER VIEW "public"."profiles_with_roles" OWNER TO "postgres";


COMMENT ON VIEW "public"."profiles_with_roles" IS
  'P0 B2F fix: exposes profiles with a single effective_role derived from the default active tenant membership (or profiles.role fallback). security_invoker=true. See Phase 3 traceability report B2F-298.';


-- Allow authenticated users to query the view.  Row-level policies on the
-- underlying tables still restrict which rows each user can see.
GRANT SELECT ON "public"."profiles_with_roles" TO "authenticated";
GRANT SELECT ON "public"."profiles_with_roles" TO "anon";
