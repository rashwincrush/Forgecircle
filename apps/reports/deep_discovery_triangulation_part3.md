# ForgeCircle Deep Database Discovery — Jira Issue Mapping (Part 3 of 3)
## Findings Mapped to CIRCLE-722 to CIRCLE-814

**Date:** 2026-07-25
**Total issues:** 93 (6 epics, 23 stories, 64 sub-tasks)
**All issues currently in status:** To Do

---

## MAPPING METHODOLOGY

Each issue is mapped to one of these statuses based on live DB verification:
- **DONE** — The work is already complete in the live DB (issue should be closed)
- **PARTIAL** — Some work is done but gaps remain (issue should be re-scoped)
- **NOT STARTED** — The work has not been started (issue is valid as-is)
- **STALE** — The issue's premise is incorrect (issue should be re-written or closed)
- **BLOCKED** — The issue depends on another issue that must be fixed first

---

## EPIC: CIRCLE-722 — P0 create_institution() Lockdown

**Discovery finding:** `create_institution()` is BROKEN — it inserts into a `status` column that doesn't exist on the `tenants` table. This is a P0 bug that must be fixed BEFORE any lockdown work.

### CIRCLE-728 — Story: Lock down create_institution() to platform roles only
**Status: NOT STARTED (but premise needs update)**
- The function exists but is BROKEN (inserts into non-existent `status` column)
- It currently allows any authenticated user to call it (no role check beyond profile existence)
- The lockdown is needed, but the function must be FIXED first
- **Required action:** Fix the `status` column bug AND add `authorize()` check

### CIRCLE-729 — Sub-task: Add authorize() check to create_institution() RPC
**Status: NOT STARTED**
- `authorize()` function does NOT exist (verified via live query)
- Must create `authorize()` before this sub-task can be done

### CIRCLE-730 — Sub-task: Create pending_institution_requests table
**Status: NOT STARTED**
- Table does NOT exist (verified via live query)
- Valid work item

### CIRCLE-731 — Sub-task: Add RLS — only platform roles can approve/reject
**Status: NOT STARTED**
- Depends on CIRCLE-730 (table creation)
- Depends on platform roles existing (CIRCLE-723 epic)
- Valid work item

### CIRCLE-732 — Sub-task: Regression test — alumni/student cannot create active tenant
**Status: NOT STARTED**
- Valid work item, but currently the function is broken so no one can create tenants

### CIRCLE-733 — Sub-task: Regression test — platform_admin CAN create tenant
**Status: NOT STARTED**
- Valid work item

---

## EPIC: CIRCLE-723 — P3 Constituent Personas

**Discovery finding:** profiles already has capability columns (`is_mentor`, `is_employer`, `is_admin`, `primary_role`, `account_type`) coexisting with the `role` enum. The migration to capability model is PARTIAL.

### CIRCLE-734 — Story: Migrate alumni/student/employer/placement_officer to profile/capability model
**Status: PARTIAL**
- `is_mentor`, `is_employer`, `is_admin` columns already exist on profiles
- `primary_role` and `account_type` columns already exist
- The `role` enum still exists and is used in 59 RLS policies
- **Remaining work:** Complete the migration by removing `role` enum usage from RLS policies and frontend

### CIRCLE-735 — Sub-task: Add persona column to profiles (enum: alumni, student, faculty, employer)
**Status: NOT STARTED**
- No `persona` column exists (verified via live query)
- Valid work item

### CIRCLE-736 — Sub-task: Add capability flags (is_mentor, is_recruiter, is_placement_officer)
**Status: PARTIAL**
- `is_mentor` already exists (boolean, default false)
- `is_employer` already exists (could map to is_recruiter)
- `is_placement_officer` does NOT exist (placement_officer is in role enum)
- **Remaining work:** Add `is_recruiter`, `is_placement_officer` columns

### CIRCLE-737 — Sub-task: Backfill persona from existing profiles.role
**Status: NOT STARTED**
- Depends on CIRCLE-735 (persona column)
- Valid work item

### CIRCLE-738 — Story: Add faculty persona (new — not in current enum)
**Status: NOT STARTED**
- `faculty` is NOT in `app_role_enum` or any column
- Valid work item

