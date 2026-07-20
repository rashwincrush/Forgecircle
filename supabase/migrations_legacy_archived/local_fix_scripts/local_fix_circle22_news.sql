-- CIRCLE-22 News module local DB patch
-- Extracted from supabase/main_schema.sql plus new export_news_analytics RPC
-- Applies to local dev DB only; NOT a tracked migration

BEGIN;

-- ============================================================
-- 0. dependency functions required by news objects
-- ============================================================
CREATE OR REPLACE FUNCTION "public"."_touch_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'auth', 'extensions'
    AS $$
begin
  new.updated_at := now();
  return new;
end $$;

ALTER FUNCTION "public"."_touch_updated_at"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."fc_is_fully_approved"("p_user_id" "uuid" DEFAULT "auth"."uid"()) RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(
    (SELECT p.approval_status = 'approved' OR COALESCE(p.is_approved, false) = true
     FROM public.profiles p
     WHERE p.id = p_user_id),
    false
  );
$$;

ALTER FUNCTION "public"."fc_is_fully_approved"("p_user_id" "uuid") OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."is_active_approved_user"("p_user_id" "uuid" DEFAULT "auth"."uid"()) RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$ SELECT public.fc_is_fully_approved(p_user_id) AND EXISTS ( SELECT 1 FROM public.profiles p WHERE p.id = p_user_id AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true ); $$;

ALTER FUNCTION "public"."is_active_approved_user"("p_user_id" "uuid") OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."require_feature_flag"("p_key" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags
    WHERE key = p_key AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Feature % is not enabled', p_key;
  END IF;
END;
$$;

ALTER FUNCTION "public"."require_feature_flag"("p_key" "text") OWNER TO "postgres";

REVOKE ALL ON FUNCTION "public"."_touch_updated_at"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."_touch_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."_touch_updated_at"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."fc_is_fully_approved"("p_user_id" "uuid") FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."fc_is_fully_approved"("p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."fc_is_fully_approved"("p_user_id" "uuid") TO "service_role";

REVOKE ALL ON FUNCTION "public"."is_active_approved_user"("p_user_id" "uuid") FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."is_active_approved_user"("p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."is_active_approved_user"("p_user_id" "uuid") TO "service_role";

REVOKE ALL ON FUNCTION "public"."require_feature_flag"("p_key" "text") FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."require_feature_flag"("p_key" "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."require_feature_flag"("p_key" "text") TO "service_role";

-- ============================================================
-- 1. tables and owners
-- ============================================================
CREATE TABLE IF NOT EXISTS "public"."news" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "title" "text" NOT NULL,
    "slug" "text" NOT NULL,
    "content" "text" NOT NULL,
    "excerpt" "text",
    "category_id" "uuid",
    "author_id" "uuid",
    "status" "text" DEFAULT 'draft'::"text" NOT NULL,
    "featured" boolean DEFAULT false,
    "view_count" integer DEFAULT 0,
    "published_at" timestamp with time zone,
    "expires_at" timestamp with time zone,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "group_id" "uuid",
    "featured_image_url" "text",
    "featured_image_path" "text",
    "scheduled_at" timestamp with time zone,
    "seo_title" "text",
    "seo_description" "text",
    "tenant_id" "uuid" DEFAULT '00000000-0000-0000-0000-000000000001'::"uuid" NOT NULL,
    CONSTRAINT "news_featured_image_url_check" CHECK ((("featured_image_url" IS NULL) OR ("featured_image_url" ~* '\.(jpg|jpeg|png|webp|gif|svg)(\?.*)?$'::"text"))),
    CONSTRAINT "news_status_check" CHECK (("status" = ANY (ARRAY['draft'::"text", 'published'::"text", 'archived'::"text"])))
);

ALTER TABLE "public"."news" OWNER TO "postgres";

CREATE TABLE IF NOT EXISTS "public"."news_audit_log" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "actor_id" "uuid",
    "entity_id" "uuid" NOT NULL,
    "action" "text" NOT NULL,
    "old_status" "text",
    "new_status" "text",
    "old_featured" boolean,
    "new_featured" boolean,
    "metadata" "jsonb" DEFAULT '{}'::"jsonb",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid" DEFAULT '00000000-0000-0000-0000-000000000001'::"uuid" NOT NULL,
    "scope_type" "text" DEFAULT 'tenant'::"text" NOT NULL,
    CONSTRAINT "news_audit_log_action_check" CHECK (("action" = ANY (ARRAY['created'::"text", 'updated'::"text", 'deleted'::"text", 'published'::"text", 'archived'::"text", 'featured'::"text", 'unfeatured'::"text"])))
);

ALTER TABLE "public"."news_audit_log" OWNER TO "postgres";

CREATE TABLE IF NOT EXISTS "public"."news_categories" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "name" "text" NOT NULL,
    "slug" "text" NOT NULL,
    "description" "text",
    "created_at" timestamp with time zone DEFAULT "now"()
);

