-- Phase 2C: Tenant-scoped RLS for audit/report/admin tables (25 tables)
-- Pattern: drop ALL existing policies, then create 4 tenant-scoped policies (SELECT/INSERT/UPDATE/DELETE)

DO $$
DECLARE
  t text;
  p record;
  tbls text[] := ARRAY[
    'activity_log','activity_logs','admin_actions','admin_analytics_audit_log',
    'admin_deletion_audit_log','admin_impersonation_sessions','admin_narratives',
    'admin_notifications','ai_usage_logs','directory_audit_logs','email_logs',
    'export_audit_logs','export_requests','feature_access_audit','group_audit_log',
    'job_portal_audit_log','mentorship_audit_log','mentorship_schedule_audit',
    'news_audit_log','news_comment_audit_log','notification_audit',
    'notification_audit_log','reports','support_tickets','system_alerts'
  ];
BEGIN
  FOREACH t IN ARRAY tbls LOOP
    FOR p IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename=t LOOP
      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', p.policyname, t);
    END LOOP;
  END LOOP;
END $$;

-- activity_log
CREATE POLICY activity_log_tenant_select ON public.activity_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY activity_log_tenant_insert ON public.activity_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY activity_log_tenant_update ON public.activity_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY activity_log_tenant_delete ON public.activity_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- activity_logs
CREATE POLICY activity_logs_tenant_select ON public.activity_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY activity_logs_tenant_insert ON public.activity_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY activity_logs_tenant_update ON public.activity_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY activity_logs_tenant_delete ON public.activity_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_actions
CREATE POLICY admin_actions_tenant_select ON public.admin_actions
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_actions_tenant_insert ON public.admin_actions
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_actions_tenant_update ON public.admin_actions
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_actions_tenant_delete ON public.admin_actions
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_analytics_audit_log
CREATE POLICY admin_analytics_audit_log_tenant_select ON public.admin_analytics_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_analytics_audit_log_tenant_insert ON public.admin_analytics_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_analytics_audit_log_tenant_update ON public.admin_analytics_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_analytics_audit_log_tenant_delete ON public.admin_analytics_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_deletion_audit_log
CREATE POLICY admin_deletion_audit_log_tenant_select ON public.admin_deletion_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_deletion_audit_log_tenant_insert ON public.admin_deletion_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_deletion_audit_log_tenant_update ON public.admin_deletion_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_deletion_audit_log_tenant_delete ON public.admin_deletion_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_impersonation_sessions
CREATE POLICY admin_impersonation_sessions_tenant_select ON public.admin_impersonation_sessions
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_impersonation_sessions_tenant_insert ON public.admin_impersonation_sessions
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_impersonation_sessions_tenant_update ON public.admin_impersonation_sessions
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_impersonation_sessions_tenant_delete ON public.admin_impersonation_sessions
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_narratives
CREATE POLICY admin_narratives_tenant_select ON public.admin_narratives
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_narratives_tenant_insert ON public.admin_narratives
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_narratives_tenant_update ON public.admin_narratives
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_narratives_tenant_delete ON public.admin_narratives
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_notifications
CREATE POLICY admin_notifications_tenant_select ON public.admin_notifications
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_notifications_tenant_insert ON public.admin_notifications
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_notifications_tenant_update ON public.admin_notifications
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_notifications_tenant_delete ON public.admin_notifications
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ai_usage_logs
CREATE POLICY ai_usage_logs_tenant_select ON public.ai_usage_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY ai_usage_logs_tenant_insert ON public.ai_usage_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY ai_usage_logs_tenant_update ON public.ai_usage_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY ai_usage_logs_tenant_delete ON public.ai_usage_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- directory_audit_logs
CREATE POLICY directory_audit_logs_tenant_select ON public.directory_audit_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY directory_audit_logs_tenant_insert ON public.directory_audit_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY directory_audit_logs_tenant_update ON public.directory_audit_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY directory_audit_logs_tenant_delete ON public.directory_audit_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- email_logs
CREATE POLICY email_logs_tenant_select ON public.email_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY email_logs_tenant_insert ON public.email_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY email_logs_tenant_update ON public.email_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY email_logs_tenant_delete ON public.email_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- export_audit_logs
CREATE POLICY export_audit_logs_tenant_select ON public.export_audit_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY export_audit_logs_tenant_insert ON public.export_audit_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY export_audit_logs_tenant_update ON public.export_audit_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY export_audit_logs_tenant_delete ON public.export_audit_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- export_requests
CREATE POLICY export_requests_tenant_select ON public.export_requests
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY export_requests_tenant_insert ON public.export_requests
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY export_requests_tenant_update ON public.export_requests
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY export_requests_tenant_delete ON public.export_requests
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- feature_access_audit
CREATE POLICY feature_access_audit_tenant_select ON public.feature_access_audit
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY feature_access_audit_tenant_insert ON public.feature_access_audit
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY feature_access_audit_tenant_update ON public.feature_access_audit
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY feature_access_audit_tenant_delete ON public.feature_access_audit
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- group_audit_log
CREATE POLICY group_audit_log_tenant_select ON public.group_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY group_audit_log_tenant_insert ON public.group_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY group_audit_log_tenant_update ON public.group_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY group_audit_log_tenant_delete ON public.group_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- job_portal_audit_log
CREATE POLICY job_portal_audit_log_tenant_select ON public.job_portal_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY job_portal_audit_log_tenant_insert ON public.job_portal_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY job_portal_audit_log_tenant_update ON public.job_portal_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY job_portal_audit_log_tenant_delete ON public.job_portal_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- mentorship_audit_log
CREATE POLICY mentorship_audit_log_tenant_select ON public.mentorship_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY mentorship_audit_log_tenant_insert ON public.mentorship_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY mentorship_audit_log_tenant_update ON public.mentorship_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY mentorship_audit_log_tenant_delete ON public.mentorship_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- mentorship_schedule_audit
CREATE POLICY mentorship_schedule_audit_tenant_select ON public.mentorship_schedule_audit
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY mentorship_schedule_audit_tenant_insert ON public.mentorship_schedule_audit
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY mentorship_schedule_audit_tenant_update ON public.mentorship_schedule_audit
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY mentorship_schedule_audit_tenant_delete ON public.mentorship_schedule_audit
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- news_audit_log
CREATE POLICY news_audit_log_tenant_select ON public.news_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY news_audit_log_tenant_insert ON public.news_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY news_audit_log_tenant_update ON public.news_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY news_audit_log_tenant_delete ON public.news_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- news_comment_audit_log
CREATE POLICY news_comment_audit_log_tenant_select ON public.news_comment_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY news_comment_audit_log_tenant_insert ON public.news_comment_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY news_comment_audit_log_tenant_update ON public.news_comment_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY news_comment_audit_log_tenant_delete ON public.news_comment_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- notification_audit
CREATE POLICY notification_audit_tenant_select ON public.notification_audit
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY notification_audit_tenant_insert ON public.notification_audit
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY notification_audit_tenant_update ON public.notification_audit
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY notification_audit_tenant_delete ON public.notification_audit
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- notification_audit_log
CREATE POLICY notification_audit_log_tenant_select ON public.notification_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY notification_audit_log_tenant_insert ON public.notification_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY notification_audit_log_tenant_update ON public.notification_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY notification_audit_log_tenant_delete ON public.notification_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- reports
CREATE POLICY reports_tenant_select ON public.reports
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY reports_tenant_insert ON public.reports
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY reports_tenant_update ON public.reports
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY reports_tenant_delete ON public.reports
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- support_tickets
CREATE POLICY support_tickets_tenant_select ON public.support_tickets
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY support_tickets_tenant_insert ON public.support_tickets
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY support_tickets_tenant_update ON public.support_tickets
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY support_tickets_tenant_delete ON public.support_tickets
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- system_alerts
CREATE POLICY system_alerts_tenant_select ON public.system_alerts
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY system_alerts_tenant_insert ON public.system_alerts
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY system_alerts_tenant_update ON public.system_alerts
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY system_alerts_tenant_delete ON public.system_alerts
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
