# Role Mapping Matrix — Legacy to Canonical

**Generated:** 2026-07-26
**Purpose:** Explicit mapping from every current/legacy role label to its canonical target in the SSOT schema. No unknown role defaults to a privileged role.

## 1. Enum inventory (verified live)

### `app_role_enum` (on `profiles.role` — to be retired from authorization)
| Value | Status |
|---|---|
| `alumni` | Active — 6 actively assigned |
| `employer` | Active |
| `admin` | Active |
| `super_admin` | Active |
| `student` | Active |
| `_deprecated_mentor` | Deprecated marker — not assignable |
| `placement_officer` | Active |

### `platform_role_enum` (on `platform_memberships.platform_role`)
| Value | Status |
|---|---|
| `platform_owner` | Active — 11 users |
| `platform_admin` | Active — 11 users |
| `implementation_officer` | Active — 0 users |

### `tenant_role_enum` (on `tenant_memberships.tenant_role`)
| Value | Status |
|---|---|
| `institute_owner` | Canonical — 0 users currently (needs assignment) |
| `super_admin` | Active — 11 users (repositioned as tenant admin) |
| `admin` | Active — 11 users |
| `moderator` | Canonical — 0 users |
| `staff` | Canonical — 0 users |
| `placement_officer` | Active — 9 users |
| `faculty` | Canonical — 0 users |
| `student` | Active — 9 users |
| `alumni` | Active — 9 users |
| `employer` | Active — 11 users |
| `recruiter` | Canonical — 0 users |
| `mentor` | Canonical — 0 users |
| `viewer` | Active — 18 users (includes 16 mismatched — see reconciliation) |

### `group_member_role_enum` (on `group_memberships.role` — dead table, 0 rows)
| Value | Status |
|---|---|
| `owner` | Dead (table has 0 rows) |
| `admin` | Dead |
| `member` | Dead |

### `profile_approval_status` (on `profiles.approval_status`)
| Value | Status |
|---|---|
| `pending` | Active |
| `approved` | Active |
| `rejected` | Active |

## 2. Legacy-to-canonical mapping

| Legacy label | Source | Canonical target | Target type | Notes |
|---|---|---|---|---|
| `super_admin` | `profiles.role` / `app_role_enum` | `tenant_role_enum: super_admin` | Tenant role | **Repositioned as tenant admin under `institute_owner`**. Not a platform role. |
| `admin` | `profiles.role` / `app_role_enum` | `tenant_role_enum: admin` | Tenant role | Day-to-day tenant operations |
| `placement_officer` | `profiles.role` / `app_role_enum` | `tenant_role_enum: placement_officer` | Tenant role | Placement-specific operations |
| `student` | `profiles.role` / `app_role_enum` | `tenant_role_enum: student` | Tenant role | |
| `alumni` | `profiles.role` / `app_role_enum` | `tenant_role_enum: alumni` | Tenant role | |
| `employer` | `profiles.role` / `app_role_enum` | `tenant_role_enum: employer` | Tenant role | |
| `_deprecated_mentor` | `app_role_enum` | **RETIRE** | N/A | Deprecated marker, not assignable. Remove from enum. |
| `platform_owner` | `platform_role_enum` | `platform_role_enum: platform_owner` | Platform role | Top of platform |
| `platform_admin` | `platform_role_enum` | `platform_role_enum: platform_admin` | Platform role | |
| `implementation_officer` | `platform_role_enum` | `platform_role_enum: implementation_officer` | Platform role | |
| `institute_owner` | `tenant_role_enum` | `tenant_role_enum: institute_owner` | Tenant role | **Top of tenant — must be assigned to institution owners** |
| `moderator` | `tenant_role_enum` | `tenant_role_enum: moderator` | Tenant role | |
| `staff` | `tenant_role_enum` | `tenant_role_enum: staff` | Tenant role | |
| `faculty` | `tenant_role_enum` | `tenant_role_enum: faculty` | Tenant role | |
| `recruiter` | `tenant_role_enum` | `tenant_role_enum: recruiter` | Tenant role | Currently UI-only (rejected by `add_company_team_member`) — must be enabled |
| `mentor` | `tenant_role_enum` | `tenant_role_enum: mentor` | Tenant role | |
| `viewer` | `tenant_role_enum` | `tenant_role_enum: viewer` | Tenant role | Lowest tenant role |
| `persona` (text on profiles) | `profiles.persona` | **Non-authoritative UX label only** | Profile field | May remain for UX/profile classification. Must NOT be used for authorization. |
| `is_admin` (boolean on profiles) | `profiles.is_admin` | **RETIRE from authorization** | N/A | May remain as a cached display flag if needed, but must NOT be used in any RLS/function/route guard. |

## 3. `tenant_memberships.role` (text) → `tenant_memberships.tenant_role` (enum) collapse

The `tenant_memberships` table has TWO role columns:
- `role` (text) — legacy, read by 1 RLS policy (`tenant_seat_pools_admin_update`)
- `tenant_role` (`tenant_role_enum`) — canonical, read by all V2 helper functions

**Decision:** `tenant_role` (enum) is canonical. `role` (text) must be dropped after the 1 policy is rewritten.

| `tenant_memberships.role` (text, legacy) | `tenant_memberships.tenant_role` (enum, canonical) |
|---|---|
| `admin` | `admin` |
| `super_admin` | `super_admin` |
| `member` | `viewer` (closest canonical equivalent) |
| `placement_officer` | `placement_officer` |
| `student` | `student` |
| `alumni` | `alumni` |
| `employer` | `employer` |

## 4. Unknown role handling

Any role value not in the mapping above must:
1. Land in the migration exception queue
2. Fail the release gate
3. Be manually adjudicated by Ashwin
4. NOT default to any privileged role

## 5. `super_admin` repositioning (Ashwin's directive)

**Current state:** `super_admin` is the top role in the single-tenant era. It has most institution-handling features.

**Target state:** `super_admin` becomes the **tenant admin**, sitting below `institute_owner`:
- `institute_owner` = top of tenant (owns the institution, controls everything, can assign `super_admin`)
- `super_admin` = tenant admin (day-to-day institution operations, cannot assign `institute_owner`)
- `admin` = limited tenant admin (subset of `super_admin` capabilities)

**Platform-level capabilities currently on `super_admin` that must move to `platform_owner`/`platform_admin`:**
- Package management (create, edit, feature mapping)
- Tenant entitlement assignment
- Platform user management
- Feature coverage console
- Support queue (cross-tenant)
- Founder QA Cockpit
- `add_tenant_member()` guard
- `request_super_admin_change()` / `approve_super_admin_change()`
- Cross-tenant operations

**The 11 current `super_admin` users are also `platform_owner` (dual-hatted).** They need a product decision:
- Option A: Keep as `platform_owner` + give `institute_owner` on their tenant
- Option B: Keep as `platform_owner` + `super_admin` (tenant admin)
- Option C: Split — some become `platform_owner` only, some become `institute_owner`