ALTER TABLE "public"."news_categories" OWNER TO "postgres";

CREATE TABLE IF NOT EXISTS "public"."news_comment_audit_log" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "actor_id" "uuid",
    "comment_id" "uuid" NOT NULL,
    "news_id" "uuid" NOT NULL,
    "action" "text" NOT NULL,
    "old_content" "text",
    "new_content" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "tenant_id" "uuid" DEFAULT '00000000-0000-0000-0000-000000000001'::"uuid" NOT NULL,
    "scope_type" "text" DEFAULT 'tenant'::"text" NOT NULL,
    CONSTRAINT "news_comment_audit_log_action_check" CHECK (("action" = ANY (ARRAY['created'::"text", 'updated'::"text", 'deleted'::"text"])))
);

ALTER TABLE "public"."news_comment_audit_log" OWNER TO "postgres";

CREATE TABLE IF NOT EXISTS "public"."news_comments" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "news_id" "uuid" NOT NULL,
    "user_id" "uuid" NOT NULL,
    "content" "text" NOT NULL,
    "parent_id" "uuid",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);

ALTER TABLE "public"."news_comments" OWNER TO "postgres";

COMMENT ON TABLE "public"."news_comments" IS 'Comments on news articles (threaded)';

CREATE TABLE IF NOT EXISTS "public"."news_views" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "news_id" "uuid" NOT NULL,
    "user_id" "uuid",
    "ip_address" "text",
    "viewed_at" timestamp with time zone DEFAULT "now"()
);

ALTER TABLE "public"."news_views" OWNER TO "postgres";

-- ============================================================
-- 2. primary keys, foreign keys, unique constraints
-- ============================================================
ALTER TABLE ONLY "public"."news_audit_log"
    ADD CONSTRAINT "news_audit_log_pkey" PRIMARY KEY ("id");

ALTER TABLE ONLY "public"."news_categories"
    ADD CONSTRAINT "news_categories_pkey" PRIMARY KEY ("id");

ALTER TABLE ONLY "public"."news_categories"
    ADD CONSTRAINT "news_categories_slug_key" UNIQUE ("slug");

ALTER TABLE ONLY "public"."news_comment_audit_log"
    ADD CONSTRAINT "news_comment_audit_log_pkey" PRIMARY KEY ("id");

ALTER TABLE ONLY "public"."news_comments"
    ADD CONSTRAINT "news_comments_pkey" PRIMARY KEY ("id");

ALTER TABLE ONLY "public"."news"
    ADD CONSTRAINT "news_pkey" PRIMARY KEY ("id");

ALTER TABLE ONLY "public"."news"
    ADD CONSTRAINT "news_slug_key" UNIQUE ("slug");

ALTER TABLE ONLY "public"."news_views"
    ADD CONSTRAINT "news_views_news_id_user_id_key" UNIQUE ("news_id", "user_id");

ALTER TABLE ONLY "public"."news_views"
    ADD CONSTRAINT "news_views_pkey" PRIMARY KEY ("id");

ALTER TABLE ONLY "public"."news_audit_log"
    ADD CONSTRAINT "news_audit_log_actor_id_fkey" FOREIGN KEY ("actor_id") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;

