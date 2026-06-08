-- P3.1 Batch 1 — RLS InitPlan Optimization: Admin/System Tables
-- Date: 2026-06-07
-- Scope: 13 policies across 9 admin/system tables
-- Change: Wrap auth.uid() and auth.role() in (select ...) for planner optimization
-- Risk: Low — admin-only and internal tables, no semantic changes

-- ============================================
-- admin_analytics_audit_log
-- ============================================
drop policy if exists "Admin can insert analytics logs" on admin_analytics_audit_log;
create policy "Admin can insert analytics logs"
  on admin_analytics_audit_log
  for insert
  to authenticated
  with check (
    exists (
      select 1 from profiles
      where profiles.id = (select auth.uid())
        and profiles.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

-- ============================================
-- admin_impersonation_sessions
-- ============================================
drop policy if exists "admin_impersonation_sessions_insert_admin" on admin_impersonation_sessions;
create policy "admin_impersonation_sessions_insert_admin"
  on admin_impersonation_sessions
  for insert
  to authenticated
  with check (
    (admin_id = (select auth.uid()))
    and exists (
      select 1 from profiles p
      where p.id = (select auth.uid())
        and p.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

drop policy if exists "admin_impersonation_sessions_select_own" on admin_impersonation_sessions;
create policy "admin_impersonation_sessions_select_own"
  on admin_impersonation_sessions
  for select
  to authenticated
  using (
    (admin_id = (select auth.uid()))
    and exists (
      select 1 from profiles p
      where p.id = (select auth.uid())
        and p.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

drop policy if exists "admin_impersonation_sessions_update_own" on admin_impersonation_sessions;
create policy "admin_impersonation_sessions_update_own"
  on admin_impersonation_sessions
  for update
  to authenticated
  using (
    (admin_id = (select auth.uid()))
    and exists (
      select 1 from profiles p
      where p.id = (select auth.uid())
        and p.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

-- ============================================
-- admin_narratives
-- ============================================
drop policy if exists "Admins see college narratives" on admin_narratives;
create policy "Admins see college narratives"
  on admin_narratives
  for select
  to public
  using (
    exists (
      select 1 from profiles
      where profiles.id = (select auth.uid())
        and profiles.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

drop policy if exists "admin_narratives_admin_select" on admin_narratives;
create policy "admin_narratives_admin_select"
  on admin_narratives
  for select
  to public
  using (
    _is_admin((select auth.uid()))
  );

-- ============================================
-- email_consent_audit
-- ============================================
drop policy if exists "Admins can view consent audit" on email_consent_audit;
create policy "Admins can view consent audit"
  on email_consent_audit
  for select
  to public
  using (
    exists (
      select 1 from profiles
      where profiles.id = (select auth.uid())
        and profiles.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

-- ============================================
-- email_logs
-- ============================================
drop policy if exists "Admins can view email logs" on email_logs;
create policy "Admins can view email logs"
  on email_logs
  for select
  to public
  using (
    exists (
      select 1 from profiles
      where profiles.id = (select auth.uid())
        and profiles.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

-- ============================================
-- email_preferences
-- ============================================
drop policy if exists "Users can read own preferences" on email_preferences;
create policy "Users can read own preferences"
  on email_preferences
  for select
  to public
  using (
    user_id = (select auth.uid())
  );

drop policy if exists "Users can update own preferences" on email_preferences;
create policy "Users can update own preferences"
  on email_preferences
  for update
  to public
  using (
    user_id = (select auth.uid())
  );

-- ============================================
-- email_queue
-- ============================================
drop policy if exists "users_can_read_own_email_queue" on email_queue;
create policy "users_can_read_own_email_queue"
  on email_queue
  for select
  to authenticated
  using (
    recipient_user_id = (select auth.uid())
  );

-- ============================================
-- email_rate_limits
-- ============================================
drop policy if exists "service_role_can_manage_rate_limits" on email_rate_limits;
create policy "service_role_can_manage_rate_limits"
  on email_rate_limits
  for all
  to public
  using (
    (select auth.role()) = 'service_role'::text
  );

-- ============================================
-- email_suppression
-- ============================================
drop policy if exists "Admins can manage suppression" on email_suppression;
create policy "Admins can manage suppression"
  on email_suppression
  for all
  to public
  using (
    exists (
      select 1 from profiles
      where profiles.id = (select auth.uid())
        and profiles.role = any(array['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );
