-- ============================================================================
-- Storage Security Hardening
-- Ensure all user-content buckets are private with proper RLS
-- ============================================================================

BEGIN;

-- Ensure message-attachments bucket is private
UPDATE storage.buckets 
SET public = false,
    file_size_limit = 10485760, -- 10MB
    allowed_mime_types = ARRAY[
      'image/jpeg', 'image/png', 'image/gif', 'image/webp',
      'application/pdf', 
      'application/msword',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'text/plain'
    ]
WHERE id = 'message-attachments';

-- Ensure avatars bucket is private (signed URLs only)
UPDATE storage.buckets 
SET public = false,
    file_size_limit = 5242880 -- 5MB
WHERE id = 'avatars';

-- Ensure any other user-content bucket is private
UPDATE storage.buckets 
SET public = false
WHERE id IN ('user-uploads', 'documents', 'attachments', 'files')
  AND public = true;

COMMIT;
