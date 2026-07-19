-- V2 Final Migration Pack — Master
-- Date: 2026-07-19
-- Scope: Load source data from `live` schema into public V2 tables.
-- Source snapshot: forgecircle_live (loaded into `live` schema before running this pack).
-- Target DB: postgres (V2 blueprint).
-- Run as service_role or with RLS disabled in an isolated migration environment.

-- 0. Environment setup
SET statement_timeout = '5min';
SET search_path = live, public;
BEGIN;

-- 1. Quarantine table and helpers
\ir 01_quarantine_and_helpers.sql

-- 2. Identity, tenants, profiles, memberships
\ir 02_identity_core.sql

-- 3. Global catalogs (modules, features, packages)
\ir 03_global_catalogs.sql

-- 4. Alumni directory profiles
\ir 04_alumni_directory.sql

-- 5. Community, events, jobs
\ir 05_community_events_jobs.sql

-- 6. Messaging, notifications, imports
\ir 06_messaging_notifications_imports.sql

-- 7. Audit events and support tickets
\ir 07_audit_support_merge.sql

COMMIT;

-- 8. Post-load validation is run separately after temporary FDW/source objects are
--    removed. See 99_post_load_validation.sql.
