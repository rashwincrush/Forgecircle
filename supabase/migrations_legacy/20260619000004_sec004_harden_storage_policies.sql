-- ============================================================================
-- SECURITY FIX: SEC-004 — Harden overly permissive storage policies
-- Date: 2026-06-19
-- Risk: HIGH — Broad upload policies and public read allow enumeration/abuse.
-- Changes:
--   1. Resumes: restrict INSERT to the user's own folder.
--   2. Support attachments: restrict INSERT to the ticket owner/assignee/admin.
--   3. News images: restrict public SELECT to objects referenced by published news.
-- ============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. RESUMES — owner-only upload
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Anyone can upload resumes" ON storage.objects;

CREATE POLICY "resumes_insert_owner_only"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'resumes'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- -----------------------------------------------------------------------------
-- 2. SUPPORT ATTACHMENTS — ticket-scoped upload
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "support_attachments_upload" ON storage.objects;

CREATE POLICY "support_attachments_insert_ticket_scoped"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'support_attachments'
    AND (storage.foldername(name))[1] = 'tickets'
    AND EXISTS (
      SELECT 1
      FROM public.support_tickets t
      WHERE t.id = (storage.foldername(name))[2]::uuid
        AND (
          t.user_id = auth.uid()
          OR t.assigned_to = auth.uid()
          OR is_platform_admin(auth.uid())
        )
    )
  );

-- -----------------------------------------------------------------------------
-- 3. NEWS IMAGES — public read only for published articles
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "news_images_select_public" ON storage.objects;

CREATE POLICY "news_images_select_public_published"
  ON storage.objects
  FOR SELECT
  TO public
  USING (
    bucket_id = 'news-images'
    AND (
      -- Object is the featured image of a published news article
      EXISTS (
        SELECT 1
        FROM public.news n
        WHERE n.featured_image_path = name
          AND n.status = 'published'
      )
      -- Or the uploader can read their own images (admin preview, draft images)
      OR (
        auth.role() = 'authenticated'
        AND (storage.foldername(name))[1] = auth.uid()::text
      )
    )
  );

COMMIT;
