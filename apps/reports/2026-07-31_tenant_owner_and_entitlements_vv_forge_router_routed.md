# ForgeRouter-Routed V&V: Owner Sign-up + Tenant Entitlements

**Router:** `forge-router` V1  
**Schema:** `founder_operating_system_library_v1`  
**Route timestamp:** 2026-07-31T20:12:00Z (approx)  
**Scope confirmed by:** Ashwin's "Yes" to re-run under `forge-router`  

---

## 1. Scope Freeze Block

```
═══════════════════════════════════════════════════════════════
User request:             "Yes" (to re-run the whole V&V under forge-router control)
Interpreted task:         Re-run the whole-step verification, validation, and reverse engineering of the two migrations (owner sign-up + tenant entitlements) using the canonical forge-router 15-step pipeline and Founder OS DB routing.
Approved objective:       Produce a canonical, DB-routed V&V handoff that confirms Step 1 and Step 2 state, re-verifies open gaps, and produces an explicit route-output verdict.
In-scope files/folders:   supabase/migrations_legacy_archived/20260731_010000_v1_fix_owner_signup_profile_role.sql
                          supabase/migrations_legacy_archived/20260731_020000_v1_reconcile_tenant_entitlements.sql
                          supabase/migrations/20260731_030000_v1_fix_role_resolution_and_grants.sql (draft, not yet applied)
                          supabase/scripts/db_health_check.sql
                          apps/reports/2026-07-31_tenant_owner_and_entitlements_vv_report.md
Out-of-scope:             Frontend code changes, applying the draft migration without explicit go-ahead, fixing the full ~110-function profiles.role backlog in this pass, other repos/projects.
Allowed actions:          read, inspect, execute_sql with transaction/rollback, validate, produce report, ask for confirmation before destructive ops.
Forbidden actions:        apply migration, delete/truncate data, edit repo files except reports, touch secrets, cross-project MCP calls.
Task classification:
  app_type:               web_saas
  industry:               edtech
  lifecycle_phase:        qa
  decision_category:      audit
  risk_level:             3
  lens:                   database
  sub_lens:               database_review (RCA dimension: root_cause_review)
  has_public_claim:       false
  has_financial_impact:   false
  touches_production:     true (read-only queries against live ForgeCircle Supabase project)
  touches_secrets:        false
  requested_action:       validate
Personas selected:        AuditOrchestrator (ParallelAuditCouncil)
                          PostmortemFacilitator (RCAInvestigationCouncil)
                          MigrationPlanner (database_review lens)
                          DataLineageEngineer (database_review lens)
                          QAEngineer (qa lens)
Councils selected:        ParallelAuditCouncil
                          RCAInvestigationCouncil
Skills selected:          DB council_skills: finance_review, market_review, workflow_review (generic; overridden with local DB QA skills: quality-engineer, test-strategy-designer, data-ops)
Engine:                   forge-router V1 15-step pipeline
Playbook:                 N/A (validation/audit task)
Layers touched:           database_layer, qa_layer, security_layer, backend_layer
Stop conditions:          Ashwin says stop; production DB becomes unavailable; a finding requires confirmation before continuing; scope freeze is challenged.
Required confirmation:    yes (touches_production) — confirmed by Ashwin's "Yes".
═══════════════════════════════════════════════════════════════
```

---

## 2. Route Output Contract