### CIRCLE-739 — Sub-task: Add 'faculty' to persona values
**Status: NOT STARTED**
- Valid work item

### CIRCLE-740 — Sub-task: Create faculty-specific RLS policies
**Status: NOT STARTED**
- Valid work item

### CIRCLE-741 — Story: Create derive_legacy_role() compatibility view
**Status: NOT STARTED**
- `derive_legacy_role()` function does NOT exist (verified via live query)
- Valid work item

### CIRCLE-742 — Sub-task: Implement derive_legacy_role(uuid) function
**Status: NOT STARTED**
- Valid work item

### CIRCLE-743 — Sub-task: Update profiles.role to use derive_legacy_role() as default
**Status: NOT STARTED**
- Valid work item

### CIRCLE-744 — Story: Migrate mentor from role to capability flag
**Status: PARTIAL**
- `is_mentor` column already exists on profiles
- `_deprecated_mentor` exists in `app_role_enum` but is not used
- `is_available_for_mentorship` column exists
- **Remaining work:** Remove `_deprecated_mentor` from enum, ensure all mentor checks use `is_mentor`

### CIRCLE-745 — Sub-task: Verify is_mentor/is_mentee are profile flags (not roles)
**Status: DONE**
- `is_mentor` is a profile flag (boolean column on profiles)
- `is_available_for_mentorship` is also a profile flag
- **Action:** Mark as Done

### CIRCLE-746 — Sub-task: Remove _deprecated_mentor from app_role_enum usage
**Status: NOT STARTED**
- `_deprecated_mentor` still exists in the enum (verified via live query)
- Valid work item

---

## EPIC: CIRCLE-724 — P6 Template & Self-Serve

**Discovery finding:** ALL 6 template_packs are ALREADY published (`status='published'`, `is_active=true`). The plan's assumption that "only generic is published" is STALE. However, module_templates are thin for non-generic disciplines.

### CIRCLE-747 — Story: Publish 5 draft discipline packs
**Status: STALE (packs already published) / PARTIAL (templates thin)**
- engineering, medical, law, management, marine packs are ALL `status='published'`
- BUT module_templates are thin: generic=6, engineering=2, management=1, medical=1, law=0, marine=0
- **Required action:** Re-scope to "Populate module_templates for 5 discipline packs" (packs are already published)

### CIRCLE-748 — Sub-task: Publish engineering discipline pack with module templates
**Status: PARTIAL**
- Pack is published, but only 2 module templates exist (outcomes, placement)
- **Remaining work:** Add more module templates for engineering

### CIRCLE-749 — Sub-task: Publish medical discipline pack with module templates
**Status: PARTIAL**
- Pack is published, but only 1 module template exists (mentorship)
- **Remaining work:** Add more module templates for medical

### CIRCLE-750 — Sub-task: Publish law discipline pack with module templates
**Status: PARTIAL**
- Pack is published, but 0 module templates exist
- **Remaining work:** Add module templates for law

### CIRCLE-751 — Sub-task: Publish management discipline pack with module templates
**Status: PARTIAL**
- Pack is published, but only 1 module template exists (jobs)
- **Remaining work:** Add more module templates for management

### CIRCLE-752 — Sub-task: Publish marine discipline pack with module templates
**Status: PARTIAL**
- Pack is published, but 0 module templates exist
- **Remaining work:** Add module templates for marine

### CIRCLE-753 — Story: Fix getProfileFieldTemplates() discipline-param bug
**Status: NOT STARTED**
- `profile_field_templates` table exists (verified in tables without tenant_id list)
- Function not verified in live query — needs investigation
- Valid work item

### CIRCLE-754 — Sub-task: Fix getProfileFieldTemplates() to filter by discipline
**Status: NOT STARTED**
- Valid work item

### CIRCLE-755 — Sub-task: Add test — different disciplines return different templates
**Status: NOT STARTED**
- Valid work item

### CIRCLE-756 — Story: Wire template selection into platform onboarding
**Status: NOT STARTED**
- No onboarding orchestrator exists
- Valid work item

### CIRCLE-757 — Sub-task: Add discipline template selection step to onboarding flow
**Status: NOT STARTED**
- Valid work item

