-- =============================================================================
-- Pilot Storage Tenant Policies
-- Date: 2026-07-20
-- =============================================================================
-- Per-bucket RLS policies for tenant-prefixed storage paths. Public buckets allow
-- public read via signed-out direct URLs; write operations require ownership or
-- tenant admin rights. Private buckets enforce ownership/role access for all ops.
--
-- Helper functions are defined in the companion 007000 migration.
-- =============================================================================

BEGIN;

-- Drop legacy tenant-only csv_files policies and rebuild with tenant/imports path.
DROP POLICY IF EXISTS "csv_files_upload_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_read_admin"  ON storage.objects;
DROP POLICY IF EXISTS "csv_files_select_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_delete_admin" ON storage.objects;

-- Helper macro: bucket prefix expression
-- Since all objects in a bucket must follow the tenant-prefixed convention, the
-- bucket_id equality short-circuits before the uuid cast is evaluated.

-- ---------------------------------------------------------------------------
-- Public buckets
-- ---------------------------------------------------------------------------

-- tenant-logos: {tenant_id}/logo/{filename}
DROP POLICY IF EXISTS "tenant_logos_select_public" ON storage.objects;
DROP POLICY IF EXISTS "tenant_logos_insert_admin" ON storage.objects;
DROP POLICY IF EXISTS "tenant_logos_delete_admin" ON storage.objects;

CREATE POLICY "tenant_logos_select_public" ON storage.objects
  FOR SELECT TO public
  USING (
    bucket_id = 'tenant-logos'
    AND array_length(storage.foldername(name), 1) >= 3
    AND (storage.foldername(name))[2] = 'logo'
  );

CREATE POLICY "tenant_logos_insert_admin" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'tenant-logos'
    AND array_length(storage.foldername(name), 1) >= 3
    AND (storage.foldername(name))[2] = 'logo'
    AND public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
  );

CREATE POLICY "tenant_logos_delete_admin" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'tenant-logos'
    AND array_length(storage.foldername(name), 1) >= 3
    AND (storage.foldername(name))[2] = 'logo'
    AND public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
  );

-- company-logos: {tenant_id}/companies/{company_id}/{filename}
DROP POLICY IF EXISTS "company_logos_select_public" ON storage.objects;
DROP POLICY IF EXISTS "company_logos_insert_manager" ON storage.objects;
DROP POLICY IF EXISTS "company_logos_delete_manager" ON storage.objects;

CREATE POLICY "company_logos_select_public" ON storage.objects
  FOR SELECT TO public
  USING (
    bucket_id = 'company-logos'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'companies'
  );

CREATE POLICY "company_logos_insert_manager" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'company-logos'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'companies'
    AND public._is_company_manager(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "company_logos_delete_manager" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'company-logos'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'companies'
    AND public._is_company_manager(((storage.foldername(name))[3])::uuid)
  );

-- avatars: {tenant_id}/users/{user_id}/{filename}
DROP POLICY IF EXISTS "avatars_select_public" ON storage.objects;
DROP POLICY IF EXISTS "avatars_insert_own" ON storage.objects;
DROP POLICY IF EXISTS "avatars_delete_own" ON storage.objects;

CREATE POLICY "avatars_select_public" ON storage.objects
  FOR SELECT TO public
  USING (
    bucket_id = 'avatars'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'users'
  );

CREATE POLICY "avatars_insert_own" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'users'
    AND public._is_tenant_user_path(
      ((storage.foldername(name))[1])::uuid,
      ((storage.foldername(name))[3])::uuid,
      auth.uid()
    )
  );

CREATE POLICY "avatars_delete_own" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'avatars'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'users'
    AND public._is_tenant_user_path(
      ((storage.foldername(name))[1])::uuid,
      ((storage.foldername(name))[3])::uuid,
      auth.uid()
    )
  );

-- group-avatars: {tenant_id}/groups/{group_id}/{filename}
DROP POLICY IF EXISTS "group_avatars_select_public" ON storage.objects;
DROP POLICY IF EXISTS "group_avatars_insert_manager" ON storage.objects;
DROP POLICY IF EXISTS "group_avatars_delete_manager" ON storage.objects;

CREATE POLICY "group_avatars_select_public" ON storage.objects
  FOR SELECT TO public
  USING (
    bucket_id = 'group-avatars'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'groups'
  );

CREATE POLICY "group_avatars_insert_manager" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'group-avatars'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'groups'
    AND public._is_group_admin_or_moderator(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "group_avatars_delete_manager" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'group-avatars'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'groups'
    AND public._is_group_admin_or_moderator(((storage.foldername(name))[3])::uuid)
  );

-- event-images: {tenant_id}/events/{event_id}/{filename}
DROP POLICY IF EXISTS "event_images_select_public" ON storage.objects;
DROP POLICY IF EXISTS "event_images_insert_manager" ON storage.objects;
DROP POLICY IF EXISTS "event_images_delete_manager" ON storage.objects;

CREATE POLICY "event_images_select_public" ON storage.objects
  FOR SELECT TO public
  USING (
    bucket_id = 'event-images'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'events'
  );

CREATE POLICY "event_images_insert_manager" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'event-images'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'events'
    AND public._is_event_manager(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "event_images_delete_manager" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'event-images'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'events'
    AND public._is_event_manager(((storage.foldername(name))[3])::uuid)
  );

-- news-images: {tenant_id}/news/{news_id}/{filename}
DROP POLICY IF EXISTS "news_images_select_public" ON storage.objects;
DROP POLICY IF EXISTS "news_images_insert_admin" ON storage.objects;
DROP POLICY IF EXISTS "news_images_delete_admin" ON storage.objects;

