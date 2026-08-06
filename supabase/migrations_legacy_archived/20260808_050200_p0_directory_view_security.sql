-- P0 directory view security fixes
-- 1. Set security_invoker on all directory/profile views so they respect the caller's RLS.
-- 2. Revoke all DML (and SELECT on admin-only base view) from authenticated to prevent data leaks.

ALTER VIEW public.directory_profiles_base SET (security_invoker = true);
ALTER VIEW public.directory_profiles_public SET (security_invoker = true);
ALTER VIEW public.alumni_directory_public SET (security_invoker = true);
ALTER VIEW public.mentors_directory SET (security_invoker = true);
ALTER VIEW public.v_directory_connection_states SET (security_invoker = true);
ALTER VIEW public.v_profile_degrees_education SET (security_invoker = true);
ALTER VIEW public.v_profiles_directory_card SET (security_invoker = true);

-- directory_profiles_base is admin/internal only and not filtered for approval/visibility.
-- The secure RPCs that need it are SECURITY DEFINER (owner = postgres) and still have access.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, SELECT ON public.directory_profiles_base FROM authenticated;

-- Public-facing filtered views keep SELECT but lose DML.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.directory_profiles_public FROM authenticated;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.alumni_directory_public FROM authenticated;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.mentors_directory FROM authenticated;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.v_directory_connection_states FROM authenticated;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.v_profile_degrees_education FROM authenticated;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.v_profiles_directory_card FROM authenticated;
