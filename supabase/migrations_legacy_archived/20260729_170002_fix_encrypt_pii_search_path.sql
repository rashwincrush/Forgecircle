-- Migration: Fix search_path on encrypt_pii_on_write trigger function.
-- Date: 2026-07-29
-- Status: APPLIED
--
-- After 170001 dropped 531 unreferenced public functions, db_health_check.sql
-- check 14 (security_definer_unsafe_search_path) flagged encrypt_pii_on_write()
-- because it used `SET search_path TO 'public'`.
-- The allowed patterns for SECURITY DEFINER functions include `public, pg_temp`.

ALTER FUNCTION public.encrypt_pii_on_write() SET search_path TO 'public', 'pg_temp';
