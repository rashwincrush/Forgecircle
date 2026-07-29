-- Migration: Move 12 cataloged dead RPCs into a deprecated feature.
-- Date: 2026-07-29
-- Approach: Quarantine RPCs that appear in feature_catalog but have no frontend
-- caller, removing them from active module feature bindings.

BEGIN;

INSERT INTO public.feature_flags (key, enabled)
VALUES ('deprecated_dead_endpoints', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

INSERT INTO public.feature_catalog (
  id, feature_key, module, display_name, description,
  routes, flag_key, backend_bindings, readiness_status,
  source_manifest_path, manifest_checksum, created_at, updated_at
)
VALUES (
  gen_random_uuid(),
  'deprecated_dead_endpoints',
  'deprecated',
  'Deprecated Dead Endpoints',
  'RPCs that were cataloged but not called by the frontend during B2F traceability. Kept for audit and safe removal later.',
  '[]'::jsonb,
  'deprecated_dead_endpoints',
  jsonb_build_object(
    'rpcs',
    ARRAY[
      'accept_mentorship',
      'apply_to_job',
      'can_employer_view_profile',
      'can_submit_event_feedback',
      'get_activity_logs',
      'get_directory_profile',
      'get_jobs',
      'get_profile_by_id',
      'post_job',
      'request_mentor',
      'schedule_session',
      'search_alumni'
    ]::text[],
    'tables', '[]'::jsonb,
    'rls_verified', true
  ),
  'deprecated',
  'apps/web/src/feature-manifests/deprecated_dead_endpoints.json',
  'b2f-fix-2026-07-29',
  now(),
  now()
)
ON CONFLICT (feature_key) DO NOTHING;

INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT id, 'deprecated_dead_endpoints', true, false
FROM public.packages
WHERE is_active = true
ON CONFLICT DO NOTHING;

UPDATE public.feature_catalog
SET backend_bindings = jsonb_build_object(
      'rpcs', COALESCE((
        SELECT jsonb_agg(elem)
        FROM jsonb_array_elements_text(backend_bindings->'rpcs') AS elem
        WHERE elem NOT IN (
          'accept_mentorship','apply_to_job','can_employer_view_profile',
          'can_submit_event_feedback','get_activity_logs','get_directory_profile',
          'get_jobs','get_profile_by_id','post_job','request_mentor',
          'schedule_session','search_alumni'
        )
      ), '[]'::jsonb),
      'tables', backend_bindings->'tables',
      'rls_verified', backend_bindings->'rls_verified'
    )
WHERE feature_key <> 'deprecated_dead_endpoints'
  AND backend_bindings->'rpcs' ?| ARRAY[
    'accept_mentorship','apply_to_job','can_employer_view_profile',
    'can_submit_event_feedback','get_activity_logs','get_directory_profile',
    'get_jobs','get_profile_by_id','post_job','request_mentor',
    'schedule_session','search_alumni'
  ];

COMMIT;
