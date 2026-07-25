# Phase 0B — Per-Tenant Institutional Ownership Matrix

**Generated:** 2026-07-26 (live DB)
**Purpose:** Per Ashwin's Decision 1: review each `platform_owner` user per-tenant to determine where they should receive `institute_owner`. Do NOT auto-assign `institute_owner` to all `platform_owner` users.

## Platform role holders

- **platform_owner:** 11 users
- **platform_admin:** 11 users
- **Total:** 22 users

## Tenants

- `00000000-0000-0000-0000-000000000001` — Alumni Network
- `00000000-0000-0000-0000-000000000002` — Test Tenant B

## Per-user per-tenant ownership review matrix

**Decision needed for each cell:** Should this user receive `institute_owner` on this tenant? (Y/N/Pending)

| # | Email | Platform role | Tenant 1 (Alumni Network) | Tenant 2 (Test Tenant B) | Notes |
|---|---|---|---|---|---|
| 1 | `ad1.test@forgecircle.in` | `platform_admin` | admin (member) | None (NOT member) |  |
| 2 | `ad2.test@forgecircle.in` | `platform_admin` | admin (member) | None (NOT member) |  |
| 3 | `connect@forgeash.in` | `platform_admin` | admin (member) | None (NOT member) |  |
| 4 | `gate2.admin.b@test-tenant-b.local` | `platform_admin` | None (NOT member) | admin (member) |  |
| 5 | `kavita.menon@forgecircle.edu` | `platform_admin` | admin (member) | None (NOT member) |  |
| 6 | `pooja.chauhan@forgecircle.edu` | `platform_admin` | admin (member) | None (NOT member) |  |
| 7 | `ramesh.bhat@forgecircle.edu` | `platform_admin` | admin (member) | None (NOT member) |  |
| 8 | `rashwin.kumar0120@gmail.com` | `platform_admin` | admin (member) | None (NOT member) |  |
| 9 | `sanjay.desai@forgecircle.edu` | `platform_admin` | admin (member) | None (NOT member) |  |
| 10 | `test+admin@forgecircle.dev` | `platform_admin` | admin (member) | None (NOT member) |  |
| 11 | `vivek.tiwari@forgecircle.edu` | `platform_admin` | admin (member) | None (NOT member) |  |
| 12 | `ashwin.r@forgecircle.edu` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 13 | `ashwinproject2024@gmail.com` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 14 | `ashwinproject2024@gmail.com.old` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 15 | `gate2.superadmin.b@test-tenant-b.local` | `platform_owner` | None (NOT member) | super_admin (member) | currently super_admin on T2 |
| 16 | `krishna.m@forgecircle.edu` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 17 | `narayan.i@forgecircle.edu` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 18 | `sa1.test@forgecircle.in` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 19 | `sa2.test@forgecircle.in` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 20 | `shobha.d@forgecircle.edu` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 21 | `test+superadmin@forgecircle.dev` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |
| 22 | `uma.k@forgecircle.edu` | `platform_owner` | super_admin (member) | None (NOT member) | currently super_admin on T1 |

## Ashwin's decisions needed

For each `platform_owner` user above, decide:
1. Should they receive `institute_owner` on Tenant 1 (Alumni Network)?
2. Should they receive `institute_owner` on Tenant 2 (Test Tenant B)?

**Recommendation framework:**
- `ashwin.r@forgecircle.edu` — likely YES on both (founder)
- `ashwinproject2024@gmail.com` — likely YES on both (founder)
- `ashwinproject2024@gmail.com.old` — likely NO (old email, may be deprecated)
- `krishna.m@forgecircle.edu` — needs Ashwin's input (team member?)
- `narayan.i@forgecircle.edu` — needs Ashwin's input
- `shobha.d@forgecircle.edu` — needs Ashwin's input
- `uma.k@forgecircle.edu` — needs Ashwin's input
- `sa1.test@forgecircle.in` — likely NO (test account)
- `sa2.test@forgecircle.in` — likely NO (test account)
- `gate2.superadmin.b@test-tenant-b.local` — likely NO (test account)
- `test+superadmin@forgecircle.dev` — likely NO (test account)

**For `platform_admin` users:** These should NOT receive `institute_owner`. They are platform-level administrators, not tenant owners. Their tenant role should remain `admin` (tenant_admin) or be set to a non-owner role.
