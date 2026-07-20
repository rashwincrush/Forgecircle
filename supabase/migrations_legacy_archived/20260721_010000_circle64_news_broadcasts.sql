-- =============================================================================
-- CIRCLE-64: News broadcasts and scheduling
-- Date: 2026-07-21
-- Purpose:
--   1. Create news_broadcasts table for admin-targeted broadcast messages.
--   2. Add RLS policies restricting create/publish to admins within tenant.
--   3. Add publish_news_broadcast() and publish_scheduled_news_broadcasts() RPCs.
--   4. Extend notifications type constraint to accept 'news_broadcast'.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. Extend notifications type constraint
-- -----------------------------------------------------------------------------
ALTER TABLE public.notifications
  DROP CONSTRAINT IF EXISTS "chk_notifications_type";

ALTER TABLE public.notifications
  ADD CONSTRAINT "chk_notifications_type"
  CHECK (("type" = ANY (ARRAY[
    'system'::"text", 'message'::"text", 'new_message'::"text",
    'connection'::"text", 'connection_request'::"text", 'connection_accepted'::"text",
    'event'::"text", 'event_created'::"text", 'event_published'::"text", 'event_updated'::"text", 'event_reminder'::"text",
    'job'::"text", 'job_posted'::"text", 'job_approved'::"text", 'job_applied'::"text", 'job_application'::"text",
    'job_application_status_change'::"text", 'job_delete_request'::"text", 'job_approval'::"text", 'job_disabled'::"text",
    'job_reactivated'::"text", 'application'::"text", 'application_status'::"text", 'application_withdrawn'::"text",
    'offer_letter_received'::"text", 'offer_withdrawn'::"text", 'job_offer_response'::"text", 'offer_expired'::"text",
    'mentorship'::"text", 'mentorship_request'::"text", 'mentorship_accepted'::"text", 'mentorship_request_accepted'::"text",
    'mentorship_request_rejected'::"text", 'mentorship_request_expired'::"text", 'mentorship_request_created'::"text",
    'mentorship_request_confirmation'::"text", 'mentorship_request_cancelled_by_user'::"text", 'mentorship_relationship_started'::"text",
    'mentorship_relationship_completed'::"text", 'mentorship_relationship_terminated'::"text", 'mentorship_capacity_full'::"text",
    'group'::"text", 'group_join_request'::"text", 'group_join_approved'::"text", 'group_join_rejected'::"text",
    'group_membership_approved'::"text", 'group_membership_rejected'::"text", 'group_admin_risk'::"text",
    'group_invite_received'::"text", 'group_invite_accepted'::"text", 'group_approved'::"text", 'group_rejected'::"text", 'group_deleted'::"text",
    'content_approved'::"text", 'content_rejected'::"text", 'resume'::"text", 'alert'::"text", 'interview_scheduled'::"text",
    'referral_received'::"text", 'alumni_referral'::"text", 'alumni_giving_contribution'::"text", 'support_ticket_reply'::"text",
    'support_ticket_status'::"text", 'placement_drive_published'::"text", 'mentor_approved'::"text", 'mentor_rejected'::"text",
    'news_published'::"text", 'news_broadcast'::"text", 'profile_approved'::"text", 'profile_rejected'::"text",
    'batch_chapter_auto_add'::"text", 'batch_chapter_suggestion'::"text", 'reunion_reminder'::"text", 'job_deadline_alert'::"text"
  ])));

-- -----------------------------------------------------------------------------
-- 2. news_broadcasts table
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.news_broadcasts (
  "id" "uuid" DEFAULT gen_random_uuid() NOT NULL,
  "title" "text" NOT NULL,
  "content" "text" NOT NULL,
  "link" "text",
  "scheduled_at" timestamp with time zone,
  "published_at" timestamp with time zone,
  "status" "text" DEFAULT 'draft'::"text" NOT NULL,
  "target_roles" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
  "sent_count" integer DEFAULT 0,
  "created_by" "uuid",
  "tenant_id" "uuid" DEFAULT public.current_tenant_id() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now(),
  "updated_at" timestamp with time zone DEFAULT now(),
  CONSTRAINT "news_broadcasts_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_news_broadcasts_status" CHECK (("status" = ANY (ARRAY['draft'::"text", 'scheduled'::"text", 'published'::"text", 'cancelled'::"text"]))),
  CONSTRAINT "chk_news_broadcasts_link" CHECK (("link" IS NULL) OR ("link" ~ '^/[A-Za-z0-9_./?&=%:-]*$'::"text"))
);

ALTER TABLE "public"."news_broadcasts" OWNER TO "postgres";

ALTER TABLE ONLY "public"."news_broadcasts"
  ADD CONSTRAINT "news_broadcasts_created_by_fkey" FOREIGN KEY ("created_by") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;

-- -----------------------------------------------------------------------------
-- 3. Indexes
-- -----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS "idx_news_broadcasts_tenant_status" ON "public"."news_broadcasts" USING btree ("tenant_id", "status");
CREATE INDEX IF NOT EXISTS "idx_news_broadcasts_scheduled" ON "public"."news_broadcasts" USING btree ("scheduled_at") WHERE "status" = 'scheduled'::"text";

-- -----------------------------------------------------------------------------
-- 4. Row-level security
-- -----------------------------------------------------------------------------
ALTER TABLE "public"."news_broadcasts" ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "news_broadcasts_select" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_select" ON "public"."news_broadcasts" FOR SELECT TO "authenticated"
  USING ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()));