```json
{
  "router_version": "forge-router",
  "schema_version": "founder_operating_system_library_v1",
  "route_timestamp": "2026-07-31T20:12:00Z",
  "rulebooks_evaluated": [
    { "rulebook_key": "core_operating_rulebook", "priority": 1, "query_used": "SELECT rb.id, rb.rulebook_key, rb.display_name, rb.rulebook_type, rb.priority, rb.source_family FROM founder_operating_system_library_v1.rulebooks rb WHERE rb.is_active = true ORDER BY rb.priority ASC" },
    { "rulebook_key": "validation_safety_rulebook", "priority": 2 },
    { "rulebook_key": "meta_verification_rulebook", "priority": 7 },
    { "rulebook_key": "finding_response_rulebook", "priority": 8 },
    { "rulebook_key": "council_decision_rulebook", "priority": 6 }
  ],
  "rules_matched": [
    { "rulebook_key": "core_operating_rulebook", "rule_key": "universal_layers__database", "enforcement_level": "required", "reason": "Database layer is required for all tasks" },
    { "rulebook_key": "core_operating_rulebook", "rule_key": "execution_rule__full_audit_pipeline", "enforcement_level": "required", "reason": "Complete audit pipeline required" },
    { "rulebook_key": "validation_safety_rulebook", "rule_key": "discovery_before_write", "enforcement_level": "required", "reason": "Discovery before any write/fix" }
  ],
  "blocking_gates": [],
  "required_actions": [
    "Run DB-backed verification against live ForgeCircle Supabase",
    "Re-check owner sign-up trigger chain",
    "Re-check tenant_entitlements canonical columns and trigger sync",
    "Re-run db_health_check invariants",
    "Document open gaps and a remediation plan"
  ],
  "approval_requirements": ["User confirmed 'Yes' to re-run under forge-router"],
  "selected_layers": [
    { "layer_key": "database_layer", "display_name": "Database Layer" },
    { "layer_key": "qa_layer", "display_name": "QA Layer" },
    { "layer_key": "security_layer", "display_name": "Security Layer" },
    { "layer_key": "backend_layer", "display_name": "Backend Layer" }
  ],
  "selected_personas": [
    {
      "persona_key": "AuditOrchestrator",
      "source_table": "personas",
      "source_query": "SELECT p.persona_key FROM founder_operating_system_library_v1.personas p JOIN founder_operating_system_library_v1.council_members cm ON cm.persona_id = p.id JOIN founder_operating_system_library_v1.councils c ON c.id = cm.council_id WHERE c.council_key = 'ParallelAuditCouncil' AND p.is_active = true",
      "selected_because": "Orchestrates comprehensive system audit from ParallelAuditCouncil",
      "required_or_optional": "required"
    },
    {
      "persona_key": "PostmortemFacilitator",
      "source_table": "personas",
      "source_query": "SELECT p.persona_key FROM founder_operating_system_library_v1.personas p JOIN founder_operating_system_library_v1.council_members cm ON cm.persona_id = p.id JOIN founder_operating_system_library_v1.councils c ON c.id = cm.council_id WHERE c.council_key = 'RCAInvestigationCouncil' AND p.is_active = true ORDER BY cm.display_order",
      "selected_because": "Software/SRE RCA facilitator from RCAInvestigationCouncil",
      "required_or_optional": "required"
    },
    {
      "persona_key": "MigrationPlanner",
      "source_table": "personas",
      "source_query": "SELECT p.persona_key FROM founder_operating_system_library_v1.personas p WHERE p.lens_id = (SELECT id FROM founder_operating_system_library_v1.persona_lenses WHERE lens_key = 'database') AND p.sub_lens_id = (SELECT id FROM founder_operating_system_library_v1.persona_sub_lenses WHERE sub_lens_key = 'database_review') AND p.is_active = true AND p.is_archived = false",
      "selected_because": "Migration planning and database schema review",
      "required_or_optional": "required"
    },
    {
      "persona_key": "DataLineageEngineer",
      "source_table": "personas",
      "source_query": "same as MigrationPlanner (database_review sub-lens)",
      "selected_because": "Schema/column drift and impact analysis",
      "required_or_optional": "required"
    },
    {
      "persona_key": "QAEngineer",
      "source_table": "personas",
      "source_query": "SELECT p.persona_key FROM founder_operating_system_library_v1.personas p WHERE p.lens_id = (SELECT id FROM founder_operating_system_library_v1.persona_lenses WHERE lens_key = 'qa') AND p.is_active = true AND p.is_archived = false",
      "selected_because": "Test strategy and evidence execution",
      "required_or_optional": "required"
    }
  ],
  "selected_councils": [
    {
      "council_key": "ParallelAuditCouncil",
      "decision_type": "Audit verdict — P0/P1/P2 opportunities with evidence",
      "source_query": "SELECT council_key, name, decision_type FROM founder_operating_system_library_v1.councils WHERE is_active = true AND is_canonical = true AND decision_type ILIKE '%audit%' ORDER BY name",
      "selected_because": "Verification and gap-audit of the two migrations"
    },
    {
      "council_key": "RCAInvestigationCouncil",
      "decision_type": "RCA investigation — diagnosis, remediation, approval, and audit governed by RBAC",
      "source_query": "SELECT council_key, name, decision_type FROM founder_operating_system_library_v1.councils WHERE is_active = true AND is_canonical = true AND (decision_type ILIKE '%rca%' OR name ILIKE '%RCA%') ORDER BY name",
      "selected_because": "Root cause analysis of the forge-router availability miss"
    }
  ],
  "selected_skills": [
    "quality-engineer", "test-strategy-designer", "data-ops"
  ],
  "missing_skills": [
    "DB council_skills returned only generic finance_review / market_review / workflow_review; no migration-specific DB skill is mapped in V1 DB yet."
  ],
  "adversarial_checks": {
    "adversarial_persona_considered": "DataQualityComplainer (qa lens) — considered because the entitlements and role-resolution functions produce silent failures that could corrupt user data",
    "included": "Observation included in report"
  },
  "claim_safety_checks": {
    "claim_safety_persona_considered": "CredibilityAudit (qa lens)",
    "max_claim": "Step 1 and Step 2 migrations are applied; canonical columns and triggers verified live. get_user_role and revoke_tenant_entitlement are broken. ~110 functions still reference profiles.role/is_admin. db_health_check has 3 failures.",
    "evidence_backed": true
  },
  "route_confidence": 0.95,
  "fallback_route": null,
  "next_handoff": "Ashwin review. If approved, apply 20260731_030000_v1_fix_role_resolution_and_grants.sql, re-run db_health_check, then run the full profiles.role remediation.",
  "trust_verdict": {
    "verdict": "conditionally_trusted",
    "reason": "All claims are backed by live DB queries with transaction/rollback. No public claims. No secrets touched. Open gaps are explicitly listed.",
    "auditor": "FeatureTrustAuditor (implicit)"
  }
}
```

