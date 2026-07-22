-- Applied via Supabase MCP on 2026-07-23
-- Creates security_events table, adds ip_address/user_agent to admin_actions,
-- and adds retention policies for email_logs, rate_limit_buckets, password_reset_tokens, security_events

-- 1. Create security_events table with RLS, immutability trigger, and indexes
-- 2. Add ip_address and user_agent columns to admin_actions
-- 3. Add retention policies for email_logs (2yr), rate_limit_buckets (24h),
--    password_reset_tokens (1h), security_events (2yr)
