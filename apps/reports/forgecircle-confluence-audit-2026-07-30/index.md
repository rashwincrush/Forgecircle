# ForgeCircle Confirmed Structure — Confluence Deep Audit

**Confluence root:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)  
**Space:** `FO` (ForgeCircle)  
**Audit date:** 30 July 2026  
**Author (Confluence):** ForgeAsh Technologies  
**Output directory:** `apps/reports/forgecircle-confluence-audit-2026-07-30/`

---

## 1. Page tree (all 17 pages extracted)

```
6094851 ForgeCircle — Confirmed Structure (29 July 2026) [APPROVED, v3]
├── 6160385 1. Packages & Add-ons
├── 6062082 2. Platform Roles (5)
├── 6094873 3. Tenant Roles (7)
├── 6160408 4. Roles Eliminated (6)
├── 6160431 5. Group-Level Roles & Capabilities
├── 6062106 6. Feature Matrix by Package
├── 6062129 7. Billing Rules & Staffing
├── 6160454 8. Implementation Path (6 Phases)
├── 6160477 9. Deferred Operational Items
├── 6062170 Industry Templates — Deep Discovery & Audit        [APPROVED, 30 Jul 2026]
├── 6062193 Industry Templates — Experience Proposal            [APPROVED, 30 Jul 2026]
├── 6062215 Industry Templates — Council Verdict & Handoff      [APPROVED WITH CONDITIONS, 30 Jul 2026]
├── 6094923 Platform UX Deep Discovery — Council Verdict & Ideal Experience Design (29 Jul 2026)
│   ├── 6029373 Part 1: Deep Discovery Findings
│   ├── 6029394 Part 2: Council Verdict + Ideal Experience Design
│   └── 6160594 Part 3: Implementation Roadmap
```

All 17 page bodies have been extracted to this directory, one file per Confluence page.

---

## 2. Audit scope and method

- **Target:** The `ForgeCircle — Confirmed Structure` page and every descendant currently under it in the `FO` Confluence space.
- **Method:**
  1. CQL `ancestor = 6094851` to enumerate all descendants (16 children / grandchildren + root = 17 pages).
  2. `getConfluencePage` (markdown) for each page to retrieve title, parent, version, status, and full body.
  3. Cross-check against canonical repo sources (`apps/reports/b2f-structure-final-v4-2026-07-29.md`, `b2f-platform-ux-deep-discovery-part*.md`, `forgecircle-industry-templates-approved-part*.md`).
- **Not included:** Other unrelated pages in the `FO` space (architecture docs, mobile plans, Jira execution, B2F traceability, etc.).

---

## 3. One-number summary (from root)

| Category | Count |
| --- | --- |
| Packages | 3 (Alumni Connect, Placements, Complete Campus) |
| Add-ons | 3 (Alumni Giving, Accreditation, Languages) |
| Platform roles | 5 (3 at launch, +CSM at 50+, +Account Manager at 200+) |
| Tenant roles | 7 (down from 13) |
| Roles eliminated | 6 (moderator, staff, faculty, recruiter, mentor, viewer) |
| Group-level roles | 4 (contextual) |
| Capabilities (profile flags) | 3 (`is_mentor`, `is_mentee`, `is_event_organizer`) |
| Status states | 3 (`pending`, `approved`, `rejected`) |
| Features mapped | 16 |
| Implementation phases | 6 |
| Deferred operational items | 18 |

---

## 4. Page-by-page audit notes

### 4.1 Confirmed Structure root (6094851)
- **Status:** APPROVED, version 3, last edit fixed Industry Template child page links.
- **Claim:** Single source of truth for packaging and role structure as of 29 July 2026.
- **Children listed:** 9 numbered child pages + 3 industry-template pages.
- **Audit note:** A 13th child page `6094923 Platform UX Deep Discovery...` is also a descendant and is not listed in the root’s "Child Pages" section but is rendered in the page tree. It contains a separate 3-part council report.

### 4.2 Child pages 1–9 (structural)

