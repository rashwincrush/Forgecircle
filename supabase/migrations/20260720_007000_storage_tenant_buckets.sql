-- =============================================================================
-- Pilot Storage Tenant Buckets
-- Date: 2026-07-20
-- =============================================================================
-- Creates all storage buckets used by the pilot frontend with tenant-prefixed
-- paths. Public/private flags align with the founder-approved model.
--
-- Public: tenant-logos, company-logos, avatars, group-avatars, event-images,
--         news-images
-- Private: resumes, message-attachments, offer-letters, support-attachments,
--           csv_files
--
-- Path conventions:
--   tenant-logos:        {tenant_id}/logo/{filename}
--   company-logos:       {tenant_id}/companies/{company_id}/{filename}
--   avatars:             {tenant_id}/users/{user_id}/{filename}
--   group-avatars:       {tenant_id}/groups/{group_id}/{filename}
--   event-images:        {tenant_id}/events/{event_id}/{filename}
--   news-images:         {tenant_id}/news/{news_id}/{filename}
--   resumes:             {tenant_id}/users/{user_id}/resumes/{filename}
--   message-attachments: {tenant_id}/conversations/{conversation_id}/{filename}
--   offer-letters:       {tenant_id}/applications/{job_application_id}/offer-letter/{filename}
--   support-attachments: {tenant_id}/support/{ticket_id}/{filename}
--   csv_files:           {tenant_id}/imports/{import_batch_id}/{filename}
-- =============================================================================

BEGIN;

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  ('tenant-logos', 'tenant-logos', true, 5242880, ARRAY['image/png','image/jpeg','image/svg+xml','image/webp']::text[]),
  ('company-logos', 'company-logos', true, 5242880, ARRAY['image/png','image/jpeg','image/svg+xml','image/webp']::text[]),
  ('avatars', 'avatars', true, 2097152, ARRAY['image/png','image/jpeg','image/webp','image/jpg']::text[]),
  ('group-avatars', 'group-avatars', true, 2097152, ARRAY['image/png','image/jpeg','image/webp','image/jpg']::text[]),
  ('event-images', 'event-images', true, 10485760, ARRAY['image/png','image/jpeg','image/webp','image/jpg']::text[]),
  ('news-images', 'news-images', true, 10485760, ARRAY['image/png','image/jpeg','image/webp','image/jpg']::text[]),
  ('resumes', 'resumes', false, 10485760, ARRAY['application/pdf','application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document']::text[]),
  ('message-attachments', 'message-attachments', false, 10485760, ARRAY['image/png','image/jpeg','image/webp','image/jpg','application/pdf']::text[]),
  ('offer-letters', 'offer-letters', false, 10485760, ARRAY['application/pdf','application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document']::text[]),
  ('support-attachments', 'support-attachments', false, 10485760, ARRAY['image/png','image/jpeg','image/webp','image/jpg','application/pdf']::text[])
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Ensure csv_files stays private and uses the tenant-prefixed import batch path.
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('csv_files', 'csv_files', false, 10485760, ARRAY['text/csv','application/vnd.ms-excel','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']::text[])
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Helper: is the caller an active member of a conversation?
CREATE OR REPLACE FUNCTION public._is_conversation_participant(p_conversation_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.conversation_participants cp
    WHERE cp.conversation_id = p_conversation_id
      AND cp.user_id = auth.uid()
  );
$$;

-- Helper: can the caller access an offer-letter for a job application?
CREATE OR REPLACE FUNCTION public._can_access_offer_letter(p_job_application_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id
    WHERE ja.id = p_job_application_id
      AND (
        ja.user_id = auth.uid()
        OR j.created_by = auth.uid()
        OR public.is_tenant_admin(j.tenant_id)
      )
  );
$$;

-- Helper: can the caller access a support ticket attachment?
CREATE OR REPLACE FUNCTION public._can_access_support_ticket(p_ticket_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.support_tickets t
    WHERE t.id = p_ticket_id
      AND (
        t.requester_id = auth.uid()
        OR t.assignee_id = auth.uid()
        OR public.is_tenant_admin(t.tenant_id)
      )
  );
$$;

-- Helper: can the caller upload an avatar for a user under the given tenant?
CREATE OR REPLACE FUNCTION public._is_tenant_user_path(p_tenant_id uuid, p_user_id uuid, p_user_id2 uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT p_user_id = p_user_id2 AND public.fc_is_tenant_member(p_tenant_id, p_user_id2);
$$;

-- Helper: is the caller a group admin or moderator?
CREATE OR REPLACE FUNCTION public._is_group_admin_or_moderator(p_group_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.group_members gm
    WHERE gm.group_id = p_group_id
      AND gm.user_id = auth.uid()
      AND gm.role::text IN ('admin','moderator')
  ) OR public.is_tenant_admin((SELECT tenant_id FROM public.groups WHERE id = p_group_id));
$$;

-- Helper: is the caller the event creator or a tenant admin?
CREATE OR REPLACE FUNCTION public._is_event_manager(p_event_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.events e
    WHERE e.id = p_event_id
      AND (e.created_by = auth.uid() OR public.is_tenant_admin(e.tenant_id))
  );
$$;

-- Helper: is the caller the company creator or a tenant admin?
CREATE OR REPLACE FUNCTION public._is_company_manager(p_company_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.companies c
    WHERE c.id = p_company_id
      AND (c.created_by = auth.uid() OR public.is_tenant_admin(c.tenant_id))
  );
$$;

-- Restrict helpers to authenticated only
REVOKE ALL ON FUNCTION public._is_conversation_participant(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public._can_access_offer_letter(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public._can_access_support_ticket(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public._is_tenant_user_path(uuid, uuid, uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public._is_group_admin_or_moderator(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public._is_event_manager(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public._is_company_manager(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public._is_conversation_participant(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._can_access_offer_letter(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._can_access_support_ticket(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._is_tenant_user_path(uuid, uuid, uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._is_group_admin_or_moderator(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._is_event_manager(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public._is_company_manager(uuid) TO authenticated, service_role;

COMMIT;