### CIRCLE-758 — Sub-task: Apply selected template pack to new tenant
**Status: NOT STARTED**
- Valid work item

### CIRCLE-759 — Story: Add NAC/NIRF config to template packs
**Status: NOT STARTED**
- `template_packs` table does NOT have a `nac_nirf_config` column (verified via column query)
- Valid work item

### CIRCLE-760 — Sub-task: Add nac_nirf_config jsonb to template_packs table
**Status: NOT STARTED**
- Valid work item

### CIRCLE-761 — Sub-task: Seed NAC/NIRF config for each discipline pack
**Status: NOT STARTED**
- Valid work item

---

## EPIC: CIRCLE-725 — P7a Isolated V2 Rehearsal

**Discovery finding:** The V2 blueprint exists in `supabase/schema_blueprints/forgecircle_v2/` with the new role architecture (platform_owner, implementation_officer, institute_owner) and platform_memberships table. This is a rehearsal epic — no DB changes expected yet.

### CIRCLE-762 — Story: Stand up isolated V2 branch/project for migration rehearsal
**Status: NOT STARTED**
- Valid work item (process/infra task)

### CIRCLE-763 — Sub-task: Create isolated Supabase project (or branch) for V2 rehearsal
**Status: NOT STARTED**
- Valid work item

### CIRCLE-764 — Sub-task: Copy current schema to rehearsal project
**Status: NOT STARTED**
- Valid work item

### CIRCLE-765 — Story: Run representative migration rehearsal on copy
**Status: NOT STARTED**
- Valid work item

### CIRCLE-766 — Sub-task: Execute P-1 through P2 on rehearsal copy
**Status: NOT STARTED**
- Valid work item

### CIRCLE-767 — Sub-task: Execute P3 through P7d on rehearsal copy
**Status: NOT STARTED**
- **Note:** P7d (multi_tenant_enabled) is already true in production, so this rehearsal step may be partially moot

### CIRCLE-768 — Sub-task: Produce rehearsal report with timing and issues
**Status: NOT STARTED**
- Valid work item

---

## EPIC: CIRCLE-726 — P7c Two-Tenant Proof + Perf + Rollback Rehearsal

**Discovery finding:** The system already has 2 tenants (default + test-tenant-b) and multi-tenant mode is enabled. Two-tenant tests can be run against the LIVE schema.

### CIRCLE-769 — Story: Build current-schema two-tenant tests FIRST
**Status: NOT STARTED**
- 2 tenants already exist for testing
- Valid work item

### CIRCLE-770 — Sub-task: Create two_tenant_isolation_tests.sql adapted to live schema
**Status: NOT STARTED**
- Valid work item

### CIRCLE-771 — Sub-task: Test cross-tenant SELECT denial on all Tier 1-4 tables
**Status: NOT STARTED**
- Valid work item

### CIRCLE-772 — Sub-task: Test cross-tenant INSERT/UPDATE/DELETE denial
**Status: NOT STARTED**
- Valid work item

### CIRCLE-773 — Story: Performance checks (RLS must not cause unacceptable latency)
**Status: NOT STARTED**
- 270 unused indexes identified (performance advisor)
- Valid work item

### CIRCLE-774 — Sub-task: Benchmark key queries before and after RLS rollout
**Status: PARTIAL**
- RLS is already rolled out, so "before" benchmark is not possible
- **Required action:** Re-scope to "Benchmark key queries with current RLS"

### CIRCLE-775 — Sub-task: Add indexes if RLS causes >100ms regression
**Status: NOT STARTED**
- 193 tenant_id indexes already exist
- Valid work item

### CIRCLE-776 — Story: Rollback rehearsal
**Status: NOT STARTED**
- Valid work item

### CIRCLE-777 — Sub-task: Rehearse P1 rollback (drop platform_memberships, restore profiles.role)
**Status: NOT STARTED**
- `platform_memberships` doesn't exist yet, so rollback is trivial
- Valid work item

### CIRCLE-778 — Sub-task: Rehearse P2 rollback (drop tenant_role, restore role text column)
**Status: NOT STARTED**
- `tenant_role` enum doesn't exist yet, so rollback is trivial
- Valid work item

