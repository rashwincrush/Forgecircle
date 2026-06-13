-- ============================================================================
-- Help & Feedback OS -- Batch 1B: Foundation Schema, RLS, RPCs, Audit, Backfill
-- Date: 2026-06-13
-- Scope: Create support_* tables, indexes, triggers, RPCs, RLS, grants.
--        Backfill existing user_feedback into support_tickets.
--        No UI changes. No AI.
-- Dependencies: Batch 1A migration applied.
-- ============================================================================

begin;

-- ============================================================================
-- 1. SEQUENCES
-- ============================================================================

CREATE SEQUENCE IF NOT EXISTS public.support_ticket_number_seq
  START WITH 1
  INCREMENT BY 1
  NO MAXVALUE
  NO CYCLE;

-- ============================================================================
-- 2. TABLES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 2.1 support_tickets
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.support_tickets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_number text NOT NULL UNIQUE,
  legacy_feedback_id uuid UNIQUE REFERENCES public.user_feedback(id) ON DELETE SET NULL,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role_at_creation text NOT NULL,
  page text NOT NULL DEFAULT '/',
  module text,
  ticket_type text NOT NULL CHECK (ticket_type IN ('bug','feature','improvement','question','access_issue','payment_issue','data_issue','other')),
  severity text NOT NULL DEFAULT 'medium' CHECK (severity IN ('low','medium','high','critical')),
  subject text NOT NULL,
  description text NOT NULL,
  screenshot_path text,
  diagnostics jsonb NOT NULL DEFAULT '{}',
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','in_progress','waiting_user','resolved','closed','spam')),
  assigned_to uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  admin_notes text,
  resolution_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  resolved_at timestamptz
);

COMMENT ON TABLE public.support_tickets IS
  'Core support ticket table. Backfilled from user_feedback via legacy_feedback_id.';

-- ----------------------------------------------------------------------------
-- 2.2 support_ticket_messages
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.support_ticket_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id uuid NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  sender_role text NOT NULL CHECK (sender_role IN ('user','admin','system')),
  body text NOT NULL,
  is_internal boolean NOT NULL DEFAULT false,
  attachment_paths text[] NOT NULL DEFAULT '{}',
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ----------------------------------------------------------------------------
-- 2.3 support_ticket_status_history
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.support_ticket_status_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id uuid NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
  changed_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  old_status text,
  new_status text NOT NULL CHECK (new_status IN ('open','in_progress','waiting_user','resolved','closed','spam')),
  reason text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ----------------------------------------------------------------------------
-- 2.4 support_articles
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.support_articles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE,
  title text NOT NULL,
  content text NOT NULL,
  module text,
  allowed_roles text[] NOT NULL DEFAULT '{}',
  tags text[] NOT NULL DEFAULT '{}',
  search_vector tsvector,
  sort_order int NOT NULL DEFAULT 0,
  is_published boolean NOT NULL DEFAULT false,
  created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  updated_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- ----------------------------------------------------------------------------
-- 2.5 support_search_logs
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.support_search_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  role_at_search text,
  page text,
  module text,
  query_redacted text,
  query_hash text,
  results_count int NOT NULL DEFAULT 0,
  clicked_article_id uuid REFERENCES public.support_articles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ----------------------------------------------------------------------------
