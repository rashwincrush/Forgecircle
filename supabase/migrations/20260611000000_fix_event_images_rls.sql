-- Migration: Fix event-images storage RLS policy for uploads
-- Created: 2026-06-11
-- Problem: The upload policy used exact equality (events.id = storage.objects.name)
--          but filenames include timestamps (e.g. {eventId}-{timestamp}.png),
--          so uploads always failed with "row-level security policy" 403.
-- Fix: Change exact equality to LIKE prefix match so eventId in the filename
--      is recognized as belonging to the event creator.

-- Drop the broken upload policy and recreate with LIKE
DROP POLICY IF EXISTS "event_images_upload_own" ON storage.objects;

CREATE POLICY "event_images_upload_own"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'event-images'
  AND (
    -- User is creator of the event referenced in the filename prefix
    EXISTS (
      SELECT 1 FROM public.events
      WHERE creator_id = auth.uid()
        AND (storage.objects.name)::text LIKE id::text || '%'
    )
    OR
    -- Fallback: filename contains the user's UID (for non-event uploads)
    (storage.objects.name)::text LIKE '%' || auth.uid()::text || '%'
  )
);

COMMENT ON POLICY "event_images_upload_own" ON storage.objects IS
  'Allow authenticated users to upload event images they own. Matches eventId prefix in filename.';
