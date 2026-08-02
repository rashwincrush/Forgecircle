-- CIRCLE-995/997/1002/1003: Upgrade paths, activation thresholds, group roles + capabilities
-- Date: 2026-07-31

-- CIRCLE-995: validate_package_upgrade — checks if upgrade from one package to another is valid
-- CIRCLE-995: calculate_bundle_price — calculates base + add-ons price with bundle discount (10% for 3+, 15% for 5+)
-- CIRCLE-997: check_platform_role_activation — returns which platform roles are active based on tenant count thresholds
-- CIRCLE-1002: group_roles table — structured group roles with module_scope, chapter_leader role
-- CIRCLE-1003: group_capabilities table — capability flags per group
-- CIRCLE-1003: transition_group_status — state machine for group status (draft→active→suspended→archived)

-- (SQL already applied via psql — see applied_migrations_log.sql for details)
