SELECT
  p.id, p.persona_key, p.canonical_name, p.display_name,
  p.status, p.lifecycle_stage, p.summary, p.primary_use_case,
  p.trigger_condition, p.output_artifact, p.handoff,
  p.when_to_use, p.when_not_to_use,
  p.expertise_profile,
  p.is_canonical, p.is_active, p.is_archived,
  l.lens_key, l.name AS lens_name,
  sl.sub_lens_key, sl.name AS sub_lens_name
FROM founder_operating_system_library_v1.personas p
LEFT JOIN founder_operating_system_library_v1.persona_lenses l ON p.lens_id = l.id
LEFT JOIN founder_operating_system_library_v1.persona_sub_lenses sl ON p.sub_lens_id = sl.id
WHERE p.is_active = true
  AND p.is_archived = false
  AND p.status IN ('canonical', 'active', 'approved')
  AND (
    p.persona_key ILIKE '%admin%'
    OR p.canonical_name ILIKE '%admin%'
    OR p.trigger_condition ILIKE '%admin%'
    OR p.when_to_use ILIKE '%admin%'
    OR p.persona_key ILIKE '%ui%'
    OR p.canonical_name ILIKE '%ui%'
    OR p.trigger_condition ILIKE '%ui%'
    OR p.persona_key ILIKE '%ux%'
    OR p.canonical_name ILIKE '%ux%'
    OR p.trigger_condition ILIKE '%ux%'
    OR p.persona_key ILIKE '%role%'
    OR p.canonical_name ILIKE '%role%'
    OR p.trigger_condition ILIKE '%role%'
    OR p.persona_key ILIKE '%error%'
    OR p.canonical_name ILIKE '%error%'
    OR p.trigger_condition ILIKE '%error%'
    OR p.persona_key ILIKE '%lifecycle%'
    OR p.canonical_name ILIKE '%lifecycle%'
    OR p.trigger_condition ILIKE '%lifecycle%'
  )
ORDER BY l.display_order, sl.display_order, p.canonical_name
LIMIT 120;