-- 2.6 support_article_feedback (optional, clean)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.support_article_feedback (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  article_id uuid REFERENCES public.support_articles(id) ON DELETE CASCADE,
  user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  rating text CHECK (rating IN ('helpful','not_helpful')),
  comment text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================
-- 3. INDEXES
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_support_tickets_user_status_created
  ON public.support_tickets (user_id, status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_support_tickets_status_sev_mod_created
  ON public.support_tickets (status, severity, module, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_support_tickets_assigned_status_created
  ON public.support_tickets (assigned_to, status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_support_tickets_ticket_number
  ON public.support_tickets (ticket_number);

CREATE INDEX IF NOT EXISTS idx_support_tickets_legacy_feedback_id
  ON public.support_tickets (legacy_feedback_id);

CREATE INDEX IF NOT EXISTS idx_support_ticket_messages_ticket_created
  ON public.support_ticket_messages (ticket_id, created_at);

CREATE INDEX IF NOT EXISTS idx_support_ticket_status_history_ticket_created
  ON public.support_ticket_status_history (ticket_id, created_at);

CREATE INDEX IF NOT EXISTS idx_support_articles_search_vector
  ON public.support_articles USING gin (search_vector);

CREATE INDEX IF NOT EXISTS idx_support_articles_slug
  ON public.support_articles (slug);

CREATE INDEX IF NOT EXISTS idx_support_search_logs_created
  ON public.support_search_logs (created_at DESC);

CREATE INDEX IF NOT EXISTS idx_support_search_logs_query_hash
  ON public.support_search_logs (query_hash);

CREATE INDEX IF NOT EXISTS idx_support_article_feedback_article
  ON public.support_article_feedback (article_id);

-- ============================================================================
-- 4. HELPER FUNCTIONS / TRIGGERS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 4.1 Updated-at trigger for support_tickets and support_articles
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_support_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_support_tickets_updated_at ON public.support_tickets;
CREATE TRIGGER trg_support_tickets_updated_at
  BEFORE UPDATE ON public.support_tickets
  FOR EACH ROW
  EXECUTE FUNCTION public.set_support_updated_at();

DROP TRIGGER IF EXISTS trg_support_articles_updated_at ON public.support_articles;
CREATE TRIGGER trg_support_articles_updated_at
  BEFORE UPDATE ON public.support_articles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_support_updated_at();

-- ----------------------------------------------------------------------------
-- 4.2 Ticket number generator
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.generate_support_ticket_number()
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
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

-- ----------------------------------------------------------------------------
-- 4.3 Search vector updater for support_articles
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_support_article_search_vector()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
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

DROP TRIGGER IF EXISTS trg_support_articles_search_vector ON public.support_articles;
CREATE TRIGGER trg_support_articles_search_vector
  BEFORE INSERT OR UPDATE ON public.support_articles
  FOR EACH ROW
  EXECUTE FUNCTION public.update_support_article_search_vector();

-- ----------------------------------------------------------------------------
-- 4.4 Status history trigger (defense-in-depth)
-- Only inserts if no matching history row exists in the last 2 seconds
-- to avoid duplicating RPC-inserted history rows.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_support_ticket_status_history()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_actor uuid;
  v_exists boolean;
BEGIN
  IF TG_OP <> 'UPDATE' THEN
    RETURN NEW;
  END IF;

  IF OLD.status IS NOT DISTINCT FROM NEW.status THEN
    RETURN NEW;
  END IF;

  v_actor := auth.uid();

  -- Avoid duplicate if RPC already inserted within last 2 seconds
  SELECT EXISTS (
    SELECT 1
    FROM public.support_ticket_status_history h
    WHERE h.ticket_id = NEW.id
      AND h.old_status = OLD.status
      AND h.new_status = NEW.status
      AND h.changed_by = v_actor
      AND h.created_at > now() - interval '2 seconds'
  ) INTO v_exists;

  IF NOT v_exists THEN
    INSERT INTO public.support_ticket_status_history (
      ticket_id, changed_by, old_status, new_status, reason
    ) VALUES (
      NEW.id, v_actor, OLD.status, NEW.status, NULL
    );
  END IF;

  -- If resolving or closing, set resolved_at
  IF NEW.status IN ('resolved', 'closed') AND OLD.status NOT IN ('resolved', 'closed') THEN
    NEW.resolved_at = now();
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_support_ticket_status_history ON public.support_tickets;
CREATE TRIGGER trg_support_ticket_status_history
  BEFORE UPDATE ON public.support_tickets
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_support_ticket_status_history();

-- ============================================================================
-- 5. RPCs (SECURITY DEFINER)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 5.1 create_support_ticket
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_support_ticket(
  p_ticket_type text,
  p_subject text,
  p_description text,
  p_page text DEFAULT '/',
  p_module text DEFAULT NULL,
  p_severity text DEFAULT 'medium',
  p_screenshot_path text DEFAULT NULL,
  p_diagnostics jsonb DEFAULT '{}'
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_ticket public.support_tickets;
  v_allowed_types text[] := ARRAY['bug','feature','improvement','question','access_issue','payment_issue','data_issue','other'];
  v_allowed_sev  text[] := ARRAY['low','medium','high','critical'];
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.fc_is_fully_approved() THEN
    RAISE EXCEPTION 'forbidden: user not fully approved' USING ERRCODE = '42501';
  END IF;

  IF public.app_profile_is_deleted_or_inactive() OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'forbidden: account inactive or rejected' USING ERRCODE = '42501';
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

  -- Rate limit: max 5 tickets per hour per user
  SELECT count(*) INTO v_recent_count
  FROM public.support_tickets
  WHERE user_id = v_user_id AND created_at > now() - interval '1 hour';

  IF v_recent_count >= 5 THEN
    RAISE EXCEPTION 'rate_limit: max 5 tickets per hour' USING ERRCODE = 'P0001';
  END IF;

  -- Snapshot user's current role
  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id;

  INSERT INTO public.support_tickets (
    ticket_number, user_id, role_at_creation, page, module,
    ticket_type, severity, subject, description, screenshot_path,
    diagnostics, status, assigned_to, admin_notes, resolution_reason,
    created_at, updated_at
  ) VALUES (
    public.generate_support_ticket_number(), v_user_id, coalesce(v_role, 'alumni'),
    coalesce(p_page, '/'), p_module, p_ticket_type, p_severity,
    p_subject, p_description, p_screenshot_path, p_diagnostics,
    'open', NULL, NULL, NULL, now(), now()
  )
  RETURNING * INTO v_ticket;

  -- Insert initial message
  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal
  ) VALUES (
    v_ticket.id, v_user_id, 'user', p_description, false
  );

  -- Insert initial status history
  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    v_ticket.id, v_user_id, NULL, 'open', 'Ticket created'
  );

  RETURN v_ticket;
END;
$$;

-- ----------------------------------------------------------------------------
-- 5.2 add_support_ticket_message
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.add_support_ticket_message(
  p_ticket_id uuid,
  p_body text,
  p_attachment_paths text[] DEFAULT '{}',
  p_is_internal boolean DEFAULT false
)
RETURNS public.support_ticket_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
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

  -- Load ticket owner
  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  -- Authorization
  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  -- Only admins can send internal messages
  IF p_is_internal AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can send internal messages' USING ERRCODE = '42501';
  END IF;

  -- Rate limit: max 10 messages per 10 minutes per user
  SELECT count(*) INTO v_recent_count
  FROM public.support_ticket_messages
  WHERE sender_id = v_user_id AND created_at > now() - interval '10 minutes';

  IF v_recent_count >= 10 THEN
    RAISE EXCEPTION 'rate_limit: max 10 messages per 10 minutes' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal, attachment_paths
  ) VALUES (
    p_ticket_id, v_user_id,
    CASE WHEN v_is_admin THEN 'admin' ELSE 'user' END,
    p_body, p_is_internal, coalesce(p_attachment_paths, '{}')
  )
  RETURNING * INTO v_msg;

  -- Bump ticket updated_at
  UPDATE public.support_tickets
  SET updated_at = now()
  WHERE id = p_ticket_id;

  RETURN v_msg;
END;
$$;

-- ----------------------------------------------------------------------------
-- 5.3 admin_update_support_ticket_status
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_update_support_ticket_status(
  p_ticket_id uuid,
  p_new_status text,
  p_reason text DEFAULT NULL
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_admin boolean;
  v_old_status text;
  v_ticket public.support_tickets;
  v_allowed text[] := ARRAY['open','in_progress','waiting_user','resolved','closed','spam'];
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can update ticket status' USING ERRCODE = '42501';
  END IF;

  IF p_new_status IS NULL OR NOT (p_new_status = ANY(v_allowed)) THEN
    RAISE EXCEPTION 'invalid_status' USING ERRCODE = '22023';
  END IF;

  SELECT status INTO v_old_status
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_old_status IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  UPDATE public.support_tickets
  SET status = p_new_status,
      resolved_at = CASE
        WHEN p_new_status IN ('resolved','closed') AND v_old_status NOT IN ('resolved','closed')
        THEN now()
        ELSE resolved_at
      END
  WHERE id = p_ticket_id
  RETURNING * INTO v_ticket;

  -- Explicit audit history (trigger is defense-in-depth)
  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    p_ticket_id, v_caller, v_old_status, p_new_status, p_reason
  );

  RETURN v_ticket;
END;
$$;

-- ----------------------------------------------------------------------------
-- 5.4 admin_assign_support_ticket
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_assign_support_ticket(
  p_ticket_id uuid,
  p_assigned_to uuid DEFAULT NULL
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_admin boolean;
  v_ticket public.support_tickets;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can assign tickets' USING ERRCODE = '42501';
  END IF;

  -- If assigning, verify target is an admin/super_admin
  IF p_assigned_to IS NOT NULL AND NOT public.app_is_admin_of(p_assigned_to) THEN
    RAISE EXCEPTION 'invalid_assignment: assigned user must be an admin' USING ERRCODE = '22023';
  END IF;

  UPDATE public.support_tickets
  SET assigned_to = p_assigned_to,
      updated_at = now()
  WHERE id = p_ticket_id
  RETURNING * INTO v_ticket;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_ticket;
END;
$$;

-- ----------------------------------------------------------------------------
-- 5.5 list_my_support_tickets
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.list_my_support_tickets(
  p_status text DEFAULT NULL,
  p_limit int DEFAULT 20,
  p_offset int DEFAULT 0
)
RETURNS SETOF public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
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
      AND (p_status IS NULL OR t.status = p_status)
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;

-- ----------------------------------------------------------------------------
-- 5.6 admin_list_support_tickets
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(
  p_status text DEFAULT NULL,
  p_module text DEFAULT NULL,
  p_severity text DEFAULT NULL,
  p_assigned_to uuid DEFAULT NULL,
  p_search text DEFAULT NULL,
  p_limit int DEFAULT 50,
  p_offset int DEFAULT 0
)
RETURNS SETOF public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_is_admin boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: admin only' USING ERRCODE = '42501';
  END IF;

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE (p_status IS NULL OR t.status = p_status)
      AND (p_module IS NULL OR t.module = p_module)
      AND (p_severity IS NULL OR t.severity = p_severity)
      AND (p_assigned_to IS NULL OR t.assigned_to = p_assigned_to)
      AND (p_search IS NULL OR
           t.ticket_number ILIKE '%' || p_search || '%' OR
           t.subject ILIKE '%' || p_search || '%' OR
           t.description ILIKE '%' || p_search || '%' OR
           t.page ILIKE '%' || p_search || '%' OR
           t.module ILIKE '%' || p_search || '%')
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;

-- ----------------------------------------------------------------------------
-- 5.7 get_support_ticket_detail
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_support_ticket_detail(
  p_ticket_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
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

-- ----------------------------------------------------------------------------
-- 5.8 search_support_articles
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.search_support_articles(
  p_query text,
  p_module text DEFAULT NULL,
  p_limit int DEFAULT 10
)
RETURNS TABLE(
  id uuid,
  slug text,
  title text,
  module text,
  snippet text,
  rank real
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_limit > 50 THEN p_limit := 50; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;

  -- Get user's role for allowed_roles filtering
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

-- ----------------------------------------------------------------------------
-- 5.9 record_support_search
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.record_support_search(
  p_query text,
  p_page text DEFAULT NULL,
  p_module text DEFAULT NULL,
  p_results_count int DEFAULT 0,
  p_clicked_article_id uuid DEFAULT NULL
)
RETURNS public.support_search_logs
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_redacted text;
  v_hash text;
  v_log public.support_search_logs;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  -- Simple redaction of email-like patterns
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

-- ============================================================================
-- 6. RLS POLICIES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 6.1 support_tickets
-- ----------------------------------------------------------------------------
ALTER TABLE public.support_tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_tickets FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "support_tickets_insert_user" ON public.support_tickets;
CREATE POLICY "support_tickets_insert_user"
  ON public.support_tickets FOR INSERT TO authenticated
  WITH CHECK (
    auth.uid() IS NOT NULL
    AND public.fc_is_fully_approved()
    AND NOT public.app_profile_is_deleted_or_inactive()
    AND NOT public.app_profile_is_rejected()
    AND user_id = auth.uid()
  );

DROP POLICY IF EXISTS "support_tickets_select_user_or_admin" ON public.support_tickets;
CREATE POLICY "support_tickets_select_user_or_admin"
  ON public.support_tickets FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.app_is_admin());

DROP POLICY IF EXISTS "support_tickets_update_admin_only" ON public.support_tickets;
CREATE POLICY "support_tickets_update_admin_only"
  ON public.support_tickets FOR UPDATE TO authenticated
  USING (public.app_is_admin())
  WITH CHECK (public.app_is_admin());

DROP POLICY IF EXISTS "support_tickets_delete_super_only" ON public.support_tickets;
CREATE POLICY "support_tickets_delete_super_only"
  ON public.support_tickets FOR DELETE TO authenticated
  USING (public.is_super_admin());

-- ----------------------------------------------------------------------------
-- 6.2 support_ticket_messages
-- ----------------------------------------------------------------------------
ALTER TABLE public.support_ticket_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_ticket_messages FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "support_messages_insert_user_own" ON public.support_ticket_messages;
CREATE POLICY "support_messages_insert_user_own"
  ON public.support_ticket_messages FOR INSERT TO authenticated
  WITH CHECK (
    sender_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.support_tickets t
      WHERE t.id = ticket_id AND t.user_id = auth.uid()
    )
    AND is_internal = false
  );

DROP POLICY IF EXISTS "support_messages_insert_admin" ON public.support_ticket_messages;
CREATE POLICY "support_messages_insert_admin"
  ON public.support_ticket_messages FOR INSERT TO authenticated
  WITH CHECK (
    public.app_is_admin()
    AND sender_id = auth.uid()
  );

DROP POLICY IF EXISTS "support_messages_select_user" ON public.support_ticket_messages;
CREATE POLICY "support_messages_select_user"
  ON public.support_ticket_messages FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.support_tickets t
      WHERE t.id = ticket_id AND t.user_id = auth.uid()
    )
    AND is_internal = false
  );

DROP POLICY IF EXISTS "support_messages_select_admin" ON public.support_ticket_messages;
CREATE POLICY "support_messages_select_admin"
  ON public.support_ticket_messages FOR SELECT TO authenticated
  USING (public.app_is_admin());

-- No direct UPDATE/DELETE on messages for now

-- ----------------------------------------------------------------------------
-- 6.3 support_ticket_status_history
-- ----------------------------------------------------------------------------
ALTER TABLE public.support_ticket_status_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_ticket_status_history FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "support_history_select_user" ON public.support_ticket_status_history;
CREATE POLICY "support_history_select_user"
  ON public.support_ticket_status_history FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.support_tickets t
      WHERE t.id = ticket_id AND t.user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS "support_history_select_admin" ON public.support_ticket_status_history;
CREATE POLICY "support_history_select_admin"
  ON public.support_ticket_status_history FOR SELECT TO authenticated
  USING (public.app_is_admin());

-- No direct INSERT/UPDATE/DELETE allowed

-- ----------------------------------------------------------------------------
-- 6.4 support_articles
-- ----------------------------------------------------------------------------
ALTER TABLE public.support_articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_articles FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "support_articles_select_published" ON public.support_articles;
CREATE POLICY "support_articles_select_published"
  ON public.support_articles FOR SELECT TO authenticated
  USING (is_published = true OR public.app_is_admin());

DROP POLICY IF EXISTS "support_articles_insert_admin" ON public.support_articles;
CREATE POLICY "support_articles_insert_admin"
  ON public.support_articles FOR INSERT TO authenticated
  WITH CHECK (public.app_is_admin());

DROP POLICY IF EXISTS "support_articles_update_admin" ON public.support_articles;
CREATE POLICY "support_articles_update_admin"
  ON public.support_articles FOR UPDATE TO authenticated
  USING (public.app_is_admin())
  WITH CHECK (public.app_is_admin());

DROP POLICY IF EXISTS "support_articles_delete_admin" ON public.support_articles;
CREATE POLICY "support_articles_delete_admin"
  ON public.support_articles FOR DELETE TO authenticated
  USING (public.is_super_admin());

-- ----------------------------------------------------------------------------
-- 6.5 support_search_logs
-- ----------------------------------------------------------------------------
ALTER TABLE public.support_search_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_search_logs FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "support_search_logs_insert" ON public.support_search_logs;
CREATE POLICY "support_search_logs_insert"
  ON public.support_search_logs FOR INSERT TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "support_search_logs_select_admin" ON public.support_search_logs;
CREATE POLICY "support_search_logs_select_admin"
  ON public.support_search_logs FOR SELECT TO authenticated
  USING (public.app_is_admin());

-- ----------------------------------------------------------------------------
-- 6.6 support_article_feedback
-- ----------------------------------------------------------------------------
ALTER TABLE public.support_article_feedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_article_feedback FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "support_article_feedback_insert" ON public.support_article_feedback;
CREATE POLICY "support_article_feedback_insert"
  ON public.support_article_feedback FOR INSERT TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "support_article_feedback_select_own" ON public.support_article_feedback;
CREATE POLICY "support_article_feedback_select_own"
  ON public.support_article_feedback FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.app_is_admin());

