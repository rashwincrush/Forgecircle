-- ============================================================================
-- P0F3: Add placement_officer role to the role system
-- ============================================================================
--
-- Scope: This migration adds the invite-only placement_officer role to the
-- database enum and profile constraints. It does NOT grant the role any
-- permissions; those are enforced separately by RLS, RPC guards, and the
-- frontend permission system.
--
-- placement_officer is NOT added to public registration. It is an invite-only
-- role created by Super Admin or authorized Admin.
--
-- Safe to run on: local development, non-production staging.
-- Do NOT run against production without explicit approval.
--
-- Depends on: 20241207_000000_baseline_schema.sql
--
-- ============================================================================

BEGIN;

-- 1. Add placement_officer to the role enum
ALTER TYPE "public"."app_role_enum" ADD VALUE IF NOT EXISTS 'placement_officer';

-- 2. Recreate profiles_role_check to include placement_officer
ALTER TABLE "public"."profiles" DROP CONSTRAINT IF EXISTS "profiles_role_check";
ALTER TABLE "public"."profiles" ADD CONSTRAINT "profiles_role_check"
  CHECK (("role" = ANY (ARRAY[
    'student'::"public"."app_role_enum",
    'alumni'::"public"."app_role_enum",
    'employer'::"public"."app_role_enum",
    'admin'::"public"."app_role_enum",
    'super_admin'::"public"."app_role_enum",
    'mentor'::"public"."app_role_enum",
    'placement_officer'::"public"."app_role_enum"
  ])));

-- 3. Recreate valid_role to include placement_officer
ALTER TABLE "public"."profiles" DROP CONSTRAINT IF EXISTS "valid_role";
ALTER TABLE "public"."profiles" ADD CONSTRAINT "valid_role"
  CHECK (("role" = ANY (ARRAY[
    'student'::"public"."app_role_enum",
    'alumni'::"public"."app_role_enum",
    'employer'::"public"."app_role_enum",
    'admin'::"public"."app_role_enum",
    'super_admin'::"public"."app_role_enum",
    'placement_officer'::"public"."app_role_enum"
  ])));

COMMIT;