ALTER TABLE ONLY "public"."news_audit_log"
    ADD CONSTRAINT "news_audit_log_entity_id_fkey" FOREIGN KEY ("entity_id") REFERENCES "public"."news"("id") ON DELETE CASCADE;

ALTER TABLE ONLY "public"."news"
    ADD CONSTRAINT "news_author_id_fkey" FOREIGN KEY ("author_id") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;

ALTER TABLE ONLY "public"."news"
    ADD CONSTRAINT "news_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "public"."news_categories"("id") ON DELETE SET NULL;

ALTER TABLE ONLY "public"."news_comment_audit_log"
    ADD CONSTRAINT "news_comment_audit_log_actor_id_fkey" FOREIGN KEY ("actor_id") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;

ALTER TABLE ONLY "public"."news_comments"
    ADD CONSTRAINT "news_comments_news_id_fkey" FOREIGN KEY ("news_id") REFERENCES "public"."news"("id") ON DELETE CASCADE;

ALTER TABLE ONLY "public"."news_comments"
    ADD CONSTRAINT "news_comments_parent_id_fkey" FOREIGN KEY ("parent_id") REFERENCES "public"."news_comments"("id") ON DELETE CASCADE;

ALTER TABLE ONLY "public"."news_comments"
    ADD CONSTRAINT "news_comments_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;

ALTER TABLE ONLY "public"."news"
    ADD CONSTRAINT "news_group_id_fkey" FOREIGN KEY ("group_id") REFERENCES "public"."groups"("id") ON DELETE CASCADE;

ALTER TABLE ONLY "public"."news_views"
    ADD CONSTRAINT "news_views_news_id_fkey" FOREIGN KEY ("news_id") REFERENCES "public"."news"("id") ON DELETE CASCADE;

ALTER TABLE ONLY "public"."news_views"
    ADD CONSTRAINT "news_views_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;

-- ============================================================
-- 3. indexes
-- ============================================================
CREATE INDEX "idx_fk_news_15" ON "public"."news" USING "btree" ("group_id");

CREATE INDEX "idx_fk_news_views_3" ON "public"."news_views" USING "btree" ("user_id");

CREATE INDEX "idx_news_audit_log_actor_id" ON "public"."news_audit_log" USING "btree" ("actor_id");

CREATE INDEX "idx_news_audit_log_entity_id" ON "public"."news_audit_log" USING "btree" ("entity_id");

CREATE INDEX "idx_news_audit_log_tenant_id" ON "public"."news_audit_log" USING "btree" ("tenant_id");

CREATE INDEX "idx_news_author" ON "public"."news" USING "btree" ("author_id");

CREATE INDEX "idx_news_category" ON "public"."news" USING "btree" ("category_id");

CREATE INDEX "idx_news_comment_audit_log_actor_id" ON "public"."news_comment_audit_log" USING "btree" ("actor_id");

CREATE INDEX "idx_news_comment_audit_log_tenant_id" ON "public"."news_comment_audit_log" USING "btree" ("tenant_id");

CREATE INDEX "idx_news_comments_news_id" ON "public"."news_comments" USING "btree" ("news_id");

CREATE INDEX "idx_news_comments_parent_id" ON "public"."news_comments" USING "btree" ("parent_id");

CREATE INDEX "idx_news_comments_user" ON "public"."news_comments" USING "btree" ("user_id");

CREATE INDEX "idx_news_group_id" ON "public"."news" USING "btree" ("group_id") WHERE ("group_id" IS NOT NULL);

CREATE INDEX "idx_news_group_status" ON "public"."news" USING "btree" ("group_id", "status") WHERE ("group_id" IS NOT NULL);

CREATE INDEX "idx_news_published" ON "public"."news" USING "btree" ("published_at") WHERE ("status" = 'published'::"text");

CREATE INDEX "idx_news_status" ON "public"."news" USING "btree" ("status");

CREATE INDEX "idx_news_tenant_id" ON "public"."news" USING "btree" ("tenant_id");

CREATE INDEX "idx_news_views_news" ON "public"."news_views" USING "btree" ("news_id");

-- ============================================================
-- 4. row level security and policies
-- ============================================================
ALTER TABLE "public"."news" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."news_audit_log" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "news_audit_log_tenant_delete" ON "public"."news_audit_log" FOR DELETE TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));

