-- =============================================================================
-- CIRCLE-28 Support Module — Local Compatibility Patch
-- =============================================================================
-- Reconciles V2 support_tickets/support_ticket_messages column names with the
-- canonical shape, adds the four missing support tables, and implements all
-- RPCs listed in apps/web/src/features/support/manifest.json.
--
-- Safe to re-run.  Uses IF NOT EXISTS for objects and DROP IF EXISTS for
-- triggers/policies.  All new/replaced RPCs are SECURITY DEFINER, revoke
-- execution from PUBLIC and anon, and grant to authenticated and service_role.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Sequence for canonical ticket numbers
-- -----------------------------------------------------------------------------
CREATE SEQUENCE IF NOT EXISTS public.support_ticket_number_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.support_ticket_number_seq OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 2. Expand local enums to match canonical status values
-- -----------------------------------------------------------------------------
ALTER TYPE public.support_ticket_status_enum ADD VALUE IF NOT EXISTS 'in_progress';
ALTER TYPE public.support_ticket_status_enum ADD VALUE IF NOT EXISTS 'waiting_user';
ALTER TYPE public.support_ticket_status_enum ADD VALUE IF NOT EXISTS 'spam';

-- -----------------------------------------------------------------------------
-- 3. Align existing support ticket data before adding generated/bridging columns
-- -----------------------------------------------------------------------------
-- 'general' is not in the canonical ticket_type allow-list; migrate to 'other'.
UPDATE public.support_tickets
SET category = 'other'
WHERE category IS NOT NULL
  AND category NOT IN ('bug','feature','improvement','question','access_issue','payment_issue','data_issue','other');

-- -----------------------------------------------------------------------------
-- 4. Bridge support_tickets (V2 columns kept, canonical columns added/generated)
-- -----------------------------------------------------------------------------
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS user_id uuid GENERATED ALWAYS AS (requester_id) STORED;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS severity text GENERATED ALWAYS AS (priority::text) STORED NOT NULL;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS ticket_type text GENERATED ALWAYS AS (category) STORED;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS assigned_to uuid GENERATED ALWAYS AS (assignee_id) STORED;

ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS ticket_number text;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS role_at_creation text;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS page text DEFAULT '/' NOT NULL;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS module text;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS screenshot_path text;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS diagnostics jsonb DEFAULT '{}'::jsonb NOT NULL;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS admin_notes text;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS resolution_reason text;

-- Canonical check constraints (relaxed to permit NULL for V2 compatibility)
ALTER TABLE public.support_tickets DROP CONSTRAINT IF EXISTS support_tickets_severity_check;
ALTER TABLE public.support_tickets ADD CONSTRAINT support_tickets_severity_check
    CHECK (severity IS NULL OR severity = ANY(ARRAY['low'::text,'medium'::text,'high'::text,'critical'::text]));

ALTER TABLE public.support_tickets DROP CONSTRAINT IF EXISTS support_tickets_ticket_type_check;
ALTER TABLE public.support_tickets ADD CONSTRAINT support_tickets_ticket_type_check
    CHECK (ticket_type IS NULL OR ticket_type = ANY(ARRAY['bug','feature','improvement','question','access_issue','payment_issue','data_issue','other'::text]));

-- -----------------------------------------------------------------------------
-- 5. Bridge support_ticket_messages
-- -----------------------------------------------------------------------------
ALTER TABLE public.support_ticket_messages ADD COLUMN IF NOT EXISTS ticket_id uuid GENERATED ALWAYS AS (support_ticket_id) STORED NOT NULL;
ALTER TABLE public.support_ticket_messages ADD COLUMN IF NOT EXISTS sender_id uuid GENERATED ALWAYS AS (author_id) STORED NOT NULL;
ALTER TABLE public.support_ticket_messages ADD COLUMN IF NOT EXISTS sender_role text;
ALTER TABLE public.support_ticket_messages ADD COLUMN IF NOT EXISTS attachment_paths text[] DEFAULT '{}'::text[] NOT NULL;

ALTER TABLE public.support_ticket_messages DROP CONSTRAINT IF EXISTS support_ticket_messages_sender_role_check;
ALTER TABLE public.support_ticket_messages ADD CONSTRAINT support_ticket_messages_sender_role_check
    CHECK (sender_role IS NULL OR sender_role = ANY(ARRAY['user'::text,'admin'::text,'system'::text]));

