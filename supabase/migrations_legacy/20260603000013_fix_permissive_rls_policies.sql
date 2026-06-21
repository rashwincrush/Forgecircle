-- ============================================================================
-- SECURITY FIX: Fix overly permissive RLS policies (WITH CHECK true)
-- Description: Critical security fix - replace WITH CHECK (true) with proper predicates
-- Risk: HIGH - Bypasses row-level security for INSERT operations
-- ============================================================================

-- Policy 1: admin_analytics_audit_log - INSERT
drop policy if exists "Admin can insert analytics logs" on admin_analytics_audit_log;

create policy "Admin can insert analytics logs"
  on admin_analytics_audit_log for insert
  to authenticated
  with check (
    exists (
      select 1 from profiles
      where id = auth.uid()
      and role in ('admin', 'super_admin')
    )
  );

-- Policy 2: alert_transition_suggestions - INSERT
drop policy if exists "Service role can insert suggestions" on alert_transition_suggestions;

create policy "Service role can insert suggestions"
  on alert_transition_suggestions for insert
  to service_role
  with check (true);

-- Policy 3: application_insights - INSERT
drop policy if exists "Service role can insert insights" on application_insights;

create policy "Service role can insert insights"
  on application_insights for insert
  to service_role
  with check (true);

-- Policy 4: email_consent_audit - INSERT
drop policy if exists "Service role can insert consent audit" on email_consent_audit;

create policy "Service role can insert consent audit"
  on email_consent_audit for insert
  to service_role
  with check (true);

-- Policy 5: notification_audit - INSERT
drop policy if exists "Internal service can insert" on notification_audit;

create policy "Internal service can insert"
  on notification_audit for insert
  to service_role
  with check (true);

-- Policy 6: profile_approval_audit - INSERT
drop policy if exists "Admin can insert approval audit" on profile_approval_audit;

create policy "Admin can insert approval audit"
  on profile_approval_audit for insert
  to authenticated
  with check (
    exists (
      select 1 from profiles
      where id = auth.uid()
      and role in ('admin', 'super_admin')
    )
  );

-- ============================================================================
-- VERIFICATION:
-- Run this to verify no policies use WITH CHECK (true) for authenticated role:
-- select schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
-- from pg_policies
-- where with_check = 'true'::text
-- and 'authenticated' = any(roles);
-- Should return 0 rows for authenticated role
-- ============================================================================
