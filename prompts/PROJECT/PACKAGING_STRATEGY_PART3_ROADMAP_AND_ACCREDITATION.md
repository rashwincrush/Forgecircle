# ForgeCircle Packaging Strategy — Part 3: Roadmap, Accreditation Module, Risks

**Status:** Discovery + suggestion mode only. No implementation authorized.
**Mode:** Plan document for founder review and sign-off.
**Date:** 2026-07-29
**Project:** `PROJ-FORGECIRCLE`

---

## Companion Documents

- **Part 1:** `PACKAGING_STRATEGY_PART1_VERDICT_AND_CATALOG.md` — Verdict, discovery evidence, package catalog
- **Part 2:** `PACKAGING_STRATEGY_PART2_ROLES_AND_ENTITLEMENTS.md` — Role auto-provisioning, entitlement gating, RLS
- **Part 3 (this file):** Phased roadmap, accreditation module design, rollback notes, risks

---

## 1. Phased Roadmap

### Phase 1 — Package Catalog + Auto-Provisioning (the unlock)

**Goal:** A college can buy a module bundle and get the right roles auto-provisioned.

**Scope:**
1. Add `package_default_roles` table (Part 2 §1.2)
2. Add `is_slot`, `slot_created_by_package_id`, nullable `user_id` to `tenant_memberships` (Part 2 §2.3)
3. Seed the 5 single-module packs into `packages` + `package_features` (Part 1 §5.2)
4. Seed the 6 industry bundles into `packages` + `package_features` (Part 1 §5.3)
5. Seed `package_default_roles` for each package (Part 2 §1.3, §1.4)
6. Write `provision_tenant_package()` function (Part 2 §2.2)
7. Write `deprovision_tenant_package()` function (Part 2 §2.4)
8. Add triggers on `tenant_entitlements` (Part 2 §2.5)
9. Add `iqac_coordinator` and `clinical_coordinator` to `role_catalog` (new roles for accreditation/medical bundles)

**Migration sequence (per AGENTS.md locked workflow):**
- Each step is a separate migration file in `supabase/migrations/YYYYMMDD_HHMMSS_name.sql`
- Push via Supabase MCP `apply_migration`
- Verify via `execute_sql` (NOT `get_advisors`)
- Archive to `supabase/migrations_legacy_archived/`
- Append to `supabase/applied_migrations_log.sql`
- Commit immediately

**Rollback:**
- `package_default_roles`: `DROP TABLE IF EXISTS package_default_roles CASCADE`
- `tenant_memberships` columns: `ALTER TABLE tenant_memberships DROP COLUMN is_slot, DROP COLUMN slot_created_by_package_id` (user_id column already exists, just allow NULL again)
- Seeded packages: `DELETE FROM packages WHERE package_key IN ('alumni_connect', 'job_portal', 'placements', 'mentorship', 'events_communities', 'engineering_bundle', 'medical_bundle', 'management_bundle', 'law_bundle', 'catering_arts_bundle', 'marine_bundle')`
- Functions: `DROP FUNCTION IF EXISTS provision_tenant_package(uuid, uuid, uuid); DROP FUNCTION IF EXISTS deprovision_tenant_package(uuid, uuid, text)`
- Triggers: `DROP TRIGGER IF EXISTS trg_provision_tenant_package ON tenant_entitlements; DROP TRIGGER IF EXISTS trg_deprovision_tenant_package ON tenant_entitlements`

**Verification:**
- `SELECT count(*) FROM package_default_roles` > 0
- `SELECT count(*) FROM packages WHERE package_key LIKE '%_bundle' OR package_key IN ('alumni_connect', 'job_portal', 'placements', 'mentorship', 'events_communities')` = 11
- Test: insert a `tenant_entitlements` row for a test tenant + `placements` package → verify `placement_officer` slot created in `tenant_memberships`
- Test: update status to `cancelled` → verify slot removed

**Estimated effort:** Medium. The schema changes are small; the function logic is the bulk.

---

### Phase 2 — Re-enable Entitlement Gating

**Goal:** Features are hidden/shown based on the tenant's purchased package, not just role.

**Scope:**
1. Remove tier gates from `useFeatureFlag.js` — rely on `can_access_feature()` RPC (Part 2 §3.2)
2. Add `featureKey` field to nav items in `sidebarNav.js` (Part 2 §3.4)
3. Extend `can_access_feature()` to return block reason (Part 2 §3.3, Option A)
4. Add "Upgrade to access" CTA component for entitlement-blocked features
5. Add entitlement guard middleware to Edge Functions (Part 2 §4.4)
6. Add entitlement guard to Storage upload policies for feature-gated files

