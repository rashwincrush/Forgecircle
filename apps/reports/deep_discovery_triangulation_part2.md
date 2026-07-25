# ForgeCircle Deep Database Discovery — Transition Map (Part 2 of 3)
## Current State → Target State per Confluence Plan

**Date:** 2026-07-25

---

## TRANSITION MAP OVERVIEW

For each Confluence plan epic (P0-P8), this map shows:
- **Current State** (verified via live DB queries)
- **Target State** (per Confluence plan)
- **Delta** (what remains to be done)
- **Status** (DONE / PARTIAL / NOT STARTED / STALE)

---

## P0 — Security & Tenant Isolation Foundation

### P0.1 — Tenant ID Rollout
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| Tables with tenant_id | ~190 of 246 | All tenant-scoped tables | ~53 Tier 4 tables correctly lack tenant_id | **DONE** |
| tenant_id NOT NULL | Verified via migration `phase_1b_tier1_tenant_id_not_null` | All tenant-scoped tables NOT NULL | Done for Tier 1 | **DONE** |
| tenant_id indexes | 193 indexes | All tenant-scoped tables indexed | Done | **DONE** |
| tenant_id default | `current_tenant_id()` on profiles | Per-table appropriate default | Done | **DONE** |

**Verdict:** P0.1 is DONE. The Confluence plan's assumption that tenant_id rollout hasn't happened is STALE.

### P0.2 — RLS Enablement
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| RLS enabled tables | 246/246 | All tables | Done | **DONE** |
| Tables with policies | 246/246 | All tables | Done | **DONE** |
| Total policies | 960 | Comprehensive coverage | Done | **DONE** |
| Health check | All 10 PASS | All PASS | Done | **DONE** |

**Verdict:** P0.2 is DONE. RLS is fully rolled out and healthy.

### P0.3 — Security Hardening (NEW FINDINGS)
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `create_institution()` | BROKEN (inserts into non-existent status column) | Working with rate limiting + approval | Fix broken function + add rate limiting | **NOT STARTED** (new bug) |
| `is_admin_or_super_admin_or_service()` | Returns true when JWT missing | Returns false when JWT missing | Fix privilege escalation | **NOT STARTED** (new bug) |
| `tenants_select_own_or_default` | Hardcoded default tenant access | Strict tenant isolation | Remove hardcoded fallback | **PARTIAL** |
| `fc_tenant_visible()` | NULL fallback to default tenant | No NULL fallback | Remove COALESCE fallback | **PARTIAL** |
| SD functions callable by authenticated | 622 | Only authorized functions | Audit and revoke unnecessary grants | **PARTIAL** |
| `security_events` INSERT always true | WITH CHECK (true) | Proper authorization | Fix policy | **NOT STARTED** |

**Verdict:** P0.3 has NEW critical findings not in the original plan. The `create_institution()` bug and `is_admin_or_super_admin_or_service()` privilege escalation are P0 issues that need immediate attention.

---

## P1 — Package & Entitlement System

### P1.1 — Package Catalog
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| Packages | 37 (including multi-currency + language add-ons) | Tiered packages (starter, growth, enterprise) + add-ons | Done + more | **DONE** |
| Package features | 72 mappings | All features mapped to packages | Done | **DONE** |
| `max_users` | In `metadata` JSONB (unread) | In `tenant_seat_pools` table | Create seat pools table + enforcement | **NOT STARTED** |
| Multi-currency | 5 currencies (USD, INR, MYR, SGD, AED) | Per plan | Done + more | **DONE** |

**Verdict:** P1.1 is mostly DONE. The remaining gap is `tenant_seat_pools` for seat enforcement.

### P1.2 — Entitlement Management
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `tenant_entitlements` | Exists with 8 rows | Per plan | Done | **DONE** |
| `assign_tenant_entitlement()` | Exists, requires super_admin | Per plan | Done | **DONE** |
| `get_entitled_features()` | Exists, works | Per plan | Done | **DONE** |
| One base package per tenant | NOT enforced (default tenant has 3) | Enforced | Add constraint + clean up data | **NOT STARTED** |
| `entitlement_status` enum | MISSING (uses text 'active') | Enum type | Optional — text works | **PARTIAL** |
| `convert_trial_to_paid()` | MISSING | Per plan | Create function | **NOT STARTED** |

