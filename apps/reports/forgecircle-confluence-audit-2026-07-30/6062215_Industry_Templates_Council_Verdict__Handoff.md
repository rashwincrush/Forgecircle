---
id: "6062215"
title: "Industry Templates — Council Verdict & Handoff"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6062215
---

# Industry Templates — Council Verdict & Handoff

**Status:** APPROVED WITH CONDITIONS   **Published:** 7/30/2026

**Approved version.** This page is a child of https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851 and was generated from the canonical report in `apps/reports/forgecircle-industry-templates-approved-part3-council-verdict.md`.

**Status:** APPROVED WITH CONDITIONS
**Date:** 30 July 2026
**Scope:** Trust, claim-safety, and execution-sequence review of the approved Industry Template Experience Proposal.

> This verdict was produced by the **FeatureTrustCouncil**, **ClaimSafety**, **ClaimContradictionAuditor**, **ProductManager**, and **ThreeGateEnforcer** with Founder OS canonical council mapping for the `Education` → `alumni_platform` product cell.

## 1. Overall verdict

**GREEN with conditions.** The architecture is directionally correct, the core insight (“engine, not shell”) is right, and the UX patterns are well-sourced. However, the proposal mixes P0 fixes with larger P1/P2 builds, contains unverified competitive claims, and must first resolve the live schema-drift blockers found in the actual ForgeCircle DB before implementation.

## 2. What the council approves

| Point | Why it is approved |
| --- | --- |
| The shell-without-engine diagnosis | Confirmed by live DB: `template_packs` exist but nothing applies them. |
| `apply_template_pack()` as the centerpiece | Single RPC can turn the discipline picker into functional provisioning. |
| Additive overlay architecture | Matches Kazi pattern (verified live at source). |
| Template Studio 3-zone layout | Supported by Polotno, Nextly, ObjectStack references (verified live). |
| “The answer must change the path” | Aligns with Notion/Asana/Canva research. |
| Versioned, immutable publishing | Proven governance pattern from Polotno. |

## 3. Conditions that must be met before the full build

### 3.1 Live schema / RPC blockers (P0, pre-requisites)

| Drift | Why it blocks Phase 1 |
| --- | --- |
| `create_institution` / `create_tenant` reference `profiles.role` (does not exist) | `apply_template_pack()` cannot run if the tenant creation fails. |
| `update_institution_branding` references `tenant_memberships.role` (does not exist) | Setup wizard’s finish call fails. |
| `getProfileFieldTemplates` orders by `sort_order`, live DB has `display_order` | `DynamicProfileForm` will not render. |
| `database.types.ts` has `sort_order` / `tenant_id`; live DB does not | Types and schema are out of sync. |
| `template_pack_items` is incomplete (e.g., law = 0 module items) | The engine needs complete inputs. |

### 3.2 Sequencing correction

| Original proposal priority | Corrected priority | Rationale |
| --- | --- | --- |
| Template Studio UI = P0 | **P1** | The engine and schema must be fixed first. |
| Industry bundles as paid from day one | **P1** | Ship as complimentary first, price after proven adoption. |
| Full versioning/publish workflow | **P2** | Big surface; ship after engine works. |
| Fix broken RPCs | **P0** | Without this, self-serve does not work. |
| Backfill pack items | **P0/P1** | Engine needs complete pack data. |

### 3.3 Claim-safety cleanup

| Claim | Status |
| --- | --- |
| “No competitor offers a self-serve template management UI” | **Unverified / too strong.** Downgrade to hypothesis until verified with 3–5 competitor admin demos. |
| “Template Studio is a unique competitive differentiator” | **Premature.** Only valid if competitive claim is true and the UX is demonstrably better. |
| “25+ web sources including Vaave, PeoplePath, Graduway, Alumnati, Alumniverse” | **Not verified in this thread.** Cite or attach a source list before using in GTM. |

## 4. Three-Gate Enforcer verdict