-- -----------------------------------------------------------------------------
-- 6. Create missing support tables
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.support_ticket_status_history (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    ticket_id uuid NOT NULL,
    changed_by uuid,
    old_status text,
    new_status text NOT NULL,
    reason text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT support_ticket_status_history_new_status_check CHECK (new_status = ANY(ARRAY['open'::text,'in_progress'::text,'waiting_user'::text,'resolved'::text,'closed'::text,'spam'::text]))
);

ALTER TABLE ONLY public.support_ticket_status_history FORCE ROW LEVEL SECURITY;
ALTER TABLE public.support_ticket_status_history OWNER TO postgres;

CREATE TABLE IF NOT EXISTS public.support_articles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    slug text NOT NULL,
    title text NOT NULL,
    content text NOT NULL,
    module text,
    allowed_roles text[] DEFAULT '{}'::text[] NOT NULL,
    tags text[] DEFAULT '{}'::text[] NOT NULL,
    search_vector tsvector,
    sort_order integer DEFAULT 0 NOT NULL,
    is_published boolean DEFAULT false NOT NULL,
    created_by uuid,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.support_articles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.support_articles OWNER TO postgres;

CREATE TABLE IF NOT EXISTS public.support_search_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    role_at_search text,
    page text,
    module text,
    query_redacted text,
    query_hash text,
    results_count integer DEFAULT 0 NOT NULL,
    clicked_article_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.support_search_logs FORCE ROW LEVEL SECURITY;
ALTER TABLE public.support_search_logs OWNER TO postgres;

CREATE TABLE IF NOT EXISTS public.support_article_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    article_id uuid,
    user_id uuid,
    rating text,
    comment text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT support_article_feedback_rating_check CHECK (rating IS NULL OR rating = ANY(ARRAY['helpful'::text,'not_helpful'::text]))
);

ALTER TABLE ONLY public.support_article_feedback FORCE ROW LEVEL SECURITY;
ALTER TABLE public.support_article_feedback OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 7. Primary keys / unique constraints
-- -----------------------------------------------------------------------------
ALTER TABLE public.support_tickets ADD CONSTRAINT IF NOT EXISTS support_tickets_pkey PRIMARY KEY (id);
ALTER TABLE public.support_ticket_messages ADD CONSTRAINT IF NOT EXISTS support_ticket_messages_pkey PRIMARY KEY (id);
ALTER TABLE public.support_ticket_status_history ADD CONSTRAINT IF NOT EXISTS support_ticket_status_history_pkey PRIMARY KEY (id);
ALTER TABLE public.support_articles ADD CONSTRAINT IF NOT EXISTS support_articles_pkey PRIMARY KEY (id);
ALTER TABLE public.support_articles ADD CONSTRAINT IF NOT EXISTS support_articles_slug_key UNIQUE (slug);
ALTER TABLE public.support_search_logs ADD CONSTRAINT IF NOT EXISTS support_search_logs_pkey PRIMARY KEY (id);
ALTER TABLE public.support_article_feedback ADD CONSTRAINT IF NOT EXISTS support_article_feedback_pkey PRIMARY KEY (id);