-- ============================================================================
-- 7. GRANTS
-- ============================================================================

-- Revoke all from anon and authenticated first
REVOKE ALL ON TABLE public.support_tickets FROM "anon";
REVOKE ALL ON TABLE public.support_tickets FROM "authenticated";
REVOKE ALL ON TABLE public.support_ticket_messages FROM "anon";
REVOKE ALL ON TABLE public.support_ticket_messages FROM "authenticated";
REVOKE ALL ON TABLE public.support_ticket_status_history FROM "anon";
REVOKE ALL ON TABLE public.support_ticket_status_history FROM "authenticated";
REVOKE ALL ON TABLE public.support_articles FROM "anon";
REVOKE ALL ON TABLE public.support_articles FROM "authenticated";
REVOKE ALL ON TABLE public.support_search_logs FROM "anon";
REVOKE ALL ON TABLE public.support_search_logs FROM "authenticated";
REVOKE ALL ON TABLE public.support_article_feedback FROM "anon";
REVOKE ALL ON TABLE public.support_article_feedback FROM "authenticated";

-- Minimum grants for authenticated (RLS enforces the rest)
GRANT SELECT, INSERT ON TABLE public.support_tickets TO "authenticated";
GRANT SELECT, INSERT ON TABLE public.support_ticket_messages TO "authenticated";
GRANT SELECT ON TABLE public.support_ticket_status_history TO "authenticated";
GRANT SELECT ON TABLE public.support_articles TO "authenticated";
GRANT INSERT ON TABLE public.support_search_logs TO "authenticated";
GRANT SELECT, INSERT ON TABLE public.support_article_feedback TO "authenticated";

