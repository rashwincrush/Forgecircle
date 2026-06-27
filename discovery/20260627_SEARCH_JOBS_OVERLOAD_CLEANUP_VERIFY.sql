-- Post-apply verification for search_jobs_with_education overload cleanup
-- Run after applying:
--   supabase/migrations/20260627_020000_cleanup_search_jobs_with_education_overloads.sql

with overloads as (
  select
    p.oid,
    pg_get_function_identity_arguments(p.oid) as identity_args,
    pg_get_functiondef(p.oid) as def
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public'
    and p.proname = 'search_jobs_with_education'
)
select
  (select count(*) from overloads) as overload_count,
  (select count(*) from overloads
   where def ilike '%placement_drive_id is null%'
     and def ilike '%placement_visibility = %all%'
  ) as boundary_aware_count,
  (select count(*) from overloads
   where not (
     def ilike '%placement_drive_id is null%'
     and def ilike '%placement_visibility = %all%'
   )
  ) as legacy_unsafe_count,
  (select count(*) from overloads
   where identity_args = 'p_search_query text, p_sort_by text, p_sort_order text, p_limit integer, p_offset integer, p_job_type text, p_experience_level text, p_salary_min bigint, p_salary_max bigint, p_posted_since_days integer, p_match_my_education boolean'
  ) as active_app_signature_count;

-- Expected result after cleanup:
-- overload_count = 1
-- boundary_aware_count = 1
-- legacy_unsafe_count = 0
-- active_app_signature_count = 1
