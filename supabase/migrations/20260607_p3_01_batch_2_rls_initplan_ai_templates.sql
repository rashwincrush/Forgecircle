-- P3.1 Batch 2 — RLS InitPlan Optimization: AI/Email Templates/Insights Tables
-- Date: 2026-06-07
-- Scope: 10 policies across 6 tables
-- Change: Wrap auth.uid() in (select ...) for planner optimization
-- Risk: Low — non-core user data tables, no semantic changes

-- ============================================
-- ai_usage_logs
-- ============================================
drop policy if exists "Users see own AI logs" on ai_usage_logs;
create policy "Users see own AI logs"
  on ai_usage_logs
  for select
  to public
  using (
    ((select auth.uid()) = user_id)
    or exists (
      select 1 from profiles
      where profiles.id = (select auth.uid())
        and profiles.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

drop policy if exists "ai_usage_logs_own_insert" on ai_usage_logs;
create policy "ai_usage_logs_own_insert"
  on ai_usage_logs
  for insert
  to public
  with check (
    (select auth.uid()) = user_id
  );

drop policy if exists "ai_usage_logs_own_select" on ai_usage_logs;
create policy "ai_usage_logs_own_select"
  on ai_usage_logs
  for select
  to public
  using (
    (select auth.uid()) = user_id
  );

-- ============================================
-- alert_transition_suggestions
-- ============================================
drop policy if exists "Users can update own pending suggestions" on alert_transition_suggestions;
create policy "Users can update own pending suggestions"
  on alert_transition_suggestions
  for update
  to authenticated
  using (
    (user_id = (select auth.uid()))
    and (status = 'pending'::text)
  );

drop policy if exists "Users can view own transition suggestions" on alert_transition_suggestions;
create policy "Users can view own transition suggestions"
  on alert_transition_suggestions
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
  );

-- ============================================
-- application_insights
-- ============================================
drop policy if exists "Users can view own application insights" on application_insights;
create policy "Users can view own application insights"
  on application_insights
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
  );

-- ============================================
-- calendar_consent_audit
-- ============================================
drop policy if exists "users_can_view_own_consent_audit" on calendar_consent_audit;
create policy "users_can_view_own_consent_audit"
  on calendar_consent_audit
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
  );

-- ============================================
-- email_templates
-- ============================================
drop policy if exists "Admins can manage email templates" on email_templates;
create policy "Admins can manage email templates"
  on email_templates
  for all
  to public
  using (
    exists (
      select 1 from profiles
      where profiles.id = (select auth.uid())
        and profiles.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

-- ============================================
-- email_template_versions
-- ============================================
drop policy if exists "Admins can view template versions" on email_template_versions;
create policy "Admins can view template versions"
  on email_template_versions
  for select
  to public
  using (
    exists (
      select 1 from profiles
      where profiles.id = (select auth.uid())
        and profiles.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

drop policy if exists "admins_read_email_template_versions" on email_template_versions;
create policy "admins_read_email_template_versions"
  on email_template_versions
  for select
  to public
  using (
    is_platform_admin((select auth.uid()))
  );