**Rollback:**
- Frontend: revert `useFeatureFlag.js` and `sidebarNav.js` to current state (all features available)
- RPC: revert `can_access_feature()` to boolean-only return
- Edge Functions: remove the guard middleware

**Verification:**
- Test with a tenant that has only `alumni_connect` package → verify placement/jobs/mentorship nav items hidden
- Test with a tenant that has `engineering_bundle` → verify all nav items visible
- Test API: call placement endpoint with alumni-only tenant → expect 403
- Test API: call placement endpoint with engineering-bundle tenant → expect 200

**Estimated effort:** Medium. The RPC extension needs backward-compatibility testing.

---

### Phase 3 — Activate Discipline Templates

**Goal:** When a college picks "engineering" at signup, they get the engineering bundle + engineering profile forms + engineering theme.

**Scope:**
1. Move draft discipline profile fields from `applied_migrations_log.sql:2359-2412` to an active migration
2. Add `discipline` column to `packages` table (or a `package_disciplines` junction)
3. Wire `InstitutionSignupPage.jsx` discipline picker to auto-select the matching industry bundle
4. Wire `InstitutionSetupPage.jsx` to load discipline-specific profile field templates
5. Wire `templateService.js` to fetch the active (not draft) template packs
6. Activate the 6 discipline theme presets (already in `templateService.js`) for production use

**Rollback:**
- Discipline fields: `DELETE FROM profile_field_catalog WHERE discipline IS NOT NULL`
- `packages.discipline` column: `ALTER TABLE packages DROP COLUMN discipline`
- Frontend: revert discipline picker to generic-only

**Verification:**
- Sign up as "engineering" college → verify `engineering_bundle` entitlement granted
- Verify engineering profile fields (GitHub, specialization, skills) appear in onboarding
- Verify engineering theme (blue sidebar `#111b2e`) applied

**Estimated effort:** Low-Medium. Most of the work is moving draft → active and wiring the signup flow.

---

### Phase 4 — Accreditation Module (the monetization lever)

**Goal:** NAAC/NBA/AICTE compliance as a paid add-on. This is the highest-margin upsell per the web research.

**Scope:** See §2 below for full design.

1. Create `accreditation` feature in `feature_catalog`
2. Create accreditation tables (criteria, evidence, reports, submissions)
3. Create accreditation role `iqac_coordinator` in `role_catalog` + `tenant_role_enum`
4. Build accreditation frontend feature (manifest, pages, components)
5. Seed NAAC 7 criteria + NBA PO/PSO/CO framework
6. Seed AICTE mandatory disclosure templates
7. Sell as add-on to any bundle

**Rollback:**
- Drop accreditation tables
- Remove `accreditation` from `feature_catalog`
- Remove `iqac_coordinator` from role_catalog (keep in enum for safety)
- Remove accreditation frontend feature directory

**Estimated effort:** High. This is a new module, not a wiring change. But it's the highest-value module per the research.

---

## 2. Accreditation Module Design (Phase 4)

### 2.1 Why this matters

The web research is unambiguous: NAAC/NBA/AICTE compliance is the highest-margin upsell in Indian ed-tech. Every competitor monetizes it:

- **OnCampusERP**: AI-powered SSR generation, AICTE mandatory disclosures, NBA SAR preparation
- **Ki-NAAC**: #1 NAAC accreditation software, AI-first, cloud-based
- **edumerge**: NAAC & NBA accreditation management as a core module
- **Kramah**: Dedicated NAAC accreditation platform

Indian colleges are required to maintain NAAC accreditation (7 criteria) and NBA accreditation (for technical programs). This is a regulatory burden they pay to solve.

### 2.2 Proposed tables

