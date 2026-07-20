-- CIRCLE-9 local-only compatibility patch
-- Adds the legacy-named post_job RPC and backend job_drafts support for local dev.
-- This is a local compatibility patch, NOT a production migration.

-- 1. post_job RPC — canonical wrapper around create_job_safe
CREATE OR REPLACE FUNCTION public.post_job(p_job_data jsonb)
RETURNS public.jobs
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  RETURN public.create_job_safe(p_job_data);
END;
$$;

REVOKE ALL ON FUNCTION public.post_job(jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.post_job(jsonb) TO authenticated, service_role;

-- 2. job_drafts table for backend draft sync
CREATE TABLE IF NOT EXISTS public.job_drafts (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    tenant_id UUID NOT NULL,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    posting_type TEXT NOT NULL CHECK (posting_type IN ('form', 'link')),
    draft_data JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.job_drafts ENABLE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_job_drafts_user_id ON public.job_drafts(user_id);
CREATE INDEX IF NOT EXISTS idx_job_drafts_tenant_id ON public.job_drafts(tenant_id);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'job_drafts' AND policyname = 'job_drafts_select'
    ) THEN
        CREATE POLICY "job_drafts_select" ON public.job_drafts
            FOR SELECT TO authenticated
            USING (user_id = (SELECT auth.uid()) AND fc_tenant_visible(tenant_id));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'job_drafts' AND policyname = 'job_drafts_insert'
    ) THEN
        CREATE POLICY "job_drafts_insert" ON public.job_drafts
            FOR INSERT TO authenticated
            WITH CHECK (user_id = (SELECT auth.uid()) AND tenant_id = current_tenant_id());
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'job_drafts' AND policyname = 'job_drafts_update'
    ) THEN
        CREATE POLICY "job_drafts_update" ON public.job_drafts
            FOR UPDATE TO authenticated
            USING (user_id = (SELECT auth.uid()) AND tenant_id = current_tenant_id())
            WITH CHECK (user_id = (SELECT auth.uid()) AND tenant_id = current_tenant_id());
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'job_drafts' AND policyname = 'job_drafts_delete'
    ) THEN
        CREATE POLICY "job_drafts_delete" ON public.job_drafts
            FOR DELETE TO authenticated
            USING (user_id = (SELECT auth.uid()) AND tenant_id = current_tenant_id());
    END IF;
END $$;

-- 3. Helper RPCs for backend draft CRUD
CREATE OR REPLACE FUNCTION public.save_job_draft(p_posting_type text, p_draft_data jsonb)
RETURNS public.job_drafts
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_tenant_id UUID := current_tenant_id();
    v_existing_id UUID;
    v_draft public.job_drafts;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
    END IF;
    IF v_tenant_id IS NULL THEN
        RAISE EXCEPTION 'tenant not resolved' USING ERRCODE = '22023';
    END IF;
    IF p_posting_type NOT IN ('form', 'link') THEN
        RAISE EXCEPTION 'invalid posting_type' USING ERRCODE = '22023';
    END IF;

    SELECT id INTO v_existing_id
    FROM public.job_drafts
    WHERE user_id = v_user_id AND tenant_id = v_tenant_id AND posting_type = p_posting_type
    LIMIT 1;

    IF v_existing_id IS NOT NULL THEN
        UPDATE public.job_drafts
        SET draft_data = p_draft_data, updated_at = now()
        WHERE id = v_existing_id
        RETURNING * INTO v_draft;
    ELSE
        INSERT INTO public.job_drafts (tenant_id, user_id, posting_type, draft_data)
        VALUES (v_tenant_id, v_user_id, p_posting_type, p_draft_data)
        RETURNING * INTO v_draft;
    END IF;

    RETURN v_draft;
END;
$$;

REVOKE ALL ON FUNCTION public.save_job_draft(text, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.save_job_draft(text, jsonb) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.get_job_draft(p_posting_type text DEFAULT NULL)
RETURNS SETOF public.job_drafts
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_tenant_id UUID := current_tenant_id();
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
    END IF;
    IF v_tenant_id IS NULL THEN
        RAISE EXCEPTION 'tenant not resolved' USING ERRCODE = '22023';
    END IF;

    RETURN QUERY
    SELECT *
    FROM public.job_drafts
    WHERE user_id = v_user_id
      AND tenant_id = v_tenant_id
      AND (p_posting_type IS NULL OR posting_type = p_posting_type)
    ORDER BY updated_at DESC;
END;
$$;

REVOKE ALL ON FUNCTION public.get_job_draft(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_job_draft(text) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.delete_job_draft(p_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_tenant_id UUID := current_tenant_id();
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
    END IF;
    IF v_tenant_id IS NULL THEN
        RAISE EXCEPTION 'tenant not resolved' USING ERRCODE = '22023';
    END IF;

    DELETE FROM public.job_drafts
    WHERE id = p_id AND user_id = v_user_id AND tenant_id = v_tenant_id;
END;
$$;

REVOKE ALL ON FUNCTION public.delete_job_draft(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_job_draft(uuid) TO authenticated, service_role;
