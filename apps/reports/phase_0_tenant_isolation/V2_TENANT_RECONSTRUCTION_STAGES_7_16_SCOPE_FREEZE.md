# V2 Tenant Reconstruction — Stages 7-16 Master Scope Freeze

**Date:** 2026-07-19  
**User request:** Use all required personas, clean implementation + fix, deep validation on every layer, four-step validation and reverse engineering, anti-hallucination and scope-creep discipline for all tenant issues. Execute Stages 7–16.  
**Engine:** ForgeBuild Engine (primary) + ForgeAudit Engine (PDOAs) + ForgeQA Engine (evidence gates)  
**Councils / Personas selected from Founder OS DB**  
**Required confirmation:** No — user explicitly approved "full on" execution.

---

## SCOPE FREEZE BLOCK

| Field | Value |
|-------|-------|
| **User request** | Deep, persona-driven, layer-by-layer fix of all tenant reconstruction blockers; Stages 7–16 |
| **Interpreted task** | Run a Parallel Deterministic Opportunity Audit (PDOA) across the ten stages, resolve founder mapping decisions, build a final migration pack, run a real-data rehearsal, audit app compatibility and storage isolation, align admin UI/permissions/onboarding/support workflows, and produce pilot cutover + launch validation artifacts |
| **Approved objective** | Produce the ten named deliverables and a clean, validated V2 tenant stack with no guessed mappings, verified row counts, two-tenant isolation, health-check pass, and app compatibility |
| **In-scope files/folders** | `supabase/schema_blueprints/forgecircle_v2/*`, `supabase/migrations*`, `supabase/functions/*`, `apps/web/src/**/*`, `apps/reports/phase_0_tenant_isolation/*`, `supabase/scripts/*` |
| **Out-of-scope** | Production deployment; non-tenant modules (billing, landing page); new features not required for multi-tenant launch; third-party MCP changes for other projects |
| **Allowed actions** | DB discovery, schema comparison, SQL finalization, code fixes, migration rehearsal, audit reports, RLS/storage policy updates, runbooks |
| **Forbidden actions** | Drop/truncate live production data; rewrite git history; modify locked Penpot template; bypass security controls; commit secrets |
| **Personas** | `AuditOrchestrator` (PDOA meta), `DatabaseRLS`, `MigrationPlanner`, `ERPDataMigrationEngineer`, `DataGovernanceEngineer`, `GapHunter`, `BackendEngineer`, `FrontendEngineer`, `CloudSecurityEngineer`, `NoCodeSecurityEngineer`, `AdminExperience`, `FirstTimeUserJourney`, `OnboardingFlowDesigner`, `SupportOps`, `DevOpsRelease`, `QAEngineer`, `FounderCEO`, `FounderCTO`, `SecurityComplianceCouncil`, `DatabaseDataCouncil`, `BackendAPICouncil`, `FrontendCouncil`, `HumanLensUIUXAuditCouncil`, `ParallelAuditCouncil`, `QAEvidenceCouncil`, `DevOpsReleaseCouncil` |
| **Skills** | `audit-orchestrator`, `database-rls`, `backend-engineer`, `frontend-engineer`, `cloud-security-engineer`, `no-code-security-engineer`, `migration-planner`, `first-time-user-journey`, `onboarding-flow-designer`, `support-ops`, `dev-ops-release`, `qa-engineer`, `module-walker-os`, `scope-creep-prevention-framework`, `anti-hallucination-framework` |
| **Engines** | `ForgeAudit Engine` (PDOAs for multi-dimension deep sweeps), `ForgeBuild Engine` (deliverables), `ForgeQA Engine` (evidence gates) |
| **Playbooks** | `PDOA_MASTER_PLAYBOOK`, `PDOA_TRIANGULATION_PLAYBOOK`, `AUTOPILOT_18_DO_AND_DONT_MASTER_RULEBOOK`, `AUTOPILOT_12_TESTING_AND_QA_LAYER_PLAYBOOK`, `AUTOPILOT_13_SECURITY_PRIVACY_AND_DATA_INTEGRITY_PLAYBOOK` |
| **Layers touched** | `L_DATABASE`, `L_BACKEND`, `L_FRONTEND`, `L_SECURITY`, `L_DEVOPS`, `L_QA`, `L_UIUX_PRODUCT`, `L_FOUNDER`, `L_OPS`, `L_PM`, `L_AUDIT` |
| **Stop conditions** | Any stage fails its four-step validation and cannot be fixed with a reversible edit; Ashwin overrides a mapping decision; `db_health_check.sql` or `two_tenant_tests.sql` fails and cannot be remediated within the stage |

---

## DB Routing Evidence (Anti-Hallucination Gate)

