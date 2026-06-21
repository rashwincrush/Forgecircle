-- ============================================================================
-- FEATURE: News/Announcement Images & Banners
-- ============================================================================
-- Adds image support to news articles (global + group announcements).
-- Pattern: follows the same proven design as event-images.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) ADD IMAGE COLUMNS TO news TABLE
-- ============================================================================
ALTER TABLE public.news
  ADD COLUMN IF NOT EXISTS featured_image_url text,
  ADD COLUMN IF NOT EXISTS featured_image_path text;

-- ============================================================================
-- 2) CREATE news-images STORAGE BUCKET
-- ============================================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'news-images',
  'news-images',
  true,  -- Public bucket for fast CDN delivery
  5242880,  -- 5MB max file size
  ARRAY[
    'image/jpeg',
    'image/jpg',
    'image/png',
    'image/webp',
    'image/gif'
  ]
)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- 3) RLS POLICIES FOR news-images BUCKET
-- ============================================================================
-- ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
-- NOTE: storage.objects is owned by supabase_storage_admin; RLS is already enabled by default.

-- Allow authenticated users to upload news images they authored (or are group admin for)
DROP POLICY IF EXISTS news_images_upload ON storage.objects;
CREATE POLICY news_images_upload
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'news-images'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow authors to update their own news images
DROP POLICY IF EXISTS news_images_update ON storage.objects;
CREATE POLICY news_images_update
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'news-images'
  AND (storage.foldername(name))[1] = auth.uid()::text
)
WITH CHECK (
  bucket_id = 'news-images'
);

-- Allow authors to delete their own news images
DROP POLICY IF EXISTS news_images_delete ON storage.objects;
CREATE POLICY news_images_delete
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'news-images'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow anyone to view news images (public bucket)
DROP POLICY IF EXISTS news_images_select_public ON storage.objects;
CREATE POLICY news_images_select_public
ON storage.objects
FOR SELECT
TO public
USING (
  bucket_id = 'news-images'
);

-- Allow admins to manage all news images
DROP POLICY IF EXISTS news_images_admin_all ON storage.objects;
CREATE POLICY news_images_admin_all
ON storage.objects
FOR ALL
TO authenticated
USING (
  bucket_id = 'news-images'
  AND EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
    AND (is_admin = true OR role IN ('admin', 'super_admin'))
  )
);

COMMIT;