### CIRCLE-779 — Sub-task: Rehearse P7b rollback (remove tenant_id from business tables)
**Status: NOT STARTED**
- tenant_id is on ~190 tables — rollback would be MASSIVE
- Valid work item (but high risk)

### CIRCLE-780 — Sub-task: Document rollback viability for each phase
**Status: NOT STARTED**
- Valid work item

---

## EPIC: CIRCLE-727 — P8 Onboarding Pipeline

**Discovery finding:** Onboarding columns exist on profiles (`onboarding_completed_at`, `onboarding_skipped`, `onboarding_version`) but no structured onboarding_sessions table or advance_onboarding_step() function.

### CIRCLE-781 — Story: Build idempotent onboarding orchestrator
**Status: NOT STARTED**
- Valid work item

### CIRCLE-782 — Sub-task: Create onboarding_sessions table
**Status: NOT STARTED**
- Table does NOT exist (verified via live query)
- Valid work item

### CIRCLE-783 — Sub-task: Implement advance_onboarding_step() RPC
**Status: NOT STARTED**
- Function does NOT exist (verified via live query)
- Valid work item

### CIRCLE-784 — Sub-task: Add RLS — implementation_officer and platform_owner can manage
**Status: NOT STARTED**
- Depends on new roles being created (CIRCLE-723 epic)
- Valid work item

### CIRCLE-785 — Story: Auto-provision starter package for new tenants
**Status: PARTIAL**
- `assign_tenant_entitlement()` exists and works
- Migration `fc_p7_auto_provision_starter_entitlement` exists
- **Remaining work:** Verify auto-provisioning triggers on tenant creation (currently broken because create_institution is broken)

### CIRCLE-786 — Sub-task: Define starter package (features, seat caps, trial duration)
**Status: PARTIAL**
- `starter` package exists with `max_users: 100` in metadata JSONB
- 72 package_features mappings exist
- **Remaining work:** Seat caps not enforced (no tenant_seat_pools table)

### CIRCLE-787 — Sub-task: Auto-assign starter package on tenant approval
**Status: PARTIAL**
- Auto-provisioning migration exists
- But `create_institution()` is broken, so no new tenants can be created
- **Remaining work:** Fix create_institution, verify auto-provisioning

### CIRCLE-788 — Story: Trial-to-paid conversion
**Status: NOT STARTED**
- `convert_trial_to_paid()` function does NOT exist (verified via live query)
- `trial_ends_at` column exists on tenant_entitlements
- Valid work item

### CIRCLE-789 — Sub-task: Add trial_expiry_date to tenant_entitlements
**Status: DONE**
- `trial_ends_at` column already exists on tenant_entitlements (verified via column query)
- **Action:** Mark as Done

### CIRCLE-790 — Sub-task: Build convert_trial_to_paid() RPC
**Status: NOT STARTED**
- Function does NOT exist
- Valid work item

### CIRCLE-791 — Sub-task: Add cron job to warn 7 days before trial expiry
**Status: NOT STARTED**
- Valid work item

### CIRCLE-792 — Story: E2E institution signup flow
**Status: BLOCKED**
- Blocked by CIRCLE-722 (create_institution is broken)
- Valid work item but cannot proceed until create_institution is fixed

### CIRCLE-793 — Sub-task: Build self-serve signup form (creates pending request)
**Status: NOT STARTED**
- Valid work item

### CIRCLE-794 — Sub-task: Build platform review dashboard
**Status: NOT STARTED**
- Valid work item

### CIRCLE-795 — Sub-task: Build implementation officer onboarding wizard
**Status: NOT STARTED**
- Valid work item

### CIRCLE-796 — Sub-task: E2E test — full signup-to-handover flow
**Status: BLOCKED**
- Blocked by CIRCLE-722 and CIRCLE-792
- Valid work item

---

## ORPHANED STORIES (parented under older epics CIRCLE-577, CIRCLE-581, CIRCLE-583)

### CIRCLE-797 — Story: Build owner invitation flow (parent: CIRCLE-577)
**Status: NOT STARTED**
- `create_tenant_invitation()` exists and is well-protected (rate limit + admin check)
- `invite_institute_owner()` does NOT exist
- Valid work item