**Verdict:** P1.2 is mostly DONE. Remaining: enforce one base package, create `convert_trial_to_paid()`.

---

## P2 — Feature Flag & Catalog System

### P2.1 — Feature Flags
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `feature_flags` | 70 flags | All features flagged | Done | **DONE** |
| `tenant_feature_flags` | Exists, 0 rows | Per-tenant overrides | Table exists, no data | **DONE** (table exists) |
| `require_feature_flag()` | Exists | Per plan | Done | **DONE** |

**Verdict:** P2.1 is DONE.

### P2.2 — Feature Catalog
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `feature_catalog` | 30 entries (18 ready + 12 planned) | All features cataloged | Done | **DONE** |
| Manifest sync | Only 1 of 16 modules synced | All modules synced | Run sync for 15 modules | **PARTIAL** |
| `feature_dependencies` | 41 rows (all "recommends") | Includes "requires" | Add hard dependencies | **PARTIAL** |
| `feature_role_permissions` | 105 rows across 6 roles | All roles mapped | Done | **DONE** |
| `feature_readiness` enum | MISSING (uses text) | Enum type | Optional | **PARTIAL** |

**Verdict:** P2.2 is mostly DONE. Remaining: sync 15 module manifests, add hard dependencies.

### P2.3 — Feature Access Enforcement
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `can_access_feature()` | Exists, comprehensive | Per plan | Done | **DONE** |
| Used in RLS policies | 0 policies | Enforced at RLS level | Wire into RLS | **NOT STARTED** |
| `feature_access_audit` | Exists, 0 rows | Audited | Table exists, no data (function not called?) | **PARTIAL** |

**Verdict:** P2.3 is PARTIAL. The function exists but is NOT enforced at the RLS level. This is a significant gap.

---

## P3 — Persona & Role Architecture

### P3.1 — Role Enum Cleanup
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `app_role_enum` | 7 values (6 active + 1 deprecated) | Clean enum | Remove `_deprecated_mentor` | **PARTIAL** |
| Legacy columns on profiles | `is_mentor`, `is_employer`, `is_admin`, `primary_role`, `account_type` | Removed or documented | Complete migration | **PARTIAL** |
| Frontend role enum | Matches DB (6 values) | Per plan | Done | **DONE** |

**Verdict:** P3.1 is PARTIAL. Legacy columns still exist, deprecated role not removed.

### P3.2 — New Role Architecture
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `platform_owner` role | NOT in DB enum | In enum + functions | Create | **NOT STARTED** |
| `implementation_officer` role | NOT in DB enum | In enum + functions | Create | **NOT STARTED** |
| `institute_owner` role | NOT in DB enum | In enum + functions | Create | **NOT STARTED** |
| `is_platform_owner()` | MISSING | Per plan | Create | **NOT STARTED** |
| `is_implementation_officer()` | MISSING | Per plan | Create | **NOT STARTED** |
| `is_institute_owner()` | MISSING | Per plan | Create | **NOT STARTED** |
| `derive_legacy_role()` | MISSING | Per plan | Create | **NOT STARTED** |
| `platform_memberships` table | MISSING | Per plan | Create | **NOT STARTED** |
| `tenant_role` enum | MISSING (uses text) | Enum type | Create | **NOT STARTED** |
| `module_scope` on tenant_memberships | MISSING | JSONB array | Add column | **NOT STARTED** |

**Verdict:** P3.2 is NOT STARTED. This is the largest remaining block of work. The V2 blueprint has the design but it hasn't been migrated to the live DB.

---

## P4 — Tenant Lifecycle & Onboarding

### P4.1 — Tenant Status Lifecycle
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `tenants.status` column | MISSING (uses `is_active` boolean) | `tenant_status` enum | Add column + enum | **NOT STARTED** |
| `tenant_status` enum | MISSING | trial, active, suspended, churned | Create enum | **NOT STARTED** |
| `advance_onboarding_step()` | MISSING | Per plan | Create | **NOT STARTED** |
| `onboarding_sessions` table | MISSING | Per plan | Create | **NOT STARTED** |
| `pending_institution_requests` | MISSING | Per plan | Create | **NOT STARTED** |
| Onboarding columns on profiles | `onboarding_completed_at`, `onboarding_skipped`, `onboarding_version` | Per plan | Done | **DONE** |

