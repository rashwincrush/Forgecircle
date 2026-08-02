SELECT
  c.id, c.council_key, c.name, c.description,
  c.status, c.decision_type, c.trigger_condition,
  c.activation_rule, c.scope, c.priority,
  c.is_active, c.is_canonical,
  cm.member_role, cm.responsibility, cm.is_required,
  cm.is_final_decision_maker, cm.display_order,
  p.persona_key AS member_persona_key,
  p.canonical_name AS member_persona_name,
  cms.seat_type, cms.seat_reason, cms.skill_focus,
  cms.is_core_voice, cms.is_duplicate_voice, cms.is_context_only
FROM founder_operating_system_library_v1.councils c
LEFT JOIN founder_operating_system_library_v1.council_members cm ON c.id = cm.council_id
LEFT JOIN founder_operating_system_library_v1.personas p ON cm.persona_id = p.id
LEFT JOIN founder_operating_system_library_v1.council_member_seats cms ON c.id = cms.council_id AND cm.id = cms.council_member_id
WHERE c.is_active = true
  AND c.status IN ('canonical', 'active', 'approved')
  AND (
    c.council_key ILIKE '%admin%'
    OR c.name ILIKE '%admin%'
    OR c.trigger_condition ILIKE '%admin%'
    OR c.council_key ILIKE '%ui%'
    OR c.name ILIKE '%ui%'
    OR c.council_key ILIKE '%ux%'
    OR c.name ILIKE '%ux%'
    OR c.council_key ILIKE '%role%'
    OR c.name ILIKE '%role%'
    OR c.council_key ILIKE '%error%'
    OR c.name ILIKE '%error%'
    OR c.council_key ILIKE '%lifecycle%'
    OR c.name ILIKE '%lifecycle%'
  )
ORDER BY c.priority, c.name, cm.display_order
LIMIT 120;