-- -----------------------------------------------------------------------------
-- 8. Indexes (canonical names; IF NOT EXISTS prevents duplicate creation)
-- -----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_support_tickets_user_id ON public.support_tickets USING btree (user_id);
CREATE INDEX IF NOT EXISTS idx_support_tickets_assigned_to ON public.support_tickets USING btree (assigned_to);
CREATE INDEX IF NOT EXISTS idx_support_tickets_assigned_status_created ON public.support_tickets USING btree (assigned_to, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_support_tickets_status_sev_mod_created ON public.support_tickets USING btree (status, severity, module, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_support_tickets_user_status_created ON public.support_tickets USING btree (user_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_support_tickets_legacy_feedback_id ON public.support_tickets USING btree (legacy_feedback_id);
CREATE INDEX IF NOT EXISTS idx_support_tickets_tenant_id ON public.support_tickets USING btree (tenant_id);

-- Existing V2 index has the same name but on support_ticket_id, so this is a no-op
CREATE INDEX IF NOT EXISTS idx_support_ticket_messages_ticket_id ON public.support_ticket_messages USING btree (ticket_id);
CREATE INDEX IF NOT EXISTS idx_support_ticket_messages_ticket_created ON public.support_ticket_messages USING btree (ticket_id, created_at);
CREATE INDEX IF NOT EXISTS idx_support_ticket_messages_sender_id ON public.support_ticket_messages USING btree (sender_id);

CREATE INDEX IF NOT EXISTS idx_support_ticket_status_history_ticket_id ON public.support_ticket_status_history USING btree (ticket_id);
CREATE INDEX IF NOT EXISTS idx_support_ticket_status_history_changed_by ON public.support_ticket_status_history USING btree (changed_by);
CREATE INDEX IF NOT EXISTS idx_support_ticket_status_history_ticket_created ON public.support_ticket_status_history USING btree (ticket_id, created_at);

CREATE INDEX IF NOT EXISTS idx_support_articles_slug ON public.support_articles USING btree (slug);
CREATE INDEX IF NOT EXISTS idx_support_articles_created_by ON public.support_articles USING btree (created_by);
CREATE INDEX IF NOT EXISTS idx_support_articles_updated_by ON public.support_articles USING btree (updated_by);
CREATE INDEX IF NOT EXISTS idx_support_articles_search_vector ON public.support_articles USING gin (search_vector);

CREATE INDEX IF NOT EXISTS idx_support_search_logs_user_id ON public.support_search_logs USING btree (user_id);
CREATE INDEX IF NOT EXISTS idx_support_search_logs_clicked_article_id ON public.support_search_logs USING btree (clicked_article_id);

CREATE INDEX IF NOT EXISTS idx_support_article_feedback_article_id ON public.support_article_feedback USING btree (article_id);
CREATE INDEX IF NOT EXISTS idx_support_article_feedback_user_id ON public.support_article_feedback USING btree (user_id);

-- -----------------------------------------------------------------------------
-- 9. Helper functions and triggers
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.generate_support_ticket_number()
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_year text;
  v_seq bigint;
BEGIN
  v_year := to_char(now(), 'YYYY');
  v_seq  := nextval('public.support_ticket_number_seq');
  RETURN 'SUP-' || v_year || '-' || lpad(v_seq::text, 6, '0');
END;
$$;

ALTER FUNCTION public.generate_support_ticket_number() OWNER TO postgres;

CREATE OR REPLACE FUNCTION public.update_support_article_search_vector()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  NEW.search_vector :=
    setweight(to_tsvector('english', coalesce(NEW.title, '')), 'A') ||
    setweight(to_tsvector('english', coalesce(NEW.content, '')), 'B') ||
    setweight(to_tsvector('english', coalesce(array_to_string(NEW.tags, ' '), '')), 'C') ||
    setweight(to_tsvector('english', coalesce(NEW.module, '')), 'D');
  RETURN NEW;
END;
$$;

ALTER FUNCTION public.update_support_article_search_vector() OWNER TO postgres;

DROP TRIGGER IF EXISTS trg_support_articles_search_vector ON public.support_articles;
CREATE TRIGGER trg_support_articles_search_vector
  BEFORE INSERT OR UPDATE ON public.support_articles
  FOR EACH ROW
  EXECUTE FUNCTION public.update_support_article_search_vector();

CREATE OR REPLACE FUNCTION public.trg_support_ticket_set_meta()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $$
DECLARE
  v_role text;
BEGIN
  IF NEW.ticket_number IS NULL OR NEW.ticket_number = '' THEN
    NEW.ticket_number := public.generate_support_ticket_number();
  END IF;

  IF NEW.role_at_creation IS NULL THEN
    SELECT p.role INTO v_role
    FROM public.profiles p
    WHERE p.id = NEW.requester_id;
    NEW.role_at_creation := coalesce(v_role, 'alumni');
  END IF;

  RETURN NEW;
END;
$$;

ALTER FUNCTION public.trg_support_ticket_set_meta() OWNER TO postgres;

DROP TRIGGER IF EXISTS trg_support_ticket_set_meta ON public.support_tickets;
CREATE TRIGGER trg_support_ticket_set_meta
  BEFORE INSERT ON public.support_tickets
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_support_ticket_set_meta();

CREATE OR REPLACE FUNCTION public.trg_support_ticket_status_history()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := (SELECT auth.uid() AS uid);
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status THEN
    INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason)
    VALUES (NEW.id, v_user_id, OLD.status::text, NEW.status::text, NULL);
  END IF;
  RETURN NEW;
END;
$$;

ALTER FUNCTION public.trg_support_ticket_status_history() OWNER TO postgres;

DROP TRIGGER IF EXISTS trg_support_ticket_status_history ON public.support_tickets;
CREATE TRIGGER trg_support_ticket_status_history
  AFTER UPDATE OF status ON public.support_tickets
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_support_ticket_status_history();

CREATE OR REPLACE FUNCTION public.trg_support_message_set_sender_role()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $$
DECLARE
  v_requester uuid;
  v_is_admin boolean;
BEGIN
  IF NEW.sender_role IS NOT NULL THEN
    RETURN NEW;
  END IF;

  SELECT t.requester_id INTO v_requester
  FROM public.support_tickets t
  WHERE t.id = NEW.support_ticket_id;

  v_is_admin := public.app_is_admin_of(NEW.author_id);

  IF NEW.author_id = v_requester AND NOT v_is_admin THEN
    NEW.sender_role := 'user';
  ELSIF v_is_admin THEN
    NEW.sender_role := 'admin';
  ELSE
    NEW.sender_role := 'user';
  END IF;

  RETURN NEW;
END;
$$;

ALTER FUNCTION public.trg_support_message_set_sender_role() OWNER TO postgres;

DROP TRIGGER IF EXISTS trg_support_message_set_sender_role ON public.support_ticket_messages;
CREATE TRIGGER trg_support_message_set_sender_role
  BEFORE INSERT ON public.support_ticket_messages
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_support_message_set_sender_role();

-- -----------------------------------------------------------------------------
-- 10. Backfill existing support rows with canonical fields
-- -----------------------------------------------------------------------------
UPDATE public.support_tickets
SET ticket_number = public.generate_support_ticket_number()
WHERE ticket_number IS NULL OR ticket_number = '';

UPDATE public.support_tickets t
SET role_at_creation = coalesce(p.role, 'alumni')
FROM public.profiles p
WHERE t.role_at_creation IS NULL
  AND p.id = t.requester_id;

-- For any rows still missing role_at_creation (e.g. dangling requester_id)
UPDATE public.support_tickets
SET role_at_creation = 'alumni'
WHERE role_at_creation IS NULL;

INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
SELECT t.id,
       t.requester_id,
       NULL,
       t.status::text,
       'Backfilled from existing ticket',
       t.created_at
FROM public.support_tickets t
WHERE NOT EXISTS (
  SELECT 1 FROM public.support_ticket_status_history h WHERE h.ticket_id = t.id
);

-- -----------------------------------------------------------------------------
-- 11. Seed a published support article so search smoke tests can return results
-- -----------------------------------------------------------------------------
INSERT INTO public.support_articles (slug, title, content, module, tags, is_published, allowed_roles, sort_order)
VALUES (
  'getting-started',
  'Getting Started with ForgeCircle',
  'This article helps new students and alumni get started with ForgeCircle support, profile setup, and navigation.',
  'support',
  ARRAY['onboarding','help'],
  true,
  '{}'::text[],
  1
)
ON CONFLICT ON CONSTRAINT support_articles_slug_key DO NOTHING;

-- -----------------------------------------------------------------------------
-- 12. RPC: create_support_ticket
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_support_ticket(
  p_ticket_type text,
  p_subject text,
  p_description text DEFAULT '/'::text,
  p_page text DEFAULT '/'::text,
  p_module text DEFAULT NULL::text,
  p_severity text DEFAULT 'medium'::text,
  p_screenshot_path text DEFAULT NULL::text,
  p_diagnostics jsonb DEFAULT '{}'::jsonb
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := (SELECT auth.uid() AS uid);
  v_tenant_id uuid := public.current_tenant_id();
  v_role text;
  v_ticket public.support_tickets;
  v_profile public.profiles;
  v_allowed_types text[] := ARRAY['bug','feature','improvement','question','access_issue','payment_issue','data_issue','other'];
  v_allowed_sev  text[] := ARRAY['low','medium','high','critical'];
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.fc_is_fully_approved(v_user_id) THEN
    RAISE EXCEPTION 'forbidden: user not fully approved' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_profile FROM public.profiles p WHERE p.id = v_user_id;
  IF v_profile IS NULL OR v_profile.is_deleted = true OR v_profile.is_active = false THEN
    RAISE EXCEPTION 'forbidden: account inactive or rejected' USING ERRCODE = '42501';
  END IF;
  IF v_profile.approval_status = 'rejected' THEN
    RAISE EXCEPTION 'forbidden: account rejected' USING ERRCODE = '42501';
  END IF;

  IF p_ticket_type IS NULL OR NOT (p_ticket_type = ANY(v_allowed_types)) THEN
    RAISE EXCEPTION 'invalid_ticket_type' USING ERRCODE = '22023';
  END IF;

  IF p_severity IS NULL OR NOT (p_severity = ANY(v_allowed_sev)) THEN
    RAISE EXCEPTION 'invalid_severity' USING ERRCODE = '22023';
  END IF;

  IF coalesce(trim(p_subject), '') = '' THEN
    RAISE EXCEPTION 'subject_required' USING ERRCODE = '22023';
  END IF;

  IF coalesce(trim(p_description), '') = '' THEN
    RAISE EXCEPTION 'description_required' USING ERRCODE = '22023';
  END IF;

  SELECT count(*) INTO v_recent_count
  FROM public.support_tickets
  WHERE user_id = v_user_id AND created_at > now() - interval '1 hour';

  IF v_recent_count >= 5 THEN
    RAISE EXCEPTION 'rate_limit: max 5 tickets per hour' USING ERRCODE = 'P0001';
  END IF;

  v_role := v_profile.role;

  IF v_tenant_id IS NULL THEN
    v_tenant_id := coalesce(v_profile.default_tenant_id, '00000000-0000-0000-0000-000000000001'::uuid);
  END IF;

  INSERT INTO public.support_tickets (
    tenant_id, requester_id, priority, page, module, category,
    source, subject, description, screenshot_path, diagnostics,
    status, assignee_id, admin_notes, resolution_reason
  ) VALUES (
    v_tenant_id, v_user_id, p_severity::public.support_ticket_priority_enum, p_page, p_module,
    p_ticket_type, 'app', p_subject, p_description, p_screenshot_path, p_diagnostics,
    'open', NULL, NULL, NULL
  )
  RETURNING * INTO v_ticket;

  INSERT INTO public.support_ticket_messages (
    support_ticket_id, author_id, sender_role, body, is_internal, attachment_paths
  ) VALUES (
    v_ticket.id, v_user_id, 'user', p_description, false, '{}'::text[]
  );

  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    v_ticket.id, v_user_id, NULL, 'open', 'Ticket created'
  );

  RETURN v_ticket;
END;
$$;

ALTER FUNCTION public.create_support_ticket(text,text,text,text,text,text,text,jsonb) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 13. RPC: list_my_support_tickets
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.list_my_support_tickets(
  p_status text DEFAULT NULL::text,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS SETOF public.support_tickets
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := (SELECT auth.uid() AS uid);
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE t.user_id = v_user_id
      AND (p_status IS NULL OR t.status::text = p_status)
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;

ALTER FUNCTION public.list_my_support_tickets(text,integer,integer) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 14. RPC: get_support_ticket_detail
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_support_ticket_detail(p_ticket_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := (SELECT auth.uid() AS uid);
  v_is_admin boolean;
  v_ticket_user uuid;
  v_result jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();

  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'ticket', to_jsonb(t.*),
    'messages', coalesce((
      SELECT jsonb_agg(to_jsonb(m.*) ORDER BY m.created_at)
      FROM public.support_ticket_messages m
      WHERE m.ticket_id = p_ticket_id
        AND (v_is_admin OR m.is_internal = false)
    ), '[]'::jsonb),
    'history', coalesce((
      SELECT jsonb_agg(to_jsonb(h.*) ORDER BY h.created_at)
      FROM public.support_ticket_status_history h
      WHERE h.ticket_id = p_ticket_id
    ), '[]'::jsonb)
  ) INTO v_result
  FROM public.support_tickets t
  WHERE t.id = p_ticket_id;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.get_support_ticket_detail(uuid) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 15. RPC: add_support_ticket_message
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.add_support_ticket_message(
  p_ticket_id uuid,
  p_body text,
  p_attachment_paths text[] DEFAULT '{}'::text[],
  p_is_internal boolean DEFAULT false
)
RETURNS public.support_ticket_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := (SELECT auth.uid() AS uid);
  v_is_admin boolean;
  v_ticket_user uuid;
  v_msg public.support_ticket_messages;
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF coalesce(trim(p_body), '') = '' THEN
    RAISE EXCEPTION 'body_required' USING ERRCODE = '22023';
  END IF;

  v_is_admin := public.app_is_admin();

  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  IF p_is_internal AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can send internal messages' USING ERRCODE = '42501';
  END IF;

  SELECT count(*) INTO v_recent_count
  FROM public.support_ticket_messages
  WHERE sender_id = v_user_id AND created_at > now() - interval '10 minutes';

  IF v_recent_count >= 10 THEN
    RAISE EXCEPTION 'rate_limit: max 10 messages per 10 minutes' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.support_ticket_messages (
    support_ticket_id, author_id, sender_role, body, is_internal, attachment_paths
  ) VALUES (
    p_ticket_id, v_user_id,
    CASE WHEN v_is_admin THEN 'admin' ELSE 'user' END,
    p_body, p_is_internal, coalesce(p_attachment_paths, '{}')
  )
  RETURNING * INTO v_msg;

  UPDATE public.support_tickets
  SET updated_at = now()
  WHERE id = p_ticket_id;

  RETURN v_msg;
END;
$$;

ALTER FUNCTION public.add_support_ticket_message(uuid,text,text[],boolean) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 16. RPC: search_support_articles
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.search_support_articles(
  p_query text,
  p_module text DEFAULT NULL::text,
  p_limit integer DEFAULT 10
)
RETURNS TABLE(id uuid, slug text, title text, module text, snippet text, rank real)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := (SELECT auth.uid() AS uid);
  v_role text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_limit > 50 THEN p_limit := 50; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;

  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN QUERY
    SELECT
      a.id,
      a.slug,
      a.title,
      a.module,
      left(a.content, 200) AS snippet,
      coalesce(ts_rank(a.search_vector, plainto_tsquery('english', p_query)), 0)::real AS rank
    FROM public.support_articles a
    WHERE a.is_published = true
      AND (p_module IS NULL OR a.module = p_module)
      AND (a.allowed_roles = '{}' OR v_role = ANY(a.allowed_roles))
      AND (
        a.search_vector @@ plainto_tsquery('english', p_query)
        OR a.title ILIKE '%' || p_query || '%'
        OR a.content ILIKE '%' || p_query || '%'
      )
    ORDER BY rank DESC, a.sort_order ASC, a.created_at DESC
    LIMIT p_limit;
END;
$$;

ALTER FUNCTION public.search_support_articles(text,text,integer) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 17. RPC: record_support_search
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.record_support_search(
  p_query text,
  p_page text DEFAULT NULL::text,
  p_module text DEFAULT NULL::text,
  p_results_count integer DEFAULT 0,
  p_clicked_article_id uuid DEFAULT NULL::uuid
)
RETURNS public.support_search_logs
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := (SELECT auth.uid() AS uid);
  v_role text;
  v_redacted text;
  v_hash text;
  v_log public.support_search_logs;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_redacted := regexp_replace(
    left(coalesce(p_query, ''), 500),
    '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
    '[REDACTED_EMAIL]',
    'g'
  );

  v_hash := md5(lower(trim(coalesce(p_query, ''))));

  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id;

  INSERT INTO public.support_search_logs (
    user_id, role_at_search, page, module,
    query_redacted, query_hash, results_count, clicked_article_id
  ) VALUES (
    v_user_id, v_role, p_page, p_module,
    v_redacted, v_hash, p_results_count, p_clicked_article_id
  )
  RETURNING * INTO v_log;

  RETURN v_log;
END;
$$;

ALTER FUNCTION public.record_support_search(text,text,text,integer,uuid) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 18. RPC: admin_list_support_tickets
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(
  p_status text DEFAULT NULL::text,
  p_module text DEFAULT NULL::text,
  p_severity text DEFAULT NULL::text,
  p_assigned_to uuid DEFAULT NULL::uuid,
  p_search text DEFAULT NULL::text,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS SETOF public.support_tickets
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_support_enabled boolean;
BEGIN
  IF (SELECT auth.uid() AS uid) IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'forbidden: platform admin only' USING ERRCODE = '42501';
  END IF;

  SELECT enabled INTO v_support_enabled
  FROM public.feature_flags
  WHERE key = 'support_assistant_enabled';
  IF NOT COALESCE(v_support_enabled, false) THEN
    RAISE EXCEPTION 'feature disabled' USING ERRCODE = '42501';
  END IF;

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE (p_status IS NULL OR t.status::text = p_status)
      AND (p_module IS NULL OR t.module = p_module)
      AND (p_severity IS NULL OR t.severity = p_severity)
      AND (p_assigned_to IS NULL OR t.assigned_to = p_assigned_to)
      AND (p_search IS NULL OR
           t.subject ILIKE '%' || p_search || '%' OR
           t.description ILIKE '%' || p_search || '%')
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;

ALTER FUNCTION public.admin_list_support_tickets(text,text,text,uuid,text,integer,integer) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 19. RPC: admin_update_support_ticket_status
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_update_support_ticket_status(
  p_ticket_id uuid,
  p_new_status text,
  p_reason text DEFAULT NULL::text
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_ticket public.support_tickets;
  v_allowed_statuses text[] := ARRAY['open','in_progress','waiting_user','resolved','closed','spam'];
BEGIN
  IF (SELECT auth.uid() AS uid) IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'forbidden: platform admin only' USING ERRCODE = '42501';
  END IF;

  PERFORM public.require_feature_flag('admin_console_enabled');

  IF NOT (p_new_status = ANY(v_allowed_statuses)) THEN
    RAISE EXCEPTION 'invalid_status' USING ERRCODE = '22023';
  END IF;

  UPDATE public.support_tickets
  SET status = p_new_status::public.support_ticket_status_enum,
      resolution_reason = COALESCE(p_reason, resolution_reason),
      updated_at = now(),
      resolved_at = CASE WHEN p_new_status IN ('resolved','closed') THEN coalesce(resolved_at, now()) ELSE resolved_at END
  WHERE id = p_ticket_id
  RETURNING * INTO v_ticket;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_ticket;
END;
$$;

ALTER FUNCTION public.admin_update_support_ticket_status(uuid,text,text) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 20. RPC: admin_assign_support_ticket
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_assign_support_ticket(
  p_ticket_id uuid,
  p_assigned_to uuid DEFAULT NULL::uuid
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_caller uuid := (SELECT auth.uid() AS uid);
  v_ticket public.support_tickets;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'forbidden: only platform admins can assign tickets' USING ERRCODE = '42501';
  END IF;

  PERFORM public.require_feature_flag('admin_console_enabled');

  IF p_assigned_to IS NOT NULL AND NOT public.app_is_admin_of(p_assigned_to) THEN
    RAISE EXCEPTION 'invalid_assignment: assigned user must be an admin' USING ERRCODE = '22023';
  END IF;

  UPDATE public.support_tickets
  SET assignee_id = p_assigned_to,
      updated_at = now()
  WHERE id = p_ticket_id
  RETURNING * INTO v_ticket;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_ticket;
END;
$$;

ALTER FUNCTION public.admin_assign_support_ticket(uuid,uuid) OWNER TO postgres;

-- -----------------------------------------------------------------------------
-- 21. RLS policies for new support tables
-- -----------------------------------------------------------------------------
-- support_articles
DROP POLICY IF EXISTS support_articles_select_published ON public.support_articles;
CREATE POLICY support_articles_select_published ON public.support_articles
  FOR SELECT TO authenticated
  USING (is_published = true OR public.app_is_admin() OR public.is_super_admin());

DROP POLICY IF EXISTS support_articles_insert_admin ON public.support_articles;
CREATE POLICY support_articles_insert_admin ON public.support_articles
  FOR INSERT TO authenticated
  WITH CHECK (public.app_is_admin() OR public.is_super_admin());

DROP POLICY IF EXISTS support_articles_update_admin ON public.support_articles;
CREATE POLICY support_articles_update_admin ON public.support_articles
  FOR UPDATE TO authenticated
  USING (public.app_is_admin() OR public.is_super_admin())
  WITH CHECK (public.app_is_admin() OR public.is_super_admin());

DROP POLICY IF EXISTS support_articles_delete_super_admin ON public.support_articles;
CREATE POLICY support_articles_delete_super_admin ON public.support_articles
  FOR DELETE TO authenticated
  USING (public.is_super_admin());

-- support_search_logs
DROP POLICY IF EXISTS support_search_logs_select_admin ON public.support_search_logs;
CREATE POLICY support_search_logs_select_admin ON public.support_search_logs
  FOR SELECT TO authenticated
  USING (public.app_is_admin());

DROP POLICY IF EXISTS support_search_logs_insert ON public.support_search_logs;
CREATE POLICY support_search_logs_insert ON public.support_search_logs
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT auth.uid() AS uid) IS NOT NULL);

-- support_article_feedback
DROP POLICY IF EXISTS support_article_feedback_select ON public.support_article_feedback;
CREATE POLICY support_article_feedback_select ON public.support_article_feedback
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid() AS uid) OR public.app_is_admin());

DROP POLICY IF EXISTS support_article_feedback_insert ON public.support_article_feedback;
CREATE POLICY support_article_feedback_insert ON public.support_article_feedback
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT auth.uid() AS uid) IS NOT NULL);

