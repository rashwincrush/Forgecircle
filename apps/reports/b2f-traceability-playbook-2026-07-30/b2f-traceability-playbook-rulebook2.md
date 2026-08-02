## ⚖️ Rulebook 2: B2F Traceability Enforcement Rules (12 Rules)

### 1. Evidence Citation Rule

**Rule key:** `b2f_rule__evidence_citation` | **Enforcement:** Mandatory | **Priority:** 10

**Rule:** Every traceability claim must cite a verifiable evidence source (test, log, static analysis output, or manual verification record).

**Personas:** EvidenceScoringAnalyst (enforcer), V430E2EProofArchitect (enforcer)

### 2. Contract Versioning Rule

**Rule key:** `b2f_rule__contract_versioning` | **Enforcement:** Mandatory | **Priority:** 20

**Rule:** All API contracts must be versioned. Breaking changes require a new version and a traceability link to the previous version.

**Personas:** BackendTraceabilityEngineer (enforcer), FrontendTraceabilityEngineer (enforcer), CanonicalTraceRecordDesigner (enforcer)

### 3. Trace Context Propagation Rule

**Rule key:** `b2f_rule__trace_context_propagation` | **Enforcement:** Mandatory | **Priority:** 30

**Rule:** Trace context (trace ID, span ID) must propagate across all service boundaries — backend, frontend, mobile, and offline.

**Personas:** LogTraceCorrelationEngineer (enforcer), BackendTraceabilityEngineer (enforcer), FrontendTraceabilityEngineer (enforcer), MobileOfflineTraceabilityEngineer (enforcer)

### 4. Dead Endpoint Handling Rule

**Rule key:** `b2f_rule__dead_endpoint_handling` | **Enforcement:** Mandatory | **Priority:** 40

**Rule:** Dead endpoints (no callers, no trace) must be documented, deprecated, or removed. No silent dead endpoints.

**Personas:** DeadEndpointHunter (enforcer)

### 5. Taint Path Documentation Rule

**Rule key:** `b2f_rule__taint_path_documentation` | **Enforcement:** Mandatory | **Priority:** 50

**Rule:** All taint paths (untrusted input → security boundary → trusted state) must be documented and tested.

**Personas:** RLSPolicyAuditor (enforcer), MultiTenantIsolationArchitect (enforcer)

### 6. Provenance for Deployments Rule

**Rule key:** `b2f_rule__provenance_for_deployments` | **Enforcement:** Mandatory | **Priority:** 60

**Rule:** Every deployment must carry provenance metadata (who, what, when, why, source commit, feature flags).

**Personas:** AuditLogArchitect (enforcer), V434ReleaseEvidenceOS (enforcer), FeatureFlagTraceabilityEngineer (enforcer)

### 7. AI Output Provenance Rule

**Rule key:** `b2f_rule__ai_output_provenance` | **Enforcement:** Mandatory | **Priority:** 70

**Rule:** All AI-generated code, configs, and outputs must carry provenance metadata linking to the model, prompt, and human reviewer.

**Personas:** AIOutputTraceabilityAuditor (enforcer), ClaimSafetyOfficer (enforcer)

### 8. Compliance Evidence Freshness Rule

**Rule key:** `b2f_rule__compliance_evidence_freshness` | **Enforcement:** Mandatory | **Priority:** 80

**Rule:** Compliance evidence must be fresh (regenerated within the last 30 days or per framework requirement). Stale evidence is treated as missing.

**Personas:** SOC2Auditor (enforcer), FedRAMPAuditor (enforcer), FinancialAuditor (enforcer)

### 9. RLS Policy Testing Rule

**Rule key:** `b2f_rule__rls_policy_testing` | **Enforcement:** Mandatory | **Priority:** 90

**Rule:** All RLS policies must have traceable tests that verify both positive (allowed) and negative (denied) access paths.

**Personas:** RLSPolicyAuditor (enforcer)

### 10. No Orphan Requirements Rule

**Rule key:** `b2f_rule__no_orphan_requirements` | **Enforcement:** Mandatory | **Priority:** 100

**Rule:** No requirement may exist without a traceable link to code implementation. Orphan requirements are flagged as gaps.

**Personas:** RequirementsTraceabilityMaintainer (enforcer)

### 11. Claim-Safety Label Enforcement

**Rule key:** `b2f_rule__claim_safety_labels` | **Enforcement:** Mandatory | **Priority:** 110

**Rule:** All traceability claims in CI/CD output, documentation, and release notes must carry claim-safety labels (Proven / Assumed / Unknown).

**Personas:** ClaimSafetyOfficer (enforcer)

### 12. Bidirectional Trace Rule

**Rule key:** `b2f_rule__bidirectional_trace` | **Enforcement:** Mandatory | **Priority:** 120

**Rule:** All trace links must be bidirectional — if A traces to B, B must trace back to A. Unidirectional links are incomplete traces.

**Personas:** TraceabilityGraphArchitect (enforcer), E2ETraceabilityTester (enforcer)

## 👥 Complete Persona Roster (31 Personas)

All 31 personas passed founder review on 2026-07-28. FeatureTrustAuditor verdict: TRUST. PersonalSkillReviewCouncil verdict: APPROVE (3/3 unanimous).