| Page | Status | Key purpose | Audit note |
| --- | --- | --- | --- |
| 1. Packages & Add-ons | APPROVED v1 | 3 packages, 3 add-ons, upgrade paths | No downgrade from Complete Campus; no Alumni→Placements switch; add-ons are naturally segmented. |
| 2. Platform Roles (5) | APPROVED v1 | Scale-based role progression, role boundaries | Well-defined "does/does not" and "what is NOT a role"; lists platform tooling not roles. |
| 3. Tenant Roles (7) | APPROVED v1 | Role definitions, billability, scope | `module_scope` replaces job titles; `student` is a single role for all years, eligibility filtered by batch. |
| 4. Roles Eliminated (6) | APPROVED v1 | Rationale for dropping 6 roles | Each has research validation and a concrete replacement mechanism. Viewer replacement is deferred as an operational item. |
| 5. Group-Level Roles & Capabilities | APPROVED v1 | Contextual group roles, capabilities, status, provisioning flows | `is_chapter_lead` capability dropped; chapter leader = `group_admin` on a chapter group. |
| 6. Feature Matrix by Package | APPROVED v1 | 16 features × 3 packages | 3 cross-module features are Complete-Campus-exclusive. Job portal has two modes (referral/ATS). |
| 7. Billing Rules & Staffing | APPROVED v1 | Billable/free roles, staffing counts, bundle discount | Only `alumni` and `student` (approved) are billable. Pricing numbers explicitly deferred. |
| 8. Implementation Path (6 Phases) | APPROVED v1 | Phased rollout from UI hide to enum cleanup | Phase 6 is the only schema change and should be last. All earlier phases are reversible. |
| 9. Deferred Operational Items | APPROVED v1 | 18 items deferred from the structure | Classified P0–P3 + separate pricing phase; explicitly tracked for later. |

### 4.3 Industry Templates child pages (6062170, 6062193, 6062215)
- **Approvals:** APPROVED (discovery & proposal); APPROVED WITH CONDITIONS (council verdict).
- **Core insight:** The discipline-template system is a "shell without engine" — `template_packs` exist but nothing applies them.
- **P0 blockers found in live DB:**
  - `create_institution` / `create_tenant` / `update_institution_branding` reference non-existent `profiles.role` / `tenant_memberships.role` columns.
  - `getProfileFieldTemplates` orders by `sort_order` while live DB has `display_order`.
  - `package_default_roles` table does not exist.
  - `template_pack_items` is partially seeded.
- **Council conditions:** Do not start with Template Studio UI; start with `apply_template_pack()` RPC and schema fixes; defer paid bundles until engine works; verify competitive claims.

### 4.4 Platform UX Deep Discovery (6094923 + Part 1–3)
- **Verdict:** CONDITIONAL GO — rebuild required before v5 launch.
- **Council score:** 10/39 HumanLensUIUXAuditCouncil personas PASS.
- **Core problem:** 20 steps across 3 hidden pages to create a tenant and assign a package; no unified wizard; legacy `plan` field; role lists stale.
- **Proposed solution:** New `Platform Operations` hub, 4-step tenant setup wizard, business metrics dashboard, tenant name search for entitlements.
- **Implementation:** 8 phases, 22 new files, 12 changed files, 7 new RPCs, 7 test files.
- **Local canonical reports:**
  - `apps/reports/b2f-platform-ux-deep-discovery-part1-2026-07-29.md`
  - `apps/reports/b2f-platform-ux-deep-discovery-part2-2026-07-29.md`
  - `apps/reports/b2f-platform-ux-deep-discovery-part3-2026-07-29.md`

---

## 5. Cross-page consistency check

| Check | Result | Notes |
| --- | --- | --- |
| Package definitions | ✅ Consistent | 3 packages, same 16 features, no downgrade, no cross-standalone switch. |
| Role lists | ✅ Consistent | 5 platform + 7 tenant + 6 eliminated + 4 group + 3 capabilities + 3 status across all pages. |
| Billable roles | ✅ Consistent | Only `alumni` and `student` (approved) are billable; employers free/unlimited. |
| `module_scope` | ✅ Consistent | Used to map job titles to the 7 tenant roles. |
| Implementation phase counts | ⚠️ One mismatch | Root says 6 phases; Platform UX uses 8 phases (0–7) for the platform-admin rebuild. They are different workstreams, not a contradiction. |
| Industry template schema blockers | ⚠️ Live drift | Confluence pages correctly identify that canonical DB schema and local code differ. |
| Deferred items | ✅ Tracked | Page 9 explicitly excludes 18 operational items from the structure and assigns priorities. |

---

## 6. Risks and red flags

