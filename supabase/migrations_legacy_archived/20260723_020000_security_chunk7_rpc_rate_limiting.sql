-- Applied via Supabase MCP on 2026-07-23
-- Adds rate limiting to high-risk RPCs that lack it, plus audit table immutability triggers

-- 1. create_email_action_token: Add rate limiting (10/hour per user)
-- 2. create_report: Add rate limiting (5/hour per user)
-- 3. create_tenant_invitation: Add rate limiting (10/hour per user)
-- 4. Revoke EXECUTE on non-ratelimited create_job_alert from authenticated
-- 5. Add immutability triggers to audit tables missing them
-- 6. Add missing RLS policy on mentorship_audit_log (admin-only SELECT)
-- 7. Add missing INSERT policy on notification_audit_log (service_role only)