| Persona | Score (25) | 10-Scale | Primary Rules Enforced |
| --- | --- | --- | --- |
| AIOutputTraceabilityAuditor | 22 | 8.80 | AI Output Provenance |
| V433ObservabilityAuditOS | 20 | 8.00 | Phase 4: Dynamic Trace Instrumentation |
| AccessibilityAuditor | 18 | 7.20 | Phase 8: Industry Compliance Mapping |
| AuditLogArchitect | 18 | 7.20 | Phase 7: Provenance & Audit Trail, Provenance for Deployments |
| FinancialAuditor | 18 | 7.20 | Phase 8: Compliance Mapping, Evidence Freshness |
| RLSPolicyAuditor | 18 | 7.20 | Phase 6: Security & Taint, Taint Path Documentation, RLS Policy Testing |
| SOC2Auditor | 18 | 7.20 | Phase 8: Compliance Mapping, Evidence Freshness |
| FedRAMPAuditor | 18 | 7.20 | Phase 8: Compliance Mapping, Evidence Freshness |
| ReverseTraceImpactAnalyst | 16 | 6.40 | Phase 3: Static Trace Linkage |
| BackendTraceabilityEngineer | 15 | 6.00 | Phase 1-3, Contract Versioning, Trace Context Propagation |
| FrontendTraceabilityEngineer | 15 | 6.00 | Phase 2-3, Contract Versioning, Trace Context Propagation |
| MobileOfflineTraceabilityEngineer | 15 | 6.00 | Trace Context Propagation (mobile/offline) |
| V434ReleaseEvidenceOS | 15 | 6.00 | Phase 9: Evidence Packaging, No-Trace-No-Ship gate, Provenance for Deployments |
| TraceabilityGraphArchitect | 14 | 5.60 | Phase 3: Static Trace Linkage, Bidirectional Trace |
| E2ETraceabilityTester | 13 | 5.20 | Bidirectional Trace Rule |
| CanonicalTraceRecordDesigner | 13 | 5.20 | Phase 2 & 7, Contract Versioning |
| EvidenceScoringAnalyst | 13 | 5.20 | Phase 9: Evidence Packaging, Evidence Citation |
| FeatureFlagTraceabilityEngineer | 13 | 5.20 | Phase 4: Dynamic Trace, Provenance for Deployments |
| LogTraceCorrelationEngineer | 13 | 5.20 | Phase 4: Dynamic Trace, Trace Context Propagation |
| PrivacyGDPROfficer | 13 | 5.20 | Phase 8: Industry Compliance Mapping |
| RequirementsTraceabilityMaintainer | 13 | 5.20 | Phase 5: Requirements Traceability, No Orphan Requirements |
| RequirementsTraceabilityResearcher | 13 | 5.20 | Phase 5: Requirements Traceability |
| TestToCodeTraceabilityResearcher | 13 | 5.20 | Phase 3: Static Trace Linkage |
| V430E2EProofArchitect | 13 | 5.20 | Phase 9, No-Trace-No-Ship gate, Evidence Citation |
| ChildDataProtectionOfficer | 12 | 4.80 | Phase 8: Industry Compliance Mapping |
| ClaimSafetyOfficer | 12 | 4.80 | Claim-Safety Label gate & enforcement, AI Output Provenance |
| DeadEndpointHunter | 12 | 4.80 | Dead Endpoint Handling Rule |
| DPDPChildDataComplianceOfficer | 12 | 4.80 | Phase 8: Industry Compliance Mapping (DPDP) |
| MultiTenantIsolationArchitect | 12 | 4.80 | Phase 6: Security & Taint, Taint Path Documentation |
| Observability2Architect | 12 | 4.80 | Phase 4: Dynamic Trace Instrumentation |
| V429SystemArchaeologist | 12 | 4.80 | Phase 1: Repository & Architecture Audit |

## 📊 ClaimSafety

**Proven:** 23 rules exist in DB with active status. 58 persona-to-rule mappings exist in rule_actions table. 31 personas passed founder review (FeatureTrustAuditor: TRUST, PersonalSkillReviewCouncil: APPROVE 3/3).

**Assumed:** The persona-to-rule mappings reflect the natural enforcement responsibilities based on the B2F Traceability Dossier research. Real-world enforcement has not yet been validated in a production deployment.

**Unknown:** Whether the 9-phase process is the optimal sequencing for all project types. Whether the 12 enforcement rules are sufficient for all compliance frameworks. Whether the persona roster covers all traceability scenarios.

## 📦 How to Use This Playbook

1. **Before a traceability audit:** Read the 9-phase process end-to-end. Understand which personas are activated at each phase.
2. **During a traceability audit:** Activate the personas for the current phase via the forge-router. Each persona enforces specific rules.
3. **Before release:** Run the two gates (No-Trace-No-Ship, Claim-Safety Labeling). If either gate fails, the release is blocked.
4. **After release:** Package evidence using Phase 9 personas. Store the evidence pack with provenance metadata.

## 🔗 Related Pages

* [🛠️ Build Playbooks (parent)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/655694)
* [🤖 Agent OS — Multi-Agent Orchestration Methodology](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/884738)
* [ForgeAsh OS Persona Builder Master](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/4423795)

## 📈 Update History

| Date | Version | Change |
| --- | --- | --- |
| 2026-07-28 | 1.0 | Initial creation. 23 rules, 31 personas, 58 mappings. Founder review PASSED. |
