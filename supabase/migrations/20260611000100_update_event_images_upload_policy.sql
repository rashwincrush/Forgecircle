-- Migration: Update event_images_upload_own policy to prefix match
-- Created: 2026-06-11
-- Purpose: Allow event image uploads where filename starts with eventId instead of exact match

DROP POLICY IF EXISTS "event_images_upload_own" ON storage.objects;

CREATE POLICY "event_images_upload_own"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'event-images'
  AND (
    EXISTS (
      SELECT 1 FROM public.events
      WHERE creator_id = auth.uid()
        AND (storage.objects.name)::text LIKE id::text || '%'
    )
    OR
    (storage.objects.name)::text LIKE '%' || auth.uid()::text || '%'
  )
);

COMMENT ON POLICY "event_images_upload_own" ON storage.objects IS
  'Allow authenticated users to upload event images they own. Matches eventId prefix in filename.';