| Query | Result Summary |
|-------|----------------|
| `rulebook` for tenant/migration/data/storage/admin/onboard/audit/pilot | 19 active rules; highest priority match `Database & Data` (P1), `TechnicalAuditCouncil`/`ParallelAuditCouncil`/`SecurityComplianceCouncil` (P3/P4), `DatabaseDataCouncil` (P5), `HumanLensUIUXAuditCouncil` (P8) |
| `personas` canonical for tenant/migration/data/backend/frontend/security/admin/onboarding/support/QA/founder | 80+ matches; selected the domain leads above; `FounderCEO`/`FounderCTO` included for mapping decisions |
| `councils` for tenant/data/security/frontend/backend/QA/DevOps/audit | 25 councils; selected `DatabaseDataCouncil`, `BackendAPICouncil`, `FrontendCouncil`, `SecurityComplianceCouncil`, `HumanLensUIUXAuditCouncil`, `ParallelAuditCouncil`, `QAEvidenceCouncil`, `DevOpsReleaseCouncil`, `TechnicalAuditCouncil` |
| `engines` | 7 engines; selected `ForgeAudit`, `ForgeBuild`, `ForgeQA` |
| `playbooks` for ForgeAudit/ForgeBuild/ForgeQA + migration/tenant/audit/cutover/pilot | 50 playbooks; selected PDOA master/triangulation, autopilot do/don't, testing/QA, security/privacy/data integrity playbooks |
| `layers` | 31 layers; selected the 11 listed above |

---

## Stage Deliverables (Locked)

| Stage | Output File | Validation Gate |
|---|---|---|
| 7 | `V2_FOUNDER_MAPPING_DECISIONS.md` | Schema comparison, row counts, source-of-truth evidence, owner sign-off in doc |
| 8 | `supabase/schema_blueprints/forgecircle_v2/final_migration/*.sql` | `psql` syntax check, deterministic order, row-count assertions |
| 9 | `V2_REAL_DATA_REHEARSAL_REPORT.md` | Row-count parity, orphan count, `db_health_check.sql` + `two_tenant_tests.sql` pass |
| 10 | `V2_APP_COMPATIBILITY_AUDIT.md` | Lint/build/type checks pass, broken table/column/role references enumerated |
| 11 | `V2_STORAGE_TENANT_ISOLATION_AUDIT.md` | Storage RLS/policy verification, path-tenant mapping evidence |
| 12 | `V2_ADMIN_PERMISSION_UI_GAP_REPORT.md` | UI code audit against V2 role matrix, gap list with fix status |
| 13 | `V2_TENANT_ONBOARDING_RUNBOOK.md` | Operational flow with triggers, approvals, rollback notes |
| 14 | `V2_SUPPORT_AUDIT_WORKFLOW.md` | Break-glass session lifecycle, audit_events logging, revocation |
| 15 | `V2_PILOT_CUTOVER_RUNBOOK.md` | Backup, freeze, migration, smoke tests, rollback checklist |
| 16 | `V2_PILOT_LAUNCH_VALIDATION.md` | Cross-tenant isolation proof, owner/admin/module entitlement, import/job/ placement smoke tests |

---

## Scope-Creep Gate

| Boundary | Ruling |
|----------|--------|
| Add new product features (e.g., payments, billing tiers) | Out of scope |
| Refactor non-tenant UI (landing page, marketing) | Out of scope |
| Migrate projects other than ForgeCircle | Out of scope (Project Scope Lock) |
| Change Penpot employer dashboard template | Forbidden (LOCKED) |
| Rewrite auth from scratch | Only if required to fix tenant isolation gaps |
| Modify `.npmrc` security settings or CI compliance controls | Forbidden; escalate instead |

---

## Anti-Hallucination / Evidence Discipline

- Every mapping decision must cite `live` schema, `postgres` V2 schema, and row-count evidence.
- Every SQL change must be syntax-checked and run against the isolated local DB.
- Every app fix must be linted, built, and type-checked.
- Every claim of "works" must be backed by `db_health_check.sql` or `two_tenant_tests.sql` or code-check output.
- No claim of production-ready, fully tested, or enterprise-grade without explicit verification.

---

## Master Rollback Plan

1. Each stage commits as a separate, revertible commit.
2. SQL changes are wrapped in transactions where possible and tested against isolated DB first.
3. If a stage corrupts state, revert the stage commit and re-run `db_health_check.sql` + `two_tenant_tests.sql`.
4. Full-program rollback: reset `postgres` DB from `supabase/schema_blueprints/forgecircle_v2/` and restore `live` source from `forgecircle_live` backup.

---

## Execution Plan

1. **Stage 7 — Founder Mapping Decisions**
   - Run parallel schema/row-count audits for events, jobs, group posts, notifications, roles, modules.
   - Synthesize mapping decisions and open questions.
   - Output `V2_FOUNDER_MAPPING_DECISIONS.md`.
2. **Stage 8 — Final Migration Pack**
   - Convert stubs to final SQL under `final_migration/`.
   - Remove TODOs, add deterministic load order, failed-row quarantine, orphan-row report, row-count checks, rollback notes.
3. **Stage 9 — Real Data Rehearsal**
   - Run final migration against sanitized/real snapshot.
   - Validate counts, orphans, tenant IDs, roles, modules, audit trail, two-tenant isolation, health check.
4. **Stages 10–16** follow the deliverables table with their validation gates.