DROP POLICY IF EXISTS "news_broadcasts_insert" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_insert" ON "public"."news_broadcasts" FOR INSERT TO "authenticated"
  WITH CHECK ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()) AND ("created_by" = "auth"."uid"()));

DROP POLICY IF EXISTS "news_broadcasts_update" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_update" ON "public"."news_broadcasts" FOR UPDATE TO "authenticated"
  USING ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()))
  WITH CHECK ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()));

DROP POLICY IF EXISTS "news_broadcasts_delete" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_delete" ON "public"."news_broadcasts" FOR DELETE TO "authenticated"
  USING ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()));

-- -----------------------------------------------------------------------------
-- 5. Trigger: update updated_at
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."trg_news_broadcasts_touch"() RETURNS trigger
    LANGUAGE plpgsql
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

ALTER FUNCTION "public"."trg_news_broadcasts_touch"() OWNER TO "postgres";

DROP TRIGGER IF EXISTS "trg_news_broadcasts_touch" ON "public"."news_broadcasts";
CREATE TRIGGER "trg_news_broadcasts_touch"
  BEFORE UPDATE ON "public"."news_broadcasts"
  FOR EACH ROW EXECUTE FUNCTION "public"."trg_news_broadcasts_touch"();

-- -----------------------------------------------------------------------------
-- 6. RPC: publish a single broadcast (admin only)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid")
  RETURNS integer
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET "search_path" TO 'public', 'pg_temp'
  AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_broadcast public.news_broadcasts;
  v_tenant_id uuid;
  v_count integer := 0;
  v_rec record;
BEGIN
  IF NOT public.is_platform_admin(v_user_id) THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := public.current_tenant_id();

  SELECT * INTO v_broadcast
  FROM public.news_broadcasts
  WHERE id = p_broadcast_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Broadcast not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_broadcast.tenant_id <> v_tenant_id THEN
    RAISE EXCEPTION 'Tenant mismatch' USING ERRCODE = '42501';
  END IF;

  IF v_broadcast.status IN ('published', 'cancelled') THEN
    RETURN v_broadcast.sent_count;
  END IF;

  UPDATE public.news_broadcasts
    SET status = 'published',
        published_at = now(),
        scheduled_at = NULL,
        updated_at = now()
  WHERE id = p_broadcast_id;

  FOR v_rec IN
    SELECT p.id
    FROM public.profiles p
    WHERE p.tenant_id = v_tenant_id
      AND COALESCE(p.is_deleted, false) = false
      AND COALESCE(p.is_active, true) = true
      AND (
        COALESCE(p.is_approved, false) = true
        OR p.approval_status = 'approved'::public.profile_approval_status
      )
      AND (
        array_length(v_broadcast.target_roles, 1) IS NULL
        OR array_length(v_broadcast.target_roles, 1) = 0
        OR p.role::text = ANY(v_broadcast.target_roles)
      )
  LOOP
    INSERT INTO public.notifications (
      recipient_id,
      type,
      title,
      message,
      link,
      metadata,
      tenant_id,
      is_read
    ) VALUES (
      v_rec.id,
      'news_broadcast',
      v_broadcast.title,
      v_broadcast.content,
      v_broadcast.link,
      jsonb_build_object(
        'entity_type', 'news_broadcast',
        'entity_id', p_broadcast_id,
        'audience', 'user'
      ),
      v_tenant_id,
      false
    );

    v_count := v_count + 1;
  END LOOP;

  UPDATE public.news_broadcasts
    SET sent_count = v_count,
        updated_at = now()
  WHERE id = p_broadcast_id;

  RETURN v_count;
END;
$$;

ALTER FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid") OWNER TO "postgres";

-- -----------------------------------------------------------------------------
-- 7. RPC: publish all due scheduled broadcasts (admin/cron)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."publish_scheduled_news_broadcasts"()
  RETURNS integer
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET "search_path" TO 'public', 'pg_temp'
  AS $$
DECLARE
  v_rec record;
  v_total integer := 0;
BEGIN
  IF NOT public.is_platform_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  FOR v_rec IN
    SELECT id
    FROM public.news_broadcasts
    WHERE status = 'scheduled'::"text"
      AND scheduled_at <= now()
      AND tenant_id = public.current_tenant_id()
    ORDER BY scheduled_at ASC
    FOR UPDATE SKIP LOCKED
  LOOP
    v_total := v_total + public.publish_news_broadcast(v_rec.id);
  END LOOP;

  RETURN v_total;
END;
$$;

ALTER FUNCTION "public"."publish_scheduled_news_broadcasts"() OWNER TO "postgres";

-- -----------------------------------------------------------------------------
-- 8. Grants
-- -----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION "public"."trg_news_broadcasts_touch"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."trg_news_broadcasts_touch"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."trg_news_broadcasts_touch"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid") FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid") TO "service_role";

REVOKE ALL ON FUNCTION "public"."publish_scheduled_news_broadcasts"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."publish_scheduled_news_broadcasts"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."publish_scheduled_news_broadcasts"() TO "service_role";

GRANT ALL ON TABLE "public"."news_broadcasts" TO "authenticated";
GRANT ALL ON TABLE "public"."news_broadcasts" TO "service_role";
GRANT SELECT ON TABLE "public"."news_broadcasts" TO "anon";

NOTIFY pgrst, 'reload schema';

COMMIT;
