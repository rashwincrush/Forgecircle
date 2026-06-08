-- Migration: Fix companies_legacy_open_access security vulnerability
-- Date: January 15, 2025
-- Issue: companies_legacy_open_access policy allowed any authenticated user full CRUD access
-- Fix: Replace with proper role-based policies

-- Step 1: Drop the insecure legacy policy
DROP POLICY IF EXISTS "companies_legacy_open_access" ON "public"."companies";

-- Step 2: Create proper RLS policies for companies table

-- Policy: Anyone can view approved companies (public read)
CREATE POLICY "companies_select_public" ON "public"."companies"
  FOR SELECT TO "authenticated"
  USING (COALESCE("is_approved", true) = true);

-- Policy: Admins and Super Admins can view all companies
CREATE POLICY "companies_select_admin" ON "public"."companies"
  FOR SELECT TO "authenticated"
  USING ("public"."is_admin_like"());

-- Policy: Company owners can view their own companies (even if not approved yet)
CREATE POLICY "companies_select_owner" ON "public"."companies"
  FOR SELECT TO "authenticated"
  USING (("created_by" = (SELECT "auth"."uid"() AS "uid")) OR ("owner_id" = (SELECT "auth"."uid"() AS "uid")));

-- Policy: Approved employers can create companies
CREATE POLICY "companies_insert_employer" ON "public"."companies"
  FOR INSERT TO "authenticated"
  WITH CHECK (
    "public"."fc_is_fully_approved"((SELECT "auth"."uid"() AS "uid")) AND
    ("public"."get_user_role"((SELECT "auth"."uid"() AS "uid")) = ANY (ARRAY['employer'::"text", 'admin'::"text", 'super_admin'::"text"]))
  );

-- Policy: Company owners can update their own companies
CREATE POLICY "companies_update_owner" ON "public"."companies"
  FOR UPDATE TO "authenticated"
  USING (("created_by" = (SELECT "auth"."uid"() AS "uid")) OR ("owner_id" = (SELECT "auth"."uid"() AS "uid")))
  WITH CHECK (("created_by" = (SELECT "auth"."uid"() AS "uid")) OR ("owner_id" = (SELECT "auth"."uid"() AS "uid")));

-- Policy: Admins can update any company
CREATE POLICY "companies_update_admin" ON "public"."companies"
  FOR UPDATE TO "authenticated"
  USING ("public"."is_admin_like"())
  WITH CHECK ("public"."is_admin_like"());

-- Policy: Company owners can delete their own companies
CREATE POLICY "companies_delete_owner" ON "public"."companies"
  FOR DELETE TO "authenticated"
  USING (("created_by" = (SELECT "auth"."uid"() AS "uid")) OR ("owner_id" = (SELECT "auth"."uid"() AS "uid")));

-- Policy: Admins can delete any company
CREATE POLICY "companies_delete_admin" ON "public"."companies"
  FOR DELETE TO "authenticated"
  USING ("public"."is_admin_like"());

-- Step 3: Add comments documenting the security fix
COMMENT ON POLICY "companies_select_public" ON "public"."companies" IS 'Public can view approved companies only - Security fix applied 2025-01-15';
COMMENT ON POLICY "companies_insert_employer" ON "public"."companies" IS 'Only approved employers/admins can create companies - Security fix applied 2025-01-15';

-- Rollback instructions (if needed):
-- To rollback, run:
-- DROP POLICY IF EXISTS "companies_select_public" ON "public"."companies";
-- DROP POLICY IF EXISTS "companies_select_admin" ON "public"."companies";
-- DROP POLICY IF EXISTS "companies_select_owner" ON "public"."companies";
-- DROP POLICY IF EXISTS "companies_insert_employer" ON "public"."companies";
-- DROP POLICY IF EXISTS "companies_update_owner" ON "public"."companies";
-- DROP POLICY IF EXISTS "companies_update_admin" ON "public"."companies";
-- DROP POLICY IF EXISTS "companies_delete_owner" ON "public"."companies";
-- DROP POLICY IF EXISTS "companies_delete_admin" ON "public"."companies";
-- CREATE POLICY "companies_legacy_open_access" ON "public"."companies" USING (true) WITH CHECK (true);
