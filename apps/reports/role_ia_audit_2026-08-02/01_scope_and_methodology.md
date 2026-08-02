# ForgeCircle Role IA Deep Audit — Part 1: Scope & Methodology

**Date:** 2026-08-02
**Auditor:** ForgeRouter (deep audit mode)
**Schema:** `public` (V2 canonical — NOT `public_legacy` or `ssot`)
**Mode:** Discovery only — no implementation

---

## Scope Freeze Block

```
═══════════════════════════════════════════════════════════════
User request:             "Deep audit using all ForgeRouter, UI, UX,
                          sub-lenses, every council possible. Each
                          role should only see what they are entitled
                          to, access only what they are entitled to,
                          have cross-functions only what they are
                          entitled to. Fix on a very deeper level.
                          Public schema is what we use."
Interpreted task:         Comprehensive role-by-role IA + RBAC + UX
                          audit across all 13 canonical roles, using
                          all applicable personas, councils, lenses,
                          and sub-lenses from the Founder OS DB
Approved objective:       Produce a complete discovery report with
                          per-role entitlement matrix, leak inventory,
                          root causes, and fix plan
In-scope:                 apps/web/src/navigation/sidebarNav.js
                          apps/web/src/hooks/useSidebarNavigation.js
                          apps/web/src/utils/capabilityAdapter.js
                          apps/web/src/utils/roleRouting.js
                          apps/web/src/utils/roleIdentity.js
                          apps/web/src/utils/roleLabels.js
                          apps/web/src/routes/AdminRoutes.jsx
                          apps/web/src/components/Auth/ProtectedRoute.js
                          apps/web/src/components/Admin/AdminGate.js
                          apps/web/src/contexts/AuthContext.js
                          apps/web/src/components/Layout/Header.js
                          apps/web/src/components/Founder/FounderCockpit.jsx
                          supabase/seed.sql (role_catalog, permission_catalog, role_permissions)
                          supabase/types/database.types.ts
                          supabase/migrations/*.sql (permission grants)
Out-of-scope:             All backend RLS policy audits (separate task)
                          All frontend component-level UX audits (separate task)
                          All other projects (ForgeEvents, ForgeScope, etc.)
Allowed actions:          read-only (inspect only)
Forbidden actions:        edits, deploys, migrations, file creation
                          (except this report)
Task classification:
  app_type:               web_saas
  industry:               edtech / b2b_saas
  lifecycle_phase:        build
  decision_category:      audit
  risk_level:             2 (medium — read-only discovery)
  lens:                   product + frontend + security + architecture
  sub_lens:               role_based_ia + auth_review + rls_review +
                          multi_tenancy_and_isolation + design_system_review +
                          navigation_review + claim_safety_review
  has_public_claim:       false
  has_financial_impact:   false
  touches_production:     false
  touches_secrets:        false
  requested_action:       inspect
Required confirmation:    no
═══════════════════════════════════════════════════════════════
```

---

## Personas Selected (from Founder OS DB)

| Persona | Role in Audit | Why Selected |
|---------|--------------|-------------|
| ProductManager | Product owner perspective | What should each role see? |
| FounderBlindSpotHunter | Challenge assumptions | Are we sure the leaks are leaks? |
| ScopeCreepPreventionFramework | Scope discipline | Is this scope creep or real fix? |
| MultiTenantArchitect | Tenant isolation | Are platform/tenant roles properly separated? |
| MultiTenantIsolationArchitect | Data isolation | Can platform owner see tenant data he shouldn't? |
| AuthzTenantIsolationRedTeamer | Adversarial auth test | Can a platform owner escalate to tenant admin? |
| RLSPolicyAuditor | RLS audit | Do RLS policies match the UI gates? |
| DatabaseRLS | Database-level check | Is the DB enforcing what the UI promises? |
| InformationArchitecture | IA audit | Is the navigation structure correct per role? |
| ScreenUXAuditor | Screen-level UX | Are screens showing the right content per role? |
| ContentUX | Content audit | Are labels/descriptions role-appropriate? |
| FeatureBloatHater | Bloat detection | Are there unnecessary features per role? |
| FeatureLifecycle | Lifecycle check | Are deprecated features still visible? |
| FrontendEngineer | Frontend impl | How is the filtering actually implemented? |
| ClientSideSecurityEngineer | Client-side security | Can client-side checks be bypassed? |
| IdentitySessionArchitect | Identity check | Is role resolution correct? |
| SeniorProductDesigner | Design review | Is the UX coherent per role? |
| FirstGlanceClarityAuditor | First impression | What does each role see on login? |
| LoadingStateAuditor | Loading states | Are loading states role-aware? |
| SupportReductionUX | Support reduction | Will this IA reduce support tickets? |
| OnboardingFlowDesigner | Onboarding | Is onboarding role-specific? |
| ExistingToolDefender | Status quo defense | Are the leaked features actually useful? |
| FeatureTrustAuditor | Trust verification | Can we trust the UI gates? |
| E2EProofArchitect | E2E proof | Can we prove the leaks with E2E tests? |
| ClaimSafetyCouncil | Claim safety | Are our claims about leaks verified? |

