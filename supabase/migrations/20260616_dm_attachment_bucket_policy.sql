-- Ensure message-attachments bucket is private
-- This runs idempotently
UPDATE storage.buckets 
SET public = false 
WHERE id = 'message-attachments';