-- Service role gets full access
GRANT ALL ON TABLE public.support_tickets TO "service_role";
GRANT ALL ON TABLE public.support_ticket_messages TO "service_role";
GRANT ALL ON TABLE public.support_ticket_status_history TO "service_role";
GRANT ALL ON TABLE public.support_articles TO "service_role";
GRANT ALL ON TABLE public.support_search_logs TO "service_role";
GRANT ALL ON TABLE public.support_article_feedback TO "service_role";

-- RPC execution grants
GRANT EXECUTE ON FUNCTION public.create_support_ticket TO "authenticated";
GRANT EXECUTE ON FUNCTION public.add_support_ticket_message TO "authenticated";
GRANT EXECUTE ON FUNCTION public.admin_update_support_ticket_status TO "authenticated";
GRANT EXECUTE ON FUNCTION public.admin_assign_support_ticket TO "authenticated";
GRANT EXECUTE ON FUNCTION public.list_my_support_tickets TO "authenticated";
GRANT EXECUTE ON FUNCTION public.admin_list_support_tickets TO "authenticated";
GRANT EXECUTE ON FUNCTION public.get_support_ticket_detail TO "authenticated";
GRANT EXECUTE ON FUNCTION public.search_support_articles TO "authenticated";
GRANT EXECUTE ON FUNCTION public.record_support_search TO "authenticated";