```sql
-- Accreditation bodies and frameworks
CREATE TABLE accreditation_bodies (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  body_key text NOT NULL UNIQUE,  -- 'naac', 'nba', 'aicte'
  display_name text NOT NULL,
  description text,
  is_active boolean DEFAULT true,
  created_at timestamptz DEFAULT now()
);

-- Accreditation criteria (NAAC 7 criteria, NBA PO/PSO/CO)
CREATE TABLE accreditation_criteria (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  body_id uuid NOT NULL REFERENCES accreditation_bodies(id),
  criterion_key text NOT NULL,  -- 'naac_c1', 'naac_c2', 'nba_po1'
  display_name text NOT NULL,
  description text,
  weight decimal(5,2),  -- weight in scoring
  parent_criterion_id uuid REFERENCES accreditation_criteria(id),  -- for sub-criteria
  sort_order integer DEFAULT 0,
  is_active boolean DEFAULT true,
  created_at timestamptz DEFAULT now(),
  UNIQUE (body_id, criterion_key)
);

-- Evidence documents linked to criteria
CREATE TABLE accreditation_evidence (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,  -- RLS: current_tenant_id()
  criterion_id uuid NOT NULL REFERENCES accreditation_criteria(id),
  title text NOT NULL,
  description text,
  storage_path text,  -- Supabase Storage path
  evidence_type text,  -- 'document', 'data', 'report', 'metric'
  metric_value jsonb,  -- for data-type evidence (e.g. placement rate)
  uploaded_by uuid,
  status text DEFAULT 'draft',  -- draft, submitted, approved, rejected
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Accreditation reports (SSR, SAR, AQAR, mandatory disclosures)
CREATE TABLE accreditation_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,
  body_id uuid NOT NULL REFERENCES accreditation_bodies(id),
  report_type text NOT NULL,  -- 'ssr', 'sar', 'aqar', 'mandatory_disclosure'
  title text NOT NULL,
  status text DEFAULT 'draft',  -- draft, in_progress, submitted, approved
  cycle text,  -- e.g. '2026-2031' for NAAC cycle
  submission_date date,
  created_by uuid,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Report sections (link reports to criteria + evidence)
CREATE TABLE accreditation_report_sections (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  report_id uuid NOT NULL REFERENCES accreditation_reports(id) ON DELETE CASCADE,
  criterion_id uuid NOT NULL REFERENCES accreditation_criteria(id),
  content text,
  evidence_ids uuid[],  -- array of accreditation_evidence.id
  status text DEFAULT 'draft',
  sort_order integer DEFAULT 0,
  updated_at timestamptz DEFAULT now()
);

-- Accreditation audit log
CREATE TABLE accreditation_audit_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,
  actor_id uuid,
  action text NOT NULL,
  entity_type text,
  entity_id uuid,
  metadata jsonb,
  created_at timestamptz DEFAULT now()
);
```

### 2.3 Seed data

**NAAC 7 criteria:**
1. Curricular Aspects
2. Teaching-Learning and Evaluation
3. Research, Innovations and Extension
4. Infrastructure and Learning Resources
5. Student Support and Progression
6. Governance, Leadership and Management
7. Institutional Values and Best Practices

**NBA framework:**
- Program Outcomes (POs) — 12 outcomes
- Program Specific Outcomes (PSOs)
- Course Outcomes (COs)
- CO attainment calculation
- PO-PSO-CO mapping matrix

**AICTE:**
- Mandatory disclosures (faculty details, infrastructure, fee structure, student feedback)
- Extension of Approval (EOA) applications

### 2.4 Auto-provisioned role

`iqac_coordinator` (Internal Quality Assurance Cell coordinator) — already proposed in Part 1 §5.3. This role:
- Manages accreditation evidence uploads
- Creates and submits SSR/SAR/AQAR reports
- Maps evidence to criteria
- Views accreditation dashboards

### 2.5 Feature flag

`accreditation_enabled` in `feature_catalog`, mapped to the `accreditation` add-on package.

### 2.6 Frontend feature

New `apps/web/src/features/accreditation/` with:
- `manifest.json` (routes, permissions, dependencies)
- Dashboard: accreditation status per body, cycle progress
- Evidence manager: upload, tag to criteria, status tracking
- Report builder: SSR/SAR/AQAR templates, section-by-section editor
- Criteria explorer: browse NAAC 7 criteria / NBA POs / AICTE disclosures
- Audit log viewer

### 2.7 Monetization

- Sold as add-on to any bundle (alumni_connect, engineering_bundle, etc.)
- Pricing: per-student premium (₹5-10/student/mo on top of bundle price) or flat annual fee
- Enterprise tier includes it free

---

## 3. Risks and Mitigations

