SELECT
  cs.skill_key, cs.skill_name, cs.skill_description,
  cs.skill_category, cs.is_required, cs.is_missing,
  c.council_key
FROM founder_operating_system_library_v1.council_skills cs
JOIN founder_operating_system_library_v1.councils c ON cs.council_id = c.id
WHERE c.is_active = true
  AND (
    c.council_key ILIKE '%admin%'
    OR c.council_key ILIKE '%ui%'
    OR c.council_key ILIKE '%ux%'
    OR c.council_key ILIKE '%role%'
    OR c.council_key ILIKE '%error%'
    OR c.council_key ILIKE '%lifecycle%'
  )
ORDER BY c.council_key, cs.skill_category, cs.skill_name
LIMIT 200;