| Risk | Page(s) | Severity |
| --- | --- | --- |
| Live DB still references legacy `role`/`profiles.role` columns | Industry Templates (discovery) | P0 — breaks self-serve institution signup |
| `getProfileFieldTemplates` column mismatch (`sort_order` vs `display_order`) | Industry Templates (discovery) | P0 — templates won't render |
| `template_pack_items` incomplete | Industry Templates (discovery) | P1 — packs are not functional |
| Platform admin UX is 20 steps across 3 hidden pages | Platform UX (all parts) | P0 — not shippable for non-founder staff |
| UI still shows 6 eliminated tenant roles and only 3 of 5 platform roles | Platform UX (Part 1) | P0 — role model not implemented in UI |
| `create_tenant` / `create_institution` do not seed entitlements | Platform UX (Part 1) | P0 — package selection does nothing |
| First institution user created as `admin` not `institute_owner` | Platform UX (Part 1) | P0 — wrong owner role |
| Phase 6 schema change is one-way (enum cleanup) | 8. Implementation Path | High — requires full migration before executing |
| Pricing numbers deferred | 7. Billing, 9. Deferred | Medium — no pricing in the approved structure yet |
| Competitive/India buyer claims in industry proposal flagged as unverified | 6062215 Council Verdict | Medium — must be cited before GTM use |

---

## 7. Opportunities and next actions

1. **Reconcile DB schema first** (P0): fix `create_institution`, `create_tenant`, `update_institution_branding` to use canonical `tenant_role`; align `database.types.ts` with live `display_order`.
2. **Backfill `template_pack_items`** or build engine to read pack items directly.
3. **Build `apply_template_pack()` RPC** and hook into `create_institution`.
4. **Begin Platform Operations rebuild** (Phases 0–2): update `roleLabels.js`, sidebar, routes, `provision_tenant_with_package` RPC, and 4-step tenant wizard.
5. **Verify council claims** before using industry-template or pricing claims in GTM.
6. **Run `db_health_check.sql`** after every migration to catch `generic_membership_role_column` and `rls_with_legacy_role_read` failures.

---

## 8. File list (full content)

| File | Confluence page | Content source |
| --- | --- | --- |
| `6094851_ForgeCircle_Confirmed_Structure_29_July_2026.md` | Root | Confluence (markdown) |
| `6160385_1_Packages__Add-ons.md` | 1. Packages & Add-ons | Confluence (markdown) |
| `6062082_2_Platform_Roles_5.md` | 2. Platform Roles (5) | Confluence (markdown) |
| `6094873_3_Tenant_Roles_7.md` | 3. Tenant Roles (7) | Confluence (markdown) |
| `6160408_4_Roles_Eliminated_6.md` | 4. Roles Eliminated (6) | Confluence (markdown) |
| `6160431_5_Group-Level_Roles__Capabilities.md` | 5. Group-Level Roles & Capabilities | Confluence (markdown) |
| `6062106_6_Feature_Matrix_by_Package.md` | 6. Feature Matrix by Package | Confluence (markdown) |
| `6062129_7_Billing_Rules__Staffing.md` | 7. Billing Rules & Staffing | Confluence (markdown) |
| `6160454_8_Implementation_Path_6_Phases.md` | 8. Implementation Path (6 Phases) | Confluence (markdown) |
| `6160477_9_Deferred_Operational_Items.md` | 9. Deferred Operational Items | Confluence (markdown) |
| `6062170_Industry_Templates_Deep_Discovery__Audit.md` | Industry Templates — Deep Discovery & Audit | Confluence (markdown) |
| `6062193_Industry_Templates_Experience_Proposal.md` | Industry Templates — Experience Proposal | Confluence (markdown) |
| `6062215_Industry_Templates_Council_Verdict__Handoff.md` | Industry Templates — Council Verdict & Handoff | Confluence (markdown) |
| `6094923_Platform_UX_Deep_Discovery.md` | Platform UX Deep Discovery — Council Verdict & Ideal Experience Design | Confluence (markdown) |
| `6029373_Part_1_Deep_Discovery_Findings__Every_Layer_Every_Persona_Every_Lens.md` | Part 1 | Confluence (markdown) |
| `6029394_Part_2_Council_Verdict__Ideal_Experience_Design.md` | Part 2 | Confluence (markdown) |
| `6160594_Part_3_Implementation_Roadmap.md` | Part 3 | Confluence (markdown) |

---

## 9. Evidence and handoff

- **Confluence space `FO` page count under root:** 16 descendants + root = 17 pages.
- **All pages fetched via Atlassian MCP `getConfluencePage`** in `markdown` format.
- **Canonical repo sources referenced in page bodies:**
  - `apps/reports/b2f-structure-final-v4-2026-07-29.md`
  - `apps/reports/forgecircle-industry-templates-approved-part1/2/3.md`
  - `apps/reports/b2f-platform-ux-deep-discovery-part1/2/3-2026-07-29.md`
- **Local verification:** `ls -la apps/reports/forgecircle-confluence-audit-2026-07-30/` shows 17 files + index.
- **No destructive actions:** read-only Confluence audit; no repo code changes.
