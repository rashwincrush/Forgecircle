-- =============================================================================
-- CIRCLE-64 follow-up: health check fixes for news_broadcasts
-- Date: 2026-07-21
-- Purpose:
--   1. Add missing index on news_broadcasts.created_by (unindexed_fk check).
--   2. Rewrite news_broadcasts RLS policies to use (SELECT auth.uid() AS uid)
--      init-plan pattern (auth_rls_initplan check).
-- =============================================================================

BEGIN;

-- Index on the created_by foreign key
CREATE INDEX IF NOT EXISTS "idx_news_broadcasts_created_by" ON "public"."news_broadcasts" USING btree ("created_by");

-- Recreate policies with init-plan auth subquery
DROP POLICY IF EXISTS "news_broadcasts_select" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_select" ON "public"."news_broadcasts" FOR SELECT TO "authenticated"
  USING (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
  );

DROP POLICY IF EXISTS "news_broadcasts_insert" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_insert" ON "public"."news_broadcasts" FOR INSERT TO "authenticated"
  WITH CHECK (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
    AND ("created_by" = (SELECT "auth"."uid"() AS uid))
  );

DROP POLICY IF EXISTS "news_broadcasts_update" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_update" ON "public"."news_broadcasts" FOR UPDATE TO "authenticated"
  USING (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
  )
  WITH CHECK (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
  );

DROP POLICY IF EXISTS "news_broadcasts_delete" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_delete" ON "public"."news_broadcasts" FOR DELETE TO "authenticated"
  USING (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
  );

COMMIT;