### CIRCLE-798 — Sub-task: Create invite_institute_owner() RPC
**Status: NOT STARTED**
- Valid work item

### CIRCLE-799 — Sub-task: Add email notification for invitation
**Status: NOT STARTED**
- Valid work item

### CIRCLE-800 — Sub-task: Add RLS — only platform_owner and implementation_officer can invite
**Status: NOT STARTED**
- Depends on new roles being created
- Valid work item

### CIRCLE-801 — Story: Reject conflicts_with violations (parent: CIRCLE-581)
**Status: NOT STARTED**
- `feature_dependencies` has 41 rows but ALL are "recommends" type (no "conflicts_with")
- `assign_tenant_entitlement()` doesn't check for conflicts
- Valid work item

### CIRCLE-802 — Sub-task: Add conflicts_with check to assign_tenant_package() RPC
**Status: NOT STARTED**
- `assign_tenant_package()` function does NOT exist (only `assign_tenant_entitlement()`)
- `feature_dependencies` has no "conflicts_with" entries
- Valid work item

### CIRCLE-803 — Story: Create user_module_restrictions table (parent: CIRCLE-581)
**Status: NOT STARTED**
- Table does NOT exist (verified via live query)
- Valid work item

### CIRCLE-804 — Sub-task: Create user_module_restrictions table
**Status: NOT STARTED**
- Valid work item

### CIRCLE-805 — Sub-task: Add RLS — tenant admins can restrict, users can read own
**Status: NOT STARTED**
- Valid work item

### CIRCLE-806 — Sub-task: Check user_module_restrictions alongside is_user_blocked()
**Status: NOT STARTED**
- `is_user_blocked()` function exists
- Valid work item

### CIRCLE-807 — Story: Wire PricingPage.js to packages table (parent: CIRCLE-581)
**Status: NOT STARTED**
- 37 packages exist in DB with multi-currency support
- Valid work item

### CIRCLE-808 — Sub-task: Update PricingPage.js to fetch packages from API
**Status: NOT STARTED**
- Valid work item

### CIRCLE-809 — Sub-task: Show feature list per package
**Status: NOT STARTED**
- 72 package_features mappings exist
- Valid work item

### CIRCLE-810 — Sub-task: Do NOT show commercial pricing
**Status: NOT STARTED**
- Valid work item

### CIRCLE-811 — Story: Build tenant-switcher UI (parent: CIRCLE-583)
**Status: NOT STARTED**
- `current_tenant_id()` exists and returns the default tenant membership
- Valid work item

### CIRCLE-812 — Sub-task: Build TenantSwitcher dropdown component
**Status: NOT STARTED**
- Valid work item

### CIRCLE-813 — Sub-task: Add tenant-switcher to platform admin console
**Status: NOT STARTED**
- Valid work item

### CIRCLE-814 — Sub-task: Add current_tenant_id() update on switch
**Status: NOT STARTED**
- `set_tenant_id()` function does NOT exist
- Valid work item

---

## SUMMARY: ISSUE STATUS DISTRIBUTION

| Status | Count | Action |
|--------|-------|--------|
| DONE | 2 | Close issues (CIRCLE-745, CIRCLE-789) |
| PARTIAL | 14 | Re-scope issues with remaining work |
| NOT STARTED | 73 | Valid as-is, proceed with implementation |
| STALE | 1 | Re-write or close (CIRCLE-747 — packs already published) |
| BLOCKED | 2 | Unblock dependencies first (CIRCLE-792, CIRCLE-796) |

### Issues to CLOSE (already done):
1. **CIRCLE-745** — `is_mentor`/`is_mentee` are already profile flags
2. **CIRCLE-789** — `trial_ends_at` column already exists on tenant_entitlements

### Issues to RE-SCOPE (partially done):
1. **CIRCLE-734** — Capability columns exist, need to complete migration from role enum
2. **CIRCLE-736** — `is_mentor` and `is_employer` exist, need `is_recruiter` and `is_placement_officer`
3. **CIRCLE-744** — `is_mentor` exists, need to remove `_deprecated_mentor` from enum
4. **CIRCLE-747** — Packs are published, re-scope to "populate module_templates"
5. **CIRCLE-748-752** — Packs published, need module templates
6. **CIRCLE-774** — RLS already rolled out, re-scope to "benchmark current RLS"
7. **CIRCLE-785** — Auto-provision migration exists, verify and fix
8. **CIRCLE-786** — Starter package exists, seat caps not enforced
9. **CIRCLE-787** — Auto-provision exists but create_institution is broken