| Gate | Status | Notes |
| --- | --- | --- |
| Should we do this at all? | ✅ Yes | The shell-without-engine problem is real. |
| Can we do this now? | ⚠️ No — not the full proposal | Live DB and RPCs are broken; packs are incomplete. |
| Can we trust the claims made? | ❌ Not yet | Competitive claims need evidence; P0/P1 tags need re-sequencing. |

## 5. Greenlit for the next 2 sprints

1. Fix `create_institution`, `create_tenant`, `update_institution_branding` column drift.
2. Fix `getProfileFieldTemplates` column and discipline filter.
3. Backfill `template_pack_items` or build engine to read source tables directly.
4. Build minimal `apply_template_pack()` RPC.
5. Hook it into `create_institution`.
6. Wire `DynamicProfileForm` into `OnboardingWizard`.

That is the **smallest trustable slice**. Once it works, the Template Studio and full versioning become P1/P2.

## 6. Refined top 10 recommendations

1. **Do not start with the Template Studio UI.** Start with `apply_template_pack()` and RPC/schema fixes.
2. **Replace** `sort_order` **with** `display_order` and align generated types.
3. **Backfill** `template_pack_items` before building the engine.
4. **Defer paid industry bundles** until the engine works; use complimentary entitlements first.
5. **Add DPDP / child-data / compliance gates** before onboarding students.
6. **Verify the competitive differentiator claim** with 3–5 competitor admin demos.
7. **Use Founder OS canonical personas** (`IndiaInstitutionalBuyerPsychologist`, `EducationSales`, `DesignSystem`, `DPDPChildDataOfficer`) explicitly.
8. **Build read-only Template Preview first**, then pack editor, then full builder.
9. **Keep** `discipline_themes` **in the DB**, seed existing 6 themes as migration.
10. **Run** `db_health_check.sql` **after every migration**; legacy `role` references will fail `generic_membership_role_column` and `rls_with_legacy_role_read` checks.

## 7. Handoff packet for Fix Mode

1. Reconcile auth/authz columns in `create_institution`, `create_tenant`, `update_institution_branding`.
2. Correct `getProfileFieldTemplates` to use `display_order` and pass `discipline`.
3. Backfill `template_pack_items` for all 6 packs.
4. Create `package_default_roles` table and seed 6 industry bundles.
5. Wire signup discipline to setup defaults and tenant entitlements.
6. Build `apply_template_pack()` and hook to `create_institution`.
7. Build platform-owner Template Studio (P1).
8. Unify industry taxonomy and replace free-text fields.
9. Integrate `DynamicProfileForm` into onboarding for all tenant roles.
10. Remove hardcoded `DISCIPLINES` from signup and source from `disciplines` table.

## 8. Rollback notes

* Every schema change (`tenant_profile_fields`, `tenant_module_overrides`, `discipline_themes`, `package_disciplines`) must have a rollback script that drops the new tables and restores the previous behavior.
* `apply_template_pack()` should be behind a feature flag or safe to call idempotently before enabling in `create_institution`.
* Do not delete `templateService.js` `DISCIPLINE_THEME` until the DB table is fully seeded and the frontend has switched over.

## 9. Evidence and claim safety

* Verified by direct SQL against the live ForgeCircle DB (`template_packs`, `module_templates`, `profile_field_templates`, `template_pack_items`, `packages`, `role_catalog`, `role_permissions`, `permission_catalog`, `pg_get_functiondef`, `information_schema.columns`).
* Verified by `pg_get_functiondef` on `create_institution`, `create_tenant`, `update_institution_branding`.
* Verified by `webfetch` of Kazi (`rakheen-dama/b2b-strawman`), Polotno, Nextly, and ObjectStack documentation.
* Competitive and pricing claims about Vaave, PeoplePath, Graduway, Alumnati, Alumniverse, and India buyer psychology are flagged as **unverified** pending a cited source list or primary interviews.
