-- Migration: Enable RLS on registration_rate_limits
-- Author: Devin (Automated Audit Fix)
-- Date: 2026-06-07
-- Severity: P0 - CRITICAL
-- Issue: registration_rate_limits table had RLS DISABLED, exposing rate limit data

-- Enable RLS
ALTER TABLE public.registration_rate_limits ENABLE ROW LEVEL SECURITY;

-- Service role can do anything
CREATE POLICY "service_role_can_manage_rate_limits"
ON public.registration_rate_limits
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- Users can read their own rate limit records (if any exist)
CREATE POLICY "users_can_read_own_rate_limits"
ON public.registration_rate_limits
FOR SELECT
TO authenticated
USING (email_lower = lower(auth.email()));

-- Admins can read all rate limits
CREATE POLICY "admins_can_read_all_rate_limits"
ON public.registration_rate_limits
FOR SELECT
TO authenticated
USING (app_is_admin());

-- Note: This table is primarily written by edge functions and service roles.
-- The policies above ensure no unauthorized access while allowing operations.