### NEW ISSUES to CREATE (from discovery findings):
1. **NEW-P0-1:** Fix `create_institution()` broken `status` column insert (P0 bug)
2. **NEW-P0-2:** Fix `is_admin_or_super_admin_or_service()` privilege escalation (returns true when JWT missing)
3. **NEW-P0-3:** Wire `can_access_feature()` into RLS policies (currently 0 usage)
4. **NEW-P1-1:** Sync 15 module manifests to feature_catalog DB table
5. **NEW-P1-2:** Enforce one base package per tenant in `assign_tenant_entitlement()`
6. **NEW-P1-3:** Clean up default tenant's 3 duplicate base package entitlements
7. **NEW-P1-4:** Add hard "requires" dependencies to feature_dependencies (currently all "recommends")
8. **NEW-P2-1:** Remove hardcoded default tenant ID from `tenants_select_own_or_default` RLS policy
9. **NEW-P2-2:** Fix `fc_tenant_visible()` NULL fallback to default tenant
10. **NEW-P2-3:** Audit 622 SECURITY DEFINER functions callable by authenticated
11. **NEW-P2-4:** Fix `security_events` INSERT policy (always true WITH CHECK)

---

## RECOMMENDED EXECUTION ORDER

### Phase 1: Critical Fixes (P0)
1. NEW-P0-1: Fix create_institution() broken status column
2. NEW-P0-2: Fix is_admin_or_super_admin_or_service() privilege escalation
3. CIRCLE-728-733: Lock down create_institution() (now unblocked)

### Phase 2: Feature Enforcement
4. NEW-P0-3: Wire can_access_feature() into RLS policies
5. NEW-P1-1: Sync 15 module manifests to feature_catalog
6. NEW-P1-4: Add hard "requires" dependencies

### Phase 3: Data Integrity
7. NEW-P1-2: Enforce one base package per tenant
8. NEW-P1-3: Clean up default tenant duplicate entitlements
9. NEW-P2-1: Remove hardcoded default tenant from RLS
10. NEW-P2-2: Fix fc_tenant_visible() NULL fallback

### Phase 4: Role Architecture (CIRCLE-723 epic)
11. CIRCLE-734-746: Persona migration (partially done)
12. CIRCLE-738-740: Add faculty persona

### Phase 5: Onboarding Pipeline (CIRCLE-727 epic)
13. CIRCLE-781-784: Onboarding orchestrator
14. CIRCLE-785-787: Auto-provision (partially done)
15. CIRCLE-788-791: Trial-to-paid conversion
16. CIRCLE-792-796: E2E signup flow (now unblocked)

### Phase 6: Templates (CIRCLE-724 epic)
17. CIRCLE-747-752: Populate module_templates (packs already published)
18. CIRCLE-753-761: Fix getProfileFieldTemplates + NAC/NIRF config

### Phase 7: Testing & Rehearsal (CIRCLE-725, CIRCLE-726 epics)
19. CIRCLE-762-768: V2 rehearsal
20. CIRCLE-769-780: Two-tenant tests + perf + rollback

### Phase 8: Platform Admin (orphaned stories)
21. CIRCLE-797-800: Owner invitation flow
22. CIRCLE-801-802: Conflicts_with enforcement
23. CIRCLE-803-806: user_module_restrictions
24. CIRCLE-807-810: PricingPage wiring
25. CIRCLE-811-814: Tenant-switcher UI

### Phase 9: Security Audit
26. NEW-P2-3: Audit 622 SD functions
27. NEW-P2-4: Fix security_events INSERT policy

---

*End of Part 3. This completes the Deep Database Discovery triangulation report.*

**Reports saved to:**
- `apps/reports/deep_discovery_triangulation_part1.md` — Cross-dimension findings
- `apps/reports/deep_discovery_triangulation_part2.md` — Transition map
- `apps/reports/deep_discovery_triangulation_part3.md` — Jira issue mapping (this file)
