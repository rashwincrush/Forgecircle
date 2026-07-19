# ForgeCircle V2 Table Disposition Map Index

**Generated:** 2026-07-19
**Source:** ForgeCircle live public schema (222 tables) via `pg_tables`
**Blueprint inputs:** `ALL_BLUEPRINTS.md`, `000_bootstrap_core.sql`, `008_module_notifications.sql`

## Disposition summary

| Disposition | Count |
|---|---|
| migrate | 139 |
| merge | 56 |
| archive | 15 |
| drop | 10 |
| compatibility view | 2 |
| **Total** | **222** |

## Part files

| Part | Domains | Tables | File |
|---|---|---|---|
| Part 1 | Identity/Admin, Alumni Directory, Groups/Community | 80 | [TABLE_DISPOSITION_MAP_part1.md](TABLE_DISPOSITION_MAP_part1.md) |
| Part 2 | Events, Jobs/Placements, Mentorship, Messaging | 50 | [TABLE_DISPOSITION_MAP_part2.md](TABLE_DISPOSITION_MAP_part2.md) |
| Part 3 | Notifications, Imports, Audit/Support, Global Catalogs | 92 | [TABLE_DISPOSITION_MAP_part3.md](TABLE_DISPOSITION_MAP_part3.md) |

## Notes

- Dispositions follow the V2 blueprint domains and canonical tables (tenants, profiles, platform/tenant_memberships, audit_events, module_catalog, tenant_module_entitlements, support_access_sessions, notifications, etc.).
- "merge" means current rows are folded into a canonical V2 table; a compatibility view may be retained during transition where noted.
- "drop" was used only for clearly duplicate, staging, mock, or unused tables (empty or stated legacy).
- "archive" keeps historical data but off the active V2 read/write path.
- No DDL/DML was run against the live database; this is a planning artifact only.