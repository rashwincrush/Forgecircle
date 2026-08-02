-- ═══════════════════════════════════════════════════════════════════
-- Console Error Fix Migration Part 4 — 2026-07-31
-- Fix register_user_session ON CONFLICT, get_user_analytics NULL role
-- ═══════════════════════════════════════════════════════════════════

BEGIN;

-- ─────────────────────────────────────────────────────────────────
-- 1. Add unique constraint on user_sessions.session_token_hash
--    The register_user_session function uses ON CONFLICT (session_token_hash)
--    but there's no unique constraint — causes 42P10 error
-- ─────────────────────────────────────────────────────────────────
CREATE UNIQUE INDEX IF NOT EXISTS idx_user_sessions_session_token_hash_unique
  ON public.user_sessions (session_token_hash);

-- ─────────────────────────────────────────────────────────────────
-- 2. Fix get_user_analytics — jsonb_object_agg fails when role is NULL
--    Error: "field name must not be null"
--    Fix: filter out NULL roles before aggregation
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_user_analytics(p_user_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  viewer uuid := coalesce(p_user_id, auth.uid());
  is_admin boolean := exists (
    select 1 from public.profiles p
    where p.id = viewer and p.role in ('admin','superadmin')
  );
  out_json jsonb;
begin
  if is_admin then
    select jsonb_build_object(
      'totalUsers',       (select count(*) from public.profiles),
      'activeUsers30d',   (select count(distinct user_id) from public.user_activity_logs where created_at >= now() - interval '30 days'),
      'jobsPosted',       (select count(*) from public.jobs),
      'activeJobs',       (select count(*) from public.jobs where status = 'active'),
      'usersByRole',      COALESCE((select jsonb_object_agg(role, cnt) from (
                              select role, count(*)::int cnt
                              from public.profiles WHERE role IS NOT NULL group by role
                            ) r), '{}'::jsonb)
    ) into out_json;
    return out_json;
  end if;

  -- Per-user view
  select jsonb_build_object(
    'applications',      (select count(*) from public.job_applications ja where ja.applicant_id = viewer),
    'jobsPosted',        (select count(*) from public.jobs j where j.created_by = viewer),
    'activeJobs',        (select count(*) from public.jobs j where j.created_by = viewer and j.status='active'),
    'messagesSent',      (select count(*) from public.messages m where m.sender_id = viewer),
    'messagesReceived',  (select count(*) from public.messages m where m.recipient_id = viewer),
    'lastActivity',      (select max(created_at) from public.user_activity_logs where user_id = viewer)
  ) into out_json;

  return out_json;
end;
$function$;

REVOKE EXECUTE ON FUNCTION public.get_user_analytics(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_user_analytics(uuid) TO authenticated;

COMMIT;

NOTIFY pgrst, 'reload schema';
