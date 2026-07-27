# Phase D — Cutover Object Manifest

**Date:** 2026-07-27  
**Schema:** `forgecircle_ssot` (to be renamed to `public` during cutover)  
**Status:** Generated during Phase C rehearsal

This manifest contains the exact SQL statements needed for the schema cutover transaction described in `05_cutover_rollback_runbook.md`. The statements are stored in the helper table `forgecircle_ssot._phase_d_cutover_manifest` and are reproduced below for sign-off and audit.

## 1. Function Search-Path Updates

**Count:** 898 SECURITY DEFINER functions  
**Pattern:** `ALTER FUNCTION public.<name>(<identity args>) SET search_path = public, pg_temp;`

These functions currently have `search_path = forgecircle_ssot, public, pg_temp` (or similar). After the schema is renamed to `public`, their `search_path` must be set to `public, pg_temp` to avoid referencing the renamed-away `forgecircle_ssot` schema.

### Sample statements (first 10 of 898)

```sql
ALTER FUNCTION public._check_sq_rate_limit(p_email text, p_ip_address text, p_attempt_type text) SET search_path = public, pg_temp;
ALTER FUNCTION public._is_admin(uid uuid) SET search_path = public, pg_temp;
ALTER FUNCTION public._record_sq_attempt(p_email text, p_ip_address text, p_attempt_type text, p_success boolean) SET search_path = public, pg_temp;
ALTER FUNCTION public._safe_delete_user_where(p_table text, p_where text, p_uid uuid) SET search_path = public, pg_temp;
ALTER FUNCTION public.accept_group_invitation(p_group_id uuid) SET search_path = public, pg_temp;
ALTER FUNCTION public.accept_group_invite(p_group_id uuid) SET search_path = public, pg_temp;
ALTER FUNCTION public.accept_group_invite(p_invite_id uuid, p_group_id uuid) SET search_path = public, pg_temp;
ALTER FUNCTION public.accept_job_offer(p_application_id uuid) SET search_path = public, pg_temp;
ALTER FUNCTION public.accept_transition_suggestion(p_suggestion_id uuid, p_user_id uuid) SET search_path = public, pg_temp;
ALTER FUNCTION public.accumulate_notification_digest(p_recipient_id uuid, p_category text, p_severity notification_severity, p_metadata jsonb) SET search_path = public, pg_temp;
```

The remaining 888 statements are in `forgecircle_ssot._phase_d_cutover_manifest` (`artifact_type = 'function_search_path'`).

## 2. Realtime Publication Membership

### Target (post-cutover)

```sql
ALTER PUBLICATION supabase_realtime SET TABLE public.connections, public.dm_messages, public.dm_participants, public.dm_threads, public.event_attendees, public.event_rsvps, public.events, public.group_comments, public.group_members, public.job_bookmarks, public.jobs, public.mentorship_messages, public.notifications, public.profiles;
```

### Source (rollback, pre-cutover)

```sql
ALTER PUBLICATION supabase_realtime SET TABLE public.connections, public.dm_messages, public.dm_participants, public.dm_threads, public.event_attendees, public.event_rsvps, public.events, public.group_comments, public.group_members, public.job_bookmarks, public.jobs, public.mentorship_messages, public.notifications, public.profiles;
```

Both target and source lists are identical because all 14 realtime tables exist in both `public` and `forgecircle_ssot` with the same names.

## 3. Auth Trigger Rebind

```sql
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.ensure_profile_for_new_user();
```

This must be executed after the schema rename so the trigger points to the function in the newly promoted `public` schema, not the old `public_legacy` function.

## 4. Cutover Manifest Table

A helper table `forgecircle_ssot._phase_d_cutover_manifest` stores all 901 statements:

| artifact_type | count | purpose |
|---|---|---|
| `function_search_path` | 898 | `ALTER FUNCTION ... SET search_path` statements |
| `realtime_target` | 1 | `ALTER PUBLICATION supabase_realtime SET TABLE ...` for the promoted schema |
| `realtime_source` | 1 | Same publication statement for rollback |
| `auth_trigger` | 1 | `DROP/CREATE TRIGGER` for `on_auth_user_created` |

## 5. How to Use This Manifest

During the cutover transaction (Step 4c/4d/4g of `05_cutover_rollback_runbook.md`):

```sql
BEGIN;
-- 1. Apply all function search_path updates
SELECT string_agg(sql_statement, E'\n')
FROM public._phase_d_cutover_manifest
WHERE artifact_type = 'function_search_path';

-- Or execute them programmatically:
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT sql_statement FROM public._phase_d_cutover_manifest WHERE artifact_type = 'function_search_path' LOOP
    EXECUTE r.sql_statement;
  END LOOP;
END $$;

-- 2. Apply realtime publication update
EXECUTE (SELECT sql_statement FROM public._phase_d_cutover_manifest WHERE artifact_type = 'realtime_target');

-- 3. Rebind auth trigger
EXECUTE (SELECT sql_statement FROM public._phase_d_cutover_manifest WHERE artifact_type = 'auth_trigger');

COMMIT;
```

## 6. Rollback

If rolling back before writes resume, the `realtime_source` and `auth_trigger` statements are reused against the restored `public` schema. The function search_path updates do not need to be rolled back because the original `forgecircle_ssot` schema will be restored by the schema rename.

## 7. Post-Cutover Cleanup

After cutover acceptance, drop the helper table:

```sql
DROP TABLE IF EXISTS public._phase_d_cutover_manifest;
```
