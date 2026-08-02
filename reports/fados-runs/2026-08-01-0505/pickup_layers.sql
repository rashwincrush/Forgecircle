SELECT
  el.layer_key, el.display_name, el.description,
  el.example_personas, el.example_councils, el.example_skills,
  el.display_order, el.is_active,
  lg.group_key, lg.display_name AS group_name,
  'engineering' AS layer_type
FROM founder_operating_system_library_v1.engineering_layers el
LEFT JOIN founder_operating_system_library_v1.layer_groups lg ON el.layer_group_id = lg.id
WHERE el.is_active = true
UNION ALL
SELECT
  ol.layer_key, ol.display_name, ol.description,
  ol.example_roles, ol.example_councils, ol.example_skills,
  ol.display_order, ol.is_active,
  lg.group_key, lg.display_name AS group_name,
  'operating' AS layer_type
FROM founder_operating_system_library_v1.operating_layers ol
LEFT JOIN founder_operating_system_library_v1.layer_groups lg ON ol.layer_group_id = lg.id
WHERE ol.is_active = true
ORDER BY layer_type, display_order;