CREATE POLICY "news_audit_log_tenant_insert" ON "public"."news_audit_log" FOR INSERT TO "authenticated" WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

CREATE POLICY "news_audit_log_tenant_select" ON "public"."news_audit_log" FOR SELECT TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));

CREATE POLICY "news_audit_log_tenant_update" ON "public"."news_audit_log" FOR UPDATE TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"())) WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

ALTER TABLE "public"."news_categories" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "news_categories_admin" ON "public"."news_categories" TO "authenticated" USING ("public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))) WITH CHECK ("public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid")));

CREATE POLICY "news_categories_select" ON "public"."news_categories" FOR SELECT TO "authenticated" USING (true);

ALTER TABLE "public"."news_comment_audit_log" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "news_comment_audit_log_tenant_delete" ON "public"."news_comment_audit_log" FOR DELETE TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));

CREATE POLICY "news_comment_audit_log_tenant_insert" ON "public"."news_comment_audit_log" FOR INSERT TO "authenticated" WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

CREATE POLICY "news_comment_audit_log_tenant_select" ON "public"."news_comment_audit_log" FOR SELECT TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));

CREATE POLICY "news_comment_audit_log_tenant_update" ON "public"."news_comment_audit_log" FOR UPDATE TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"())) WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

ALTER TABLE "public"."news_comments" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "news_comments_delete" ON "public"."news_comments" AS RESTRICTIVE FOR DELETE TO "authenticated" USING ((("user_id" = ( SELECT "auth"."uid"() AS "uid")) OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))));

CREATE POLICY "news_comments_insert" ON "public"."news_comments" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK ((("user_id" = ( SELECT "auth"."uid"() AS "uid")) AND "public"."is_active_approved_user"(( SELECT "auth"."uid"() AS "uid")) AND (EXISTS ( SELECT 1
   FROM "public"."news" "n"
  WHERE (("n"."id" = "news_comments"."news_id") AND ("n"."status" = 'published'::"text"))))));

CREATE POLICY "news_comments_select" ON "public"."news_comments" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM "public"."news" "n"
  WHERE (("n"."id" = "news_comments"."news_id") AND ("n"."status" = 'published'::"text")))) AND "public"."is_active_approved_user"(( SELECT "auth"."uid"() AS "uid"))));

CREATE POLICY "news_comments_update" ON "public"."news_comments" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING ((("user_id" = ( SELECT "auth"."uid"() AS "uid")) AND ("created_at" > ("now"() - '24:00:00'::interval))));

CREATE POLICY "news_tenant_delete" ON "public"."news" FOR DELETE TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));

CREATE POLICY "news_tenant_insert" ON "public"."news" FOR INSERT TO "authenticated" WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

CREATE POLICY "news_tenant_select" ON "public"."news" FOR SELECT TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));

CREATE POLICY "news_tenant_update" ON "public"."news" FOR UPDATE TO "authenticated" USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"())) WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

ALTER TABLE "public"."news_views" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "news_views_insert" ON "public"."news_views" FOR INSERT TO "authenticated" WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));

CREATE POLICY "news_views_select" ON "public"."news_views" FOR SELECT TO "authenticated" USING ("public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid")));

-- ============================================================
-- 5. functions
-- ============================================================
CREATE OR REPLACE FUNCTION "public"."check_news_comment_rate_limit"("p_user_id" "uuid" DEFAULT "auth"."uid"()) RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$ SELECT COUNT(*) < 10 FROM public.news_comments WHERE user_id = p_user_id AND created_at > (now() - interval '1 hour'); $$;

ALTER FUNCTION "public"."check_news_comment_rate_limit"("p_user_id" "uuid") OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."get_news_admin_stats"() RETURNS TABLE("status" "text", "count" bigint)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT
    CASE
      WHEN status = 'draft' AND scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE status
    END AS status,
    COUNT(*)::bigint AS count
  FROM public.news
  GROUP BY
    CASE
      WHEN status = 'draft' AND scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE status
    END;
$$;

