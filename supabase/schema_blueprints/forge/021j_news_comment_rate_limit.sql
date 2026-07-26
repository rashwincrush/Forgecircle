-- 021j_news_comment_rate_limit.sql
-- Forge-schema version of the news comment rate-limit check.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.check_news_comment_rate_limit(
  p_user_id uuid DEFAULT auth.uid()
)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT COUNT(*) < 10
  FROM forge.news_comments
  WHERE user_id = p_user_id
    AND created_at > (now() - interval '1 hour');
$$;

REVOKE ALL ON FUNCTION forge.check_news_comment_rate_limit(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.check_news_comment_rate_limit(uuid) TO authenticated, service_role;
