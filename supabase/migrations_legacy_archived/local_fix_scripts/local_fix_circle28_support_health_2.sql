-- CIRCLE-28 Support module health patch part 2
-- Adds primary keys to missing support tables and locks down the severity trigger function.

BEGIN;

-- Primary keys for support tables created by the main patch
ALTER TABLE public.support_ticket_status_history ADD PRIMARY KEY (id);
ALTER TABLE public.support_articles ADD PRIMARY KEY (id);
ALTER TABLE public.support_search_logs ADD PRIMARY KEY (id);
ALTER TABLE public.support_article_feedback ADD PRIMARY KEY (id);

-- The severity sync trigger must not be executable by anon / PUBLIC
REVOKE ALL ON FUNCTION public.trg_support_ticket_sync_severity() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.trg_support_ticket_sync_severity() TO authenticated, service_role;

COMMIT;