**Verdict:** P4.1 is PARTIAL. Onboarding tracking columns exist on profiles, but the structured lifecycle (status enum, onboarding_sessions, pending_institution_requests) is NOT STARTED.

### P4.2 — Self-Serve Institution Creation
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `create_institution()` | BROKEN (status column bug) | Working with rate limiting + approval | Fix bug + add hardening | **NOT STARTED** (broken) |
| Rate limiting | MISSING | Per plan | Add | **NOT STARTED** |
| Approval queue | MISSING (`pending_institution_requests`) | Per plan | Create table + flow | **NOT STARTED** |
| `create_tenant_invitation()` | Works, has rate limiting | Per plan | Done | **DONE** |

**Verdict:** P4.2 is NOT STARTED (broken). The `create_institution()` function must be fixed first.

---

## P5 — Module Template System

### P5.1 — Template Packs
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `template_packs` | 6 packs, ALL published | Per plan | Done | **DONE** |
| `module_templates` | 10 templates (generic=6, engineering=2, management=1, medical=1, law=0, marine=0) | All disciplines populated | Populate law, marine, expand others | **PARTIAL** |
| `template_pack_items` | Exists | Per plan | Done | **DONE** |

**Verdict:** P5.1 is PARTIAL. Packs are published but module_templates are thin for non-generic disciplines.

---

## P6 — Tenant Customization & Branding

### P6.1 — Branding
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `tenant_customizations` | Exists, 2 rows (default tenant branding) | Per plan | Done | **DONE** |
| Branding values | `primary_color: #0D9488`, `sidebar_background: #111b2e` | Matches Penpot template | Done | **DONE** |

**Verdict:** P6.1 is DONE.

---

## P7 — Multi-Tenant Infrastructure

### P7a — Tenant Resolution
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `current_tenant_id()` | Exists, checks `multi_tenant_enabled` flag | Per plan | Done | **DONE** |
| `multi_tenant_enabled` | `true` | Per plan | Done | **DONE** |
| `set_tenant_id()` | MISSING | Per plan | Create | **NOT STARTED** |
| Domain-based resolution | `tenants.domain` column exists | Per plan | Done | **DONE** |

**Verdict:** P7a is mostly DONE. Missing `set_tenant_id()` function.

### P7b — Tenant-Scoped RLS
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| Tenant-scoped RLS | 491 policies use tenant_id | Per plan | Done | **DONE** |
| `fc_tenant_visible()` | Exists (with NULL fallback issue) | Per plan | Fix NULL fallback | **PARTIAL** |
| Cross-tenant leak prevention | Addressed via 30+ migrations (chunk1-chunk29) | Per plan | Done | **DONE** |

**Verdict:** P7b is mostly DONE. The `fc_tenant_visible()` NULL fallback needs fixing.

### P7c — Employer Tenant Links
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `employer_tenant_links` | MISSING | Per plan | Create | **NOT STARTED** |
| Multi-tenant employer support | Not available | Per plan | Create | **NOT STARTED** |

**Verdict:** P7c is NOT STARTED.

### P7d — Multi-Tenant Mode Toggle
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `multi_tenant_enabled` flag | `true` | Per plan | Done | **DONE** |

**Verdict:** P7d is DONE. The flag is already enabled.

---

## P8 — Platform Administration

### P8.1 — Platform Membership
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `platform_memberships` | MISSING | Per plan | Create | **NOT STARTED** |
| `platform_permission_bundles` | MISSING | Per plan | Create | **NOT STARTED** |
| `is_platform_admin()` | Exists (checks super_admin) | Checks platform_memberships | Update function | **PARTIAL** |
| `authorize()` | MISSING | Centralized authorization | Create | **NOT STARTED** |
| `get_my_permissions()` | MISSING | Per plan | Create | **NOT STARTED** |

