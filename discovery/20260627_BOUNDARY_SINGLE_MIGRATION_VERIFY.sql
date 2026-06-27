-- Post-apply verification for boundary migration
-- Run against the local Supabase database after applying:
-- 20260627_000000_fix_placement_job_portal_boundary.sql

-- 1. Verify get_jobs_public_v5 contains the placement boundary filter
select
  'get_jobs_public_v5 boundary filter' as check_name,
  case
    when routine_definition ilike '%placement_drive_id is null%'
      and routine_definition ilike '%placement_visibility = %all%'
    then 'PASS'
    else 'FAIL'
  end as result
from information_schema.routines
where routine_schema = 'public'
  and routine_name = 'get_jobs_public_v5';

-- 2. Verify search_jobs_with_education contains the placement boundary filter
select
  'search_jobs_with_education boundary filter' as check_name,
  case
    when routine_definition ilike '%placement_drive_id is null%'
      and routine_definition ilike '%placement_visibility = %all%'
    then 'PASS'
    else 'FAIL'
  end as result
from information_schema.routines
where routine_schema = 'public'
  and routine_name = 'search_jobs_with_education';

-- 3. Verify v_jobs_feed_inr contains the placement boundary filter
select
  'v_jobs_feed_inr boundary filter' as check_name,
  case
    when view_definition ilike '%placement_drive_id is null%'
      and view_definition ilike '%placement_visibility = %all%'
    then 'PASS'
    else 'FAIL'
  end as result
from information_schema.views
where table_schema = 'public'
  and table_name = 'v_jobs_feed_inr';

-- 4. Verify get_job_details exposes placement fields
select
  'get_job_details exposes placement fields' as check_name,
  case
    when routine_definition ilike '%placement_drive_id%'
      and routine_definition ilike '%placement_drive_title%'
    then 'PASS'
    else 'FAIL'
  end as result
from information_schema.routines
where routine_schema = 'public'
  and routine_name = 'get_job_details';

-- 5. Drive-linked job counts
select
  count(*) filter (where placement_drive_id is not null) as drive_linked_jobs_total,
  count(*) filter (where placement_drive_id is not null and placement_visibility = 'drive_only') as drive_only_jobs_total,
  count(*) filter (where placement_drive_id is not null and placement_visibility = 'all') as public_drive_linked_jobs_total
from public.jobs;
