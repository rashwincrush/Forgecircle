-- Migration: Keyword-map app_core_enabled called surface into module-specific features.
-- Date: 2026-07-29

BEGIN;

CREATE TEMP TABLE _b2f_module_map (
  name text NOT NULL,
  kind text NOT NULL,
  target_feature text NOT NULL,
  PRIMARY KEY (name, kind)
);

INSERT INTO _b2f_module_map (name, kind, target_feature)
SELECT elem, 'rpc', CASE
  WHEN elem ~ '(^|_)mentorship|(^|_)mentor' THEN 'mentorship_enabled'
  WHEN elem ~ '(^|_)placement' THEN 'placements_enabled'
  WHEN elem ~ '(^|_)job' THEN 'jobs_enabled'
  WHEN elem ~ '(^|_)directory' THEN 'directory_enabled'
  WHEN elem ~ '(^|_)event' THEN 'events_enabled'
  WHEN elem ~ '(^|_)group' THEN 'groups_enabled'
  WHEN elem ~ '(^|_)alumni_giving|(^|_)campaign' THEN 'alumni_giving_enabled'
  WHEN elem ~ '(^|_)news' THEN 'news_enabled'
  WHEN elem ~ '(^|_)notification' THEN 'notifications_enabled'
  WHEN elem ~ '(^|_)message|(^|_)conversation|(^|_)dm_?thread' THEN 'messaging_enabled'
  WHEN elem ~ '(^|_)company' THEN 'companies_enabled'
  WHEN elem ~ '(^|_)profile|(^|_)degree|(^|_)achievement|(^|_)resume' THEN 'profiles_enabled'
  WHEN elem ~ '(^|_)support|(^|_)ticket' THEN 'support_assistant_enabled'
  WHEN elem ~ '(^|_)privacy|(^|_)consent|(^|_)data_subject|(^|_)export|(^|_)gdpr|(^|_)dpdp|(^|_)cookie' THEN 'privacy_center_enabled'
  WHEN elem ~ '(^|_)outcome|(^|_)naac|(^|_)nirf|(^|_)department_placement' THEN 'outcome_evidence_center_enabled'
  WHEN elem ~ '(^|_)admin' THEN 'admin_console_enabled'
  ELSE 'app_core_enabled'
END
FROM (SELECT DISTINCT elem FROM jsonb_array_elements_text((SELECT backend_bindings->'rpcs' FROM public.feature_catalog WHERE feature_key = 'app_core_enabled')) AS elem) AS t(elem);

INSERT INTO _b2f_module_map (name, kind, target_feature)
SELECT elem, 'table', CASE
  WHEN elem ~ 'mentorship|mentor' THEN 'mentorship_enabled'
  WHEN elem ~ 'placement' THEN 'placements_enabled'
  WHEN elem ~ 'job' THEN 'jobs_enabled'
  WHEN elem ~ 'directory' THEN 'directory_enabled'
  WHEN elem ~ 'event' THEN 'events_enabled'
  WHEN elem ~ 'group' THEN 'groups_enabled'
  WHEN elem ~ 'alumni_giving|campaign' THEN 'alumni_giving_enabled'
  WHEN elem ~ 'news' THEN 'news_enabled'
  WHEN elem ~ 'notification' THEN 'notifications_enabled'
  WHEN elem ~ 'message|conversation|dm' THEN 'messaging_enabled'
  WHEN elem ~ 'company' THEN 'companies_enabled'
  WHEN elem ~ 'profile|degree|achievement|resume' THEN 'profiles_enabled'
  WHEN elem ~ 'support|ticket' THEN 'support_assistant_enabled'
  WHEN elem ~ 'privacy|consent|data_subject|export|gdpr|dpdp|cookie' THEN 'privacy_center_enabled'
  WHEN elem ~ 'outcome|naac|nirf|department_placement' THEN 'outcome_evidence_center_enabled'
  WHEN elem ~ 'admin' THEN 'admin_console_enabled'
  ELSE 'app_core_enabled'
END
FROM (SELECT DISTINCT elem FROM jsonb_array_elements_text((SELECT backend_bindings->'tables' FROM public.feature_catalog WHERE feature_key = 'app_core_enabled')) AS elem) AS t(elem);

DO $$
DECLARE
  rec record;
BEGIN
  FOR rec IN
    SELECT target_feature, kind,
           jsonb_agg(name ORDER BY name) AS items
    FROM _b2f_module_map
    WHERE target_feature <> 'app_core_enabled'
    GROUP BY target_feature, kind
  LOOP
    UPDATE public.feature_catalog
    SET backend_bindings =
      CASE rec.kind
        WHEN 'rpc' THEN
          jsonb_set(
            backend_bindings,
            '{rpcs}',
            (SELECT COALESCE(jsonb_agg(DISTINCT elem), '[]'::jsonb)
             FROM (
               SELECT jsonb_array_elements_text(backend_bindings->'rpcs') AS elem
               FROM public.feature_catalog
               WHERE feature_key = rec.target_feature
               UNION ALL
               SELECT name FROM _b2f_module_map WHERE target_feature = rec.target_feature AND kind = 'rpc'
             ) u)
          )
        WHEN 'table' THEN
          jsonb_set(
            backend_bindings,
            '{tables}',
            (SELECT COALESCE(jsonb_agg(DISTINCT elem), '[]'::jsonb)
             FROM (
               SELECT jsonb_array_elements_text(backend_bindings->'tables') AS elem
               FROM public.feature_catalog
               WHERE feature_key = rec.target_feature
               UNION ALL
               SELECT name FROM _b2f_module_map WHERE target_feature = rec.target_feature AND kind = 'table'
             ) u)
          )
      END,
      updated_at = now()
    WHERE feature_key = rec.target_feature;
  END LOOP;

  UPDATE public.feature_catalog
  SET backend_bindings = jsonb_build_object(
        'rpcs', COALESCE((SELECT jsonb_agg(name) FROM _b2f_module_map WHERE kind='rpc' AND target_feature='app_core_enabled'), '[]'::jsonb),
        'tables', COALESCE((SELECT jsonb_agg(name) FROM _b2f_module_map WHERE kind='table' AND target_feature='app_core_enabled'), '[]'::jsonb),
        'rls_verified', true,
        'sync_note', 'Core cross-cutting surface after keyword-based module mapping.'
      ),
      updated_at = now()
  WHERE feature_key = 'app_core_enabled';
END;
$$;

COMMIT;