-- ============================================================================
-- 8. BACKFILL user_feedback into support_tickets
-- ============================================================================

DO $$
DECLARE
  v_row public.user_feedback%ROWTYPE;
  v_ticket_id uuid;
  v_role text;
  v_mapped_status text;
  v_mapped_type text;
BEGIN
  FOR v_row IN
    SELECT * FROM public.user_feedback
    WHERE id NOT IN (
      SELECT legacy_feedback_id FROM public.support_tickets WHERE legacy_feedback_id IS NOT NULL
    )
  LOOP
    -- Skip rows with NULL user_id (cannot satisfy NOT NULL FK)
    IF v_row.user_id IS NULL THEN
      CONTINUE;
    END IF;

    -- Map feedback_type to ticket_type
    v_mapped_type := CASE v_row.feedback_type
      WHEN 'bug' THEN 'bug'
      WHEN 'feature' THEN 'feature'
      WHEN 'improvement' THEN 'improvement'
      ELSE 'other'
    END;

    -- Map status
    v_mapped_status := CASE v_row.status
      WHEN 'pending' THEN 'open'
      WHEN 'in_progress' THEN 'in_progress'
      WHEN 'completed' THEN 'resolved'
      ELSE 'open'
    END;

    -- Snapshot role from profile (default alumni)
    SELECT p.role INTO v_role
    FROM public.profiles p
    WHERE p.id = v_row.user_id;

    INSERT INTO public.support_tickets (
      ticket_number, legacy_feedback_id, user_id, role_at_creation,
      page, module, ticket_type, severity, subject, description,
      screenshot_path, diagnostics, status, assigned_to,
      admin_notes, resolution_reason, created_at, updated_at, resolved_at
    ) VALUES (
      public.generate_support_ticket_number(),
      v_row.id,
      v_row.user_id,
      coalesce(v_role, 'alumni'),
      coalesce(v_row.page, '/'),
      NULL,
      v_mapped_type,
      'medium',
      coalesce(left(v_row.description, 200), 'Legacy feedback'),
      v_row.description,
      v_row.screenshot_url,
      '{}',
      v_mapped_status,
      NULL,
      NULL,
      NULL,
      v_row.created_at,
      v_row.created_at,
      CASE WHEN v_mapped_status IN ('resolved', 'closed') THEN v_row.created_at ELSE NULL END
    )
    RETURNING id INTO v_ticket_id;

    -- Insert initial message
    INSERT INTO public.support_ticket_messages (
      ticket_id, sender_id, sender_role, body, is_internal
    ) VALUES (
      v_ticket_id, v_row.user_id, 'user', v_row.description, false
    );

    -- Insert status history for current status
    INSERT INTO public.support_ticket_status_history (
      ticket_id, changed_by, old_status, new_status, reason
    ) VALUES (
      v_ticket_id, v_row.user_id, NULL, v_mapped_status,
      'Backfilled from legacy user_feedback'
    );

  END LOOP;
