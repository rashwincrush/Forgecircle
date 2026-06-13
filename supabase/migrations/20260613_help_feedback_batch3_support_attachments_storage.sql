-- ============================================================================
-- Help & Feedback OS -- Batch 3: Support Attachments Storage Foundation
-- Date: 2026-06-13
-- Scope: Create private support_attachments bucket with safe RLS policies.
--        No public bucket. No user_id in path. No anon access.
-- ============================================================================

BEGIN;

-- Step 1: Create the storage bucket if it doesn't exist
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'support_attachments',
  'support_attachments',
  false,  -- Private bucket
  5242880,  -- 5MB max file size
  ARRAY[
    'image/png',
    'image/jpeg',
    'image/jpg',
    'image/webp',
    'image/gif',
    'application/pdf'
  ]
)
ON CONFLICT (id) DO NOTHING;

-- Step 2: Enable RLS on storage.objects (idempotent; already enabled in Supabase)
-- ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Step 3: Drop old policies if they exist (idempotent rebuild)
DROP POLICY IF EXISTS "support_attachments_upload" ON storage.objects;
DROP POLICY IF EXISTS "support_attachments_select_owner" ON storage.objects;
DROP POLICY IF EXISTS "support_attachments_select_admin" ON storage.objects;
DROP POLICY IF EXISTS "support_attachments_delete_owner" ON storage.objects;
DROP POLICY IF EXISTS "support_attachments_delete_admin" ON storage.objects;

-- Step 4: Create RLS policies for support_attachments bucket

-- Upload: any authenticated user can upload (business logic enforced by RPC)
CREATE POLICY "support_attachments_upload"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'support_attachments'
);

-- Select (user): users can read attachments they uploaded
CREATE POLICY "support_attachments_select_owner"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'support_attachments'
  AND owner = auth.uid()
);

-- Select (admin): admins can read any attachment in this bucket
CREATE POLICY "support_attachments_select_admin"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'support_attachments'
  AND public.app_is_admin()
);

-- Delete (user): users can delete their own uploads
CREATE POLICY "support_attachments_delete_owner"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'support_attachments'
  AND owner = auth.uid()
);

-- Delete (admin): admins can delete any attachment
CREATE POLICY "support_attachments_delete_admin"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'support_attachments'
  AND public.app_is_admin()
);

-- Step 5: Comments
COMMENT ON POLICY "support_attachments_upload" ON storage.objects IS
  'Allow authenticated users to upload to support_attachments. Ticket ownership is enforced by application RPC layer.';

COMMENT ON POLICY "support_attachments_select_owner" ON storage.objects IS
  'Allow users to read attachments they uploaded.';

COMMENT ON POLICY "support_attachments_select_admin" ON storage.objects IS
  'Allow admins to read any support attachment.';

COMMENT ON POLICY "support_attachments_delete_owner" ON storage.objects IS
  'Allow users to delete their own uploads.';

COMMENT ON POLICY "support_attachments_delete_admin" ON storage.objects IS
  'Allow admins to delete any support attachment.';

COMMIT;