ALTER FUNCTION "public"."get_news_admin_stats"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."get_news_category_stats"() RETURNS TABLE("category_name" "text", "article_count" bigint, "total_views" bigint)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT
    COALESCE(nc.name, 'Uncategorized') AS category_name,
    COUNT(n.id)::bigint AS article_count,
    COALESCE(SUM(n.view_count), 0)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_categories nc ON nc.id = n.category_id
  WHERE n.status = 'published'
  GROUP BY nc.name
  ORDER BY article_count DESC;
$$;

ALTER FUNCTION "public"."get_news_category_stats"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."get_news_views_over_time"("p_days" integer DEFAULT 30) RETURNS TABLE("view_date" "date", "view_count" bigint)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT
    DATE(viewed_at) AS view_date,
    COUNT(*)::bigint AS view_count
  FROM public.news_views
  WHERE viewed_at >= (now() - (p_days || ' days')::interval)
  GROUP BY DATE(viewed_at)
  ORDER BY view_date;
$$;

ALTER FUNCTION "public"."get_news_views_over_time"("p_days" integer) OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."get_popular_news"("p_limit" integer DEFAULT 10, "p_days" integer DEFAULT 30) RETURNS TABLE("id" "uuid", "title" "text", "slug" "text", "view_count" bigint, "total_views" bigint)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT
    n.id,
    n.title,
    n.slug,
    n.view_count::bigint,
    COUNT(nv.id)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_views nv ON nv.news_id = n.id
    AND nv.viewed_at >= (now() - (p_days || ' days')::interval)
  WHERE n.status = 'published'
  GROUP BY n.id, n.title, n.slug, n.view_count
  ORDER BY total_views DESC, n.view_count DESC
  LIMIT p_limit;
$$;

ALTER FUNCTION "public"."get_popular_news"("p_limit" integer, "p_days" integer) OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."guard_news_insert_by_feature_flag"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  PERFORM public.require_feature_flag('news_enabled');
  RETURN NEW;
END;
$$;

ALTER FUNCTION "public"."guard_news_insert_by_feature_flag"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."publish_scheduled_news"() RETURNS integer
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_count integer := 0;
BEGIN
  IF NOT public.is_platform_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  UPDATE public.news
  SET status = 'published',
      published_at = COALESCE(published_at, now()),
      scheduled_at = NULL
  WHERE status = 'draft'
    AND scheduled_at IS NOT NULL
    AND scheduled_at <= now();

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

ALTER FUNCTION "public"."publish_scheduled_news"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."trg_news_audit"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'auth', 'extensions'
    AS $$ DECLARE v_action TEXT; v_old_status TEXT; v_new_status TEXT; v_old_featured BOOLEAN; v_new_featured BOOLEAN; BEGIN IF TG_OP = 'INSERT' THEN v_action := 'created'; v_new_status := NEW.status; v_new_featured := NEW.featured; ELSIF TG_OP = 'UPDATE' THEN IF OLD.status <> NEW.status THEN IF NEW.status = 'published' AND OLD.status <> 'published' THEN v_action := 'published'; ELSIF NEW.status = 'archived' AND OLD.status <> 'archived' THEN v_action := 'archived'; ELSE v_action := 'updated'; END IF; ELSIF OLD.featured IS DISTINCT FROM NEW.featured THEN v_action := CASE WHEN NEW.featured THEN 'featured' ELSE 'unfeatured' END; ELSE v_action := 'updated'; END IF; v_old_status := OLD.status; v_new_status := NEW.status; v_old_featured := OLD.featured; v_new_featured := NEW.featured; ELSIF TG_OP = 'DELETE' THEN v_action := 'deleted'; v_old_status := OLD.status; v_old_featured := OLD.featured; END IF; INSERT INTO public.news_audit_log (actor_id, entity_id, action, old_status, new_status, old_featured, new_featured, metadata) VALUES ( COALESCE(auth.uid(), NEW.author_id, OLD.author_id), COALESCE(NEW.id, OLD.id), v_action, v_old_status, v_new_status, v_old_featured, v_new_featured, jsonb_build_object('title', COALESCE(NEW.title, OLD.title), 'slug', COALESCE(NEW.slug, OLD.slug)) ); IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF; END; $$;