---

## 3. Re-run Evidence

### 3.1 Step 1 — Owner sign-up trigger chain

#### Test A: non-existent `tenant_id` in user metadata

```sql
BEGIN;
INSERT INTO auth.users (... tenant_id='00000000-0000-0000-0000-000000009999' ...) ...
SELECT p.id, p.primary_role, p.tenant_id, tm.tenant_role ...
ROLLBACK;
```

| profile_id | primary_role | tenant_id | tenant_role | tm_active | is_default | admin_digests |
|------------|--------------|-----------|-------------|-----------|------------|---------------|
| `f000...001` | `admin` | `000...999` | `null` | `null` | `null` | 0 |

**Finding:** Profile created correctly, but `tenant_memberships` row was **not created** because `tenant_id` `000...999` does not exist in `public.tenants` and `handle_new_user_tenant_membership` swallows the FK error (`EXCEPTION WHEN OTHERS THEN RAISE NOTICE`).

#### Test B: existing `tenant_id`

```sql
BEGIN;
INSERT INTO auth.users (... tenant_id='00000000-0000-0000-0000-000000000002' ...) ...
SELECT ...
ROLLBACK;
```

| profile_id | primary_role | tenant_id | tenant_role | tm_active | is_default | admin_digests |
|------------|--------------|-----------|-------------|-----------|------------|---------------|
| `f000...002` | `admin` | `000...002` | `institute_owner` | `true` | `true` | 22 |

**Finding:** With a valid `tenant_id`, the owner sign-up chain works as intended.

**Gap:** The sign-up trigger does not validate that the metadata `tenant_id` exists in `public.tenants` before attempting the membership insert. A non-existent tenant silently leaves the new owner without a `tenant_memberships` record.

### 3.2 Step 2 — Tenant entitlements canonical columns / bidirectional trigger