| Risk | Severity | Mitigation |
|---|---|---|
| Auto-provisioning creates duplicate role assignments | Medium | `provision_tenant_package()` uses `ON CONFLICT DO NOTHING` on `tenant_memberships` |
| Deprovisioning removes a role the tenant owner manually reassigned | High | `is_required = false` slots with a user assigned are kept on deprovisioning |
| Entitlement drift (billing says cancelled, entitlement says active) | High | Daily drift detection cron (Part 2 §5.2) + webhook reliability (Part 2 §5.3) |
| Frontend shows feature but API blocks it (or vice versa) | Medium | Both frontend and API call `can_access_feature()` — single source of truth |
| Discipline templates break existing tenants | Medium | Templates only apply to NEW signups; existing tenants keep their current config |
| Accreditation module scope creep | High | Strict scope: NAAC 7 criteria + NBA PO/PSO/CO + AICTE disclosures only. No custom accreditation frameworks in Phase 4 |
| `tenant_memberships` schema change breaks existing queries | Medium | `is_slot` defaults to false; nullable `user_id` is backward compatible (existing rows keep their user_id) |
| Trigger on `tenant_entitlements` fires during manual testing | Low | Guard clause: only fire when `is_active = true AND is_addon = false` |

---

## 4. Open Decisions for Founder Sign-Off

These are the decisions that need your explicit approval before any implementation begins:

### 4.1 Package catalog (Part 1)
1. Approve the 5 single-module packs: `alumni_connect`, `job_portal`, `placements`, `mentorship`, `events_communities`?
2. Approve the 6 industry bundles: `engineering_bundle`, `medical_bundle`, `management_bundle`, `law_bundle`, `catering_arts_bundle`, `marine_bundle`?
3. Approve the add-ons: `accreditation`, `alumni_giving`, `lang_hi/ta/bn/ar`, `ai_features`, `privacy_center_pro`?
4. Approve two-axis pricing (capability bundle × size tier)?
5. Approve alumni freemium (`alumni_connect` at `starter` tier = free forever)?

### 4.2 Role provisioning (Part 2)
6. Approve the `package_default_roles` table design?
7. Approve the three auto-assign strategies (`on_purchase_create_slot`, `on_purchase_assign_to_owner`, `on_purchase_assign_to_all_admins`)?
8. Approve the `is_slot` column approach on `tenant_memberships` (Option A) vs a separate `tenant_role_slots` table (Option B)?
9. Approve adding `iqac_coordinator` and `clinical_coordinator` to `role_catalog` and `tenant_role_enum`?
10. Approve extending `can_access_feature()` to return block reason (Option A) vs a separate RPC (Option B) vs frontend-only resolution (Option C)?

### 4.3 Accreditation (Part 3)
11. Approve building the accreditation module as Phase 4?
12. Approve the scope: NAAC 7 criteria + NBA PO/PSO/CO + AICTE mandatory disclosures only (no custom frameworks in Phase 4)?
13. Approve the `iqac_coordinator` role as the accreditation admin?
14. Approve accreditation as a paid add-on (not bundled free)?

### 4.4 Migration approach
15. Approve small reversible migrations per the AGENTS.md locked workflow (create → push via MCP → verify via execute_sql → archive → log → commit)?
16. Approve that no production deployment happens without explicit founder approval?

---

## 5. What I recommend you do next

1. **Read all three parts** of this strategy document (Part 1, Part 2, Part 3)
2. **Mark your decisions** on the 16 open questions above
3. **Tell me which decisions you approve, which you want to change, and which you want to discuss**
4. Once you approve, I will produce a detailed migration sequence (file-by-file, step-by-step) for Phase 1 only, for your review before any DB changes

I will not implement anything until you explicitly approve the plan and the decisions.

---

## 6. The honest summary

You have been struggling for 3-4 months because the architecture looks unfinished — tier gates removed, packages are generic tiers, no discipline bundles, accreditation is a stub. It *feels* like you need to start over.

You don't.

The canonical packaging architecture (feature_catalog → packages → package_features → tenant_entitlements → can_access_feature → get_app_context) is **already built and correct**. The roles (13 tenant + 3 platform) are **already canonical**. The modules (16 features) are **90% built**. The i18n add-on model **already works**. The discipline templates **already exist as research**.

What is missing is:
1. **Package data** — module bundles and industry bundles in the `packages` table (data, not architecture)
2. **Auto-provisioning wiring** — the `package_default_roles` table + provisioning function (one table + two functions)
3. **Frontend re-gating** — trusting the `can_access_feature()` RPC that already exists
4. **Accreditation module** — the one missing module that is the highest-margin Indian upsell
5. **Template activation** — moving discipline templates from draft to production

This is weeks of work, not months. The foundation is correct. The house is built. You are finishing the interior and writing the sales catalog.

---

*End of Part 3. This completes the packaging strategy plan. No implementation has been done. Awaiting founder sign-off on the 16 open decisions.*