END;
$$;

-- ============================================================================
-- 9. COMMENTS
-- ============================================================================

COMMENT ON FUNCTION public.create_support_ticket IS
  'Creates a support ticket for approved users. Rate-limited at 5/hour. Inserts initial message and status history.';

COMMENT ON FUNCTION public.add_support_ticket_message IS
  'Adds a message to a ticket. Users can only add non-internal messages to own tickets. Admins can add internal or public messages.';

COMMENT ON FUNCTION public.admin_update_support_ticket_status IS
  'Admin-only RPC to update ticket status. Inserts explicit audit history row. Trigger is defense-in-depth.';

COMMENT ON FUNCTION public.admin_assign_support_ticket IS
  'Admin-only RPC to assign a ticket. Target must be an admin.';

COMMENT ON FUNCTION public.list_my_support_tickets IS
  'Returns tickets owned by the calling user.';

COMMENT ON FUNCTION public.admin_list_support_tickets IS
  'Admin-only ticket queue with filtering and search.';

COMMENT ON FUNCTION public.get_support_ticket_detail IS
  'Returns ticket detail with messages and status history. Respects is_internal based on caller role.';

COMMENT ON FUNCTION public.search_support_articles IS
  'Deterministic full-text search over published support articles. No AI.';

COMMENT ON FUNCTION public.record_support_search IS
  'Logs a support search with redacted query and hash. No raw PII stored.';

commit;