ALTER FUNCTION "public"."trg_news_audit"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."trg_news_comment_audit"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public'
    AS $$ BEGIN IF TG_OP = 'INSERT' THEN INSERT INTO public.news_comment_audit_log (actor_id, comment_id, news_id, action, new_content) VALUES (auth.uid(), NEW.id, NEW.news_id, 'created', NEW.content); RETURN NEW; ELSIF TG_OP = 'UPDATE' THEN INSERT INTO public.news_comment_audit_log (actor_id, comment_id, news_id, action, old_content, new_content) VALUES (auth.uid(), NEW.id, NEW.news_id, 'updated', OLD.content, NEW.content); RETURN NEW; ELSIF TG_OP = 'DELETE' THEN INSERT INTO public.news_comment_audit_log (actor_id, comment_id, news_id, action, old_content) VALUES (auth.uid(), OLD.id, OLD.news_id, 'deleted', OLD.content); RETURN OLD; END IF; END; $$;

ALTER FUNCTION "public"."trg_news_comment_audit"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."trg_news_comments_touch"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$$;

ALTER FUNCTION "public"."trg_news_comments_touch"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."trg_news_count_views"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'auth', 'extensions'
    AS $$ BEGIN UPDATE public.news SET view_count = COALESCE(view_count, 0) + 1 WHERE id = NEW.news_id; RETURN NEW; END; $$;

ALTER FUNCTION "public"."trg_news_count_views"() OWNER TO "postgres";

-- ============================================================
-- 6. triggers
-- ============================================================
CREATE OR REPLACE TRIGGER "trg_news_audit" AFTER INSERT OR DELETE OR UPDATE ON "public"."news" FOR EACH ROW EXECUTE FUNCTION "public"."trg_news_audit"();

CREATE OR REPLACE TRIGGER "trg_news_comment_audit" AFTER INSERT OR DELETE OR UPDATE ON "public"."news_comments" FOR EACH ROW EXECUTE FUNCTION "public"."trg_news_comment_audit"();

CREATE OR REPLACE TRIGGER "trg_news_comments_touch" BEFORE UPDATE ON "public"."news_comments" FOR EACH ROW EXECUTE FUNCTION "public"."trg_news_comments_touch"();

CREATE OR REPLACE TRIGGER "trg_news_count_views" AFTER INSERT ON "public"."news_views" FOR EACH ROW EXECUTE FUNCTION "public"."trg_news_count_views"();

CREATE OR REPLACE TRIGGER "trg_news_insert_feature_flag" BEFORE INSERT ON "public"."news" FOR EACH ROW EXECUTE FUNCTION "public"."guard_news_insert_by_feature_flag"();

CREATE OR REPLACE TRIGGER "trg_news_touch" BEFORE UPDATE ON "public"."news" FOR EACH ROW EXECUTE FUNCTION "public"."_touch_updated_at"();