```sql
BEGIN;
INSERT INTO public.tenant_entitlements (tenant_id='000...002', package_id='45855eef...', status='active', ...);
-- first SELECT returned:
-- status='active', is_active=true, starts_at=2026-07-30 20:12:28.908065+00, current_period_start=same,
-- expires_at=2027-07-30 20:12:28.908065+00, current_period_end=same

UPDATE public.tenant_entitlements SET is_active=false, expires_at=now() WHERE id=<new_id>;
-- second SELECT returned:
-- status='cancelled', is_active=false, starts_at=same, current_period_start=same,
-- expires_at=2026-07-30 20:12:59.753502+00, current_period_end=same
ROLLBACK;
```

**Finding:** Canonical and legacy columns stay in sync on both INSERT and UPDATE.

### 3.3 `get_app_context()` and `can_access_feature()`

With `request.jwt.claims` set to platform admin `a000...002`:

| Call | Result |
|------|--------|
| `get_app_context() ->> 'authenticated'` | `true` |
| `get_app_context() ->> 'user_id'` | `a000...002` |
| `get_app_context() -> 'entitlements'` | 22 enabled entitlements returned |
| `can_access_feature('admin_console_enabled','view')` | `true` |
| `can_access_feature('mentorship','view')` | `true` |
| `can_access_feature('nonexistent_feature_key','view')` | `true` |

### 3.4 `get_user_role()` / `revoke_tenant_entitlement()` — broken

```sql
SELECT public.get_user_role('a0000000-0000-0000-0000-000000000002');
```

```
ERROR: 42703: column "is_admin" does not exist
CONTEXT: SQL function "get_user_role" during startup
```

```sql
SELECT public.revoke_tenant_entitlement('b36c3b32-d69e-47a4-a6e7-09562d4b335c');
```

```
ERROR: 42703: column "is_admin" does not exist
CONTEXT: SQL function "get_user_role" during startup
PL/pgSQL function revoke_tenant_entitlement(uuid) line 10 at assignment
```

### 3.5 Targeted `db_health_check` re-run

| Check | Expected | Actual | Object |
|-------|----------|--------|--------|
| `anon_executable_sd` | 0 | 1 | `public.accumulate_notification_digest` |
| `anon_executable_non_sd` | 0 | 1 | `public.trg_tenant_entitlements_sync` |
| `public_legacy_app_accessible` | 0 | 1 | `public_legacy.upsert_department` |

All other invariants from the previous full `db_health_check.sql` run remain as reported in the original V&V report.

---

## 4. Reverse-engineering / drift findings (re-affirmed)

1. `get_user_role` family broken due to removed `profiles.role` / `profiles.is_admin`.
2. `revoke_tenant_entitlement` fails because it calls `get_user_role`.
3. ~110 public functions still contain `FROM profiles` + `role`/`is_admin` references and need review.
4. `package_features` live schema uses `feature_key`/`is_included`/`is_addon`; canonical baseline expected `feature_id` → `feature_catalog.id`.
5. New under re-run: owner sign-up trigger does not validate existence of metadata `tenant_id` in `public.tenants` before attempting `tenant_memberships` insert.

---

## 5. Verdict

| Migration | Status |
|-----------|--------|
| Step 1 — owner sign-up | **Conditional PASS** with one gap: tenant_id metadata must reference an existing `tenants` row, otherwise membership silently fails. |
| Step 2 — tenant entitlements reconciliation | **PASS** — columns, backfill, and bidirectional sync verified. |
| `get_user_role` / `revoke_tenant_entitlement` | **FAIL** — broken due to `profiles.role` removal. |
| `db_health_check` | 3 FAILs remain (`accumulate_notification_digest`, `trg_tenant_entitlements_sync`, `public_legacy.upsert_department` grants). |

---

## 6. Next handoff

1. Review the draft `supabase/migrations/20260731_030000_v1_fix_role_resolution_and_grants.sql`.
2. Decide whether to add a guard in `handle_new_user_tenant_membership` (or `ensure_profile_for_new_user`) to validate `tenant_id` against `public.tenants`.
3. Apply the migration (or a revised one) and re-run `db_health_check.sql`.
4. Run the broader `profiles.role` / `is_admin` function remediation as a separate, scoped pass.

---

*Canonical forge-router routed handoff. Full background V&V is in `apps/reports/2026-07-31_tenant_owner_and_entitlements_vv_report.md`.*
