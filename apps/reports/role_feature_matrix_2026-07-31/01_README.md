# ForgeCircle Role x Module / Feature Matrix

**Generated:** 2026-07-31T17:22:54.801388Z

## Scope

This matrix maps the 13 canonical ForgeCircle roles to the product modules, sub-modules (sidebar items), and feature-catalog sub-features (routes, RPCs, tables).

## Sources

- `supabase/seed.sql` (permission + role catalog)
- `supabase/migrations/20260731_100000_v1_add_missing_platform_roles.sql`
- `supabase/migrations_legacy_archived/20260802_000001_v1_add_platform_support_role.sql`
- `supabase/migrations/20260730_413600_v1_platform_settings_permission.sql`
- `apps/web/src/navigation/sidebarNav.js`
- `apps/web/src/utils/capabilityAdapter.js` and `legacyPermissionAdapter.js`
- `apps/reports/b2f-traceability-2026-07-29-feature-catalog.json`

## Assumptions

- All feature flags are enabled (tenant package = `complete_campus`).
- Tier gating is disabled (`TIER_GATES = {}`).
- Users hold a single active role (no cross-layer tenant+platform membership).
- The matrix reflects the **committed canonical source**, not a live database.

## Files

- `02_role_module_summary.md` — compact role x module access-level table.
- `03_role_detailed_breakdown.md` — per-role module and sub-module list.
- `04_cross_functional_matrix.md` — cross-functional capabilities per role.
- `role_feature_matrix.json` — machine-readable full matrix.
- `role_feature_matrix.csv` — flattened role/module/sub-module rows.
- `demo-walkthroughs/` — **one module per file, per role**, following the Live UI/UX Playbook (login, env checks, UI/UX inspection, console-error checkpoints, feature-catalog sub-features, gaps, logout).

## Access Level Legend

- **Full** — create / manage / admin access.
- **Read** — view / list / consume access.
- **Partial** — some sub-features only.
- **None** — not visible/accessible.

## Known Canonical Source Gaps

- platform_owner platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- platform_admin platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- customer_success_manager platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- account_manager platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- implementation_officer platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- platform_support platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- student seed lacks `notifications.access`; notifications nav may be hidden.
- alumni seed lacks `notifications.access`; notifications nav may be hidden.
- employer seed lacks `notifications.access`; notifications nav may be hidden.
- placement_officer seed lacks `jobs.manage` (test expectation).
- admin seed lacks `mentorship.request`; mentorship nav may be hidden.
- tenant_admin seed lacks `mentorship.request`; mentorship nav may be hidden.
- institute_owner seed lacks `placement_drives.manage`; placement module sidebar may be empty.
- institute_owner seed lacks `mentorship.request`; mentorship nav may be hidden.
- institute_owner seed lacks `notifications.access`; notifications nav may be hidden.
- No canonical role is currently granted `data.*` upload/download/export/import permissions.

