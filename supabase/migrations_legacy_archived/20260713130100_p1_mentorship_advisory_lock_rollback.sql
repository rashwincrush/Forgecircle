-- Rollback: Remove mentorship advisory lock wrapper
DROP FUNCTION IF EXISTS public.mentorship_request_respond_safe(uuid, text, text);