-- support_ticket_status_history
DROP POLICY IF EXISTS support_ticket_status_history_select ON public.support_ticket_status_history;
CREATE POLICY support_ticket_status_history_select ON public.support_ticket_status_history
  FOR SELECT TO authenticated
  USING (
    public.app_is_admin() OR
    EXISTS (
      SELECT 1 FROM public.support_tickets t
      WHERE t.id = support_ticket_status_history.ticket_id
        AND t.requester_id = (SELECT auth.uid() AS uid)
    )
  );

-- -----------------------------------------------------------------------------
-- 22. Grants on new tables
-- -----------------------------------------------------------------------------
GRANT ALL ON TABLE public.support_ticket_status_history TO authenticated, service_role;
GRANT ALL ON TABLE public.support_articles TO authenticated, service_role;
GRANT ALL ON TABLE public.support_search_logs TO authenticated, service_role;
GRANT ALL ON TABLE public.support_article_feedback TO authenticated, service_role;
GRANT ALL ON TABLE public.support_tickets TO authenticated, service_role;
GRANT ALL ON TABLE public.support_ticket_messages TO authenticated, service_role;

-- Grant sequence usage for authenticated/service_role
GRANT USAGE ON SEQUENCE public.support_ticket_number_seq TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- 23. Function privileges: revoke from PUBLIC/anon, grant to authenticated/service_role
-- -----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.generate_support_ticket_number() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.generate_support_ticket_number() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.update_support_article_search_vector() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.update_support_article_search_vector() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.trg_support_ticket_set_meta() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.trg_support_ticket_set_meta() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.trg_support_ticket_status_history() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.trg_support_ticket_status_history() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.trg_support_message_set_sender_role() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.trg_support_message_set_sender_role() TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_support_ticket(text,text,text,text,text,text,text,jsonb) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.create_support_ticket(text,text,text,text,text,text,text,jsonb) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.list_my_support_tickets(text,integer,integer) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.list_my_support_tickets(text,integer,integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.get_support_ticket_detail(uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.get_support_ticket_detail(uuid) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.add_support_ticket_message(uuid,text,text[],boolean) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.add_support_ticket_message(uuid,text,text[],boolean) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.search_support_articles(text,text,integer) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.search_support_articles(text,text,integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.record_support_search(text,text,text,integer,uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.record_support_search(text,text,text,integer,uuid) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_list_support_tickets(text,text,text,uuid,text,integer,integer) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.admin_list_support_tickets(text,text,text,uuid,text,integer,integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_update_support_ticket_status(uuid,text,text) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.admin_update_support_ticket_status(uuid,text,text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_assign_support_ticket(uuid,uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.admin_assign_support_ticket(uuid,uuid) TO authenticated, service_role;