-- ============================================================
-- 7. grants
-- ============================================================
REVOKE ALL ON FUNCTION "public"."check_news_comment_rate_limit"("p_user_id" "uuid") FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."check_news_comment_rate_limit"("p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."check_news_comment_rate_limit"("p_user_id" "uuid") TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_news_admin_stats"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."get_news_admin_stats"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_news_admin_stats"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_news_category_stats"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."get_news_category_stats"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_news_category_stats"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_news_views_over_time"("p_days" integer) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."get_news_views_over_time"("p_days" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_news_views_over_time"("p_days" integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_popular_news"("p_limit" integer, "p_days" integer) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."get_popular_news"("p_limit" integer, "p_days" integer) TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_popular_news"("p_limit" integer, "p_days" integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."guard_news_insert_by_feature_flag"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."guard_news_insert_by_feature_flag"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."guard_news_insert_by_feature_flag"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."publish_scheduled_news"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."publish_scheduled_news"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."publish_scheduled_news"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."trg_news_audit"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."trg_news_audit"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."trg_news_audit"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."trg_news_comment_audit"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."trg_news_comment_audit"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."trg_news_comment_audit"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."trg_news_comments_touch"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."trg_news_comments_touch"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."trg_news_comments_touch"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."trg_news_count_views"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."trg_news_count_views"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."trg_news_count_views"() TO "service_role";

GRANT ALL ON TABLE "public"."news" TO "authenticated";
GRANT ALL ON TABLE "public"."news" TO "service_role";
GRANT SELECT ON TABLE "public"."news" TO "anon";

GRANT ALL ON TABLE "public"."news_audit_log" TO "authenticated";
GRANT ALL ON TABLE "public"."news_audit_log" TO "service_role";
GRANT SELECT ON TABLE "public"."news_audit_log" TO "anon";

GRANT ALL ON TABLE "public"."news_categories" TO "authenticated";
GRANT ALL ON TABLE "public"."news_categories" TO "service_role";
GRANT SELECT ON TABLE "public"."news_categories" TO "anon";

GRANT ALL ON TABLE "public"."news_comment_audit_log" TO "authenticated";
GRANT ALL ON TABLE "public"."news_comment_audit_log" TO "service_role";
GRANT SELECT ON TABLE "public"."news_comment_audit_log" TO "anon";

GRANT ALL ON TABLE "public"."news_comments" TO "authenticated";
GRANT ALL ON TABLE "public"."news_comments" TO "service_role";
GRANT SELECT ON TABLE "public"."news_comments" TO "anon";

GRANT ALL ON TABLE "public"."news_views" TO "authenticated";
GRANT ALL ON TABLE "public"."news_views" TO "service_role";
GRANT SELECT ON TABLE "public"."news_views" TO "anon";


-- ============================================================
-- export_news_analytics (admin-only JSON analytics export)
-- ============================================================

CREATE OR REPLACE FUNCTION public.export_news_analytics(
    p_format text DEFAULT 'json',
    p_days integer DEFAULT 30
) RETURNS json
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path = 'public', 'pg_temp'
    AS $$
DECLARE
    v_result jsonb;
BEGIN
    IF NOT public.is_admin_like(auth.uid()) THEN
        RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
    END IF;

    IF p_format NOT IN ('json', 'csv') THEN
        RAISE EXCEPTION 'Invalid format: %', p_format USING ERRCODE = '22023';
    END IF;

    v_result := jsonb_build_object(
        'format', p_format,
        'generated_at', now(),
        'days', p_days,
        'status_counts', (
            SELECT coalesce(jsonb_object_agg(status, cnt), '{}'::jsonb)
            FROM (
                SELECT status, count(*)::int AS cnt
                FROM public.news
                GROUP BY status
            ) s
        ),
        'category_stats', (
            SELECT coalesce(jsonb_agg(to_jsonb(s)), '[]'::jsonb)
            FROM (SELECT * FROM public.get_news_category_stats()) s
        ),
        'views_over_time', (
            SELECT coalesce(jsonb_agg(to_jsonb(s)), '[]'::jsonb)
            FROM (SELECT * FROM public.get_news_views_over_time(p_days)) s
        ),
        'popular_news', (
            SELECT coalesce(jsonb_agg(to_jsonb(s)), '[]'::jsonb)
            FROM (SELECT * FROM public.get_popular_news(10, p_days)) s
        ),
        'total_views', (
            SELECT count(*)::int
            FROM public.news_views
            WHERE viewed_at > now() - (p_days || ' days')::interval
        ),
        'total_comments', (
            SELECT count(*)::int
            FROM public.news_comments
            WHERE created_at > now() - (p_days || ' days')::interval
        ),
        'total_articles_published', (
            SELECT count(*)::int
            FROM public.news
            WHERE status = 'published'
              AND created_at > now() - (p_days || ' days')::interval
        )
    );

    RETURN v_result::json;
END;
$$;


ALTER FUNCTION public.export_news_analytics(text, integer) OWNER TO postgres;


REVOKE ALL ON FUNCTION public.export_news_analytics(text, integer) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.export_news_analytics(text, integer) TO authenticated;
GRANT ALL ON FUNCTION public.export_news_analytics(text, integer) TO service_role;


COMMIT;
