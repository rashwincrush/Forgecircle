-- Index for revoked_sessions.user_id FK used by revoke_my_session / is_session_revoked
BEGIN;
CREATE INDEX IF NOT EXISTS idx_revoked_sessions_user_id ON public.revoked_sessions(user_id);
COMMIT;
