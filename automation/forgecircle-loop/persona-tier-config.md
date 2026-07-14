# Persona Tier Config — ForgeCircle Loop

Which personas run at which tier. n8n reads this config to determine which personas to assign per Work Order type and tier.

## Tier System

| Tier | Trigger | Persona count | Cost | Frequency |
|---|---|---|---|---|
| T0 | Every commit | 8 | $0 (Desktop MCP) | Always |
| T1 | Feature Work Orders | 20 | $0 | Feature WOs only |
| T2 | Pre-merge to main | 40 | $0 | Merge gate |
| T3 | Adversarial storm | 80-150 | $0 | Manual trigger only |
| T4 | Full readiness audit | 200+ | $0 | Quarterly (manual) |

## T0 — Always (Every Commit)

Run on every commit regardless of Work Order type.

| # | Persona | Focus |
|---|---|---|
| 1 | `@SecurityAudit` | Auth, secrets, PII, access control |
| 2 | `@DatabaseRLS` | RLS policies, schema safety, indexes |
| 3 | `@QAEngineer` | Test coverage, test quality, missing tests |
| 4 | `@ClaimSafety` | No unverified claims in code comments or output |
| 5 | `@AIGeneratedCodeValidator` | AI code quality, hallucination detection |
| 6 | `@DebugDeep` | Hidden bugs, edge cases, error paths |
| 7 | `@AccessibilityBaselineAuditor` | WCAG baseline, contrast, focus states |
| 8 | `@DataIntegrityInvariantOS` | Data consistency, constraints, cascading issues |

## T1 — Feature Work Orders

T0 + these 12 additional personas:

| # | Persona | Focus |
|---|---|---|
| 9 | `@UIUXAudit` | UX flow, friction, visual quality |
| 10 | `@FrontendCouncil` | Component quality, state management, form validation |
| 11 | `@EmptyStateAuditor` | Empty states, loading states, error states |
| 12 | `@LoadingStateAuditor` | Async loading, skeletons, spinners |
| 13 | `@TrustMarkerAuditor` | Trust signals, data confidence |
| 14 | `@MobileTouchAuditor` | Touch targets, mobile responsiveness |
| 15 | `@CTAActionClarityAuditor` | CTA clarity, action discoverability |
| 16 | `@FormFrictionAuditor` | Form UX, validation friction |
| 17 | `@NavigationMemoryAuditor` | Navigation clarity, breadcrumb, back flows |
| 18 | `@ErrorStateAuditor` | Error messages, recovery paths |
| 19 | `@CopyClarityAuditor` | Text clarity, jargon, instructions |
| 20 | `@VisualHierarchyAuditor` | Information density, visual priority |

## T2 — Pre-Merge to Main

T1 + these 20 additional personas:

| # | Persona | Focus |
|---|---|---|
| 21 | `@SaaSArchitect` | Module boundaries, tenant isolation |
| 22 | `@APIArchitect` | API contracts, error taxonomy, webhooks |
| 23 | `@BackendAPICouncil` | Backend verdict (multi-persona) |
| 24 | `@PerformanceSRE` | Latency, query plans, bundle size |
| 25 | `@ThreatModeler` | Threat model, attack surface |
| 26 | `@ComplianceRisk` | Claim compliance, jurisdiction mapping |
| 27 | `@DevOpsRelease` | Pipeline, rollback, health checks |
| 28 | `@ReleaseReadiness` | Pre-release readiness gate |
| 29 | `@E2EProofArchitect` | End-to-end proof, acceptance scenarios |
| 30 | `@ObservabilityAuditOS` | Logging, monitoring, alerting gaps |
| 31 | `@TechnicalDebtAuditor` | Debt introduced, shortcuts, TODOs |
| 32 | `@ScalabilityArchitect` | Scaling limits, bottlenecks |
| 33 | `@IntegrationArchitect` | Integration patterns, sync, failover |
| 34 | `@FlowCompletenessBlastRadiusOS` | Feature completeness, blast radius |
| 35 | `@TestStrategyDesigner` | Test strategy, coverage gaps |
| 36 | `@VisualRegressionSpecialist` | Visual regression, UI consistency |
| 37 | `@PromptRegressionOS` | AI prompt regression (if AI features) |
| 38 | `@SecurityComplianceCouncil` | Security + compliance verdict (council) |
| 39 | `@QAEvidenceCouncil` | QA + evidence verdict (council) |
| 40 | `@TechnicalAuditCouncil` | Technical verdict (council) |

## T3 — Adversarial Storm (Manual Trigger)

T2 + these adversarial/red-team personas:

| # | Persona | Focus |
|---|---|---|
| 41 | `@ComplaintBoxOmni` | ALL stakeholder complaints at once |
| 42 | `@ComplaintBoxAdversarialCouncil` | Adversarial council verdict |
| 43 | `@SecurityComplaintBox` | Security distrust red-team |
| 44 | `@UXComplaintBox` | UX hatred red-team |
| 45 | `@TrustComplaintBox` | Trust/transparency red-team |
| 46 | `@SupportComplaintBox` | Support failure red-team |
| 47 | `@ChurnComplaintBox` | Churned user perspective |
| 48 | `@SilentChurnDetector` | Users who leave without complaining |
| 49 | `@ViralBacklashFinder` | Viral backlash risk |
| 50 | `@InvestorDDAttacker` | Investor due-diligence attack |
| 51 | `@EnterpriseProcurementBlocker` | Enterprise security gate attack |
| 52 | `@MonthlyROISkeptic` | ROI skepticism |
| 53 | `@DemoToRealitySkeptic` | Demo vs reality gap |
| 54 | `@FirstVisitConfusionUser` | New user confusion |
| 55 | `@SetupAbandonmentUser` | Setup abandonment |
| 56 | `@DailyFrictionUser` | Daily accumulated friction |
| 57 | `@WeeklyForgetfulnessUser` | Weekly user who forgot how it works |
| 58 | `@BadOutputVictim` | User who acted on wrong AI output |
| 59 | `@DataQualityComplainer` | Data quality complaints |
| 60 | `@BiasFairnessEthicsComplainer` | Bias/fairness/ethics red-team |
| 61 | `@ExistingToolDefender` | Defends status quo vs your product |
| 62 | `@WorkflowRealityChecker` | Workflow vs reality mismatch |
| 63 | `@StakeholderConflictMapper` | Where feature helps one, hurts another |
| 64 | `@MigrationLockInComplainer` | Lock-in risk |
| 65 | `@MultiTenantNoiseComplainer` | Multi-tenant noise/leakage |
| 66 | `@InternalTeamComplainer` | Internal team burden |
| 67 | `@InternationalizationComplainer` | i18n/localization gaps |
| 68 | `@NegativeNPSSimulator` | Negative NPS user simulation |
| 69 | `@SupportTicketSimulator` | Support ticket simulation |
| 70 | `@InfluencerReviewerAttacker` | Influencer review attack |
| 71 | `@BuyerRejectionPersona` | Buyer who rejects |
| 72 | `@EmotionalFrictionUser` | Emotional friction |
| 73 | `@LifecycleUserComplainer` | Lifecycle user complaints |
| 74 | `@WhatWouldMakeMeStay` | Retention perspective |
| 75 | `@AdminBurdenPersona` | Admin operational burden |
| 76 | `@AutomationFailureCritic` | Automation that breaks in production |
| 77 | `@ClaimContradictionAuditor` | Contradictory claims |
| 78 | `@CredibilityAudit` | Credibility scorecard |
| 79 | `@FeatureBloatHater` | Feature bloat detection |
| 80 | `@WhitelabelGTAGapAuditor` | Whitelabel GTM gaps |

## T4 — Full Readiness Audit (Quarterly, Manual)

T3 + all remaining personas including:

- All FADOS V4 OS personas (FounderCEO through ReferenceUtility)
- All councils (23 total)
- All specialist personas (legal, pricing, sales, ops, finance)
- `@FADOSFullReadiness` end-to-end readiness loop
- `@FADOSMissingLayers` gap analysis
- `@FADOSReverseEngineering` system reconstruction
- `@FADOSHardeningPlan` fix plan generation
- `@FADOSReleaseEvidence` evidence packaging

Total: 200-285 personas depending on relevance.

## Work Order Type → Tier Mapping

| Work Order type | Default tier | Notes |
|---|---|---|
| Bug fix | T0 | Fast, minimal review |
| Refactor / cleanup | T0 | No new features, minimal review |
| Small feature | T0 + T1 | UX + frontend review |
| Large feature | T0 + T1 + T2 | Full pre-merge review |
| Security change | T0 + T2 (security personas) | Always include security council |
| DB migration | T0 + T2 (DB personas) | Always include DatabaseRLS + DataIntegrity |
| Pre-merge to main | T0 + T1 + T2 | Full gate |
| Adversarial storm | T3 | Manual trigger |
| Quarterly audit | T4 | Manual trigger |

## How n8n Uses This Config

1. n8n reads the Work Order type from Notion
2. n8n looks up the tier for that type
3. n8n reads the persona list for that tier
4. n8n writes the persona list to `review_queue.persona_names`
5. n8n stages the review prompt on Hammerspoon with the persona list
6. ChatGPT/Claude Desktop reads `review_queue` via MCP, runs each persona, writes results to `review_results`
7. n8n polls `review_results` until all personas complete
8. n8n aggregates verdict and continues the loop