**Total: 25 personas**

---

## Councils Selected (from Founder OS DB)

| Council | Decision Type | Why Selected |
|---------|--------------|-------------|
| IdentityAuthorizationDataIsolationCouncil | consensus | Auth/RBAC/tenant isolation verdict |
| ProductQualityAdversarialCouncil | adversarial | Challenge the IA quality |
| CustomerExperienceAdversarialCouncil | adversarial | Challenge the UX per role |
| FrontendDesignHarnessCouncil | frontend design | Frontend IA verdict |
| BackendAPICouncil | backend verdict | Backend permission resolution |
| DatabaseDataCouncil | data verdict | DB-level permission enforcement |
| AppIdeaReviewCouncil | kill/continue | Should leaked features be killed? |
| ClaimSafetyCouncil | claim safety | Verify all leak claims |

**Total: 8 councils**

---

## Lenses & Sub-Lenses Applied

| Lens | Sub-Lens | What It Checks |
|------|---------|---------------|
| product | product_validation_review | Is the IA product-correct? |
| frontend | design_system_review | Is the nav design consistent? |
| frontend | navigation_review | Is the navigation correct per role? |
| security | auth_review | Is auth/RBAC correct? |
| security | rls_review | Do RLS policies match UI gates? |
| architecture | multi_tenancy_and_isolation | Are tenant/platform roles isolated? |
| architecture | architecture_review | Is the permission architecture sound? |
| qa | claim_safety_review | Are leak claims verified? |
| customer | customer_onboarding_review | Is onboarding role-aware? |
| operations | operations_review | Are ops tools role-gated? |

**Total: 19 lenses, 10 sub-lenses**

---

## Rules Enforced (from Founder OS DB)

| Rule | Enforcement | Application |
|------|------------|-------------|
| AUTH-008: Privilege Escalation Prevention | blocking | Platform owner must not escalate to tenant admin |
| AUTH-009: Tenant Isolation | blocking | Platform and tenant contexts must be isolated |
| AUTH-015: RBAC/ABAC Enforcement | blocking | Each role must only access its entitled features |
| no_scope_expansion | strict | Don't add features — fix the leaks |
| lpi_010_ui_renders_with_real_data | blocking | UI must render correct data per role |
| lpi_011_scope_lock_per_fix | blocking | One fix per leak, no scope creep |
| lpi_012_anti_hallucination_no_unsupported_claims | blocking | All leak claims must be verified |
| ui_ux_flow | approval_required | UI/UX flow must be checked per role |
| audit_record_required | required | Document all findings |

**Total: 9 rules enforced**

---

## Methodology

### Data Sources (all from `public` schema)

1. **DB Schema:** `supabase/types/database.types.ts` — table definitions, enums
2. **DB Seed:** `supabase/seed.sql` — role_catalog, permission_catalog, role_permissions
3. **DB Migrations:** `supabase/migrations/*.sql` — post-seed permission grants
4. **Frontend Routing:** `AdminRoutes.jsx` — route → permission mapping
5. **Frontend Navigation:** `sidebarNav.js` + `useSidebarNavigation.js` — sidebar filtering
6. **Frontend Auth:** `ProtectedRoute.js` + `AdminGate.js` + `AuthContext.js` — route guards
7. **Frontend Capabilities:** `capabilityAdapter.js` — permission → UI capability mapping
8. **Frontend Identity:** `roleIdentity.js` + `roleRouting.js` — role identity and routing
9. **Frontend Header:** `Header.js` — cross-cutting header items

### Audit Process (per role)

For each of the 13 canonical roles:

1. **DB Permissions:** What permissions does the role have in `role_permissions`?
2. **UI Capabilities:** What UI capabilities do those permissions unlock?
3. **Sidebar Items:** What sidebar groups/items pass the filter?
4. **Route Access:** What routes pass `ProtectedRoute` + `AdminGate`?
5. **Header Items:** What header items are visible?
6. **Cross-Cutting:** What cross-cutting features (messages, notifications, profile) are visible?
7. **Leak Check:** Is anything visible that shouldn't be?
8. **Missing Check:** Is anything hidden that should be visible?
9. **UX Coherence:** Is the experience coherent for this role's story?
10. **Root Cause:** If leaks exist, what is the root cause?

### Verification Standard

Every claim in this audit is backed by:
- A specific file + line number, OR
- A specific DB seed/migration entry, OR
- A specific code path trace

No claim is made without evidence. (Rule: `lpi_012_anti_hallucination_no_unsupported_claims`)

---

## Report Structure

| File | Content |
|------|---------|
| `01_scope_and_methodology.md` | This file — scope, personas, methodology |
| `02_permission_truth_source.md` | Complete role → permission mapping from DB |
| `03_frontend_gate_analysis.md` | How the frontend gates routes/sidebar per role |
| `04_role_audit_tenant_roles.md` | Deep audit of 7 tenant roles |
| `05_role_audit_platform_roles.md` | Deep audit of 6 platform roles |
| `06_cross_cutting_and_header.md` | Cross-cutting features audit |
| `07_root_causes_and_fix_plan.md` | Root causes + prioritized fix plan |