**Verdict:** P8.1 is NOT STARTED. The centralized authorization function and platform membership tables are missing.

### P8.2 — Permission Catalog
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `permission_catalog` | MISSING | Per plan | Create | **NOT STARTED** |
| `role_catalog` | MISSING | Per plan | Create | **NOT STARTED** |
| `permissions` table | Exists (16 rows) | Per plan | Done | **DONE** |
| `roles` table | Exists (12 rows) | Per plan | Done | **DONE** |
| `role_permissions` | Exists (53 rows) | Per plan | Done | **DONE** |
| `user_roles` | Exists (6 rows) | Per plan | Done | **DONE** |

**Verdict:** P8.2 is PARTIAL. The basic RBAC tables exist but the catalog tables (permission_catalog, role_catalog) are missing.

### P8.3 — Support Access
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `support_access_sessions` | MISSING | Per plan | Create | **NOT STARTED** |
| Scoped tenant access for support | Not available | Per plan | Create | **NOT STARTED** |

**Verdict:** P8.3 is NOT STARTED.

### P8.4 — Seat Management
| Aspect | Current | Target | Delta | Status |
|--------|---------|--------|-------|--------|
| `tenant_seat_pools` | MISSING | Per plan | Create | **NOT STARTED** |
| `user_module_restrictions` | MISSING | Per plan | Create | **NOT STARTED** |
| `max_users` enforcement | In metadata JSONB (unread) | Enforced via seat pools | Create + enforce | **NOT STARTED** |

**Verdict:** P8.4 is NOT STARTED.

---

## SUMMARY: EPIC STATUS

| Epic | Status | Remaining Work |
|------|--------|----------------|
| P0 — Security & Isolation | **PARTIAL** (new findings) | Fix create_institution bug, fix privilege escalation, audit 622 SD functions |
| P1 — Package & Entitlement | **MOSTLY DONE** | Enforce one base package, create tenant_seat_pools, convert_trial_to_paid |
| P2 — Feature Flag & Catalog | **MOSTLY DONE** | Sync 15 module manifests, add hard dependencies, wire can_access_feature into RLS |
| P3 — Persona & Role Architecture | **PARTIAL** | Complete legacy column cleanup, implement new roles (platform_owner, etc.) |
| P4 — Tenant Lifecycle | **PARTIAL** | Add tenant_status enum, create onboarding_sessions, fix create_institution |
| P5 — Module Templates | **PARTIAL** | Populate module_templates for law, marine, expand others |
| P6 — Tenant Customization | **DONE** | None |
| P7 — Multi-Tenant Infra | **MOSTLY DONE** | Create set_tenant_id, fix fc_tenant_visible NULL fallback, create employer_tenant_links |
| P8 — Platform Administration | **NOT STARTED** | Create platform_memberships, permission_catalog, role_catalog, support_access_sessions, authorize() |

---

## DATA VOLUMES (Current State)

| Table | Rows | Notes |
|-------|------|-------|
| profiles | 87 | 6 role types |
| tenants | 2 | default + test-tenant-b |
| tenant_memberships | 87 | 7 role values |
| events | 36 | |
| groups | 230 | |
| jobs | 298 | |
| tenant_entitlements | 8 | Default tenant has 3 base packages (issue) |
| packages | 37 | Multi-currency + language add-ons |
| package_features | 72 | |
| feature_catalog | 30 | 18 ready + 12 planned |
| template_packs | 6 | All published |
| module_templates | 10 | Thin for non-generic |
| roles | 12 | Mix of legacy + module-scoped |
| role_permissions | 53 | |
| user_roles | 6 | |
| permissions | 16 | |
| feature_role_permissions | 105 | 6 roles |
| feature_dependencies | 41 | All "recommends" |
| feature_flags | 70 | |
| tenant_feature_flags | 0 | Table exists, no overrides |
| tenant_invitations | 0 | Table exists, no invitations |
| tenant_customizations | 2 | Default tenant branding |
| feature_access_audit | 0 | can_access_feature not called? |

---

*End of Part 2. See Part 3 for the Jira issue mapping (CIRCLE-722 to CIRCLE-814).*
