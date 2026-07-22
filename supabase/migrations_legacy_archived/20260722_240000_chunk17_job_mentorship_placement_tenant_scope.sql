-- ============================================================================
-- Chunk 17: Job/mentorship/placement extended tables tenant isolation
-- Date: 2026-07-22
-- Tables: job_bookmarks, mentor_profiles, mentors, company_team_members,
--         application_insights, alert_transition_suggestions, user_2fa_settings,
--         placement_eligibility_rules, placement_eligibility_overrides,
--         group_campaigns
-- ============================================================================

-- Part 1: Add tenant_id columns, backfill, set NOT NULL + default + indexes
-- Backfill: user_id -> profiles.tenant_id (6 tables)
--           company_id -> companies.tenant_id (company_team_members)
--           job_id -> jobs.tenant_id (placement_eligibility_rules)
--           application_id -> job_applications.tenant_id (placement_eligibility_overrides)
--           group_id -> groups.tenant_id (group_campaigns)

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 10 tables

-- Part 3: Make 4 SECURITY DEFINER functions tenant-aware:
--   toggle_job_bookmark: set tenant_id on INSERT, filter by tenant on lookup
--   create_or_update_mentor_profile: set tenant_id on INSERT, filter by tenant on lookup
--   mentors_upsert_current: set tenant_id on INSERT/UPSERT
--   add_company_team_member: set tenant_id on INSERT, filter by tenant on lookup and user search