CREATE POLICY "news_images_select_public" ON storage.objects
  FOR SELECT TO public
  USING (
    bucket_id = 'news-images'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'news'
  );

CREATE POLICY "news_images_insert_admin" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'news-images'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'news'
    AND public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
  );

CREATE POLICY "news_images_delete_admin" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'news-images'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'news'
    AND public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
  );

-- ---------------------------------------------------------------------------
-- Private buckets
-- ---------------------------------------------------------------------------

-- resumes: {tenant_id}/users/{user_id}/resumes/{filename}
DROP POLICY IF EXISTS "resumes_select_owner" ON storage.objects;
DROP POLICY IF EXISTS "resumes_insert_owner" ON storage.objects;
DROP POLICY IF EXISTS "resumes_delete_owner" ON storage.objects;

CREATE POLICY "resumes_select_owner" ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'resumes'
    AND array_length(storage.foldername(name), 1) >= 5
    AND (storage.foldername(name))[2] = 'users'
    AND (storage.foldername(name))[4] = 'resumes'
    AND (
      ((storage.foldername(name))[3])::uuid = auth.uid()
      OR public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
    )
  );

CREATE POLICY "resumes_insert_owner" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'resumes'
    AND array_length(storage.foldername(name), 1) >= 5
    AND (storage.foldername(name))[2] = 'users'
    AND (storage.foldername(name))[4] = 'resumes'
    AND (
      (((storage.foldername(name))[3])::uuid = auth.uid() AND public.fc_is_tenant_member(((storage.foldername(name))[1])::uuid, auth.uid()))
      OR public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
    )
  );

CREATE POLICY "resumes_delete_owner" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'resumes'
    AND array_length(storage.foldername(name), 1) >= 5
    AND (storage.foldername(name))[2] = 'users'
    AND (storage.foldername(name))[4] = 'resumes'
    AND (
      ((storage.foldername(name))[3])::uuid = auth.uid()
      OR public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
    )
  );

-- message-attachments: {tenant_id}/conversations/{conversation_id}/{filename}
DROP POLICY IF EXISTS "message_attachments_select_participant" ON storage.objects;
DROP POLICY IF EXISTS "message_attachments_insert_participant" ON storage.objects;
DROP POLICY IF EXISTS "message_attachments_delete_participant" ON storage.objects;

CREATE POLICY "message_attachments_select_participant" ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'message-attachments'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'conversations'
    AND public._is_conversation_participant(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "message_attachments_insert_participant" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'message-attachments'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'conversations'
    AND public._is_conversation_participant(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "message_attachments_delete_participant" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'message-attachments'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'conversations'
    AND public._is_conversation_participant(((storage.foldername(name))[3])::uuid)
  );

-- offer-letters: {tenant_id}/applications/{job_application_id}/offer-letter/{filename}
DROP POLICY IF EXISTS "offer_letters_select_authorized" ON storage.objects;
DROP POLICY IF EXISTS "offer_letters_insert_authorized" ON storage.objects;
DROP POLICY IF EXISTS "offer_letters_delete_authorized" ON storage.objects;

CREATE POLICY "offer_letters_select_authorized" ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'offer-letters'
    AND array_length(storage.foldername(name), 1) >= 5
    AND (storage.foldername(name))[2] = 'applications'
    AND (storage.foldername(name))[4] = 'offer-letter'
    AND public._can_access_offer_letter(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "offer_letters_insert_authorized" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'offer-letters'
    AND array_length(storage.foldername(name), 1) >= 5
    AND (storage.foldername(name))[2] = 'applications'
    AND (storage.foldername(name))[4] = 'offer-letter'
    AND public._can_access_offer_letter(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "offer_letters_delete_authorized" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'offer-letters'
    AND array_length(storage.foldername(name), 1) >= 5
    AND (storage.foldername(name))[2] = 'applications'
    AND (storage.foldername(name))[4] = 'offer-letter'
    AND public._can_access_offer_letter(((storage.foldername(name))[3])::uuid)
  );

-- support-attachments: {tenant_id}/support/{ticket_id}/{filename}
DROP POLICY IF EXISTS "support_attachments_select_authorized" ON storage.objects;
DROP POLICY IF EXISTS "support_attachments_insert_authorized" ON storage.objects;
DROP POLICY IF EXISTS "support_attachments_delete_authorized" ON storage.objects;

CREATE POLICY "support_attachments_select_authorized" ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'support-attachments'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'support'
    AND public._can_access_support_ticket(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "support_attachments_insert_authorized" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'support-attachments'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'support'
    AND public._can_access_support_ticket(((storage.foldername(name))[3])::uuid)
  );

CREATE POLICY "support_attachments_delete_authorized" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'support-attachments'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'support'
    AND public._can_access_support_ticket(((storage.foldername(name))[3])::uuid)
  );

-- csv_files: {tenant_id}/imports/{import_batch_id}/{filename}
DROP POLICY IF EXISTS "csv_files_select_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_upload_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_delete_admin" ON storage.objects;

CREATE POLICY "csv_files_select_admin" ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'imports'
    AND public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
  );

CREATE POLICY "csv_files_upload_admin" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'csv_files'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'imports'
    AND public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
  );

CREATE POLICY "csv_files_delete_admin" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'imports'
    AND public.is_tenant_admin(((storage.foldername(name))[1])::uuid)
  );

COMMIT;
